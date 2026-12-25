"""The new home design: display styles, the two new kinds, and a clean restore.

What matters most here is what must *not* change. Old apps read the same
payload, and layouts built before any of this existed must be served exactly as
they were.
"""
import base64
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

from PIL import Image

from odoo.exceptions import ValidationError
from odoo.tests import TransactionCase, tagged

from odoo.addons.icon_mobile_api.controllers import base as api_base, customer as api_customer
from .common import LocalAttachmentsMixin
from .test_home_builder import _make_png_b64
from ..controllers import home_api
from ..models import home_serializer
from ..models.home_constants import DISPLAY_STYLES, SECTION_TYPES

POINTS = [[0.22, 0.14], [0.65, 0.54]]


@tagged('post_install', '-at_install')
class TestNewUiSections(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.picture = _make_png_b64()
        cls.brand = cls.env['icon.device.brand'].create({
            'name': 'NUI Brand', 'app_tint': '#FBE8DB', 'app_glow': 'orange'})
        cls.phone = cls.env['product.template'].create({
            'name': 'NUI Phone', 'phone_type': 'refurbished', 'list_price': 1000,
            'device_model_id': cls.env['icon.device.model'].create({
                'name': 'NUI Model', 'brand_id': cls.brand.id}).id,
            'is_published': True, 'sale_ok': True})
        cls.layout = cls.env['icon.home.layout'].create({
            'name': 'NUI Layout', 'layout_key': 'nui_test', 'platform': 'all'})

    def setUp(self):
        super().setUp()
        self.api = home_api.IconHomeBuilderApi()
        req = SimpleNamespace(
            env=self.env,
            website=self.env['website'].search([], limit=1),
            httprequest=SimpleNamespace(host_url='http://localhost:8099/'),
        )
        for module in (home_api, api_base, api_customer):
            self.startPatcher(patch.object(module, 'request', req))

    def _section(self, section_type, config=None, **vals):
        return self.env['icon.home.section'].create(dict({
            'layout_id': self.layout.id, 'name': 'NUI %s' % section_type, 'section_type': section_type,
            'config_json': json.dumps(config) if config else False,
        }, **vals))

    def _checks(self, config=None, titles=('Cameras', 'Screen'), **vals):
        return self._section('quality_checks', {'points': POINTS, **(config or {})}, **dict({
            'title': "15 checks before it's yours", 'image_1920': self.picture,
            'item_ids': [(0, 0, {'title': title, 'subtitle': 'Tested.'}) for title in titles],
        }, **vals))

    def _banner(self, **vals):
        return self.env['icon.store.banner'].create(dict({
            'name': 'NUI Banner', 'headline': 'Look closer', 'image_1920': self.picture, 'is_published': True,
        }, **vals))

    def _preview(self, section):
        return next(sec for sec in self.layout.get_preview_payload()['sections'] if sec['id'] == section.id)

    def _served(self, section):
        """What a customer's app is sent, through the real endpoint."""
        payload = unwrap(home_api.IconHomeBuilderApi.home)(self.api, {'layout_key': 'nui_test'}, None)
        return next(sec for sec in payload['sections'] if sec['id'] == section.id)

    # ------------------------------------------------------------------
    # display styles
    # ------------------------------------------------------------------
    def test_each_display_style_reaches_the_app(self):
        filling = {
            'banner_carousel': {'banner_ids': [(6, 0, self._banner().ids)]},
            'budget_grid': {'item_ids': [(0, 0, {'title': '₹10k', 'subtitle': 'Under'})]},
            'mixed_category_grid': {'item_ids': [(0, 0, {'title': 'Camera'})]},
        }
        sections = {}
        for section_type, styles in DISPLAY_STYLES.items():
            for style in styles:
                sections[style] = self._section(
                    section_type, {'display_style': style}, **filling.get(section_type, {}))
        self.assertEqual(set(sections), {'hero_card', 'rail', 'steps', 'feature'})
        self.layout.action_publish()
        for style, section in sections.items():
            self.assertEqual(self._preview(section)['config']['display_style'], style)
            self.assertEqual(self._served(section)['config']['display_style'], style)

    def test_a_display_style_the_kind_does_not_have_is_refused(self):
        with self.assertRaises(ValidationError) as caught:
            self._section('budget_grid', {'display_style': 'stairs'})
        self.assertIn('stairs', str(caught.exception))
        self.assertIn('steps', str(caught.exception), "the message says what would have worked")
        # A real style, on the wrong kind of section.
        with self.assertRaises(ValidationError):
            self._section('budget_grid', {'display_style': 'hero_card'})
        # A kind that has none at all, and values that are not text.
        for kind, style in (('product_grid', 'rail'), ('brand_grid', None), ('brand_grid', ['rail'])):
            with self.assertRaises(ValidationError):
                self._section(kind, {'display_style': style})

    def test_without_a_style_nothing_is_different(self):
        """An old layout: the same picture size, and no new key in its config."""
        banner = self._banner()
        section = self._section('banner_carousel', banner_ids=[(6, 0, banner.ids)])
        grid = self._section('mixed_category_grid', {'row_pattern': [2, 3]},
                             item_ids=[(0, 0, {'title': 'Phones', 'image_1920': self.picture})])
        self.layout.action_publish()
        served = self._served(section)
        self.assertNotIn('display_style', served['config'])
        self.assertIn('image_512', served['items'][0]['image'])
        tile = self._served(grid)
        self.assertEqual(tile['config']['row_pattern'], [2, 3])
        self.assertIn('image_512', tile['items'][0]['image_url'])
        self.assertIsNone(tile['items'][0]['glow'])

    def test_a_hero_card_gets_a_large_picture_and_says_how_it_fits(self):
        cover, whole = self._banner(), self._banner(name='NUI Whole', image_fit='contain', bg_color='#FFFFFF')
        section = self._section('banner_carousel', {'display_style': 'hero_card'},
                                banner_ids=[(6, 0, (cover | whole).ids)])
        items = {item['id']: item for item in self._preview(section)['items']}
        self.assertEqual(items[cover.id]['image_fit'], 'cover', "cover unless somebody says otherwise")
        self.assertEqual(items[whole.id]['image_fit'], 'contain')
        for item in items.values():
            self.assertIn('image_1024', item['image'])
            self.assertEqual(item['image'], item['image_url'])

    def test_a_hero_card_stays_off_the_classic_home(self):
        """It is live the moment it is saved; the layout it was made for is a draft."""
        hero = self._banner(placement='hero_card')
        wide = self._banner(name='NUI Wide', placement='hero')
        home = unwrap(api_customer.IconMobileCustomerApi.shop_home)(self.api, {}, None)
        shown = [banner['id'] for banner in home['banners']]
        self.assertIn(wide.id, shown)
        self.assertNotIn(hero.id, shown)

    def test_the_library_takes_webp(self):
        """It was on the list of allowed formats, and refused as "not a valid image"."""
        out = io.BytesIO()
        Image.new('RGB', (100, 120), 'navy').save(out, 'WEBP')
        media = self.env['icon.home.media'].create({
            'name': 'NUI WebP', 'category': 'hero_card', 'image_1920': base64.b64encode(out.getvalue())})
        self.assertEqual((media.width, media.height, media.mime_type), (100, 120, 'image/webp'))
        self.assertIn('1000', media.recommended_size)

    # ------------------------------------------------------------------
    # colours
    # ------------------------------------------------------------------
    def test_a_tile_takes_its_light_from_one_brand(self):
        other = self.env['icon.device.brand'].create({'name': 'NUI Other', 'app_glow': 'mint'})
        one, two, none = self.env['icon.store.category'].create([
            {'name': 'NUI one', 'brand_ids': [(6, 0, self.brand.ids)]},
            {'name': 'NUI two', 'brand_ids': [(6, 0, (self.brand | other).ids)]},
            {'name': 'NUI none'}])
        section = self._section('mixed_category_grid', item_ids=[
            (0, 0, {'title': 'a', 'sequence': 1, 'category_id': one.id, 'bg_color': '#123456'}),
            (0, 0, {'title': 'b', 'sequence': 2, 'category_id': two.id}),
            (0, 0, {'title': 'c', 'sequence': 3, 'category_id': none.id}),
            (0, 0, {'title': 'd', 'sequence': 4, 'brand_id': other.id})])
        items = self._preview(section)['items']
        self.assertEqual([item['glow'] for item in items], ['orange', None, None, 'mint'])
        self.assertEqual(items[0]['bg_color'], '#123456', "the tile keeps the colour it was given")

    def test_both_builders_of_a_card_dress_it_the_same(self):
        look = {'card_tint': '#FBE8DB', 'glow': 'orange', 'image_is_cutout': False}
        with_request = home_serializer.serialize_product(self.env, self.phone)
        with patch.object(home_serializer, '_safe_base_url', lambda: ''):
            without_request = home_serializer.serialize_product(self.env, self.phone)
        for card in (with_request, without_request, api_base.ser_product_card(self.phone)):
            self.assertEqual({key: card[key] for key in look}, look)

    # ------------------------------------------------------------------
    # quality checks
    # ------------------------------------------------------------------
    def test_quality_checks_from_draft_to_restore(self):
        section = self._checks(
            {'cta_label': 'See all checks'}, subtitle='Tap a point.', bg_color='#17294D', bg_color_end='#0B1430')
        for stage in ('preview', 'served'):
            if stage == 'served':
                self.layout.action_publish()
            sent = self._preview(section) if stage == 'preview' else self._served(section)
            self.assertEqual(sent['type'], 'quality_checks')
            self.assertEqual(sent['title'], "15 checks before it's yours")
            self.assertTrue(sent['image_url'])
            self.assertEqual(sent['config']['points'], POINTS)
            self.assertEqual(sent['config']['cta_label'], 'See all checks')
            self.assertEqual([(item['title'], item['subtitle']) for item in sent['items']],
                             [('Cameras', 'Tested.'), ('Screen', 'Tested.')])

        published = self.layout.active_version_id
        section.write({'config_json': json.dumps({'points': [[0, 0], [1, 1]]}), 'bg_color': '#000000'})
        section.item_ids[0].title = 'Changed'
        published.action_restore()
        self.assertEqual(json.loads(section.config_json), {'points': POINTS, 'cta_label': 'See all checks'},
                         "only what came from Advanced goes back to Advanced")
        self.assertEqual(section.bg_color, '#17294D')
        self.assertTrue(section.image_1920)
        self.assertEqual(self._served(section)['items'][0]['title'], 'Cameras')

    def test_quality_checks_that_cannot_be_drawn_are_not_published(self):
        for what, build in {
            'a point is missing': lambda: self._checks({'points': POINTS[:1]}),
            'a point is left over': lambda: self._checks({'points': POINTS + [[0.5, 0.5]]}),
            'one check only': lambda: self._checks({'points': POINTS[:1]}, titles=('Cameras',)),
            'too many checks': lambda: self._checks({'points': [[0.1, 0.1]] * 7}, titles=tuple('abcdefg')),
            'a check without a name': lambda: self._checks(titles=('Cameras', ' ')),
            'no picture': lambda: self._checks(image_1920=False),
        }.items():
            with self.subTest(what):
                section = build()
                with self.assertRaises(ValidationError):
                    self.layout.action_publish()
                section.unlink()
        # A hidden check needs no point.
        self._checks().item_ids.create({
            'section_id': self.layout.section_ids.id, 'title': 'Hidden', 'active': False})
        self.layout.action_publish()

    def test_points_are_shares_of_the_picture(self):
        for points in ('0.2,0.1', [0.2, 0.1], [[0.2]], [[0.2, 1.1]], [[-0.1, 0.5]], [[True, 0.5]], [['0.2', 0.5]]):
            with self.subTest(points), self.assertRaises(ValidationError):
                self._checks({'points': points})

    # ------------------------------------------------------------------
    # service links
    # ------------------------------------------------------------------
    def test_service_links_from_draft_to_restore(self):
        section = self._section('service_links', title='More from iCON', item_ids=[
            (0, 0, {'sequence': 10, 'title': 'Sell your old phone', 'subtitle': 'See its value.',
                    'cta_label': 'Check its value', 'image_1920': self.picture,
                    'action_type': 'screen', 'action_screen': 'sell'}),
            (0, 0, {'sequence': 20, 'title': 'Repair', 'icon_name': 'build',
                    'action_type': 'screen', 'action_screen': 'repair'})])
        self.assertEqual(len(self._preview(section)['items']), 2)
        self.layout.action_publish()
        large, small = self._served(section)['items']
        self.assertEqual((large['title'], large['cta_label']), ('Sell your old phone', 'Check its value'))
        self.assertIn('image_1024', large['image_url'])
        self.assertEqual(large['action'], {'type': 'screen', 'screen': 'sell'})
        self.assertEqual((small['icon_name'], small['image_url']), ('build', None))

        published = self.layout.active_version_id
        section.item_ids[1].unlink()
        published.action_restore()
        self.assertEqual(section.item_ids.mapped('title'), ['Sell your old phone', 'Repair'])
        self.assertEqual(section.item_ids[1].action_screen, 'repair')

    def test_empty_service_links_are_not_published(self):
        self._section('service_links')
        with self.assertRaises(ValidationError):
            self.layout.action_publish()

    # ------------------------------------------------------------------
    # restore
    # ------------------------------------------------------------------
    def test_restore_keeps_the_settings_it_used_to_drop(self):
        """These went into Advanced, which then overruled the form for ever after,
        and the featured phone was lost."""
        section = self._section(
            'editorial_featured_collection', {'eyebrow': 'kept'}, featured_product_id=self.phone.id,
            accent_color='#D5F478', editorial_label='FAVOURITE', card_size='large',
            show_ranking=False, show_discount=False)
        self.layout.action_publish()
        published = self.layout.active_version_id
        section.write({'featured_product_id': False, 'accent_color': False, 'editorial_label': False,
                       'card_size': 'compact', 'show_ranking': True, 'show_discount': True})
        published.action_restore()
        self.assertEqual(section.featured_product_id, self.phone)
        self.assertEqual((section.accent_color, section.editorial_label, section.card_size),
                         ('#D5F478', 'FAVOURITE', 'large'))
        self.assertFalse(section.show_ranking or section.show_discount)
        self.assertEqual(json.loads(section.config_json), {'eyebrow': 'kept'})

    def test_restoring_a_version_from_before_these_settings(self):
        section = self._section('mixed_category_grid', {'row_pattern': [2, 3]}, item_ids=[(0, 0, {'title': 'Phones'})],
                                accent_color='#D5F478')
        self.layout.action_publish()
        version = self.layout.active_version_id
        snapshot = json.loads(version.snapshot_json)
        del snapshot['sections'][0]['featured_product_id']
        for key in ('card_size', 'show_ranking', 'show_discount', 'editorial_label', 'accent_color'):
            del snapshot['sections'][0]['config'][key]
        version.snapshot_json = json.dumps(snapshot)
        version.action_restore()
        self.assertEqual(section.accent_color, '#D5F478', "it says nothing about this, so nothing changes")
        self.assertEqual(self._served(section)['config']['row_pattern'], [2, 3])

    # ------------------------------------------------------------------
    # the back office
    # ------------------------------------------------------------------
    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_the_back_office_sketches_every_kind_and_style(self):
        """The browser keeps its own list of kinds and styles. It must be this one."""
        source_dir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                  'static', 'src', 'section_preview')
        with io.open(os.path.join(source_dir, 'section_rules.js'), encoding='utf-8') as fh:
            rules = re.sub(r'^import \{ _t \}.*$', 'const _t = (s) => s;', fh.read(), count=1, flags=re.MULTILINE)
        with io.open(os.path.join(source_dir, 'section_sketch.xml'), encoding='utf-8') as fh:
            sketch = fh.read()
        with tempfile.TemporaryDirectory() as tmp:
            for name, text in (('rules.mjs', rules), ('probe.mjs', """
                import * as rules from "./rules.mjs";
                const kind = { section_type: "budget_grid" };
                process.stdout.write(JSON.stringify({
                    families: rules.FAMILIES,
                    styles: rules.STYLE_FAMILIES,
                    fields: rules.STUDIO_FIELD_NAMES,
                    steps: rules.family({ ...kind, config_json: '{"display_style": "steps"}' }),
                    plain: rules.family(kind),
                    typing: rules.family({ ...kind, config_json: '{"display_sty' }),
                }));""")):
                with io.open(os.path.join(tmp, name), 'w', encoding='utf-8') as fh:
                    fh.write(text)
            proc = subprocess.run(['node', os.path.join(tmp, 'probe.mjs')],
                                  capture_output=True, text=True, encoding='utf-8', timeout=60)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        seen = json.loads(proc.stdout)
        self.assertLessEqual({kind for kind, _label in SECTION_TYPES}, set(seen['families']))
        self.assertEqual({kind: set(styles) for kind, styles in seen['styles'].items()},
                         {kind: set(styles) for kind, styles in DISPLAY_STYLES.items()})
        self.assertIn('config_json', seen['fields'], "without it the sketch never learns the style")
        self.assertEqual((seen['steps'], seen['plain']), ('steps', seen['typing']))
        for families in (seen['families'], *seen['styles'].values()):
            for family in families.values():
                if family != 'cards':
                    self.assertIn("family === '%s'" % family, sketch)
