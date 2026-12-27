"""Home Page Studio: what its phone shows, and the words it puts beside it.

The studio draws a section twice over: from the server when it is saved, and
from the open form while somebody types. These tests hold the two together,
and hold the templates to what the browser can actually run.
"""
import glob
import json
import os
import re
import shutil
import unittest

from odoo.tests import Form, TransactionCase, tagged

from .common import LocalAttachmentsMixin
from .test_home_builder import _make_png_b64
from .test_home_builder_regressions import TestHomeBuilderRegressions
from ..models.home_constants import SECTION_TYPES

SOURCES = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'static', 'src')


@tagged('post_install', '-at_install')
class TestStudio(LocalAttachmentsMixin, TransactionCase):

    _run_rules = TestHomeBuilderRegressions._run_rules

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.layout = cls.env['icon.home.layout'].create({
            'name': 'Studio Layout', 'layout_key': 'studio_test', 'platform': 'all'})
        cls.section = cls.env['icon.home.section'].create({
            'layout_id': cls.layout.id, 'name': 'Studio budget', 'section_type': 'budget_grid',
            'title': 'Shop by Budget', 'item_ids': [(0, 0, {'title': '₹10k', 'subtitle': 'Under'})]})

    # ------------------------------------------------------------------
    # one section, for its own form
    # ------------------------------------------------------------------
    def test_a_section_is_previewed_as_the_page_would_show_it(self):
        alone = self.section.get_preview_section()
        on_the_page = next(sec for sec in self.layout.get_preview_payload()['sections']
                           if sec['id'] == self.section.id)
        self.assertEqual(alone, on_the_page)

    def test_a_section_that_is_switched_off_can_still_be_looked_at(self):
        self.section.active = False
        self.assertNotIn(self.section.id, [sec['id'] for sec in self.layout.get_preview_payload()['sections']])
        self.assertEqual(self.section.get_preview_section()['title'], 'Shop by Budget')

    def test_a_section_with_nothing_in_it_has_no_preview(self):
        empty = self.env['icon.home.section'].create({
            'layout_id': self.layout.id, 'name': 'Studio banners', 'section_type': 'banner_carousel'})
        self.assertIs(empty.get_preview_section(), False)
        empty.banner_ids = self.env['icon.store.banner'].create({
            'name': 'Studio Banner', 'headline': 'Hello', 'image_1920': _make_png_b64(), 'is_published': True})
        self.assertEqual(empty.get_preview_section()['type'], 'banner_carousel')

    def test_looking_at_a_section_changes_nothing(self):
        self.layout.action_publish()
        before = (self.layout.active_version_id, self.layout.version_ids, self.section.write_date)
        self.section.get_preview_section()
        self.assertEqual(
            (self.layout.active_version_id, self.layout.version_ids, self.section.write_date), before)

    # ------------------------------------------------------------------
    # the page's own form
    # ------------------------------------------------------------------
    def test_rows_can_be_changed_on_the_page_form_before_saving(self):
        """While a form is open its rows, and what they point to, have no real
        ids yet. Comparing them with the live page used to raise an error."""
        collection = self.env['icon.product.collection'].create({
            'name': 'Studio Collection', 'code': 'studio_collection'})
        self.env['icon.home.section'].create({
            'layout_id': self.layout.id, 'name': 'Studio phones', 'section_type': 'product_grid',
            'title': 'Phones', 'collection_id': collection.id})
        self.layout.action_publish()
        self.assertFalse(self.layout.has_unpublished_changes)
        with Form(self.layout) as form:
            for index in range(len(self.layout.section_ids)):
                with form.section_ids.edit(index) as row:
                    row.title = '%s, today' % row.title
            self.assertTrue(form.has_unpublished_changes)
        self.assertTrue(self.layout.has_unpublished_changes)

    def test_an_unsaved_row_that_is_put_back_is_no_change(self):
        collection = self.env['icon.product.collection'].create({
            'name': 'Studio Collection', 'code': 'studio_collection'})
        self.section.collection_id = collection
        self.layout.action_publish()
        with Form(self.layout) as form:
            with form.section_ids.edit(0) as row:
                row.title = 'Something else'
            with form.section_ids.edit(0) as row:
                row.title = 'Shop by Budget'
            self.assertFalse(form.has_unpublished_changes)

    # ------------------------------------------------------------------
    # the browser's side
    # ------------------------------------------------------------------
    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_see_all_follows_the_server(self):
        """A warning that "See all" stays hidden must be true for every kind."""
        kinds = [kind for kind, _label in SECTION_TYPES]
        opens = self._run_rules(
            'process.stdout.write(JSON.stringify(%s.map('
            '(section_type) => rules.hasAction({ section_type, action_type: "none" }))));' % json.dumps(kinds))
        for kind, has_action in zip(kinds, opens):
            section = self.env['icon.home.section'].new({
                'layout_id': self.layout.id, 'name': kind, 'section_type': kind, 'action_type': 'none'})
            self.assertEqual(has_action, section._effective_action()['type'] != 'none', kind)

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_every_kind_can_be_added_from_the_gallery(self):
        """A kind without a look would be missing from "Add a section"."""
        seen = self._run_rules(
            'process.stdout.write(JSON.stringify({ groups: rules.KIND_GROUPS, looks: rules.KIND_LOOKS }));')
        self.assertEqual({kind for kind, _label in SECTION_TYPES}, set(seen['looks']))
        self.assertLessEqual({look['group'] for look in seen['looks'].values()},
                             {group.get('key') or group.get('id') for group in seen['groups']})

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_typing_is_drawn_over_the_saved_section(self):
        saved = self.section.get_preview_section()
        drawn = self._run_rules('''
            const saved = %s;
            const typed = { section_type: "budget_grid", name: "Budget", title: "Pick a price", show_header: true };
            process.stdout.write(JSON.stringify({
                typed: rules.withDraft(saved, typed),
                cleared: rules.withDraft(saved, { ...typed, title: "" }),
                half: rules.withDraft(saved, { ...typed, config_json: '{"display_sty' }),
                other: rules.withDraft(saved, { ...typed, section_type: "spacer" }),
                nothing: rules.withDraft(null, typed),
            }));''' % json.dumps(saved))
        self.assertEqual(drawn['typed']['title'], 'Pick a price')
        self.assertEqual(drawn['typed']['id'], saved['id'])
        self.assertFalse(drawn['cleared']['title'], "an emptied heading is gone, not the old one back")
        self.assertEqual(drawn['half']['title'], 'Pick a price', "half-typed settings must not stop the drawing")
        self.assertEqual(drawn['other'], saved, "another section's text must never be drawn on this one")
        self.assertIsNone(drawn['nothing'])

    @unittest.skipUnless(shutil.which('node'), "node is needed to run the browser-side rules")
    def test_a_saving_is_never_made_up(self):
        savings = self._run_rules('''process.stdout.write(JSON.stringify([
            { price: 7500, new_price: 10000 }, { price: 10000, new_price: 10000 },
            { price: 12000, new_price: 10000 }, { price: 10000 }, {},
        ].map(rules.savingPercent)));''')
        self.assertEqual(savings, [25, 0, 0, 0, 0])

    def test_templates_only_use_names_they_can_see(self):
        """OWL looks a name up on the component. ``Boolean`` or ``Number`` is
        undefined there, and calling it takes the whole back office down."""
        paths = glob.glob(os.path.join(SOURCES, '**', '*.xml'), recursive=True)
        self.assertTrue(paths)
        unseen = re.compile(r'\b(?:Boolean|String|Number|Array|Object|JSON|Set|Map|parseInt|parseFloat)\b\s*[(.),]')
        for path in paths:
            with open(path, encoding='utf-8') as handle:
                text = handle.read()
            for value in re.findall(r'\st-[\w.-]+="([^"]*)"', text):
                self.assertIsNone(unseen.search(value), "%s: %s" % (os.path.basename(path), value))
