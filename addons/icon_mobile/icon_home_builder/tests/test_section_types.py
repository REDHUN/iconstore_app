"""The Kinds of Section catalogue: what a shop may change, and what it may not.

The kinds used to be a Python constant, so renaming one or reordering the
picker was a code change. They are rows now, editable from a menu. The line
that matters is between the label (the shop's) and the key (the app's): these
tests hold that line, and hold the two traps that come with making a selection
editable -- a key the app cannot draw, and a kind withdrawn while sections are
still built on it, which would leave those sections unsavable.
"""
from odoo.exceptions import ValidationError
from odoo.tests import TransactionCase, tagged

from .common import LocalAttachmentsMixin
from ..models.home_constants import SECTION_TYPES, VALID_SECTION_TYPE_KEYS


@tagged('post_install', '-at_install')
class TestSectionTypes(LocalAttachmentsMixin, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.Kind = cls.env['icon.home.section.type']
        cls.Section = cls.env['icon.home.section']
        cls.layout = cls.env['icon.home.layout'].create({
            'name': 'Kinds test layout',
            'layout_key': 'kinds_test',
            'platform': 'all',
        })

    def _dropdown(self):
        return self.Section.fields_get(['section_type'], ['selection'])['section_type']['selection']

    # ------------------------------------------------------------------

    def test_01_every_kind_the_app_knows_is_on_offer(self):
        """The seed is the constant, so nothing moved on the day the menu arrived."""
        rows = self.Kind.with_context(active_test=False).search([])
        self.assertEqual(set(rows.mapped('code')), VALID_SECTION_TYPE_KEYS)
        self.assertEqual(
            [(r.code, r.name) for r in rows.sorted(lambda r: (r.sequence, r.code))],
            list(SECTION_TYPES),
            "the picker opened in a different order, or under different names, "
            "than it did before the catalogue existed")

    def test_02_the_dropdown_is_the_catalogue(self):
        self.assertEqual(self._dropdown(), list(SECTION_TYPES))

    def test_03_renaming_a_kind_renames_the_picker_not_the_payload(self):
        kind = self.Kind.search([('code', '=', 'product_carousel')])
        kind.name = 'Phone Row'
        self.assertIn(('product_carousel', 'Phone Row'), self._dropdown())
        section = self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Renamed kind section',
            'section_type': 'product_carousel',
        })
        # The app switches on this word. A shop renaming the kind must not
        # change it, or the section would stop being drawn.
        self.assertEqual(section.section_type, 'product_carousel')
        self.assertEqual(section.to_snapshot_dict()['type'], 'product_carousel')

    def test_04_reordering_reorders_the_picker(self):
        spacer = self.Kind.search([('code', '=', 'spacer_divider')])
        spacer.sequence = -5
        self.assertEqual(self._dropdown()[0][0], 'spacer_divider')

    def test_05_a_kind_the_app_cannot_draw_is_refused(self):
        with self.assertRaises(ValidationError) as caught:
            self.Kind.create({'code': 'carousel_of_dreams', 'name': 'Carousel of Dreams'})
        self.assertIn('carousel_of_dreams', str(caught.exception))

    def test_06_a_kind_in_use_cannot_be_withdrawn(self):
        """Withdrawing it would take it out of the dropdown, and every section
        built on it would then refuse to save."""
        self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Still using the brand grid',
            'section_type': 'brand_grid',
        })
        kind = self.Kind.search([('code', '=', 'brand_grid')])
        with self.assertRaises(ValidationError) as caught:
            kind.active = False
        self.assertIn(kind.name, str(caught.exception))
        self.assertTrue(kind.active)

    def test_07_an_unused_kind_can_be_withdrawn_and_leaves_the_picker(self):
        kind = self.Kind.search([('code', '=', 'video_carousel')])
        # The seeded home page may already use it; a kind is only withdrawable
        # once nothing is built on it, which is the point of the next line.
        self.Section.with_context(active_test=False).search(
            [('section_type', '=', 'video_carousel')]).unlink()
        kind.active = False
        self.assertNotIn('video_carousel', [code for code, _label in self._dropdown()])
        kind.active = True
        self.assertIn('video_carousel', [code for code, _label in self._dropdown()])

    def test_08_an_archived_section_still_counts_as_in_use(self):
        self.baseline_countdown = self.Section.with_context(active_test=False).search_count(
            [('section_type', '=', 'countdown_sale')])
        section = self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Switched off for the season',
            'section_type': 'countdown_sale',
        })
        section.active = False
        kind = self.Kind.search([('code', '=', 'countdown_sale')])
        kind.invalidate_recordset()
        # Relative: the module seeds a home page, and it has a flash sale on it.
        self.assertEqual(kind.section_count, self.baseline_countdown + 1)
        with self.assertRaises(ValidationError):
            kind.active = False

    def test_09_a_kind_cannot_be_deleted(self):
        kind = self.Kind.search([('code', '=', 'search_bar')])
        with self.assertRaises(ValidationError):
            kind.unlink()
        self.assertTrue(kind.exists())

    def test_10_starting_values_come_from_the_catalogue(self):
        kind = self.Kind.search([('code', '=', 'budget_grid')])
        kind.default_values = '{"column_count": 5, "aspect_ratio": 1.25, "show_header": false}'
        form = self.Section.new({'layout_id': self.layout.id, 'name': 'Budgets'})
        form.section_type = 'budget_grid'
        form._onchange_section_type()
        self.assertEqual(form.column_count, 5)
        self.assertEqual(form.aspect_ratio, 1.25)
        self.assertFalse(form.show_header)

    def test_11_starting_values_never_touch_a_section_already_built(self):
        section = self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Settled grid',
            'section_type': 'product_grid',
            'column_count': 2,
        })
        self.Kind.search([('code', '=', 'product_grid')]).default_values = '{"column_count": 4}'
        section.invalidate_recordset()
        self.assertEqual(section.column_count, 2)

    def test_12_a_starting_value_may_not_reach_past_presentation(self):
        kind = self.Kind.search([('code', '=', 'product_grid')])
        for bad, why in [
            ('{"collection_id": 1}', 'what the section is wired to'),
            ('{"is_live_published": true}', 'whether customers see it'),
            ('{"layout_id": 1}', 'which page it is on'),
        ]:
            with self.assertRaises(ValidationError, msg=why):
                kind.default_values = bad

    def test_13_a_starting_value_of_the_wrong_shape_is_refused(self):
        kind = self.Kind.search([('code', '=', 'product_grid')])
        for bad in ['{"column_count": "three"}', '{"show_header": "yes"}',
                    '{"card_style": "sparkly"}', 'not json at all', '[1, 2]']:
            with self.assertRaises(ValidationError):
                kind.default_values = bad

    def test_14_the_catalogue_counts_the_sections_built_on_it(self):
        kind = self.Kind.search([('code', '=', 'trust_benefits')])
        before = kind.section_count
        self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Why shop with us',
            'section_type': 'trust_benefits',
        })
        kind.invalidate_recordset()
        self.assertEqual(kind.section_count, before + 1)
        action = kind.action_view_sections()
        self.assertEqual(action['domain'], [('section_type', '=', 'trust_benefits')])

    def test_15_the_note_follows_the_chosen_kind(self):
        """The note is written once in the catalogue and read where it is needed:
        under the dropdown on the section, not behind a tooltip."""
        self.Kind.search([('code', '=', 'spacer_divider')]).description = 'Breathing room.'
        self.Kind.search([('code', '=', 'search_bar')]).description = 'The search field.'
        section = self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Gap',
            'section_type': 'spacer_divider',
        })
        self.assertEqual(section.section_type_help, 'Breathing room.')
        section.section_type = 'search_bar'
        self.assertEqual(section.section_type_help, 'The search field.')

    def test_16_a_kind_with_no_note_shows_nothing(self):
        self.Kind.search([('code', '=', 'product_grid')]).description = False
        section = self.Section.create({
            'layout_id': self.layout.id,
            'name': 'Unexplained grid',
            'section_type': 'product_grid',
        })
        self.assertFalse(section.section_type_help)
