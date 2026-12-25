"""The two scripts in ``tools`` that prepare the new design.

Both are run by hand against the shop's own data, so what is tested is mostly
what they leave alone: everything, until told to save, and then every photo
that staff uploaded, every price, and the page customers are being served.
"""
import base64
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

from odoo.tests import TransactionCase, tagged

from .common import LocalAttachmentsMixin
from .test_home_builder import _make_png_b64

TOOLS = Path(__file__).resolve().parents[2] / 'tools'


def _tool(name):
    spec = importlib.util.spec_from_file_location('icon_tools_' + name, TOOLS / (name + '.py'))
    module = importlib.util.module_from_spec(spec)
    # The scripts put their own folder on the path. Not for the whole suite.
    with patch.object(sys, 'path', list(sys.path)):
        spec.loader.exec_module(module)
    return module


def _quiet(*_args):
    pass


# The tools live beside the modules in the repository, and a server may have
# been given the modules alone.
@unittest.skipUnless((TOOLS / 'replace_silhouette_images.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestReplaceSilhouettes(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.tool = _tool('replace_silhouette_images')
        cls.dark = base64.b64encode((TOOLS / 'phone_images' / 'iphone_11.png').read_bytes())
        cls.staff_photo = _make_png_b64(300, 400, (200, 30, 30))
        brand = cls.env['icon.device.brand'].create({'name': 'NUIT Brand'})
        cls.model = cls.env['icon.device.model'].create({'name': 'NUIT Phone', 'brand_id': brand.id})
        cls.variant = cls.env['icon.device.variant'].create({
            'model_id': cls.model.id, 'ram': '4 GB', 'storage': '64 GB', 'buyback_base_price': 14000})
        cls.priced = cls.env['icon.device.variant'].create({
            'model_id': cls.model.id, 'ram': '4 GB', 'storage': '128 GB', 'buyback_base_price': 15500})
        cls.product = cls.env['product.template'].create({
            'name': 'NUIT Phone (Refurbished)', 'phone_type': 'refurbished', 'list_price': 17999,
            'device_model_id': cls.model.id, 'image_1920': cls.dark})

    def setUp(self):
        super().setUp()
        # One made-up phone, so that the shop's real ones are not part of this.
        phones = [('iphone_11', 'NUIT Brand', 'NUIT Phone', '', 2019, 1, (),
                   [('4 GB', '64 GB', 14000), ('4 GB', '128 GB', 16000)], 1, [], 1)]
        self.catalogue = {('nuit brand', 'nuit phone'): {'image_file': 'apple-iphone-11.jpg'}}
        self.startPatcher(patch.object(
            self.tool, '_load', lambda: (phones, {'iphone_11': {'file': 'iphone_11.png'}}, self.catalogue)))

    def _is_new(self, record):
        return record.image_1920 and not self.tool._is_dark(
            record, base64.b64decode(self.dark)) and record.image_1920 != self.staff_photo

    def test_it_prints_and_changes_nothing(self):
        before = (self.product.image_1920, self.model.image_1920)
        self.assertTrue(before[1], "the product's picture was copied to the exchange list")
        result = self.tool.run(self.env, echo=_quiet)
        self.assertEqual(result['changed'], [
            ('product.template', self.product.id), ('icon.device.model', self.model.id)])
        self.assertEqual((self.product.image_1920, self.model.image_1920), before)

    def test_it_replaces_the_product_and_the_exchange_list(self):
        self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertTrue(self._is_new(self.product))
        self.assertTrue(self._is_new(self.model))
        self.assertEqual(self.tool.run(self.env, apply=True, echo=_quiet)['changed'], [], "done once is done")
        self.assertEqual((self.product.list_price, self.variant.buyback_base_price), (17999, 14000))

    def test_a_photo_that_staff_uploaded_is_never_replaced(self):
        self.product.image_1920 = self.staff_photo
        self.assertEqual(self.tool.run(self.env, apply=True, echo=_quiet)['changed'], [])
        # Also when it is only on the exchange list: saving the product copies
        # its picture there, and must not cost the shop its own.
        self.product.image_1920 = self.dark
        self.model.image_1920 = self.staff_photo
        staff_photo = self.model.image_1920
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertEqual(result['changed'], [('product.template', self.product.id)])
        self.assertTrue(self._is_new(self.product))
        self.assertEqual(self.model.image_1920, staff_photo)

    def test_a_phone_with_no_exact_match_is_listed_not_guessed(self):
        self.catalogue.clear()
        self.catalogue['nuit brand', 'nuit phone 5g'] = {'image_file': 'apple-iphone-11.jpg'}
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertEqual((result['changed'], result['no_photo']), ([], ['iphone_11']))

    def test_it_lists_the_sample_prices_that_are_left(self):
        self.assertEqual(self.tool.sample_prices(self.env, _quiet), self.variant.ids)


@unittest.skipUnless((TOOLS / 'build_new_home_drafts.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestNewHomeDrafts(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.tool = _tool('build_new_home_drafts')
        if not cls.tool.ASSETS.is_dir():
            raise unittest.SkipTest("the design's pictures are not here")
        cls.layouts = cls.env['icon.home.layout'].search([('layout_key', 'in', list(cls.tool.HERO))])

    def _sections(self, layout):
        return layout.with_context(active_test=False).section_ids

    def test_it_prints_and_changes_nothing(self):
        def state():
            self.env.invalidate_all()
            return [(section.id, section.active, section.sequence)
                    for layout in self.layouts for section in self._sections(layout)]
        before, banners = state(), self.env['icon.store.banner'].search_count([])
        result = self.tool.run(self.env, echo=_quiet)
        self.assertEqual({len(done['added']) for done in result.values()}, {9})
        self.assertEqual(state(), before)
        self.assertEqual(self.env['icon.store.banner'].search_count([]), banners)

    def test_it_makes_drafts_that_can_be_published_and_publishes_nothing(self):
        live = {layout: (layout.version, layout.active_version_id) for layout in self.layouts}
        old = {layout: self._sections(layout) for layout in self.layouts}
        self.tool.run(self.env, apply=True, echo=_quiet)
        for layout in self.layouts:
            with self.subTest(layout.layout_key):
                self.assertEqual((layout.version, layout.active_version_id), live[layout])
                self.assertEqual(len(old[layout].exists()), len(old[layout]), "nothing is deleted")
                self.assertFalse(any(old[layout].mapped('active')))
                now_on = self._sections(layout).filtered('active').sorted('sequence')
                self.assertEqual(now_on.mapped('sequence'), list(range(10, 100, 10)))
                layout._validate_for_publish()
                hero = layout.get_preview_payload()['sections'][0]
                self.assertEqual((hero['config']['display_style'], len(hero['items'])), ('hero_card', 3))
                self.assertEqual({item['image_fit'] for item in hero['items']}, {'cover', 'contain'})
                rail = next(sec for sec in layout.get_preview_payload()['sections'] if sec['type'] == 'brand_grid')
                self.assertEqual(len(rail['items']), min(50, self.env['icon.device.brand'].search_count(
                    [('is_published', '=', True)])), "a row of brands leaves none of them out")

    def test_a_second_run_adds_nothing_and_keeps_what_was_changed_since(self):
        self.tool.run(self.env, apply=True, echo=_quiet)
        counts = [len(self._sections(layout)) for layout in self.layouts]
        banners = self.env['icon.store.banner'].search_count([])
        layout = self.layouts[0]
        brands = self._sections(layout).filtered(lambda s: s.name == self.tool.PREFIX + 'Shop by Brand')
        brands.title = 'Brands we love'
        turned_on = self._sections(layout).filtered(lambda s: not s.active)[:1]
        turned_on.active = True
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
        self.assertEqual([len(self._sections(layout)) for layout in self.layouts], counts)
        self.assertEqual(self.env['icon.store.banner'].search_count([]), banners)
        self.assertEqual(brands.title, 'Brands we love')
        self.assertTrue(turned_on.active)
