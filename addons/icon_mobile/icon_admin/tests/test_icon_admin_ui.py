"""Browser tests for the administration workspace.

These drive a real headless Chrome against a real database, which is the only
way to check the things that only exist once the page is rendered: the landing
page, the sidebar, the dashboard's charts, the white content area, that long
status labels are not cut off, and that none of it leaks into another Odoo
application.

They are tagged post_install because they need the whole registry and the
compiled asset bundles.
"""
from odoo.tests import HttpCase, tagged


@tagged('post_install', '-at_install')
class TestIconAdminUi(HttpCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.admin_group = cls.env.ref('icon_admin.group_icon_admin')
        # start_tour authenticates with the login as the password.
        cls.business_admin = cls.env['res.users'].create({
            'name': 'UI Business Administrator',
            'login': 'icon_ui_admin',
            'password': 'icon_ui_admin',
            'group_ids': [(6, 0, cls.admin_group.ids)],
        })

    def test_the_workspace_works_in_a_browser(self):
        """Landing page, sidebar, collapse, history, badges and drill-down."""
        self.start_tour('/odoo', 'icon_admin_workspace', login='icon_ui_admin')

    def test_the_workspace_does_not_leak_into_other_applications(self):
        """Settings, opened by the system administrator, is untouched."""
        self.start_tour('/odoo/settings', 'icon_admin_does_not_leak', login='admin')
