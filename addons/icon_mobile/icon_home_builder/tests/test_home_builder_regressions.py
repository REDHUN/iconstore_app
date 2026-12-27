"""Regressions for the home page builder, the studio and its sections.

Each test here stands for something that was wrong in a way the rest of the
suite could not see: it passed, because every one of these failures happens in
a combination nothing asked about -- a section with a picture of its own, a
layout read straight after it was published, a draft discarded, a shopper
reading the sections table.
"""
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

from odoo.exceptions import AccessError, ValidationError
from odoo.tests import TransactionCase, tagged
from odoo.tools import convert_file

from odoo.addons.icon_mobile_api.controllers import base as api_base, customer as api_customer
from odoo.addons.icon_mobile_api.controllers.base import ApiError
from odoo.addons.icon_mobile_api.controllers.customer import PAGE_SIZE

from .common import LocalAttachmentsMixin
from .test_home_builder import TestHomeBuilder, _make_png_b64
from ..controllers import home_api
from ..models.home_serializer import resolved_draws_something

#: A one-pixel PNG. These tests care that a picture is there, not what it shows.
PNG = (
    b'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
    b'+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='
)


@tagged('post_install', '-at_install')
class TestHomeBuilderRegressions(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.brand = cls.env.ref('icon_base.brand_apple')
        model = cls.env['icon.device.model'].create({
            'name': 'HBR iPhone 14',
            'brand_id': cls.brand.id,
            'launch_price': 69900,
        })
        cls.phone_a = cls.env['product.template'].create({
            'name': 'HBR Apple iPhone 14 Refurbished',
            'phone_type': 'refurbished',
            'device_model_id': model.id,
            'list_price': 41999,
            'new_price': 69900,
            'is_published': True,
            'sale_ok': True,
        })
        cls.phone_b = cls.env['product.template'].create({
            'name': 'HBR Apple iPhone 14 Plus Renewed',
            'phone_type': 'refurbished',
            'device_model_id': model.id,
            'list_price': 35999,
            'new_price': 79900,
            'is_published': True,
            'sale_ok': True,
        })
        samsung_model = cls.env['icon.device.model'].create({
            'name': 'HBR Galaxy S23',
            'brand_id': cls.env.ref('icon_base.brand_samsung').id,
            'launch_price': 74999,
        })
        cls.phone_c = cls.env['product.template'].create({
            'name': 'HBR Samsung Galaxy S23 Refurbished',
            'phone_type': 'refurbished',
            'device_model_id': samsung_model.id,
            'list_price': 38999,
            'new_price': 74999,
            'is_published': True,
            'sale_ok': True,
        })
        cls.collection = cls.env['icon.product.collection'].create({
            'name': 'HBR Collection',
            'code': 'hbr_collection',
            'collection_type': 'manual',
            'sort_by': 'manual',
            'is_published': True,
            'line_ids': [
                (0, 0, {'product_tmpl_id': cls.phone_a.id}),
                (0, 0, {'product_tmpl_id': cls.phone_b.id}),
                (0, 0, {'product_tmpl_id': cls.phone_c.id}),
            ],
        })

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

    # ------------------------------------------------------------------
    # helpers
    # ------------------------------------------------------------------
    def _layout(self, key, **extra):
        return self.env['icon.home.layout'].create(dict({
            'name': 'HBR %s' % key,
            'layout_key': key,
            'platform': 'all',
        }, **extra))

    def _section(self, layout, **vals):
        return self.env['icon.home.section'].create(dict({
            'layout_id': layout.id,
            'name': vals.get('name') or 'HBR Section',
        }, **vals))

    def _serve(self, layout):
        """The payload a customer is served from the published version."""
        snapshot = json.loads(layout.active_version_id.snapshot_json)
        return self.env['icon.home.builder.serializer'].resolve_snapshot(
            snapshot, is_preview=False)

    def test_an_update_does_not_bring_back_what_staff_deleted(self):
        """The file of starter records is read again at every update of the module."""
        starters = self.env['ir.model.data'].search([
            ('module', '=', 'icon_home_builder'), ('model', '=', 'icon.home.section')])
        self.assertTrue(starters)
        self.env['icon.home.section'].browse(starters.mapped('res_id')).exists().unlink()
        before = self.env['icon.home.section'].with_context(active_test=False).search([])
        convert_file(self.env, 'icon_home_builder', 'data/icon_home_builder_data.xml', {}, mode='update', noupdate=False)
        self.assertEqual(self.env['icon.home.section'].with_context(active_test=False).search([]), before)

    def test_store_tabs_only_show_the_phones_they_are_named_for(self):
        """Brand New and iCON Renewed are two layouts, and neither leaks.

        The collection behind the section names no condition, which is the
        case that was wrong: both tabs resolved the same three phones, so the
        Renewed tab offered sealed stock and the Brand New tab offered
        refurbished stock.
        """
        sealed = self.env['product.template'].create({
            'name': 'HBR Apple iPhone 15 Sealed',
            'phone_type': 'new',
            'device_model_id': self.phone_a.device_model_id.id,
            'list_price': 79900,
            'new_price': 79900,
            'is_published': True,
            'sale_ok': True,
        })
        self.collection.write({
            'line_ids': [(0, 0, {'product_tmpl_id': sealed.id})],
        })

        def served(key):
            # The seeded layouts already hold (key, 'all'), which is unique;
            # these stand for the same tab on one platform.
            layout = self._layout(key, platform='android')
            self._section(layout, section_type='product_carousel',
                          collection_id=self.collection.id)
            layout.action_publish()
            payload = self._serve(layout)
            return [
                p['phone_type']
                for sec in payload['sections']
                for p in sec.get('products') or []
            ]

        brand_new = served('store_home')
        self.assertTrue(brand_new, 'the Brand New tab still has its sealed phone')
        self.assertEqual(set(brand_new), {'new'})

        renewed = served('store_home_renewed')
        self.assertTrue(renewed)
        self.assertNotIn('new', renewed)
        self.assertEqual(set(renewed), {'refurbished'})

    def test_a_hand_picked_phone_is_scoped_to_the_tab_as_well(self):
        """An admin pinning a phone to a section does not override the tab."""
        layout = self._layout('store_home', platform='android')
        self._section(layout, section_type='product_grid',
                      product_tmpl_ids=[(6, 0, [self.phone_a.id, self.phone_b.id])])
        layout.action_publish()
        payload = self._serve(layout)
        products = [p for sec in payload['sections'] for p in sec.get('products') or []]
        self.assertEqual(products, [], 'no refurbished phone reaches the Brand New tab')

    def test_shop_by_condition_offers_only_the_tab_own_conditions(self):
        layout = self._layout('store_home_renewed', platform='android')
        self._section(layout, section_type='condition_grid')
        layout.action_publish()
        payload = self._serve(layout)
        tiles = [
            item['phone_type']
            for sec in payload['sections']
            for item in sec.get('items') or []
        ]
        self.assertEqual(set(tiles), {'refurbished'})

    def test_published_cards_read_current_price_visibility_and_inventory(self):
        layout = self._layout('hbr_current_stock')
        self._section(layout, section_type='product_carousel', collection_id=self.collection.id)
        layout.action_publish()

        def cards():
            # A card's stock is free_qty, which Odoo caches per environment and
            # does not invalidate on a bare quant write. Every request serves
            # from its own environment, so start each reading from a cold cache
            # the way a second request would.
            self.env.invalidate_all()
            return {p['id']: p for section in self._serve(layout)['sections'] for p in section['products']}

        original = cards()[self.phone_a.id]
        variant = self.phone_a.product_variant_id
        lot = self.env['stock.lot'].create({
            'name': '123456789120001', 'product_id': variant.id, 'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(
            variant, self.env.ref('stock.stock_location_stock'), 1, lot_id=lot)
        self.phone_a.list_price = original['price'] + 100
        current = cards()[self.phone_a.id]
        self.assertEqual(current['price'], self.phone_a.list_price)
        self.assertEqual(current['qty_available'], original['qty_available'] + 1)
        self.assertEqual(current['saving_pct'], self.phone_a.refurb_saving_pct)
        self.phone_a.is_published = False
        self.assertNotIn(self.phone_a.id, cards())

    # ------------------------------------------------------------------
    # 1. a section with a picture of its own
    # ------------------------------------------------------------------
    def test_01_a_section_picture_does_not_break_the_payload(self):
        """A promo strip with an uploaded picture must resolve, not raise.

        ``icon.home.section`` declared a bare ``image_1920`` and did not inherit
        ``image.mixin``, so the resized fields the serializer asks for did not
        exist: reading ``image_1024`` raised KeyError. It took out the studio
        preview, and on a published layout it took out ``/api/v1/home`` for
        every customer in the shop.
        """
        for field in ('image_1024', 'image_512', 'image_256', 'image_128'):
            self.assertIn(field, self.env['icon.home.section']._fields,
                          "the section needs %s for the payload to resolve" % field)

        layout = self._layout('hbr_image')
        section = self._section(
            layout, name='Trade in strip', section_type='promotional_strip',
            title='Trade in and save', image_1920=PNG)

        preview = layout.get_preview_payload()
        drawn = [sec for sec in preview['sections'] if sec['id'] == section.id]
        self.assertTrue(drawn, "a strip with a picture must reach the preview")
        self.assertIn('/web/image/icon.home.section/%s/image_1024' % section.id,
                      drawn[0]['image_url'])

        layout.action_publish()
        served = self._serve(layout)
        self.assertEqual(len(served['sections']), 1)
        self.assertIn('/web/image/', served['sections'][0]['image_url'])

        # And an item's picture, which goes through the same helper.
        item = self.env['icon.home.section.item'].create({
            'section_id': section.id, 'title': 'Tile', 'image_1920': PNG})
        layout.action_publish()
        served = self._serve(layout)
        tiles = served['sections'][0]['items']
        self.assertTrue(any(t.get('id') == item.id and t.get('image_url') for t in tiles))

    def test_02_an_unknown_image_size_falls_back_instead_of_raising(self):
        """``safe_image_url`` is asked for sizes that a model may not carry."""
        from ..models.home_serializer import safe_image_url
        layout = self._layout('hbr_fallback')
        section = self._section(layout, name='Strip', section_type='promotional_strip',
                                title='Hi', image_1920=PNG)
        self.assertIn('image_1920', safe_image_url(section, 'image_9999'))
        self.assertIsNone(safe_image_url(self.env['icon.home.section'], 'image_1024'))
        no_picture = self._section(layout, name='No picture', section_type='budget_grid')
        self.assertIsNone(safe_image_url(no_picture, 'image_1024'))

    # ------------------------------------------------------------------
    # 2. the "unpublished changes" flag
    # ------------------------------------------------------------------
    def test_03_publishing_clears_the_unpublished_changes_flag(self):
        """Publishing must leave a layout with nothing waiting to be published.

        The stored snapshot carries a ``version`` key that a freshly built one
        never has, so the two could not match and the flag was true for ever:
        the warning banner, the bold row in the list and the studio's Discard
        button were all permanently on, directly after a publish.
        """
        layout = self._layout('hbr_flag')
        section = self._section(layout, name='Benefits', section_type='trust_benefits',
                                item_ids=[(0, 0, {'title': '12-month warranty'})])
        self.assertTrue(layout.has_unpublished_changes, "a layout never published has changes")

        layout.action_publish()
        layout.invalidate_recordset()
        self.assertFalse(layout.has_unpublished_changes,
                         "nothing is waiting the moment a layout is published")

        section.title = 'Why buy from us'
        layout.invalidate_recordset()
        self.assertTrue(layout.has_unpublished_changes, "an edit must be noticed")

        layout.action_publish()
        layout.invalidate_recordset()
        self.assertFalse(layout.has_unpublished_changes)

    def test_04_discarding_a_draft_leaves_nothing_waiting(self):
        """Restoring the live version is "no changes", not a new draft.

        Every section used to be deleted and recreated, so the snapshot of the
        restored draft differed from the stored one by every id in it, and
        discarding a draft immediately announced another one.
        """
        layout = self._layout('hbr_discard')
        section = self._section(layout, name='Benefits', section_type='trust_benefits',
                                item_ids=[(0, 0, {'title': 'Free delivery'})])
        layout.action_publish()
        section.title = 'Edited, not published'
        layout.invalidate_recordset()
        self.assertTrue(layout.has_unpublished_changes)

        layout.active_version_id.action_restore()
        layout.invalidate_recordset()
        self.assertFalse(layout.has_unpublished_changes,
                         "a discarded draft matches what customers see")
        self.assertFalse(layout.section_ids.filtered(lambda s: s.title == 'Edited, not published'))

    # ------------------------------------------------------------------
    # 3. what a restore keeps
    # ------------------------------------------------------------------
    def test_05_restore_keeps_pictures_ids_and_the_section_action(self):
        """A restore brings the draft back; it must not quietly change it.

        Three things it used to get wrong: the section's own picture was gone
        (the snapshot holds no bytes and the record was recreated), every
        section came back with a new id, and ``action_type`` was written back
        from the action the section *resolved* to -- so "none" became
        "products", which puts a "See all" link on a row that never had one.
        """
        layout = self._layout('hbr_restore')
        strip = self._section(layout, name='Promo', section_type='promotional_strip',
                              title='Certified refurbished', image_1920=PNG)
        row = self._section(layout, name='Deals', section_type='product_carousel',
                            title='Deals', collection_id=self.collection.id,
                            show_view_all=True)
        self.assertEqual(row.action_type, 'none')
        layout.action_publish()
        version = layout.active_version_id
        strip_id, row_id = strip.id, row.id

        # A draft on top of it: an edited heading and a section that is new.
        strip.title = 'Edited'
        extra = self._section(layout, name='Added later', section_type='budget_grid',
                              item_ids=[(0, 0, {'title': 'Under 15k'})])
        version.action_restore()
        layout.invalidate_recordset()

        strip = self.env['icon.home.section'].browse(strip_id)
        row = self.env['icon.home.section'].browse(row_id)
        self.assertTrue(strip.exists() and row.exists(),
                        "a restore reuses the sections the snapshot names")
        self.assertEqual(strip.title, 'Certified refurbished')
        self.assertTrue(strip.image_1920, "the restored section keeps its picture")
        self.assertEqual(row.action_type, 'none',
                         "an implicit action must not come back as an explicit one")
        self.assertFalse(extra.exists(), "a section added after publishing is discarded")
        self.assertEqual(len(layout.section_ids), 2)

    def test_05b_a_picture_deleted_in_the_draft_cannot_be_restored(self):
        """The limit of the fix above, written down so it stays deliberate.

        A version snapshot records that a section had a picture, never the bytes
        -- storing them would put a few hundred kilobytes per section into every
        version row. So a restore can keep a picture, which is what it failed to
        do before, but it cannot bring back one that was deleted meanwhile.
        """
        layout = self._layout('hbr_restore_gone')
        strip = self._section(layout, name='Promo', section_type='promotional_strip',
                              title='Trade in', image_1920=PNG)
        layout.action_publish()
        strip.image_1920 = False
        layout.active_version_id.action_restore()
        strip.invalidate_recordset()
        self.assertTrue(strip.exists())
        self.assertFalse(strip.image_1920)
        # It is still a section the app can draw, because it has a heading.
        self.assertEqual(strip.title, 'Trade in')
        self.assertTrue(layout._sections_not_drawing() == [])

    def test_06_restore_keeps_item_pictures_and_drops_extra_items(self):
        layout = self._layout('hbr_restore_items')
        section = self._section(
            layout, name='Benefits', section_type='trust_benefits',
            item_ids=[
                (0, 0, {'title': 'Warranty', 'image_1920': PNG, 'sequence': 10}),
                (0, 0, {'title': 'Delivery', 'sequence': 20}),
            ])
        layout.action_publish()
        kept_ids = section.item_ids.ids
        section.item_ids[0].title = 'Edited'
        section.write({'item_ids': [(0, 0, {'title': 'Added later', 'sequence': 30})]})

        layout.active_version_id.action_restore()
        section.invalidate_recordset()
        self.assertEqual(section.item_ids.ids, kept_ids, "the items the snapshot names are reused")
        restored = section.item_ids.filtered(lambda i: i.sequence == 10)
        self.assertEqual(restored.title, 'Warranty')
        self.assertTrue(restored.image_1920, "a restored item keeps its picture")

    # ------------------------------------------------------------------
    # 4. "Check for problems" has to find the problems
    # ------------------------------------------------------------------
    def test_07_validate_names_the_sections_that_would_not_appear(self):
        """A valid layout and a visible layout are not the same claim.

        The checks only looked at whether fields were filled in, so a product
        row pointing at a collection that matches no published phone passed --
        and on the layout this module ships, in a shop with no catalogue, the
        button reported no problems while most of the page was missing.
        """
        layout = self._layout('hbr_validate')
        empty_collection = self.env['icon.product.collection'].create({
            'name': 'HBR Empty', 'code': 'hbr_empty', 'collection_type': 'manual',
            'sort_by': 'manual', 'is_published': True,
        })
        row = self._section(layout, name='Nothing row', section_type='product_carousel',
                            title='Deals', collection_id=empty_collection.id)
        grid = self._section(layout, name='Empty budget grid', section_type='budget_grid',
                             title='Shop by budget')
        good = self._section(layout, name='Strip', section_type='announcement_strip',
                             title='Free delivery over 10k')

        not_drawing = dict((sec.id, why) for sec, why in layout._sections_not_drawing())
        self.assertIn(row.id, not_drawing, "a row that resolves to no phone is reported")
        self.assertIn(grid.id, not_drawing, "an empty grid the app skips is reported")
        self.assertNotIn(good.id, not_drawing)

        notification = layout.action_validate()
        self.assertEqual(notification['params']['type'], 'warning')
        self.assertIn('Empty budget grid', notification['params']['message'])
        self.assertIn('Nothing row', notification['params']['message'])

        # Give each one what it needs and the button goes quiet.
        row.collection_id = self.collection
        grid.write({'item_ids': [(0, 0, {'title': 'Under 20k', 'action_max_price': 20000})]})
        self.assertFalse(layout._sections_not_drawing())
        self.assertEqual(layout.action_validate()['params']['type'], 'success')

    def _hero(self, layout, *banners, sequence=10):
        """A hero section with one card for each (picture, picture fit)."""
        return self._section(
            layout, name='Hero', section_type='banner_carousel', sequence=sequence,
            config_json='{"display_style": "hero_card"}', banner_ids=[(0, 0, {
                'name': 'Card %s' % index, 'headline': 'Look closer', 'placement': 'hero_card',
                'image_1920': picture, 'image_fit': fit,
            }) for index, (picture, fit) in enumerate(banners, start=1)])

    def test_07b_validate_warns_when_the_hero_is_not_first(self):
        """Anywhere but first, the app draws the hero as the old wide banner."""
        layout = self._layout('hbr_hero_place')
        strip = self._section(layout, name='Strip', section_type='announcement_strip',
                              title='Free delivery over 10k', sequence=5)
        self._hero(layout, (_make_png_b64(100, 120), 'cover'))
        params = layout.action_validate()['params']
        self.assertEqual(params['type'], 'warning')
        self.assertIn('Hero: The hero must be the first section.', params['message'])
        layout.action_publish()
        self.assertEqual(layout.version, 1, "a warning does not stop anybody from publishing")

        # A section that is switched off is not in front of anything.
        strip.active = False
        self.assertEqual(layout.action_validate()['params']['type'], 'success')

    def test_07c_validate_warns_about_a_hero_picture_that_will_not_fit(self):
        layout = self._layout('hbr_hero_picture')
        wide, tall = _make_png_b64(200, 100), _make_png_b64(100, 120)
        hero = self._hero(layout, (wide, 'cover'), (wide, 'contain'), (tall, 'cover'), (False, 'cover'))
        self.assertEqual(layout._hero_card_warnings(), [
            ('Card 1', 'This picture will be cropped. Use 1000 x 1200, or set Picture fit to show the whole picture.'),
            ('Card 4', 'This banner has no picture. Use 1000 x 1200.')])
        params = layout.action_validate()['params']
        self.assertEqual(params['type'], 'warning')
        self.assertIn('Card 1', params['message'])

        # Wide is what the ordinary banner is meant to be.
        hero.config_json = False
        self.assertFalse(layout._hero_card_warnings())
        self.assertEqual(layout.action_validate()['params']['type'], 'success')

    def _tiles(self, layout, *rows):
        """A section of picture tiles, one for each (title, values)."""
        return self._section(layout, name='Tiles', section_type='mixed_category_grid', title='Tiles', item_ids=[
            (0, 0, dict(values, title=title, sequence=index)) for index, (title, values) in enumerate(rows, start=1)])

    def test_07d_validate_warns_about_a_tile_that_opens_an_empty_list(self):
        """The three phones of the collection are renewed: Brand New has none to show."""
        opens = {'action_type': 'collection', 'action_collection_id': self.collection.id}
        rows = (('Camera', opens), ('By link', {'collection_id': self.collection.id}),
                ('All phones', {'action_type': 'products'}))
        found = {}
        for key in ('store_home', 'store_home_renewed'):
            layout = self.env['icon.home.layout'].search([('layout_key', '=', key)], limit=1) or self._layout(key)
            layout.with_context(active_test=False).section_ids.unlink()
            self._tiles(layout, *rows)
            found[key] = layout
        why = ' opens an empty list on this page. The collection "HBR Collection" has no phones to show here.'
        self.assertEqual(found['store_home']._empty_list_warnings(), ['Camera' + why, 'By link' + why])
        self.assertEqual(found['store_home_renewed']._empty_list_warnings(), [])

        params = found['store_home'].action_validate()['params']
        self.assertEqual((params['type'], params['title']), ('warning', 'Some tiles open an empty list'))
        self.assertIn('Camera opens an empty list on this page.', params['message'])
        self.assertEqual(found['store_home_renewed'].action_validate()['params']['type'], 'success')
        version = found['store_home'].version
        found['store_home'].action_publish()
        self.assertEqual(found['store_home'].version, version + 1, "a warning does not stop anybody from publishing")

    def test_07e_validate_warns_about_a_tile_whose_collection_is_not_published(self):
        layout = self._layout('hbr_tiles')
        tiles = self._tiles(layout, ('Camera', {
            'action_type': 'collection', 'action_collection_id': self.collection.id}), ('All', {'action_type': 'products'}))
        self.assertEqual(layout._empty_list_warnings(), [])
        for change in ({'is_published': False}, {'is_published': True, 'active': False}):
            self.collection.write(change)
            self.assertEqual(layout._empty_list_warnings(), [
                'Camera opens an empty list on this page. The collection "HBR Collection" is not published.'])
        self.assertEqual(layout.action_validate()['params']['type'], 'warning')
        # A tile nobody sees opens nothing.
        tiles.item_ids[0].active = False
        self.assertEqual(layout._empty_list_warnings(), [])

    def test_07f_a_ranked_phone_carries_its_place_by_real_sales(self):
        """The app writes "No. 1 best seller" from this, so only orders may set it."""
        layout = self._layout('store_home_renewed_hbr')
        self._section(layout, name='Top', section_type='ranked_product_list', title='Top',
                      collection_id=self.collection.id)

        def ranks(phone_types=('refurbished',)):
            return self.collection._sales_ranks(phone_types)

        def served():
            section = layout.get_preview_payload()['sections'][0]
            return {row['name']: (row['rank'], row['sales_rank']) for row in section['products']}

        phones = self.phone_a + self.phone_b + self.phone_c
        # Whatever the test database holds already was sold before these.
        self.env['sale.order.line'].sudo().search([
            ('product_template_id.phone_type', 'in', ('new', 'refurbished'))]).order_id.write({'state': 'cancel'})
        self.assertEqual({place for _rank, place in served().values()}, {None}, "nobody has bought any of them")

        def sell(phone, qty, confirm=True):
            order = self.env['sale.order'].create({
                'partner_id': self.env.user.partner_id.id,
                'order_line': [(0, 0, {'product_id': phone.product_variant_id.id, 'product_uom_qty': qty})]})
            if confirm:
                order.write({'state': 'sale'})

        sell(self.phone_b, 3)
        sell(self.phone_c, 1)
        sell(self.phone_a, 9, confirm=False)
        self.assertEqual(served(), {
            self.phone_a.name: (1, None), self.phone_b.name: (2, 1), self.phone_c.name: (3, 2)})
        sell(self.phone_a, 1)
        self.assertEqual([ranks().get(phone.id) for phone in phones], [2, 1, 2], "equal sales share a place")
        self.assertFalse(ranks(('new',)), "the other tab counts its own phones")
        self.phone_b.is_published = False
        self.assertEqual(ranks().get(self.phone_a.id), 1, "only among phones that are on offer")

    def test_08_draws_something_agrees_with_the_app(self):
        """The server's idea of "a customer sees it" must be the app's.

        ``TestHomeBuilder._app_draws_something`` is the written-down behaviour
        of the Dart widgets, and ``resolved_draws_something`` is what the
        builder now warns from. Two descriptions of one behaviour drift, so
        they are compared here over a section of every type, empty and filled.
        """
        layout = self._layout('hbr_contract')
        Section = self.env['icon.home.section']
        # fields_get, not the raw attribute: the kinds are rows now and
        # `.selection` is the name of the method that reads them.
        types = [value for value, _label in
                 Section.fields_get(['section_type'], ['selection'])['section_type']['selection']]
        banner = self.env['icon.store.banner'].create({
            'name': 'HBR Banner', 'banner_type': 'content',
            'headline': 'HBR Banner', 'is_published': True})
        filling = {
            'banner_carousel': {'banner_ids': [(6, 0, banner.ids)]},
            'announcement_strip': {'title': 'Free delivery'},
            'product_carousel': {'collection_id': self.collection.id},
            'product_grid': {'collection_id': self.collection.id},
            'countdown_sale': {'collection_id': self.collection.id},
            'featured_product': {'product_tmpl_ids': [(6, 0, self.phone_a.ids)]},
            'large_promo_banner': {'title': 'Certified'},
            'promotional_strip': {'title': 'Trade in'},
            'budget_grid': {'item_ids': [(0, 0, {'title': 'Under 10k'})]},
            'trust_benefits': {'item_ids': [(0, 0, {'title': 'Warranty'})]},
            'trust_indicators': {'item_ids': [(0, 0, {'title': 'Quality checked'})]},
            'video_carousel': {'item_ids': [(0, 0, {'title': 'Hands-on'})]},
            'quality_checks': {'item_ids': [(0, 0, {'title': 'Cameras'})]},
            'service_links': {'item_ids': [(0, 0, {'title': 'Sell your old phone'})]},
        }
        for round_name in ('empty', 'filled'):
            sections = {}
            for index, sec_type in enumerate(types):
                vals = {'layout_id': layout.id, 'name': '%s %s' % (round_name, sec_type),
                        'section_type': sec_type, 'sequence': (index + 1) * 10}
                if round_name == 'filled':
                    vals.update(filling.get(sec_type, {}))
                sections[Section.create(vals).id] = sec_type
            payload = layout.get_preview_payload()
            for sec in payload['sections']:
                if sec['id'] not in sections:
                    continue
                # The class is passed as `self`: the method reads only the class
                # attributes that spell out the Dart behaviour.
                expected = TestHomeBuilder._app_draws_something(TestHomeBuilder, sec)
                self.assertEqual(
                    resolved_draws_something(sec), expected,
                    "%s (%s): the builder and the app disagree about whether a "
                    "customer sees this" % (sections[sec['id']], round_name))
            Section.browse(list(sections)).unlink()

    def test_08b_a_featured_section_can_be_filled_from_a_collection(self):
        """The builder counts a collection as content; the server must too.

        Only the hand-picked product list was read, so a featured section
        pointing at a collection was dropped from the payload without a word --
        and the rules, which accept either, reported no problem.
        """
        layout = self._layout('hbr_featured')
        section = self._section(layout, name='Pick of the week',
                                section_type='featured_product',
                                collection_id=self.collection.id)
        payload = layout.get_preview_payload()
        served = [sec for sec in payload['sections'] if sec['id'] == section.id]
        self.assertTrue(served, "a featured section with a collection must be served")
        self.assertTrue(resolved_draws_something(served[0]))
        self.assertEqual(served[0]['items'][0]['product']['id'], self.phone_a.id,
                         "it features the first phone in the collection")
        self.assertFalse(layout._sections_not_drawing())

    def test_09_the_payload_names_every_section(self):
        """The studio's phone labels each section with its internal name."""
        layout = self._layout('hbr_names')
        section = self._section(layout, name='Top strip', section_type='announcement_strip',
                                title='Free delivery')
        payload = layout.get_preview_payload()
        self.assertEqual(payload['sections'][0]['name'], 'Top strip')
        layout.action_publish()
        self.assertEqual(self._serve(layout)['sections'][0]['name'], 'Top strip')
        self.assertTrue(section.exists())

    # ------------------------------------------------------------------
    # 5. what a shopper may read
    # ------------------------------------------------------------------
    def test_10_shoppers_read_published_sections_only(self):
        """Shoppers can read a live section, because the app fetches its picture.

        The rule asked whether the *layout* had ever been published, which let
        anyone read every draft section sitting beside the live ones -- next
        week's unannounced sale among them.
        """
        layout = self._layout('hbr_acl')
        live = self._section(layout, name='Live strip', section_type='announcement_strip',
                             title='Free delivery over 10k')
        layout.action_publish()

        secret = self._section(layout, name='Unreleased sale',
                               section_type='announcement_strip',
                               title='SECRET 70% off from Friday')
        public = self.env.ref('base.public_user')
        readable = self.env['icon.home.section'].with_user(public).search(
            [('layout_id', '=', layout.id)])
        self.assertIn(live, readable, "the app has to be able to fetch live pictures")
        self.assertNotIn(secret, readable, "an unpublished section is nobody else's business")

        # Publishing it is what makes it readable.
        layout.action_publish()
        readable = self.env['icon.home.section'].with_user(public).search(
            [('layout_id', '=', layout.id)])
        self.assertIn(secret, readable)

        # And taking it off the page takes the permission with it.
        secret.active = False
        layout.action_publish()
        readable = self.env['icon.home.section'].with_user(public).search(
            [('layout_id', '=', layout.id)])
        self.assertNotIn(secret, readable)
        self.assertFalse(
            self.env['icon.home.section'].with_user(public).search_count(
                [('is_live_published', '=', False)]),
            "nothing unpublished is readable, in any layout")

    def test_10b_the_live_flag_can_be_recovered_after_ids_drifted(self):
        """Sections recreated by an old restore must get their flag back.

        Until this release a restore deleted and recreated every section, so a
        layout restored at any point has a live snapshot full of ids that are
        gone. Marking by id alone left such a layout published with no section a
        shopper could read, and so with no picture the app could load.
        """
        layout = self._layout('hbr_drift')
        section = self._section(layout, name='Top strip', section_type='announcement_strip',
                                title='Free delivery')
        layout.action_publish()
        snapshot = json.loads(layout.active_version_id.snapshot_json)

        # Exactly what the old restore did: same name and kind, new row.
        section.unlink()
        recreated = self._section(layout, name='Top strip',
                                  section_type='announcement_strip',
                                  title='Free delivery')
        self.assertFalse(recreated.is_live_published)

        by_id_only, missing = layout._mark_live_sections(snapshot)
        self.assertFalse(by_id_only)
        self.assertEqual(missing, 1, "the id in the snapshot is gone")

        live, missing = layout._mark_live_sections(snapshot, match_by_name=True)
        self.assertEqual(live, recreated)
        self.assertFalse(missing)
        self.assertTrue(recreated.is_live_published)
        public = self.env.ref('base.public_user')
        self.assertIn(recreated, self.env['icon.home.section'].with_user(public).search(
            [('layout_id', '=', layout.id)]))

    def test_11_shoppers_read_published_items_only(self):
        layout = self._layout('hbr_acl_items')
        section = self._section(layout, name='Benefits', section_type='trust_benefits',
                                item_ids=[(0, 0, {'title': 'Warranty'})])
        layout.action_publish()
        draft = self._section(layout, name='Draft grid', section_type='budget_grid',
                              item_ids=[(0, 0, {'title': 'Secret tier'})])
        public = self.env.ref('base.public_user')
        Item = self.env['icon.home.section.item'].with_user(public)
        self.assertIn(section.item_ids, Item.search([]))
        self.assertNotIn(draft.item_ids, Item.search([]))

    def test_12_shoppers_still_cannot_write(self):
        layout = self._layout('hbr_acl_write')
        section = self._section(layout, name='Strip', section_type='announcement_strip',
                                title='Free delivery')
        layout.action_publish()
        public = self.env.ref('base.public_user')
        with self.assertRaises(AccessError):
            section.with_user(public).write({'title': 'Defaced'})

    # ------------------------------------------------------------------
    # 6. duplicates
    # ------------------------------------------------------------------
    def test_13_a_hidden_section_still_holds_its_name(self):
        """The duplicate guard counted visible sections only.

        So hiding a section and adding another with the same name and kind was
        allowed, and "Remove duplicates" would later delete one of the pair.
        """
        layout = self._layout('hbr_dup')
        first = self._section(layout, name='Shop by brand', section_type='brand_grid')
        first.active = False
        with self.assertRaises(ValidationError):
            self._section(layout, name='shop by brand', section_type='brand_grid')
        # A different kind of section may of course share the name.
        self._section(layout, name='Shop by brand', section_type='budget_grid')

    # ------------------------------------------------------------------
    # 7. the API around it
    # ------------------------------------------------------------------
    def test_14_searching_inside_a_collection_filters_before_paging(self):
        """``q`` used to be applied to the page that had already come back.

        Which made the total the length of that page: a search could report
        one result on page one and another on page two, each claiming to be
        all of them.
        """
        collection = self.env['icon.product.collection'].create({
            'name': 'HBR Search', 'code': 'hbr_search', 'collection_type': 'manual',
            'sort_by': 'manual', 'is_published': True,
            'line_ids': [
                (0, 0, {'product_tmpl_id': self.phone_a.id}),
                (0, 0, {'product_tmpl_id': self.phone_b.id}),
                (0, 0, {'product_tmpl_id': self.phone_c.id}),
            ],
        })
        first = self.api._paginate_collection(collection, {'page': 1, 'limit': 1},
                                              name_query='iPhone 14')
        second = self.api._paginate_collection(collection, {'page': 2, 'limit': 1},
                                               name_query='iPhone 14')
        self.assertEqual(first['total'], 2, "the total counts every match, not the page")
        self.assertEqual(second['total'], 2)
        self.assertEqual(len(first['items']), 1)
        self.assertEqual(len(second['items']), 1)
        self.assertTrue(first['has_more'])
        self.assertFalse(second['has_more'])
        self.assertNotEqual(first['items'][0]['id'], second['items'][0]['id'])

        narrow = self.api._paginate_collection(collection, {'page': 1, 'limit': 10},
                                               name_query='Plus')
        self.assertEqual(narrow['total'], 1)
        self.assertEqual(narrow['items'][0]['id'], self.phone_b.id)

        # And filtering must not take the other filters away with it: the chips
        # describe the collection, so picking one brand still leaves the rest
        # reachable. Resolving the filtered set for them would be a dead end.
        every_brand = self.api._paginate_collection(self.collection, {'page': 1})
        self.assertEqual(len(every_brand['brands']), 2, "two brands in this collection")
        apple_only = self.api._paginate_collection(
            self.collection, {'page': 1, 'brand_id': self.brand.id})
        self.assertEqual(
            [b['id'] for b in apple_only['brands']],
            [b['id'] for b in every_brand['brands']],
            "the brand chips must still offer the brand not chosen")
        self.assertEqual(apple_only['total'], 2)
        self.assertNotIn(self.phone_c.id, [item['id'] for item in apple_only['items']])

        cheap = self.api._paginate_collection(
            self.collection, {'page': 1, 'max_price': 36000})
        self.assertEqual([item['id'] for item in cheap['items']], [self.phone_b.id])
        apple_renewed = self.api._paginate_collection(
            self.collection, {'page': 1, 'phone_type': 'refurbished', 'brand_id': self.brand.id})
        self.assertEqual([item['id'] for item in apple_renewed['items']],
                         [self.phone_a.id, self.phone_b.id])

        res = unwrap(home_api.IconShopProductsExtended.shop_products)(
            self.shop_api, {'collection_id': collection.id, 'q': 'Plus'}, None)
        self.assertEqual(res['total'], 1)
        self.assertEqual([item['id'] for item in res['items']], [self.phone_b.id])
        self.assertFalse(res['has_more'])
        # This endpoint's page size is part of its contract, whatever a client asks for.
        wide = unwrap(home_api.IconShopProductsExtended.shop_products)(
            self.shop_api, {'collection_id': collection.id, 'limit': 1}, None)
        self.assertEqual(len(wide['items']), min(3, PAGE_SIZE))

    def test_a_search_is_scoped_to_the_tab_it_was_opened_from(self):
        """Search is its own screen, so the tab travels with the request.

        A shopper on iCON Renewed who searches "iPhone" must not be offered
        sealed stock, and the brand chips beside the results must describe
        the phones that can actually come back.
        """
        sealed = self.env['product.template'].create({
            'name': 'HBR Apple iPhone 15 Sealed Search',
            'phone_type': 'new',
            'device_model_id': self.phone_a.device_model_id.id,
            'list_price': 79900,
            'new_price': 79900,
            'is_published': True,
            'sale_ok': True,
        })

        def search(**extra):
            payload = dict({'q': 'HBR Apple iPhone'}, **extra)
            res = unwrap(home_api.IconShopProductsExtended.shop_products)(
                self.shop_api, payload, None)
            return {item['phone_type'] for item in res['items']}

        self.assertEqual(search(phone_types='refurbished'), {'refurbished'})
        self.assertEqual(search(phone_types='new'), {'new'})
        self.assertIn(sealed.phone_type, search())

        # A list is accepted as well as the comma-separated form a GET carries.
        self.assertEqual(search(phone_types=['refurbished']), {'refurbished'})

    def test_an_unknown_condition_in_a_search_is_refused(self):
        with self.assertRaises(ApiError):
            unwrap(home_api.IconShopProductsExtended.shop_products)(
                self.shop_api, {'phone_types': 'brand-new'}, None)

    def test_paging_a_section_cannot_reach_past_its_own_tab(self):
        """The scope comes off the layout key, not off the request."""
        sealed = self.env['product.template'].create({
            'name': 'HBR Apple iPhone 15 Sealed Paging',
            'phone_type': 'new',
            'device_model_id': self.phone_a.device_model_id.id,
            'list_price': 79900,
            'new_price': 79900,
            'is_published': True,
            'sale_ok': True,
        })
        layout = self._layout('store_home_renewed', platform='ios')
        section = self._section(
            layout, name='Renewed paging', section_type='product_grid',
            title='Renewed', product_tmpl_ids=[(6, 0, (self.phone_a + sealed).ids)])
        layout.action_publish()

        res = unwrap(home_api.IconHomeBuilderApi.section_products)(
            self.api, {'layout_key': 'store_home_renewed', 'platform': 'ios'},
            None, section.id)
        self.assertEqual([item['id'] for item in res['items']], [self.phone_a.id])

    def test_15_an_unknown_platform_falls_back_to_the_default_layout(self):
        """Two endpoints whitelisted the platform; the third did not."""
        layout = self._layout('hbr_platform')
        # Products rather than a collection: that is the branch which answers
        # with the section's own payload, so the reply identifies the section.
        section = self._section(layout, name='Deals', section_type='product_carousel',
                                title='Deals',
                                product_tmpl_ids=[(6, 0, (self.phone_a + self.phone_b).ids)])
        layout.action_publish()
        for platform in ('android', 'Nonsense', '', None):
            res = unwrap(home_api.IconHomeBuilderApi.section_products)(
                self.api, {'layout_key': 'hbr_platform', 'platform': platform},
                None, section.id)
            self.assertEqual(res['section_id'], section.id,
                             "platform %r must fall back, not 404" % platform)
            self.assertEqual(res['total'], 2)
        for route in ('home', 'home_version'):
            unwrap(getattr(home_api.IconHomeBuilderApi, route))(
                self.api, {'layout_key': 'hbr_platform', 'platform': 'Nonsense'}, None)

    def test_16_the_collection_count_matches_what_resolves(self):
        """The count is now done in SQL where that gives the same answer."""
        auto = self.env['icon.product.collection'].create({
            'name': 'HBR Auto', 'code': 'hbr_auto', 'collection_type': 'auto',
            'auto_preset': 'refurbished', 'sort_by': 'latest', 'is_published': True,
        })
        for collection in (auto, self.collection):
            collection.invalidate_recordset(['product_count'])
            resolved = len(collection.resolve_products(limit=0)[0])
            self.assertEqual(collection.product_count, resolved,
                             "%s reports a count it cannot show" % collection.name)
        # The rules that need the records in memory still resolve them.
        auto.write({'in_stock_only': True})
        auto.invalidate_recordset(['product_count'])
        self.assertEqual(auto.product_count, len(auto.resolve_products(limit=0)[0]))

    # ------------------------------------------------------------------
    # 8. the browser-side rules the two previews share
    # ------------------------------------------------------------------
    def _run_rules(self, probe_body):
        """Run an expression against the real ``section_rules.js``, via node.

        The rules are shipped as JavaScript and used by the section form and
        the studio. Restating them in Python to test them would defeat the
        point, so the file itself is executed, with its only import stubbed.
        """
        rules_path = os.path.join(
            os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
            'static', 'src', 'section_preview', 'section_rules.js')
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
                fh.write('import * as rules from "./rules.mjs";\n' + probe_body)
            proc = subprocess.run(
                ['node', os.path.join(tmp, 'probe.mjs')],
                capture_output=True, text=True, encoding='utf-8', timeout=120)
        self.assertEqual(proc.returncode, 0, "the preview rules failed to run:\n%s" % proc.stderr)
        return json.loads(proc.stdout)

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_17_the_preview_reads_the_shape_and_column_fields(self):
        """``aspect_ratio`` is a float, and the sketch has to honour it.

        It only parsed "16:9" text, which that field can never hold, so every
        sketch was drawn 16/9 whatever the section said. Columns were clamped to
        four while the field itself allows six.
        """
        result = self._run_rules(
            'process.stdout.write(JSON.stringify({\n'
            '  wide: rules.aspectRatio({ aspect_ratio: 2.0 }),\n'
            '  tall: rules.aspectRatio({ aspect_ratio: 1.45 }),\n'
            '  strip: rules.aspectRatio({ aspect_ratio: 5.5 }),\n'
            '  square: rules.aspectRatio({ aspect_ratio: 1 }),\n'
            '  text: rules.aspectRatio({ aspect_ratio: "16:9" }),\n'
            '  unset: rules.aspectRatio({}),\n'
            '  zero: rules.aspectRatio({ aspect_ratio: 0 }),\n'
            '  six: rules.columns({ column_count: 6 }),\n'
            '  nine: rules.columns({ column_count: 9 }),\n'
            '  none: rules.columns({}),\n'
            '}));\n')
        self.assertEqual(result['wide'], '2 / 1')
        self.assertEqual(result['tall'], '1.45 / 1')
        self.assertEqual(result['strip'], '5.5 / 1')
        self.assertEqual(result['square'], '1 / 1')
        self.assertEqual(result['text'], '16 / 9')
        self.assertEqual(result['unset'], '16 / 9')
        self.assertEqual(result['zero'], '16 / 9')
        self.assertEqual(result['six'], 6, "the field allows six columns")
        self.assertEqual(result['nine'], 6)
        self.assertEqual(result['none'], 2)

        declared = dict(
            (field['name'], field['type'])
            for field in self._run_rules(
                'process.stdout.write(JSON.stringify(rules.PREVIEW_FIELDS));\n'))
        for name, expected in (('aspect_ratio', 'float'), ('column_count', 'integer')):
            self.assertEqual(
                declared[name], self.env['icon.home.section']._fields[name].type,
                "%s is declared to the form as something it is not" % name)
            self.assertEqual(declared[name], expected)

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_18_the_studio_can_see_a_section_the_app_drops(self):
        """The rules must flag what the payload keeps but the app does not draw.

        The studio used to take "in the payload" as proof a section was fine.
        It is not: the serializer has to keep an empty budget grid, an empty
        benefits strip and a wordless announcement, because the two sections the
        phone fills itself would otherwise have to be dropped too -- and the app
        then draws none of them. The studio now asks ``rules.skipped`` first, so
        every such section must have a reason there.
        """
        layout = self._layout('hbr_studio')
        Section = self.env['icon.home.section']
        kept_but_blank = ('budget_grid', 'trust_benefits', 'announcement_strip',
                          'countdown_sale')
        sections = {}
        for index, sec_type in enumerate(kept_but_blank):
            sections[Section.create({
                'layout_id': layout.id, 'name': 'Blank %s' % sec_type,
                'section_type': sec_type, 'sequence': (index + 1) * 10,
            }).id] = sec_type

        payload = layout.get_preview_payload()
        resolved = {sec['id']: sec for sec in payload['sections']}
        for section_id, sec_type in sections.items():
            self.assertIn(section_id, resolved,
                          "%s is still served, which is why the rules matter" % sec_type)
            self.assertFalse(resolved_draws_something(resolved[section_id]))

        fields = self._run_rules(
            'process.stdout.write(JSON.stringify(rules.STUDIO_FIELD_NAMES));\n')
        rows = Section.browse(list(sections)).read(fields)
        verdicts = self._run_rules(
            'import { readFileSync } from "node:fs";\n'
            'const rows = %s;\n'
            'process.stdout.write(JSON.stringify(Object.fromEntries('
            'rows.map((s) => [s.id, rules.skipped(s)]))));\n'
            % json.dumps(rows, default=str))
        for section_id, sec_type in sections.items():
            self.assertTrue(
                verdicts[str(section_id)],
                "%s draws nothing and the studio would say nothing about it" % sec_type)

    # ------------------------------------------------------------------
    # 19. shop by condition
    # ------------------------------------------------------------------
    def test_19_shop_by_condition_is_built_without_anything_to_fill_in(self):
        """The condition tiles come from ``phone_type``, not from Items.

        An admin drops the section in and publishes; there is no row to type.
        So an empty section must still resolve to every condition the store
        sells, in the order a shopper reads them, each carrying the
        ``condition`` action the app already knows how to open.
        """
        layout = self._layout('hbr_condition')
        section = self._section(layout, section_type='condition_grid',
                                name='Shop by Condition')
        payload = layout.get_preview_payload()
        resolved = next(s for s in payload['sections'] if s['id'] == section.id)

        self.assertEqual(
            [(i['phone_type'], i['title'], i['subtitle']) for i in resolved['items']],
            [('new', 'Brand New', 'Factory sealed'),
             ('refurbished', 'iCON Renewed', 'Quality tested & certified')])
        self.assertEqual(
            [i['action'] for i in resolved['items']],
            [{'type': 'condition', 'phone_type': 'new', 'title': 'Brand New'},
             {'type': 'condition', 'phone_type': 'refurbished', 'title': 'iCON Renewed'}])
        self.assertTrue(
            resolved_draws_something(resolved),
            'a section nobody has to fill in must never be reported as empty')

    def test_19b_a_condition_tile_counts_only_published_phones(self):
        """``count`` is what the app would list behind the tile, not the catalog."""
        layout = self._layout('hbr_condition_count')
        section = self._section(layout, section_type='condition_grid',
                                name='Shop by Condition')
        hidden = self.env['product.template'].create({
            'name': 'HBR unpublished refurb', 'phone_type': 'refurbished',
            'list_price': 100, 'is_published': False, 'sale_ok': True})
        tiles = {
            i['phone_type']: i['count']
            for i in next(s for s in layout.get_preview_payload()['sections']
                          if s['id'] == section.id)['items']}
        published = self.env['product.template'].search_count(
            [('phone_type', '=', 'refurbished'), ('is_published', '=', True),
             ('sale_ok', '=', True)])
        self.assertEqual(tiles['refurbished'], published)
        hidden.is_published = True
        tiles_after = {
            i['phone_type']: i['count']
            for i in next(s for s in layout.get_preview_payload()['sections']
                          if s['id'] == section.id)['items']}
        self.assertEqual(tiles_after['refurbished'], published + 1,
                         'publishing a phone must show up behind its tile')
