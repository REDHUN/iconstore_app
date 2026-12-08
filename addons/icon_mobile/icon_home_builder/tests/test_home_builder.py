"""Comprehensive tests for icon_home_builder models, publishing, APIs and security."""
import base64
import datetime
import io
import json
from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import patch

from odoo import fields
from odoo.exceptions import AccessError, UserError, ValidationError
from odoo.tests import TransactionCase, tagged

from odoo.addons.icon_mobile_api.controllers import base as api_base, customer as api_customer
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
class TestHomeBuilder(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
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
            'name': 'HB Samsung Galaxy S24 (Used)',
            'phone_type': 'used',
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
