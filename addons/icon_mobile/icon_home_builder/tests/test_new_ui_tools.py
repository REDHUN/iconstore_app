"""The scripts in ``tools`` that prepare the new design.

All are run by hand against the shop's own data, so what is tested is mostly
what they leave alone: everything, until told to save, and then every photo
that staff uploaded, every price, and the page customers are being served.
"""
import base64
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import MagicMock, patch

from odoo import tools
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


@unittest.skipUnless((TOOLS / '_odoo_script.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestScriptOptions(TransactionCase):
    """The command line both scripts share, without a server behind it."""

    def _run(self, *options, switches=None):
        """What ``run`` was called with, and what was handed to Odoo."""
        run = MagicMock()
        with patch.object(sys, 'argv', ['script', '-c', 'odoo.conf', '-d', 'some_db', *options]), \
                patch.object(sys, 'path', list(sys.path)), \
                patch.object(sys, 'stdout', MagicMock()), \
                patch.object(tools.config, 'parse_config') as parse_config, \
                patch('odoo.modules.registry.Registry'), \
                patch('odoo.api.Environment'):
            _tool('_odoo_script').main('A script', run, *([switches] if switches else []))
        run.assert_called_once()
        return run.call_args.args[1], run.call_args.kwargs, parse_config.call_args.args[0]

    def test_a_script_gets_its_own_option_and_odoo_does_not(self):
        switches = {'--only-hero': 'only the hero'}
        apply, options, for_odoo = self._run('--only-hero', '--db_port', '5432', switches=switches)
        self.assertEqual((apply, options), (False, {'only_hero': True}))
        self.assertNotIn('--only-hero', for_odoo)
        self.assertEqual(for_odoo[-2:], ['--db_port', '5432'])
        self.assertEqual(self._run('--apply', switches=switches)[:2], (True, {'only_hero': False}))

    def test_a_script_without_options_is_called_as_before(self):
        self.assertEqual(self._run('--apply')[:2], (True, {}))
        self.assertEqual(self._run()[:2], (False, {}))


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


@unittest.skipUnless((TOOLS / 'build_kind_collections.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestKindCollections(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.tool = _tool('build_kind_collections')
        cls.Collection = cls.env['icon.product.collection'].with_context(active_test=False)
        cls._ours(cls).unlink()
        brand = cls.env.ref('icon_base.brand_apple')
        for name, kind, details in (
                ('NUIT Small', 'new', {'battery': '3,240 mAh', 'rear_camera': '48 MP', 'processor': 'A16'}),
                ('NUIT Large', 'new', {'battery': 'Li-Ion 5000 mAh'}),
                ('NUIT Unknown', 'refurbished', {}),
                ('NUIT Hidden', 'new', {'battery': '9000 mAh'})):
            device = cls.env['icon.device.model'].create({'name': name, 'brand_id': brand.id, **details})
            cls.env['product.template'].create({
                'name': name, 'phone_type': kind, 'device_model_id': device.id, 'list_price': 100,
                'sale_ok': True, 'is_published': name != 'NUIT Hidden'})

    def _ours(self):
        return self.Collection.search([('code', 'in', list(self.tool.COLLECTIONS))])

    def test_it_prints_and_saves_nothing(self):
        lines = []
        result = self.tool.run(self.env, echo=lines.append)
        self.assertEqual(result['added'], ['kind_camera', 'kind_battery', 'kind_gaming'])
        self.assertFalse(self._ours())
        self.assertIn('kind_camera  "Camera phones"', '\n'.join(lines))

    def test_it_lists_the_phones_biggest_battery_first_and_makes_nothing_up(self):
        listed = {tab: [row for row in rows if row[0].startswith('NUIT')]
                  for tab, rows in self.tool.run(self.env, echo=_quiet)['phones'].items()}
        self.assertEqual(listed, {
            'Brand New': [['NUIT Large', 'not recorded', 'Li-Ion 5000 mAh', 'not recorded'],
                          ['NUIT Small', '48 MP', '3,240 mAh', 'A16']],
            'iCON Renewed': [['NUIT Unknown', 'not recorded', 'not recorded', 'not recorded']]})

    def test_it_makes_empty_ones_and_leaves_one_that_is_there_alone(self):
        phone = self.env['product.template'].search([('name', '=', 'NUIT Large')])
        mine = self.Collection.create({
            'code': 'kind_camera', 'name': 'My camera list', 'collection_type': 'manual', 'sort_by': 'latest',
            'line_ids': [(0, 0, {'product_tmpl_id': phone.id})]})
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertEqual(result['added'], ['kind_battery', 'kind_gaming'])
        self.assertEqual((mine.name, mine.sort_by, mine.line_ids.product_tmpl_id), ('My camera list', 'latest', phone))
        made = self._ours() - mine
        self.assertEqual(set(made.mapped('name')), {'Long battery phones', 'Gaming phones'})
        self.assertEqual(set(made.mapped('collection_type')), {'manual'})
        self.assertFalse(made.line_ids, "the shop chooses the phones")
        self.assertEqual(result['counts']['kind_camera'], {'Brand New': 1, 'iCON Renewed': 0})
        # A hidden list is not made a second time, and not shown again either.
        made.active = False
        self.assertFalse(self.tool.run(self.env, apply=True, echo=_quiet)['added'])
        self.assertFalse(any(made.mapped('active')))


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
        # What the shop does by hand before "Find Your Kind of Phone" can be made.
        phones = cls.env['product.template'].create([
            {'name': 'NUIT ' + kind, 'phone_type': kind, 'list_price': 100, 'sale_ok': True, 'is_published': True}
            for kind in ('new', 'refurbished')])
        Collection = cls.env['icon.product.collection'].with_context(active_test=False)
        codes = [code for *_words, code in cls.tool.KINDS]
        Collection.search([('code', 'in', codes)]).unlink()
        cls.kinds = Collection.create([
            {'code': code, 'name': code, 'collection_type': 'manual',
             'line_ids': [(0, 0, {'product_tmpl_id': phone.id}) for phone in phones]} for code in codes])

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

    # ------------------------------------------------------------------
    # --only-hero
    # ------------------------------------------------------------------
    def _state(self):
        self.env.invalidate_all()
        return [(section.id, section.name, section.active, section.sequence)
                for layout in self.layouts for section in self._sections(layout)]

    def _old_page(self, layout):
        """A page as it is before the new design: a strip, two banners, a list of brands."""
        self._sections(layout).unlink()
        banner = self.env['icon.store.banner'].create({'name': 'NUIT wide', 'headline': 'Wide'})
        return self.env['icon.home.section'].create([
            dict(values, layout_id=layout.id) for values in (
                {'name': 'Strip', 'section_type': 'announcement_strip', 'title': 'Free delivery', 'sequence': 1},
                {'name': 'Switched off', 'section_type': 'banner_carousel', 'sequence': 2, 'active': False,
                 'banner_ids': [(6, 0, banner.ids)]},
                {'name': 'Top banner', 'section_type': 'banner_carousel', 'sequence': 3,
                 'banner_ids': [(6, 0, banner.ids)]},
                {'name': 'Brands', 'section_type': 'brand_grid', 'title': 'Brands', 'sequence': 4},
                {'name': 'Second banner', 'section_type': 'banner_carousel', 'sequence': 5,
                 'banner_ids': [(6, 0, banner.ids)]})])

    def test_only_hero_prints_and_changes_nothing(self):
        for layout in self.layouts:
            self._old_page(layout)
        before, banners = self._state(), self.env['icon.store.banner'].search_count([])
        lines = []
        result = self.tool.run(self.env, echo=lines.append, only_hero=True)
        self.assertEqual({tuple(done['added']) for done in result.values()}, {('New UI: Hero',)})
        self.assertEqual(self._state(), before)
        self.assertEqual(self.env['icon.store.banner'].search_count([]), banners)
        printed = '\n'.join(lines)
        self.assertIn('off   Top banner', printed)
        self.assertIn('on    Second banner', printed)
        self.assertNotIn('Switched off', printed)
        self.assertNotIn('Camera', printed, "nothing is said about sections that are not added")

    def test_only_hero_goes_first_and_switches_off_only_the_top_banner(self):
        live = {layout: (layout.version, layout.active_version_id) for layout in self.layouts}
        for layout in self.layouts:
            with self.subTest(layout.layout_key):
                strip, _hidden, top, brands, second = old = self._old_page(layout)
                sequences = old.mapped('sequence')
                self.tool.run(self.env, apply=True, echo=_quiet, only_hero=True)
                now_on = self._sections(layout).filtered('active').sorted('sequence')
                self.assertEqual(now_on.mapped('name'), ['New UI: Hero', 'Strip', 'Brands', 'Second banner'])
                self.assertEqual(now_on[1:], strip + brands + second)
                self.assertTrue(top.exists(), "nothing is deleted")
                self.assertEqual(old.mapped('sequence'), sequences)
                first = layout.get_preview_payload()['sections'][0]
                self.assertEqual((first['type'], first['config']['display_style'], len(first['items'])),
                                 ('banner_carousel', 'hero_card', 3))
                self.assertEqual((layout.version, layout.active_version_id), live[layout])
                layout._validate_for_publish()
                self.assertFalse(layout._hero_card_warnings())

    def test_a_second_only_hero_run_changes_nothing(self):
        olds = [self._old_page(layout) for layout in self.layouts]
        self.tool.run(self.env, apply=True, echo=_quiet, only_hero=True)
        # Turned back on by the owner, who may want both.
        olds[0][2].active = True
        before, banners = self._state(), self.env['icon.store.banner'].search_count([])
        result = self.tool.run(self.env, apply=True, echo=_quiet, only_hero=True)
        self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
        self.assertEqual(self._state(), before)
        self.assertEqual(self.env['icon.store.banner'].search_count([]), banners)

    def test_a_full_run_after_only_hero_leaves_the_new_page_only(self):
        for layout in self.layouts:
            self._old_page(layout)
        self.tool.run(self.env, apply=True, echo=_quiet, only_hero=True)
        self.tool.run(self.env, apply=True, echo=_quiet)
        for layout in self.layouts:
            with self.subTest(layout.layout_key):
                now_on = self._sections(layout).filtered('active').sorted('sequence')
                self.assertEqual(len(now_on), 9)
                self.assertTrue(all(name.startswith(self.tool.PREFIX) for name in now_on.mapped('name')))
                self.assertEqual(now_on[0].name, 'New UI: Hero')
        # From here on the switches are the owner's again.
        strip = self._sections(self.layouts[0]).filtered(lambda section: section.name == 'Strip')
        strip.active = True
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
        self.assertTrue(strip.active)

    # ------------------------------------------------------------------
    # --only-kinds
    # ------------------------------------------------------------------
    KIND = 'New UI: Find Your Kind of Phone'

    def _page_with_budget(self, layout, *after):
        """An old page whose Shop by Budget is at 6, with these sequences after it."""
        old = self._old_page(layout)
        return old + self.env['icon.home.section'].create([
            {'layout_id': layout.id, 'name': 'Shop by Budget', 'section_type': 'budget_grid', 'title': 'Budget',
             'sequence': 6},
            *({'layout_id': layout.id, 'name': f'After {index}', 'section_type': 'announcement_strip',
               'title': 'After', 'sequence': sequence} for index, sequence in enumerate(after))])

    def _names(self, layout, active=True):
        self.env.invalidate_all()
        rows = self._sections(layout).sorted(lambda section: (section.sequence, section.id))
        return (rows.filtered('active') if active else rows).mapped('name')

    def _tiles_of(self, layout):
        return self._sections(layout).filtered(lambda section: section.name == self.KIND).item_ids.sorted('sequence')

    def test_only_kinds_prints_and_changes_nothing(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 7)
        before, lines = self._state(), []
        result = self.tool.run(self.env, echo=lines.append, only_kinds=True)
        self.assertEqual({tuple(done['added']) for done in result.values()}, {(self.KIND,)})
        self.assertEqual(self._state(), before)
        self.assertNotIn('NOTE', '\n'.join(lines), "nothing is said about sections that are not added")

    def test_only_kinds_goes_after_budget_and_switches_nothing_off(self):
        live = {layout: (layout.version, layout.active_version_id) for layout in self.layouts}
        # With room behind it, with none, and with a section on its very number.
        for after in ((20, 30), (7, 8), (6, 7), ()):
            for layout in self.layouts:
                self._page_with_budget(layout, *after)
            before = {layout: self._names(layout, active=False) for layout in self.layouts}
            on = {layout: self._names(layout) for layout in self.layouts}
            result = self.tool.run(self.env, apply=True, echo=_quiet, only_kinds=True)
            for layout in self.layouts:
                with self.subTest(layout.layout_key, after=after):
                    names = self._names(layout, active=False)
                    self.assertEqual(names[names.index('Shop by Budget') + 1], self.KIND)
                    self.assertEqual([name for name in names if name != self.KIND], before[layout])
                    self.assertEqual([name for name in self._names(layout) if name != self.KIND], on[layout])
                    self.assertFalse(result[layout.layout_key]['switched_off'])
                    tiles = self._tiles_of(layout)
                    self.assertEqual(tiles.mapped('title'), ['Camera', 'Battery', 'Gaming'])
                    self.assertEqual(tiles.mapped('action_collection_id'), self.kinds)
                    served = next(sec for sec in layout.get_preview_payload()['sections'] if sec['name'] == self.KIND)
                    self.assertEqual(served['config']['display_style'], 'feature')
                    self.assertEqual([item['action']['type'] for item in served['items']], ['collection'] * 3)
                    self.assertTrue(all(item['image_url'] for item in served['items']))
                    self.assertFalse(layout._empty_list_warnings())
                    self.assertEqual((layout.version, layout.active_version_id), live[layout])
                    layout._validate_for_publish()

    def test_only_kinds_goes_last_without_an_active_budget(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 20)
            self._sections(layout).filtered(lambda section: section.section_type == 'budget_grid').active = False
        self.tool.run(self.env, apply=True, echo=_quiet, only_kinds=True)
        for layout in self.layouts:
            self.assertEqual(self._names(layout, active=False)[-1], self.KIND)

    def test_a_second_only_kinds_run_changes_nothing(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 7)
        self.tool.run(self.env, apply=True, echo=_quiet, only_kinds=True)
        before, tiles = self._state(), [self._tiles_of(layout).ids for layout in self.layouts]
        # Not even when a list has been emptied since: the section is the owner's now.
        self.kinds[0].line_ids.unlink()
        result = self.tool.run(self.env, apply=True, echo=_quiet, only_kinds=True)
        self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
        self.assertEqual(self._state(), before)
        self.assertEqual([self._tiles_of(layout).ids for layout in self.layouts], tiles)

    def test_a_tile_without_phones_is_left_out_on_that_tab_only(self):
        new, renewed = (self.layouts.filtered(lambda layout, k=key: layout.layout_key == k)
                        for key in ('store_home', 'store_home_renewed'))
        for layout in self.layouts:
            self._page_with_budget(layout)
        self.kinds[0].line_ids.filtered(lambda line: line.phone_type == 'refurbished').unlink()
        lines = []
        self.tool.run(self.env, apply=True, echo=lines.append, only_kinds=True)
        self.assertEqual(self._tiles_of(new).mapped('title'), ['Camera', 'Battery', 'Gaming'])
        self.assertEqual(self._tiles_of(renewed).mapped('title'), ['Battery', 'Gaming'])
        self.assertEqual([line.strip() for line in lines if 'LEFT OUT' in line],
                         ['LEFT OUT  Camera: the collection "kind_camera" has no phone for this tab'])

    def test_one_tile_is_not_enough_for_the_section(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 7)
        self.kinds[0].is_published = False
        self.kinds[1].unlink()
        before, lines = self._state(), []
        result = self.tool.run(self.env, apply=True, echo=lines.append, only_kinds=True)
        self.assertFalse(any(done['added'] for done in result.values()))
        self.assertEqual(self._state(), before, "and nothing moves to make room for it")
        self.assertIn('is not published', '\n'.join(lines))
        self.assertIn('there is no collection kind_battery', '\n'.join(lines))

    def test_a_full_run_after_the_hero_and_the_kinds_leaves_the_new_page_only(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 7, 90)
        self.tool.run(self.env, apply=True, echo=_quiet, only_hero=True)
        self.tool.run(self.env, apply=True, echo=_quiet, only_kinds=True)
        self.tool.run(self.env, apply=True, echo=_quiet)
        for place, key in enumerate(('store_home', 'store_home_renewed')):
            with self.subTest(key):
                layout = self.layouts.filtered(lambda row, k=key: row.layout_key == k)
                designed = sorted(self.tool.ORDER, key=lambda name: self.tool.ORDER[name][place])
                self.assertEqual(self._names(layout), [self.tool.PREFIX + name for name in designed])
        before = self._state()
        result = self.tool.run(self.env, apply=True, echo=_quiet)
        self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
        self.assertEqual(self._state(), before)

    # ------------------------------------------------------------------
    # --only-budget
    # ------------------------------------------------------------------
    def test_only_budget_takes_the_place_of_the_present_one(self):
        # On its own number too: a later section may stand there already.
        for after in ((7, 8), (6, 9)):
            for layout in self.layouts:
                self._page_with_budget(layout, *after)
            on = {layout: self._names(layout) for layout in self.layouts}
            before = self._state()
            self.tool.run(self.env, echo=_quiet, only_budget=True)
            self.assertEqual(self._state(), before, "printing changes nothing")
            self.tool.run(self.env, apply=True, echo=_quiet, only_budget=True)
            for layout in self.layouts:
                with self.subTest(layout.layout_key, after=after):
                    self.assertEqual(self._names(layout), [
                        'New UI: Shop by Budget' if name == 'Shop by Budget' else name for name in on[layout]])
                    self.assertIn('Shop by Budget', self._names(layout, active=False), "nothing is deleted")
                    served = next(sec for sec in layout.get_preview_payload()['sections'] if sec['type'] == 'budget_grid')
                    self.assertEqual((served['config']['display_style'], served['subtitle']), ('steps', 'Tap a price'))
                    self.assertEqual([(item['subtitle'], item['title']) for item in served['items']], [
                        ('Under', '₹10k'), ('Between', '₹10–20k'), ('Between', '₹20–35k'), ('Above', '₹35k')])
                    self.assertEqual(
                        [(item['action'].get('min_price'), item['action'].get('max_price')) for item in served['items']],
                        [(None, 10000), (10000, 20000), (20000, 35000), (35000, None)])
                    layout._validate_for_publish()
            state = self._state()
            result = self.tool.run(self.env, apply=True, echo=_quiet, only_budget=True)
            self.assertFalse(any(done['added'] or done['switched_off'] for done in result.values()))
            self.assertEqual(self._state(), state)

    def test_a_full_run_after_every_part_leaves_the_new_page_in_order(self):
        for layout in self.layouts:
            self._page_with_budget(layout, 7, 200)
        for part in ('only_hero', 'only_kinds', 'only_budget'):
            self.tool.run(self.env, apply=True, echo=_quiet, **{part: True})
        for layout in self.layouts:
            names = self._names(layout)
            self.assertEqual(names[names.index('New UI: Shop by Budget') + 1], self.KIND)
        self.tool.run(self.env, apply=True, echo=_quiet)
        for place, key in enumerate(('store_home', 'store_home_renewed')):
            with self.subTest(key):
                layout = self.layouts.filtered(lambda row, k=key: row.layout_key == k)
                designed = sorted(self.tool.ORDER, key=lambda name: self.tool.ORDER[name][place])
                self.assertEqual(self._names(layout), [self.tool.PREFIX + name for name in designed])


@unittest.skipUnless((TOOLS / 'build_renewed_page.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestRenewedPage(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.tool = _tool('build_renewed_page')
        if not _tool('build_new_home_drafts').ASSETS.is_dir():
            raise unittest.SkipTest("the design's pictures are not here")
        cls.layout = cls.env['icon.home.layout'].search([('layout_key', '=', 'store_home_renewed')], limit=1)
        cls.layout.with_context(active_test=False).section_ids.unlink()
        cls.env['icon.product.collection'].with_context(active_test=False).search(
            [('code', 'in', list(cls.tool.COLLECTIONS))]).unlink()
        cls.env['product.template'].search([('phone_type', '!=', False)]).is_published = False
        cls.grid = cls.env['icon.home.section'].create({
            'name': 'NUIT Phones', 'layout_id': cls.layout.id, 'section_type': 'product_grid', 'sequence': 10,
            'subtitle': cls.tool.OLD_CLAIM,
            'collection_id': cls.env['icon.product.collection'].create({
                'name': 'NUIT', 'code': 'nuit', 'phone_type': 'refurbished'}).id})
        for name in ('Apple', 'Samsung'):
            brand = cls.env['icon.device.brand'].search([('name', '=ilike', name)], limit=1) \
                or cls.env['icon.device.brand'].create({'name': name})
            model = cls.env['icon.device.model'].create({'name': f'NUIT {name}', 'brand_id': brand.id})
            cls.env['product.template'].create([{
                'name': f'NUIT {name} {kind} {price}', 'phone_type': kind, 'device_model_id': model.id,
                'list_price': price, 'sale_ok': True, 'is_published': True, 'refurb_warranty_months': 6,
            } for kind in ('new', 'refurbished') for price in (20000, 40000)])

    def _page(self):
        self.env.invalidate_all()
        return self.layout.with_context(active_test=False).section_ids.sorted(lambda s: (s.sequence, s.id))

    def test_it_prints_and_changes_nothing(self):
        self.assertTrue(self.tool.run(self.env, echo=_quiet))
        self.assertEqual(self._page(), self.grid)
        self.assertFalse(self.env['icon.product.collection'].search_count([('code', 'in', list(self.tool.COLLECTIONS))]))

    def test_it_adds_round_what_is_there_and_publishes_nothing(self):
        live = self.layout.version, self.layout.active_version_id
        added = self.tool.run(self.env, apply=True, echo=_quiet)
        page = self._page()
        self.assertEqual((page[0].section_type, page[3]), ('banner_carousel', self.grid))
        self.assertEqual((len(page), self.grid.sequence, self.grid.active), (len(added) + 1, 10, True))
        self.assertEqual((self.layout.version, self.layout.active_version_id), live)
        self.layout._validate_for_publish()
        self.assertEqual(len(self.layout.get_preview_payload()['sections']), len(page), "every section draws something")

    def test_every_tile_opens_renewed_phones_only(self):
        self.tool.run(self.env, apply=True, echo=_quiet)
        tiles = self._page().filtered(lambda s: s.section_type in ('mixed_category_grid', 'budget_grid')).item_ids
        self.assertEqual(tiles.mapped('action_type'), ['collection'] * 4, "no tile for a price without a phone")
        for tile in tiles:
            phones = tile.action_collection_id.resolve_products()[0]
            self.assertEqual(set(phones.mapped('phone_type')), {'refurbished'}, tile.title)

    def test_the_warranty_is_the_one_the_phones_have(self):
        self.tool.run(self.env, apply=True, echo=_quiet)
        trust = self._page().filtered(lambda s: s.section_type == 'trust_benefits').item_ids
        self.assertEqual(trust[0].title, '6-month warranty')
        self.assertEqual(self.grid.subtitle, 'Quality tested & certified with 6-month warranty')

    def test_a_second_run_puts_back_only_what_is_missing_in_its_place(self):
        self.tool.run(self.env, apply=True, echo=_quiet)
        names = self._page().mapped('name')
        self.assertEqual(self.tool.run(self.env, apply=True, echo=_quiet), [])
        self._page().filtered(lambda s: s.section_type in ('mixed_category_grid', 'budget_grid')).unlink()
        self.assertEqual(len(self.tool.run(self.env, apply=True, echo=_quiet)), 2)
        self.assertEqual(self._page().mapped('name'), names)
