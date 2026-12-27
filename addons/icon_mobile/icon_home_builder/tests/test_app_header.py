"""The app header: which one shows, what the app is told, and what is refused.

The answers and the files are asked for over HTTP without a login, as a phone
does. The rest needs no server in between.
"""
import base64
import datetime
import io
import json
import unittest
from ast import literal_eval
from contextlib import contextmanager
from unittest.mock import patch

from PIL import Image

from odoo import fields
from odoo.exceptions import AccessError, UserError, ValidationError
from odoo.tests import Form, HttpCase, TransactionCase, new_test_user, tagged

from ..models import header_files
from ..models.icon_home_header import OPTIONAL_COLORS
from .common import LocalAttachmentsMixin
from .test_new_ui_tools import TOOLS, _quiet, _tool

DAY = datetime.timedelta(days=1)


def picture(width=1236, height=930, color=(214, 226, 245), kind='PNG'):
    file = io.BytesIO()
    Image.new('RGB', (width, height), color).save(file, format=kind)
    return base64.b64encode(file.getvalue())


def lottie(**changes):
    data = {'v': '5.7.4', 'fr': 30, 'ip': 0, 'op': 90, 'w': 412, 'h': 262, 'assets': [], 'layers': [
        {'ty': 4, 'ind': 1, 'nm': 'spark', 'ks': {'o': {'a': 1, 'k': [
            {'t': 0, 's': [0], 'o': {'x': [0.17], 'y': [0.6]}, 'i': {'x': [0.35], 'y': [1]}}, {'t': 9, 's': [100]}]}}}]}
    data.update(changes)
    return base64.b64encode(json.dumps({key: value for key, value in data.items() if value is not None}).encode())


class HeaderCase(LocalAttachmentsMixin):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._keep_attachments_off_the_network()
        cls.Header = cls.env['icon.home.header']
        # Whatever is switched on in this database would take part as well.
        cls.Header.search([]).is_on = False
        cls.now = fields.Datetime.now()

    def header(self, name='Test header', **values):
        return self.Header.create({'name': name, 'is_on': True, **values})

    @contextmanager
    def at(self, moment):
        with patch.object(fields.Datetime, 'now', lambda *args: moment):
            yield

    def live(self, layout_key='store_home'):
        return self.Header._live_for(layout_key)


