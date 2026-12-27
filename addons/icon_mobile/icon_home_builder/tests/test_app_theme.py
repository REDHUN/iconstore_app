"""The app theme: one at a time, what the app is told, and what is refused."""
from odoo.exceptions import AccessError, ValidationError
from odoo.tests import Form, HttpCase, TransactionCase, new_test_user, tagged

from ..models.icon_app_theme import OWN_COLORS

ONAM = {'main_color': '#7A1F2B', 'accent_color': '#B45309', 'page_color': '#FFFBF2', 'text_color': '#2A1215'}


class ThemeCase:

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.Theme = cls.env['icon.app.theme']
        # Whatever is switched on in this database would be the answer.
        cls.Theme.search([]).is_on = False


@tagged('post_install', '-at_install')
class TestAppTheme(ThemeCase, TransactionCase):

    def test_a_new_theme_is_the_apps_own_look_and_off(self):
        theme = self.Theme.create({'name': 'Normal'})
        self.assertEqual({field: theme[field] for field in OWN_COLORS}, OWN_COLORS)
        self.assertFalse(theme.is_on or theme.warnings)
        self.assertIsNone(self.Theme._for_app())

    def test_one_at_a_time(self):
        onam, winter = self.Theme.create([{'name': 'Onam', **ONAM}, {'name': 'Winter', 'main_color': '#0F5C4A'}])
        onam.action_use_in_app()
        self.assertEqual(self.Theme._for_app(), ONAM)
        winter.action_use_in_app()
        self.assertEqual((onam.is_on, winter.is_on), (False, True))
        self.assertEqual(self.Theme._for_app(), {**OWN_COLORS, 'main_color': '#0F5C4A'})
        copy = self.Theme.browse(winter.action_duplicate()['res_id'])
        self.assertEqual((copy.name, copy.main_color, copy.is_on), ('Winter (copy)', '#0F5C4A', False))
        self.assertTrue(winter.is_on)
        winter.action_switch_off()
        self.assertIsNone(self.Theme._for_app())

    def test_deleting_the_one_that_is_on_gives_the_app_its_own_look(self):
        theme = self.Theme.create({'name': 'Onam', **ONAM})
        theme.action_use_in_app()
        theme.unlink()
        self.assertIsNone(self.Theme._for_app())

    def test_what_the_app_could_not_draw_is_refused(self):
        for words, change in (
            ('Main colour must be a colour like', {'main_color': 'red'}),
            ('Accent colour must be a colour like', {'accent_color': '#FFF'}),
            ('Text colour must be a colour like', {'text_color': '#11223344'}),
            ('too dark', {'page_color': '#1A3263'}),
            ('too dark', {'page_color': '#C9D2E3'}),
            ('Nobody could read', {'text_color': '#C9D2E3'}),
        ):
            with self.subTest(change), self.assertRaisesRegex(ValidationError, words):
                self.Theme.create({'name': 'Refused', **change})
        theme = self.Theme.create({'name': 'Light enough', 'page_color': '#EAF1FF'})
        with self.assertRaisesRegex(ValidationError, 'too dark'):
            theme.page_color = '#000000'

    def test_what_is_hard_to_read_is_said_before_saving(self):
        form = Form(self.Theme)
        form.name = 'Odd'
        self.assertFalse(form.warnings)
        form.main_color = '#F5C518'
        self.assertIn('Links and icons', form.warnings)
        self.assertIn('Buttons are safe', form.warnings)
        form.accent_color = '#F4B183'
        form.text_color = '#8A8A8A'
        self.assertEqual(len(form.warnings.splitlines()), 3)
        form.page_color = '#1A3263'
        self.assertIn('too dark', form.warnings)
        form.page_color = '#FFFFFF'
        form.main_color = '#F5C'  # half typed
        self.assertFalse(form.warnings)
        form.main_color = '#F5C518'
        self.assertEqual(len(form.save().warnings.splitlines()), 3)

    def test_only_a_manager_changes_one(self):
        theme = self.Theme.create({'name': 'Onam', **ONAM})
        staff = new_test_user(self.env, 'theme_staff', groups='icon_base.group_icon_user')
        manager = new_test_user(self.env, 'theme_manager', groups='icon_base.group_icon_manager')
        for change in (lambda own: own.write({'name': 'Mine'}), lambda own: own.action_use_in_app(),
                       lambda own: own.copy(), lambda own: own.unlink()):
            with self.assertRaises(AccessError):
                change(theme.with_user(staff))
        theme.with_user(manager).action_use_in_app()
        self.assertTrue(theme.is_on)
        with self.assertRaises(AccessError):
            theme.with_user(self.env.ref('base.public_user')).read(['name'])


@tagged('post_install', '-at_install')
class TestAppThemeApi(ThemeCase, HttpCase):

    def test_a_phone_asks_without_a_login(self):
        def answer():
            return self.url_open('/api/v1/app/theme').json()

        self.assertEqual(answer(), {'ok': True, 'data': {'theme': None}})
        theme = self.Theme.create({'name': 'A surprise for Onam', **ONAM})
        self.assertIsNone(answer()['data']['theme'], 'one that is off is not told')
        theme.action_use_in_app()
        self.assertEqual(answer()['data']['theme'], ONAM)
