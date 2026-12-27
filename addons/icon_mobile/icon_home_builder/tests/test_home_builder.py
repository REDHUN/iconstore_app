"""Comprehensive tests for icon_home_builder models, publishing, APIs and security."""
import base64
import datetime
import io
import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import patch

from odoo import fields
from odoo.exceptions import AccessError, UserError, ValidationError
from odoo.tests import TransactionCase, tagged

from odoo.addons.icon_mobile_api.controllers import base as api_base, customer as api_customer
from .common import LocalAttachmentsMixin
from ..controllers import home_api

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    Image = None


def _make_png_b64(width=100, height=50, color=(13, 50, 37)):
    buf = io.BytesIO()
    if Image:
        img = Image.new('RGB', (width, height), color)
        img.save(buf, format='PNG')
        return base64.b64encode(buf.getvalue())
    # Minimal 1x1 PNG fallback
    return (
        b'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
    )


@tagged('post_install', '-at_install')
class TestHomeBuilder(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.brand_apple = cls.env.ref('icon_base.brand_apple')
        cls.brand_samsung = cls.env.ref('icon_base.brand_samsung')
        cls.model_iphone = cls.env['icon.device.model'].create({
            'name': 'HB Test iPhone 15',
            'brand_id': cls.brand_apple.id,
            'launch_price': 79900,
        })
        cls.model_galaxy = cls.env['icon.device.model'].create({
            'name': 'HB Test Galaxy S24',
            'brand_id': cls.brand_samsung.id,
            'launch_price': 69900,
        })
        cls.prod_iphone = cls.env['product.template'].create({
            'name': 'HB Apple iPhone 15 (Refurbished)',
            'phone_type': 'refurbished',
            'device_model_id': cls.model_iphone.id,
            'list_price': 48999,
            'new_price': 79900,
            'refurb_warranty_months': 12,
            'is_published': True,
            'sale_ok': True,
        })
        cls.prod_galaxy = cls.env['product.template'].create({
            'name': 'HB Samsung Galaxy S24 (Renewed)',
            'phone_type': 'refurbished',
            'device_model_id': cls.model_galaxy.id,
            'list_price': 14500,
            'new_price': 69900,
            'refurb_warranty_months': 6,
            'is_published': True,
            'sale_ok': True,
        })
        cls.prod_unpublished = cls.env['product.template'].create({
            'name': 'HB Hidden Draft Phone',
            'phone_type': 'new',
            'device_model_id': cls.model_iphone.id,
            'list_price': 12000,
            'is_published': False,
            'sale_ok': True,
        })

        cls.admin_group = cls.env.ref('icon_admin.group_icon_admin')
        cls.staff_group = cls.env.ref('icon_base.group_icon_user')
        cls.public_group = cls.env.ref('base.group_public')

        cls.business_admin = cls.env['res.users'].create({
            'name': 'HB Business Admin',
            'login': 'hb_business_admin',
            'group_ids': [(6, 0, [cls.admin_group.id])],
        })
        cls.plain_staff = cls.env['res.users'].create({
            'name': 'HB Plain Staff',
            'login': 'hb_plain_staff',
            'group_ids': [(6, 0, [cls.staff_group.id])],
        })
        cls.public_user = cls.env.ref('base.public_user')

    def setUp(self):
        super().setUp()
        self.api = home_api.IconHomeBuilderApi()
        self.shop_api = home_api.IconShopProductsExtended()
        req = SimpleNamespace(
            env=self.env,
            website=self.env['website'].search([], limit=1),
            httprequest=SimpleNamespace(host_url='http://localhost:8099/'),
        )
        self.startPatcher(patch.object(home_api, 'request', req))
        self.startPatcher(patch.object(api_base, 'request', req))
        self.startPatcher(patch.object(api_customer, 'request', req))

    def test_01_layout_draft_isolation_publish_and_rollback(self):
        col = self.env['icon.product.collection'].create({
            'name': 'HB Deals',
            'code': 'hb_deals_test',
            'collection_type': 'auto',
            'auto_preset': 'deals_of_day',
            'sort_by': 'discount',
            'limit': 6,
        })
        layout = self.env['icon.home.layout'].create({
            'name': 'Test Layout',
            'layout_key': 'test_home_01',
            'platform': 'all',
        })
        sec1 = self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Deals Section',
            'section_type': 'product_carousel',
            'sequence': 10,
            'title': 'Deals v1',
            'collection_id': col.id,
            'card_style': 'discount',
        })
        self.assertEqual(layout.state, 'draft')
        layout.action_publish(notes='Initial v1')
        self.assertEqual(layout.state, 'published')
        self.assertEqual(layout.version, 1)
        v1 = layout.active_version_id
        self.assertTrue(v1.is_current)

        # Edit draft without publishing: API still serves v1
        sec1.title = 'Draft Edited Title'
        sec2 = self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Budget Grid',
            'section_type': 'budget_grid',
            'sequence': 5,
            'title': 'Shop by Budget',
        })
        self.assertTrue(layout.has_unpublished_changes)
        res = unwrap(home_api.IconHomeBuilderApi.home)(
            self.api, {'layout_key': 'test_home_01'}, None
        )
        self.assertEqual(res['layout_version'], 1)
        self.assertEqual([s['title'] for s in res['sections']], ['Deals v1'])

        # Publish v2: section ordering updates (sec2 seq 5 before sec1 seq 10)
        layout.action_publish(notes='Published v2')
        self.assertEqual(layout.version, 2)
        res_v2 = unwrap(home_api.IconHomeBuilderApi.home)(
            self.api, {'layout_key': 'test_home_01'}, None
        )
        self.assertEqual(res_v2['layout_version'], 2)
        self.assertEqual(
            [s['title'] for s in res_v2['sections']],
            ['Shop by Budget', 'Draft Edited Title'],
        )

        # Rollback to v1 without affecting products
        v1.action_restore()
        self.assertEqual(layout.version, 3)
        res_v3 = unwrap(home_api.IconHomeBuilderApi.home)(
            self.api, {'layout_key': 'test_home_01'}, None
        )
        self.assertEqual(res_v3['layout_version'], 3)
        self.assertEqual([s['title'] for s in res_v3['sections']], ['Deals v1'])
        self.assertTrue(self.prod_iphone.exists())

    def test_02_publication_failure_recovery(self):
        col = self.env['icon.product.collection'].create({
            'name': 'HB Recovery Col',
            'code': 'hb_recovery_col',
            'collection_type': 'auto',
            'auto_preset': 'new_arrivals',
        })
        layout = self.env['icon.home.layout'].create({
            'name': 'Recovery Layout',
            'layout_key': 'test_recovery',
            'platform': 'all',
        })
        sec = self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Valid Carousel',
            'section_type': 'product_carousel',
            'title': 'Valid v1',
            'collection_id': col.id,
        })
        layout.action_publish()
        prev_ver = layout.active_version_id

        # Introduce invalid section (product_carousel without collection or products)
        self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Broken Carousel',
            'section_type': 'product_carousel',
            'title': 'Broken',
        })
        with self.assertRaises(ValidationError):
            layout.action_publish()
        self.assertEqual(layout.active_version_id, prev_ver)
        self.assertEqual(layout.version, 1)
        sec.title = 'Valid v1'

    def test_03_collections_filtering_and_availability(self):
        # Manual collection excludes unpublished products
        manual = self.env['icon.product.collection'].create({
            'name': 'Manual Picks',
            'code': 'hb_manual_picks',
            'collection_type': 'manual',
            'sort_by': 'manual',
            'line_ids': [
                (0, 0, {'sequence': 10, 'product_tmpl_id': self.prod_galaxy.id, 'promo_label': 'Hot Pick'}),
                (0, 0, {'sequence': 20, 'product_tmpl_id': self.prod_iphone.id}),
                (0, 0, {'sequence': 30, 'product_tmpl_id': self.prod_unpublished.id}),
            ],
        })
        prods, total, promo_map = manual.resolve_products()
        self.assertEqual(prods.ids, [self.prod_galaxy.id, self.prod_iphone.id])
        self.assertEqual(total, 2)
        self.assertEqual(promo_map.get(self.prod_galaxy.id), 'Hot Pick')

        # Auto budget collection <= 20000
        budget = self.env['icon.product.collection'].create({
            'name': 'Under 20K',
            'code': 'hb_under_20k',
            'collection_type': 'auto',
            'auto_preset': 'budget',
            'max_price': 20000,
            'sort_by': 'price_asc',
        })
        b_prods, _b_total, _pm = budget.resolve_products()
        self.assertIn(self.prod_galaxy.id, b_prods.ids)
        self.assertNotIn(self.prod_iphone.id, b_prods.ids)
        self.assertNotIn(self.prod_unpublished.id, b_prods.ids)

        # Collection API pagination + /shop/products?collection_id=
        col_resp = unwrap(home_api.IconHomeBuilderApi.collection_products)(
            self.api, {'page': 1, 'limit': 1}, None, manual.id
        )
        self.assertEqual(len(col_resp['items']), 1)
        self.assertTrue(col_resp['has_more'])
        self.assertEqual(col_resp['items'][0]['promo_label'], 'Hot Pick')

        shop_resp = unwrap(home_api.IconShopProductsExtended.shop_products)(
            self.shop_api, {'collection_id': manual.id}, None
        )
        self.assertEqual([p['id'] for p in shop_resp['items']], [self.prod_galaxy.id, self.prod_iphone.id])

        # /shop/products without collection_id (category/brand/budget/condition taps)
        plain_resp = unwrap(home_api.IconShopProductsExtended.shop_products)(
            self.shop_api, {'max_price': '20000', 'sort': 'discount'}, None
        )
        plain_ids = [p['id'] for p in plain_resp['items']]
        self.assertIn(self.prod_galaxy.id, plain_ids)
        self.assertNotIn(self.prod_iphone.id, plain_ids)
        self.assertNotIn(self.prod_unpublished.id, plain_ids)

    def test_04_campaign_scheduling_and_api_endpoints(self):
        now = fields.Datetime.now()
        col = self.env['icon.product.collection'].create({
            'name': 'Flash Col',
            'code': 'hb_flash_col',
            'collection_type': 'auto',
            'auto_preset': 'flash_sale',
        })
        live_camp = self.env['icon.home.campaign'].create({
            'name': 'Live Flash',
            'code': 'hb_live_flash',
            'date_start': now - datetime.timedelta(hours=1),
            'date_end': now + datetime.timedelta(hours=4),
            'collection_id': col.id,
        })
        expired_camp = self.env['icon.home.campaign'].create({
            'name': 'Expired Flash',
            'code': 'hb_expired_flash',
            'date_start': now - datetime.timedelta(days=2),
            'date_end': now - datetime.timedelta(days=1),
            'collection_id': col.id,
        })
        layout = self.env['icon.home.layout'].create({
            'name': 'Campaign Layout',
            'layout_key': 'test_campaigns',
            'platform': 'all',
        })
        live_sec = self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Live Sale',
            'section_type': 'countdown_sale',
            'title': 'Live Sale',
            'campaign_id': live_camp.id,
            'collection_id': col.id,
            'sequence': 10,
        })
        self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Expired Sale',
            'section_type': 'countdown_sale',
            'title': 'Expired Sale',
            'campaign_id': expired_camp.id,
            'collection_id': col.id,
            'sequence': 20,
        })
        layout.action_publish()

        res = unwrap(home_api.IconHomeBuilderApi.home)(
            self.api, {'layout_key': 'test_campaigns'}, None
        )
        self.assertEqual([s['title'] for s in res['sections']], ['Live Sale'])
        self.assertIn('server_time', res)
        self.assertEqual(res['sections'][0]['campaign']['id'], live_camp.id)

        ver = unwrap(home_api.IconHomeBuilderApi.home_version)(
            self.api, {'layout_key': 'test_campaigns'}, None
        )
        self.assertEqual(ver['layout_version'], 1)

        sec_prods = unwrap(home_api.IconHomeBuilderApi.section_products)(
            self.api, {'layout_key': 'test_campaigns'}, None, live_sec.id
        )
        self.assertGreaterEqual(sec_prods['total'], 1)

    def test_05_media_validation_and_reference_protection(self):
        media = self.env['icon.home.media'].create({
            'name': 'Promo Strip Image',
            'category': 'promo_strip',
            'image_1920': _make_png_b64(120, 40),
        })
        self.assertEqual(media.mime_type, 'image/png')
        self.assertGreater(media.file_size, 0)

        layout = self.env['icon.home.layout'].create({
            'name': 'Media Ref Layout',
            'layout_key': 'test_media_ref',
            'platform': 'all',
        })
        self.env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Promo Strip',
            'section_type': 'promotional_strip',
            'media_id': media.id,
        })
        with self.assertRaises(UserError):
            media.unlink()

    def test_06_permissions_and_public_security(self):
        # Business Admin can create/publish/restore
        admin_env = self.env(user=self.business_admin)
        layout = admin_env['icon.home.layout'].create({
            'name': 'Admin Owned Layout',
            'layout_key': 'test_admin_perm',
            'platform': 'all',
        })
        admin_env['icon.home.section'].create({
            'layout_id': layout.id,
            'name': 'Trust',
            'section_type': 'trust_benefits',
        })
        layout.action_publish()
        self.assertEqual(layout.version, 1)

        # Plain staff cannot create or modify layouts
        staff_env = self.env(user=self.plain_staff)
        with self.assertRaises(AccessError):
            staff_env['icon.home.layout'].create({
                'name': 'Staff Layout',
                'layout_key': 'test_staff_perm',
            })

        # Public user cannot read draft/unpublished sections or modify layouts
        pub_env = self.env(user=self.public_user)
        draft_layout = self.env['icon.home.layout'].create({
            'name': 'Secret Draft',
            'layout_key': 'test_secret_draft',
            'platform': 'all',
        })
        draft_sec = self.env['icon.home.section'].create({
            'layout_id': draft_layout.id,
            'name': 'Secret Section',
            'section_type': 'trust_benefits',
        })
        self.assertEqual(pub_env['icon.home.section'].search([('id', '=', draft_sec.id)]).ids, [])
        with self.assertRaises(AccessError):
            pub_env['icon.home.layout'].search([])

    # ------------------------------------------------------------------
    # The builder's preview and the app must agree about what is skipped
    # ------------------------------------------------------------------

    #: What each widget needs before it will draw anything, read off
    #: ``mobile/.../shop/widgets/home_section_renderer.dart`` and the widgets
    #: it calls. This is the one piece of the app's behaviour that has to be
    #: restated here, because Dart cannot be run from these tests; everything
    #: else below is measured, not assumed.
    APP_NEEDS_ITEMS = (
        'banner_carousel', 'mixed_category_grid', 'budget_grid',
        'brand_grid', 'condition_grid', 'video_carousel', 'trust_benefits',
        'trust_indicators', 'quality_checks', 'service_links',
    )
    APP_NEEDS_PRODUCTS = ('product_carousel', 'recommended_products', 'product_grid')
    #: Filled from the customer's own phone, so the server cannot tell.
    APP_DECIDES_ON_THE_PHONE = ('search_bar',)

    def _app_draws_something(self, sec):
        """Whether a customer would see anything at all for this payload section."""
        sec_type = sec.get('type')
        items = sec.get('items') or []
        products = sec.get('products') or []
        if sec_type in self.APP_NEEDS_ITEMS:
            return bool(items)
        if sec_type in self.APP_NEEDS_PRODUCTS:
            return bool(products)
        if sec_type == 'announcement_strip':
            # announcement_strip.dart: shrinks when there is no text.
            return bool((sec.get('title') or '').strip() or items)
        if sec_type in ('promotional_strip', 'large_promo_banner'):
            return bool(items)
        if sec_type == 'featured_product':
            return bool(items or products)
        if sec_type == 'countdown_sale':
            # countdown_sale_section.dart: needs products, or a campaign banner.
            return bool(products or (sec.get('campaign') or {}).get('banner'))
        return True

    def _run_preview_rules(self, sections):
        """Run the real browser-side rules over these sections, via node.

        The rules live in JavaScript because the form and the studio both use
        them in the browser. Re-stating them in Python here would recreate the
        very duplication this test exists to catch, so the actual source file
        is executed instead. Its only import is the translation helper, which
        is stubbed; nothing else about it is changed.
        """
        module_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        rules_path = os.path.join(
            module_dir, 'static', 'src', 'section_preview', 'section_rules.js')
        with io.open(rules_path, encoding='utf-8') as fh:
            source = fh.read()
        source = re.sub(
            r'^import \{ _t \}.*$',
            'const _t = (s, ...a) => a.reduce((x, v) => x.replace("%s", v), s);',
            source, count=1, flags=re.MULTILINE)
        self.assertIn('const _t =', source, "the translation import moved; update this stub")

        with tempfile.TemporaryDirectory() as tmp:
            with io.open(os.path.join(tmp, 'rules.mjs'), 'w', encoding='utf-8') as fh:
                fh.write(source)
            with io.open(os.path.join(tmp, 'probe.mjs'), 'w', encoding='utf-8') as fh:
                fh.write(
                    'import * as rules from "./rules.mjs";\n'
                    'import { readFileSync } from "node:fs";\n'
                    'const sections = JSON.parse(readFileSync(process.argv[2], "utf8"));\n'
                    'process.stdout.write(JSON.stringify({\n'
                    '    fields: rules.STUDIO_FIELD_NAMES,\n'
                    '    skipped: Object.fromEntries('
                    'sections.map((s) => [s.id, rules.skipped(s)])),\n'
                    '}));\n'
                )
            data_path = os.path.join(tmp, 'sections.json')
            with io.open(data_path, 'w', encoding='utf-8') as fh:
                fh.write(json.dumps(sections))
            proc = subprocess.run(
                ['node', os.path.join(tmp, 'probe.mjs'), data_path],
                capture_output=True, text=True, encoding='utf-8', timeout=120,
            )
        self.assertEqual(proc.returncode, 0, "the preview rules failed to run:\n%s" % proc.stderr)
        return json.loads(proc.stdout)

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_07_preview_rules_match_the_app(self):
        """Every reason the builder gives for a missing section must be a real one.

        The builder warns "the app will skip this"; the serializer and the app
        decide whether it actually does. Those are three places describing one
        behaviour, and they had already drifted: a banner carousel filled from
        Banners was reported as empty, and "Recommended for You" asked for a
        collection it never reads. Both told people to fix something that was
        not broken.

        So: one empty section of every type, then compare what the rules claim
        against what a customer would actually get. Both directions matter --
        a warning that is not true is as bad as a missing section nobody
        mentioned.
        """
        # The two grids fall back to everything published, so there must be
        # something published for them to fall back to.
        self.assertTrue(
            self.env['icon.device.brand'].search_count([('is_published', '=', True)]),
            "this test needs at least one published brand")

        layout = self.env['icon.home.layout'].create({
            'name': 'Rules Contract Layout',
            'layout_key': 'test_rules_contract',
            'platform': 'all',
        })
        Section = self.env['icon.home.section']
        section_types = [
            value for value, _label in
            # fields_get, not the raw attribute: the kinds come from the
            # icon.home.section.type catalogue now, so `.selection` is the
            # name of the method that reads it.
            Section.fields_get(['section_type'], ['selection'])['section_type']['selection']
        ]
        by_id = {}
        for index, sec_type in enumerate(section_types):
            if sec_type in self.APP_DECIDES_ON_THE_PHONE:
                continue
            section = Section.create({
                'layout_id': layout.id,
                'name': 'Empty %s' % sec_type,
                'section_type': sec_type,
                'sequence': (index + 1) * 10,
            })
            by_id[section.id] = sec_type

        payload = layout.get_preview_payload()
        resolved = {sec['id']: sec for sec in payload['sections']}

        # Ask the rules which fields they read, then hand them exactly those:
        # the studio reads the same list, so a rule that starts reading a new
        # field is covered here without this test being touched.
        wanted = self._run_preview_rules([])['fields']
        sections = Section.browse(list(by_id)).read(wanted)
        verdicts = self._run_preview_rules(sections)['skipped']

        wrong = []
        for section_id, sec_type in by_id.items():
            reasons = verdicts[str(section_id)]
            rules_say_skipped = bool(reasons)
            served = resolved.get(section_id)
            customer_sees = bool(served) and self._app_draws_something(served)
            if rules_say_skipped == (not customer_sees):
                continue
            if rules_say_skipped:
                wrong.append(
                    "%s: the builder warns %r, but a customer does see it"
                    % (sec_type, reasons))
            else:
                wrong.append(
                    "%s: a customer sees nothing, and the builder says nothing"
                    % sec_type)
        self.assertFalse(wrong, "the preview rules no longer match the app:\n  " +
                         "\n  ".join(wrong))

        # ... and the other direction: give each type what its rule asks for,
        # and the warning must go away *and* the section must appear. A rule
        # that can never be satisfied would otherwise pass the check above.
        brand = self.env['icon.device.brand'].search([('is_published', '=', True)], limit=1)
        banner = self.env['icon.store.banner'].create({
            'name': 'Contract Banner',
            'banner_type': 'content',
            'headline': 'Contract Banner',
            'is_published': True,
        })
        collection = self.env['icon.product.collection'].create({
            'name': 'Contract Collection',
            'code': 'hb_rules_contract',
            'collection_type': 'manual',
            'sort_by': 'latest',
            'is_published': True,
            'line_ids': [
                (0, 0, {'product_tmpl_id': self.prod_iphone.id}),
                (0, 0, {'product_tmpl_id': self.prod_galaxy.id}),
            ],
        })
        filling = {
            'banner_carousel': {'banner_ids': [(6, 0, banner.ids)]},
            'announcement_strip': {'title': 'Free delivery'},
            'product_carousel': {'collection_id': collection.id},
            'product_grid': {'collection_id': collection.id},
            'countdown_sale': {'collection_id': collection.id},
            'featured_product': {'product_tmpl_ids': [(6, 0, self.prod_iphone.ids)]},
            'large_promo_banner': {'title': 'Certified Refurbished'},
            'promotional_strip': {'title': 'Trade in and save'},
            'budget_grid': {'item_ids': [(0, 0, {'title': 'Under 10k'})]},
            'trust_benefits': {'item_ids': [(0, 0, {'title': '12-month warranty'})]},
            'video_carousel': {'item_ids': [(0, 0, {'title': 'Hands-on'})]},
            'quality_checks': {'item_ids': [(0, 0, {'title': 'Cameras'})]},
            'service_links': {'item_ids': [(0, 0, {'title': 'Sell your old phone'})]},
        }
        for section_id, sec_type in by_id.items():
            if sec_type in filling:
                Section.browse(section_id).write(filling[sec_type])

        payload = layout.get_preview_payload()
        resolved = {sec['id']: sec for sec in payload['sections']}
        sections = Section.browse(list(by_id)).read(wanted)
        verdicts = self._run_preview_rules(sections)['skipped']

        still_wrong = []
        for section_id, sec_type in by_id.items():
            if sec_type not in filling:
                continue
            served = resolved.get(section_id)
            if not (bool(served) and self._app_draws_something(served)):
                still_wrong.append(
                    "%s: filled in as the builder asks, and the app still shows nothing"
                    % sec_type)
            elif verdicts[str(section_id)]:
                still_wrong.append(
                    "%s: the app shows it, but the builder still warns %r"
                    % (sec_type, verdicts[str(section_id)]))
        self.assertFalse(still_wrong, "the preview rules ask for the wrong thing:\n  " +
                         "\n  ".join(still_wrong))