@tagged('post_install', '-at_install')
class TestAppHeader(HeaderCase, TransactionCase):

    # ------------------------------------------------------------------
    # which one shows
    # ------------------------------------------------------------------
    def test_a_new_header_and_a_copy_are_off(self):
        header = self.Header.create({'name': 'Diwali', 'image': picture(), 'animation': lottie()})
        self.assertEqual((header.is_on, header.state), (False, 'off'))
        self.assertFalse(self.live())
        header.action_use_in_app()
        self.assertEqual((header.state, self.live()), ('live', header))
        copy = self.Header.browse(header.action_duplicate()['res_id'])
        self.assertEqual((copy.name, copy.is_on), ('Diwali (copy)', False))
        self.assertEqual((copy.image, copy.animation), (header.image, header.animation))
        header.action_switch_off()
        self.assertFalse(self.live())

    def test_each_page_gets_its_own(self):
        new = self.header('New', show_on='new')
        renewed = self.header('Renewed', show_on='renewed')
        self.assertEqual(self.live('store_home'), new)
        self.assertEqual(self.live('store_home_renewed'), renewed)
        self.assertFalse(self.live('some_other_page'))
        (new + renewed).is_on = False
        both = self.header('Both')
        self.assertEqual((self.live('store_home'), self.live('store_home_renewed')), (both, both))

    def test_a_page_shows_its_own_before_one_for_both(self):
        own = self.header('Own', show_on='renewed')
        both = self.header('Both')  # newer, and still behind it
        self.assertEqual((self.live('store_home'), self.live('store_home_renewed')), (both, own))
        self.assertEqual(both.note, 'iCON Renewed shows “Own” instead.')
        self.assertFalse(own.note)
        self.assertFalse(own.warnings or both.warnings, 'this is how the two are meant to be used')
        # A festival for both pages is still over what a page wears every day.
        festival = self.header('Festival', date_start=self.now - DAY, date_end=self.now + DAY)
        self.assertEqual((self.live('store_home'), self.live('store_home_renewed')), (festival, festival))
        sale = self.header('Sale', show_on='new', date_start=self.now - 2 * DAY, date_end=self.now + DAY)
        self.assertEqual((self.live('store_home'), self.live('store_home_renewed')), (sale, festival))

    def test_one_for_both_becomes_one_for_each(self):
        header = self.header('Winter', top_color='#3D8FEA', image=picture(), animation=lottie(),
                             date_end=self.now + DAY)
        found = self.Header.search(header.action_separate()['domain'])
        renewed = found - header
        self.assertEqual(
            [(one.name, one.show_on, one.state) for one in (header, renewed)],
            [('Winter (Brand New)', 'new', 'live'), ('Winter (iCON Renewed)', 'renewed', 'live')])
        self.assertEqual((self.live('store_home'), self.live('store_home_renewed')), (header, renewed))
        alike = ['style', 'top_color', 'bottom_color', 'image_key', 'animation_key', 'date_end']
        self.assertEqual(header.read(alike, load=None)[0] | {'id': 0}, renewed.read(alike, load=None)[0] | {'id': 0})
        self.assertFalse(header.warnings or renewed.warnings)
        renewed.write({'top_color': '#FFFFFF'})
        self.assertEqual(header.top_color, '#3D8FEA')
        with self.assertRaisesRegex(UserError, 'already for one page'):
            header.action_separate()

    def test_separating_one_that_is_off_switches_nothing_on(self):
        header = self.Header.create({'name': 'Off'})
        self.assertEqual(self.Header.search(header.action_separate()['domain']).mapped('is_on'), [False, False])

    def test_change_in_the_studio_opens_the_headers_of_that_page(self):
        made = {page: self.Header.create({'name': page, 'show_on': page}) for page in ('new', 'renewed', 'both')}
        everyone = self.Header.browse([header.id for header in made.values()])
        for page, other in (('new', 'renewed'), ('renewed', 'new')):
            action = self.env.ref(f'icon_home_builder.action_icon_home_header_{page}')
            self.assertEqual(
                everyone.filtered_domain(literal_eval(action.domain)), everyone - made[other])
            context = literal_eval(action.context)
            self.assertEqual(self.Header.with_context(context).create({'name': 'Fresh'}).show_on, page)

    def test_dates_win_and_stop_by_themselves(self):
        dated = self.header('Sale', date_start=self.now - DAY, date_end=self.now + DAY)
        every_day = self.header('Every day')
        self.assertEqual(self.live(), dated, "one with dates comes first, though the other is newer")
        self.assertIn('Sale', every_day.note)
        with self.at(self.now + 2 * DAY):
            self.env.invalidate_all()
            self.assertEqual(self.live(), every_day)
            self.assertEqual((dated.state, every_day.note), ('ended', ''))
        with self.at(self.now - 2 * DAY):
            self.env.invalidate_all()
            self.assertEqual(self.live(), every_day)
            self.assertEqual(dated.state, 'scheduled')

    def test_of_two_with_dates_the_last_to_start_wins_then_the_newest(self):
        ending = self.header('Only an end', date_end=self.now + DAY)
        late = self.header('Late', date_start=self.now - DAY)
        self.header('Early', date_start=self.now - 3 * DAY)
        self.assertEqual(self.live(), late)
        newest = self.header('Late too', date_start=self.now - DAY)
        self.assertEqual(self.live(), newest)
        (late + newest).is_on = False
        self.assertNotEqual(self.live(), ending)

    def test_two_on_the_same_dates_are_pointed_out(self):
        first = self.header('First', date_start=self.now, date_end=self.now + 2 * DAY, show_on='new')
        self.assertFalse(first.warnings)
        self.header('Every day')
        self.header('Afterwards', date_start=self.now + 3 * DAY, date_end=self.now + 4 * DAY)
        self.header('Other page', date_start=self.now, show_on='renewed')
        self.env.invalidate_all()
        self.assertFalse(first.warnings, "none of these can meet it, or is meant to stand behind it")
        second = self.header('Second', date_start=self.now + DAY, date_end=self.now + 2 * DAY, show_on='new')
        self.env.invalidate_all()
        for header, other in ((first, 'Second'), (second, 'First')):
            self.assertIn(f'“{other}” is also switched on for Brand New', header.warnings)
            self.assertIn('shows “Second”', header.warnings.splitlines()[0])

    def test_one_that_has_ended_cannot_be_switched_on(self):
        old = self.Header.create({'name': 'Old', 'date_end': self.now - DAY})
        with self.assertRaisesRegex(UserError, 'already ended'):
            old.action_use_in_app()
        with self.assertRaisesRegex(ValidationError, 'must be after'):
            old.date_start = self.now

    def test_only_a_manager_changes_one(self):
        header = self.header()
        staff = new_test_user(self.env, 'header_staff', groups='icon_base.group_icon_user')
        manager = new_test_user(self.env, 'header_manager', groups='icon_base.group_icon_manager')
        for change in (lambda own: own.write({'name': 'Mine'}), lambda own: own.action_switch_off(),
                       lambda own: own.copy(), lambda own: own.unlink()):
            with self.assertRaises(AccessError):
                change(header.with_user(staff))
        header.with_user(manager).action_switch_off()
        self.assertFalse(header.is_on)
        with self.assertRaises(AccessError):
            header.with_user(self.env.ref('base.public_user')).read(['name'])

    def test_a_layout_does_not_notice(self):
        layout = self.env['icon.home.layout'].create({'name': 'Quiet', 'layout_key': 'quiet_page'})
        self.env['icon.home.section'].create({
            'layout_id': layout.id, 'name': 'Budget', 'section_type': 'budget_grid', 'title': 'Budget',
            'item_ids': [(0, 0, {'title': '₹10k', 'subtitle': 'Under'})]})
        layout.action_publish()
        layouts = self.env['icon.home.layout'].search([])
        before = [
            (page.has_unpublished_changes, page.version, page.active_version_id.snapshot_json) for page in layouts]
        header = self.header(image=picture())
        header.top_color = '#AABBCC'
        self.env.invalidate_all()
        self.assertEqual(before, [
            (page.has_unpublished_changes, page.version, page.active_version_id.snapshot_json) for page in layouts])

    # ------------------------------------------------------------------
    # what the app and the studio are told
    # ------------------------------------------------------------------
    def test_one_query_and_no_file(self):
        self.header('Every day', image=picture(), animation=lottie())
        header = self.header('Sale', date_start=self.now - DAY, image=picture(), animation=lottie())
        self.env.flush_all()
        self.env.invalidate_all()
        with self.assertQueryCount(1), patch.object(
                self.env.registry['ir.attachment'], '_file_read', side_effect=AssertionError("a file was read")):
            self.assertEqual(self.Header._for_app('store_home')['header']['id'], header.id)

    def test_the_revision_follows_every_change(self):
        header = self.header(image=picture(), animation=lottie())
        moment = datetime.datetime(2026, 12, 26, 15, 30)
        seen = []

        def revision():
            self.env.flush_all()
            self.env.invalidate_all()
            return self.Header._for_app('store_home')['header_revision']

        for change in ({'style': 'dark'}, {'top_color': '#112233'}, {'bottom_color': '#445566'},
                       {'text_color': '#FFEEDD'}, {'icon_color': '#FFEECC'}, {'highlight_color': '#FFCC00'},
                       {'text_color': False}, {'selected_text_color': '#FFEEDD'},
                       {'image': picture(color=(1, 2, 3))}, {'image': False}, {'animation': lottie(op=60)},
                       {'play_animation': False}, {'show_on': 'new'}, {'date_end': self.now + DAY}):
            # Every save happens at a moment of its own; a test is one long save.
            moment += datetime.timedelta(milliseconds=1)
            with patch.object(self.env.cr, 'now', lambda moment=moment: moment):
                header.write(change)
            seen.append(revision())
        self.assertEqual(len(set(seen)), len(seen))
        self.assertTrue(all(value.startswith(f'{header.id}-') for value in seen))
        behind = self.header('Behind it')
        self.assertEqual(revision(), seen[-1])
        with self.at(self.now + 2 * DAY):
            self.assertTrue(revision().startswith(f'{behind.id}-'), "one ended, the other is on")
        behind.is_on = False
        with self.at(self.now + 2 * DAY):
            self.assertEqual(revision(), '')

    def test_the_studio_says_which_one_is_on(self):
        layout = self.env['icon.home.layout'].search([('layout_key', '=', 'store_home')], limit=1) \
            or self.env['icon.home.layout'].create({'name': 'Home', 'layout_key': 'store_home'})
        self.assertEqual(layout.get_app_header(), {
            'line': "Header: the app's own look", 'look': None, 'page': 'new', 'also_on': False})
        self.env.user.tz = 'Asia/Kolkata'
        with self.at(datetime.datetime(2027, 1, 1, 8)):
            header = self.header('New Year', date_end='2027-01-04 18:00:00')
            told = layout.get_app_header()
            self.assertEqual(told['line'], 'Header: New Year, live until 4 January')
            self.assertEqual(told['look']['id'], header.id)
            header.date_end = False
            self.assertEqual(layout.get_app_header()['line'], 'Header: New Year, live now')
            # A change to it would be seen on the other page as well, and that is said.
            self.assertEqual(told['also_on'], 'iCON Renewed')
            self.assertEqual(self.Header._studio_header('store_home_renewed')['also_on'], 'Brand New')
            header.show_on = 'new'
            self.assertFalse(layout.get_app_header()['also_on'])

    # ------------------------------------------------------------------
    # files
    # ------------------------------------------------------------------
    def assertRefused(self, words, **files):
        with self.assertRaisesRegex(ValidationError, words):
            self.Header.create({'name': 'Refused', **files})

    def test_bad_pictures_are_refused(self):
        self.assertRefused('is a GIF file', image=picture(kind='GIF'))
        self.assertRefused('cannot be opened', image=base64.b64encode(b'not a picture'))
        for kind in ('PNG', 'WEBP', 'JPEG'):
            whole = base64.b64decode(picture(kind=kind))
            self.assertRefused('cannot be opened', image=base64.b64encode(whole[:len(whole) // 2]))
        self.assertRefused('largest allowed is 1 MB', image=base64.b64encode(whole + bytes(1024 * 1024)))
        self.assertRefused('too large for a phone', image=picture(5000, 100))
        for kind in ('PNG', 'JPEG', 'WEBP'):
            self.assertFalse(self.Header.create({'name': kind, 'image': picture(kind=kind)}).warnings)

    def test_bad_animations_are_refused(self):
        layer = json.loads(base64.b64decode(lottie()))['layers'][0]
        for words, file in (
            ('not a Lottie file', base64.b64encode(b'{"v": ')),
            ('not a Lottie file', base64.b64encode(b'\xff\xfe\x00')),
            ('not a Lottie file', base64.b64encode(b'[' * 100000)),
            ('not a Lottie file', base64.b64encode(base64.b64decode(lottie()).replace(b'"op": 90', b'"op": NaN'))),
            ('not a complete Lottie file', base64.b64encode(b'[]')),
            ('It has no: fr, layers', lottie(fr=None, layers=None)),
            ('nothing in it', lottie(layers=[])),
            ('no length', lottie(op=0)),
            ('no length', lottie(fr=0)),
            ('no length', lottie(w='412')),
            ('largest allowed is 200 KB', lottie(nm='a' * 210 * 1024)),
            ('61 frames a second', lottie(fr=61)),
            ('12.1 seconds long', lottie(op=363)),
            ('uses a picture', lottie(assets=[{'id': 'a', 'p': 'star.png', 'u': 'images/'}])),
            ('uses a picture', lottie(layers=[{**layer, 'ty': 2}])),
            ('file inside it', lottie(assets=[{'id': 'a', 'p': 'data:image/png;base64,AAAA', 'e': 1}])),
            ('uses a font', lottie(fonts={'list': [{'fName': 'Inter'}]})),
            ('uses a font', lottie(chars=[{'ch': 'A'}])),
            ('uses a font', lottie(layers=[{**layer, 'ty': 5}])),
            ('web address', lottie(meta={'g': 'https://example.com/tool'})),
            ('web address', lottie(layers=[{**layer, 'nm': 'www.example.com'}])),
            ('expressions', lottie(layers=[{**layer, 'ks': {'r': {'a': 0, 'k': 0, 'x': 'var $bm_rt = time;'}}}])),
        ):
            with self.subTest(words):
                self.assertRefused(words, animation=file)

    def test_good_animations_are_kept(self):
        groups = [{'id': 'comp', 'layers': json.loads(base64.b64decode(lottie()))['layers']}]
        for file in (lottie(), lottie(fr=60, op=720), lottie(fonts={'list': []}), lottie(assets=groups)):
            header = self.Header.create({'name': 'Good', 'animation': file})
            self.assertTrue(header.animation_key)
            self.assertFalse(header.warnings)

    def test_what_looks_wrong_is_said_and_saved(self):
        header = self.Header.create({'name': 'Odd', 'image': picture(600, 600), 'animation': lottie(w=100, h=100)})
        for words in ('600 x 600', 'only 600 wide', '100 x 100'):
            self.assertIn(words, header.warnings)

    def test_names_that_are_hard_to_read_are_pointed_out(self):
        unreadable = 'may be hard to read on this %s'
        night, snow = (10, 16, 40), (240, 245, 255)
        for values, words in (
            ({'top_color': '#101830'}, 'colour. Use a lighter'),
            ({'top_color': '#101830', 'style': 'dark'}, None),
            ({'style': 'dark'}, 'colour. Use a darker'),
            ({'image': picture(color=night)}, 'picture. Use a lighter picture, or change Style to Dark'),
            ({'image': picture(color=night), 'style': 'dark'}, None),
            # Only what is behind the names counts, and it covers the colour.
            ({'image': picture(color=snow), 'top_color': '#101830'}, None),
        ):
            warnings = self.Header.create({'name': 'Read', **values}).warnings
            if words:
                self.assertIn(unreadable % words, warnings)
            else:
                self.assertFalse(warnings, values)
        half = Image.new('RGBA', (1236, 930), (0, 0, 0, 0))  # a clear picture leaves the colour in sight
        self.assertFalse(header_files.names_are_readable('light', '#101830', self._bytes(half)))
        half.paste((*night, 255), (0, 400, 1236, 930))
        self.assertTrue(header_files.names_are_readable('light', '#D3DFF4', self._bytes(half)), "dark, but lower down")

    def test_chosen_colours_that_are_hard_to_see_are_pointed_out(self):
        night = {'image': picture(color=(10, 16, 40))}
        for values, words in (
            ({}, []),
            ({'text_color': '#7A1020', 'icon_color': '#7A1020', 'highlight_color': '#9A3B00'}, []),
            ({'text_color': '#FFFFFF'}, ['text colour on this top colour', 'read on white']),
            ({'selected_text_color': '#C2410C'}, []),
            ({'selected_text_color': '#FFE9A8'}, ['selected name may be hard to read on white']),
            ({'style': 'dark', 'top_color': '#070C1C', 'selected_text_color': '#17294D'},
             ['selected name may be hard to read on blue']),
            ({'icon_color': '#FFE9A8'}, ['Repair may be hard to see on this top colour', 'search icons']),
            ({'highlight_color': '#FFD700'}, ['highlight colour may be hard to see on white']),
            # A dark picture: these can be read on it, and not on the white below.
            ({**night, 'text_color': '#FFFFFF'}, ['read on white']),
            ({**night, 'text_color': '#7A1020'}, ['text colour on this picture']),
            ({**night, 'style': 'dark', 'text_color': '#FFE9A8', 'icon_color': '#FFD700',
              'highlight_color': '#FFD700'}, []),
            ({**night, 'style': 'dark', 'icon_color': '#17294D'}, ['icons of Marketplace', 'see on blue']),
        ):
            warnings = self.Header.create({'name': 'Chosen', **values}).warnings or ''
            self.assertEqual(len(warnings.splitlines()), len(words), (values, warnings))
            for word in words:
                self.assertIn(word, warnings)

    @staticmethod
    def _bytes(image):
        file = io.BytesIO()
        image.save(file, format='PNG')
        return file.getvalue()

    def test_the_form_warns_before_saving(self):
        with Form(self.Header) as form:
            form.name = 'Typed'
            self.assertFalse(form.warnings)
            form.top_color = '#101830'
            self.assertIn('hard to read', form.warnings)
            form.animation = lottie(fr=61)
            self.assertIn('61 frames', form.warnings)
            form.animation = False
        with self.assertRaisesRegex(ValidationError, 'must be a colour'):
            self.header(top_color='blue')
        with self.assertRaisesRegex(ValidationError, 'Icon colour must be a colour'):
            self.header(icon_color='gold')


@tagged('post_install', '-at_install')
class TestAppHeaderOnline(HeaderCase, HttpCase):
    """Without a login, as the app asks."""

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        Layout = cls.env['icon.home.layout']
        for key in ('store_home', 'store_home_renewed'):
            layout = Layout.search([('layout_key', '=', key), ('active_version_id', '!=', False)], limit=1)
            if not layout:
                layout = Layout.search([('layout_key', '=', key)], limit=1) \
                    or Layout.create({'name': key, 'layout_key': key})
                layout.action_publish()

    def ask(self, path, layout_key='store_home'):
        answer = self.url_open(f'/api/v1/{path}?layout_key={layout_key}')
        self.assertEqual(answer.status_code, 200)
        return answer.json()['data']

    def test_without_a_header_nothing_else_is_new(self):
        home, version = self.ask('home'), self.ask('home/version')
        self.assertEqual((home.pop('header'), home.pop('header_revision')), (None, ''))
        self.assertEqual(version.pop('header_revision'), '')
        self.assertEqual(set(version), {
            'layout_key', 'min_app_version', 'cache_ttl', 'schema_version', 'layout_version', 'published_date',
            'server_time'})
        self.header('Scheduled', date_start=self.now + DAY)
        self.header('Off', is_on=False)
        after = self.ask('home')
        self.assertEqual((after.pop('header'), after.pop('header_revision')), (None, ''))
        self.assertEqual(set(after), set(home))
        self.assertEqual(after['sections'], home['sections'])

    def test_the_answer_and_its_files(self):
        shown, file = picture(kind='WEBP'), lottie()
        header = self.header(
            'New Year', show_on='new', image=shown, animation=file, date_end=self.now + DAY,
            top_color='#86ACF0', bottom_color='#F0F5FD')
        home = self.ask('home')
        self.assertEqual(home['header_revision'], self.ask('home/version')['header_revision'])
        self.assertEqual(self.ask('home', 'store_home_renewed')['header'], None)
        told = home['header']
        self.assertEqual(list(told), [
            'id', 'style', 'top_color', 'bottom_color', 'text_color', 'selected_text_color', 'icon_color',
            'highlight_color', 'image', 'animation', 'date_end'])
        self.assertEqual({told[key] for key in told if key in OPTIONAL_COLORS}, {None})
        self.assertEqual((told['id'], told['style'], told['top_color'], told['bottom_color'], told['date_end']), (
            header.id, 'light', '#86ACF0', '#F0F5FD', fields.Datetime.to_string(self.now + DAY)))
        for address, kind, content in (
                (told['image'], 'image/webp', shown), (told['animation'], 'application/json', file)):
            self.assertTrue(address.startswith('http'))
            answer = self.url_open(address)
            self.assertEqual((answer.status_code, answer.content), (200, base64.b64decode(content)))
            self.assertEqual(answer.headers['Content-Type'].split(';')[0], kind)
            for word in ('public', 'immutable', 'max-age=31536000'):
                self.assertIn(word, answer.headers['Cache-Control'])

        header.write({'image': picture(), 'play_animation': False,
                      'text_color': '#7A1020', 'selected_text_color': '#C2410C',
                      'icon_color': '#5A0E18', 'highlight_color': '#B8860B'})
        changed = self.ask('home')['header']
        self.assertEqual([changed[key] for key in OPTIONAL_COLORS], ['#7A1020', '#C2410C', '#5A0E18', '#B8860B'])
        self.assertNotEqual(changed['image'], told['image'])
        self.assertIsNone(changed['animation'])
        self.assertEqual(self.url_open(told['image']).status_code, 404, "an address never shows another file")

        addresses = [changed['image'], told['animation'], f'/web/image/icon.home.header/{header.id}/image',
                     f'/web/content/icon.home.header/{header.id}/animation']
        header.is_on = False
        for address in addresses:
            answer = self.url_open(address)
            # /web/image answers with a grey stand-in rather than an error.
            self.assertNotIn(answer.content, (base64.b64decode(header.image), base64.b64decode(file)), address)
        for address in addresses[:2]:
            self.assertEqual(self.url_open(address).status_code, 404)

    def test_only_colours(self):
        self.header()
        told = self.ask('home')['header']
        self.assertEqual((told['image'], told['animation'], told['date_end']), (None, None, None))


@unittest.skipUnless((TOOLS / 'build_app_headers.py').exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestBuildAppHeaders(HeaderCase, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.tool = _tool('build_app_headers')
        if not (cls.tool.ASSETS / 'header').is_dir():
            raise unittest.SkipTest("the design files are not installed here")
        # Somebody may have made them in this database already.
        cls.Header.search([('name', 'in', [header['name'] for header in cls.tool.HEADERS])]).unlink()

    def test_it_prints_then_saves_then_rests(self):
        before = self.Header.search([])
        names = ['Plain light', 'New Year', 'Winter', 'Day sky']
        self.assertEqual(self.tool.run(self.env, echo=_quiet)['added'], names)
        self.assertEqual(self.Header.search([]), before)
        self.assertEqual(self.tool.run(self.env, apply=True, echo=_quiet)['added'], names)
        made = self.Header.search([]) - before
        self.assertEqual({header.name: (
            header.state, header.style, header.top_color, header.bottom_color, bool(header.image),
            bool(header.animation), header.date_start, header.date_end, header.warnings) for header in made}, {
                'Plain light': ('off', 'light', '#D3DFF4', '#F6F9FE', False, False, False, False, False),
                'New Year': ('off', 'light', '#86ACF0', '#F0F5FD', True, True, False, False, False),
                'Winter': ('off', 'light', '#3D8FEA', '#EDF5FE', True, False, False, False, False),
                'Day sky': ('off', 'light', '#86ACF0', '#F0F5FD', True, False, False, False, False)})
        changed = made.filtered(lambda header: header.name == 'Winter')
        changed.write({'top_color': '#123456', 'is_on': True})
        self.assertEqual(self.tool.run(self.env, apply=True, echo=_quiet)['added'], [])
        self.assertEqual((changed.top_color, changed.is_on), ('#123456', True))
        self.assertEqual(self.Header.search([]), before + made)
