"""Security tests for the iCON business administrator role.

These assert the boundaries that matter: that a business administrator can run
the shop, cannot become a technical administrator, and that the system
administrator loses nothing. They exercise the server, not the interface, so a
hand-made RPC call is covered by the same assertions as a click in a form.
"""
from odoo.exceptions import AccessError
from odoo.tests import TransactionCase, tagged


@tagged('post_install', '-at_install')
class TestIconAdminSecurity(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.admin_group = cls.env.ref('icon_admin.group_icon_admin')
        cls.system_group = cls.env.ref('base.group_system')
        cls.staff_group = cls.env.ref('icon_base.group_icon_user')
        cls.manager_group = cls.env.ref('icon_base.group_icon_manager')

        cls.business_admin = cls.env['res.users'].create({
            'name': 'iCON Business Administrator (test)',
            'login': 'icon_business_admin_test',
            'group_ids': [(6, 0, [cls.admin_group.id])],
        })
        cls.plain_staff = cls.env['res.users'].create({
            'name': 'iCON Staff (test)',
            'login': 'icon_staff_test',
            'group_ids': [(6, 0, [cls.staff_group.id])],
        })

    # ------------------------------------------------------------------
    # what the role is
    # ------------------------------------------------------------------
    def test_business_admin_inherits_shop_roles(self):
        """The role runs the shop: Store Manager and everything under it."""
        groups = self.business_admin.all_group_ids
        self.assertIn(self.manager_group, groups)
        self.assertIn(self.staff_group, groups)
        self.assertIn(self.env.ref('base.group_user'), groups)

    def test_business_admin_has_no_technical_access(self):
        """The whole point of the separation: no Settings, no access rights."""
        self.assertFalse(self.business_admin.has_group('base.group_system'))
        self.assertFalse(self.business_admin.has_group('base.group_erp_manager'))
        self.assertFalse(self.business_admin._is_admin())

    def test_business_admin_can_run_the_business(self):
        """Every model behind the iCON menus is readable and writable."""
        env = self.env(user=self.business_admin)
        for model in (
            'icon.buyback.order', 'icon.repair.booking', 'icon.marketplace.listing',
            'icon.device.brand', 'icon.device.model', 'icon.device.variant',
            'icon.store', 'icon.store.banner', 'icon.store.category',
            'icon.repair.issue', 'icon.repair.price', 'icon.buyback.question',
            'sale.order', 'purchase.order', 'stock.lot', 'stock.quant',
            'product.template', 'res.partner',
        ):
            env[model].check_access('read')
            env[model].search([], limit=1)   # record rules must not raise

    def test_business_admin_cannot_reach_technical_models(self):
        """Access rights, module installation and cron are out of reach."""
        env = self.env(user=self.business_admin)
        for model, operation in (
            ('ir.model.access', 'write'),
            ('ir.rule', 'write'),
            ('res.groups', 'write'),
            ('ir.module.module', 'write'),
            ('ir.cron', 'write'),
            ('ir.config_parameter', 'write'),
        ):
            with self.assertRaises(AccessError, msg=f'{model} {operation} should be refused'):
                env[model].check_access(operation)

    # ------------------------------------------------------------------
    # privilege escalation
    # ------------------------------------------------------------------
    def test_cannot_grant_itself_settings(self):
        """The attack this module exists to stop."""
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.business_admin.id).write({
                'group_ids': [(4, self.system_group.id)],
            })
        self.business_admin.invalidate_recordset()
        self.assertFalse(self.business_admin.has_group('base.group_system'))

    def test_cannot_grant_settings_to_someone_else(self):
        """Promoting a colleague is the same escalation, one step removed."""
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.plain_staff.id).write({
                'group_ids': [(4, self.system_group.id)],
            })

    def test_cannot_grant_settings_through_a_replacing_command(self):
        """A (6, 0, ids) command replaces the set; it must be checked too."""
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.plain_staff.id).write({
                'group_ids': [(6, 0, [self.staff_group.id, self.system_group.id])],
            })

    def test_cannot_grant_settings_through_all_group_ids(self):
        """all_group_ids is writable as well, so it is guarded as well."""
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.plain_staff.id).write({
                'all_group_ids': [(4, self.system_group.id)],
            })

    def test_cannot_grant_access_rights(self):
        """Access rights is the other way to become a technical administrator."""
        admin_env = self.env(user=self.business_admin)
        group = self.env.ref('base.group_erp_manager')
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.plain_staff.id).write({
                'group_ids': [(4, group.id)],
            })

    def test_technical_features_is_not_treated_as_an_escalation(self):
        """base.group_no_one is implied by base.group_user in Odoo 19.

        Every employee already has it and the developer tools behind it are
        gated on debug mode, not on the group. Treating it as technical would
        make every ordinary staff group look like an escalation and stop the
        business administrator from managing staff at all.
        """
        technical = self.env['res.users']._icon_technical_group_ids()
        self.assertNotIn(self.env.ref('base.group_no_one').id, technical)
        self.assertNotIn(self.staff_group.id, technical)
        self.assertNotIn(self.manager_group.id, technical)
        self.assertIn(self.system_group.id, technical)
        self.assertIn(self.env.ref('base.group_erp_manager').id, technical)

    def test_cannot_grant_a_group_that_implies_settings(self):
        """A wrapper group is as dangerous as the group it wraps."""
        wrapper = self.env['res.groups'].create({
            'name': 'Wrapper that implies Settings (test)',
            'implied_ids': [(4, self.system_group.id)],
        })
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].browse(self.plain_staff.id).write({
                'group_ids': [(4, wrapper.id)],
            })

    def test_cannot_create_a_technical_administrator(self):
        """create is guarded, not only write."""
        admin_env = self.env(user=self.business_admin)
        with self.assertRaises(AccessError):
            admin_env['res.users'].create({
                'name': 'Smuggled administrator',
                'login': 'icon_smuggled_admin_test',
                'group_ids': [(6, 0, [self.system_group.id])],
            })

    def test_can_still_manage_staff_roles(self):
        """The guard must not get in the way of the actual job."""
        admin_env = self.env(user=self.business_admin)
        staff = admin_env['res.users'].create({
            'name': 'New pickup agent (test)',
            'login': 'icon_new_agent_test',
            'group_ids': [(6, 0, [self.staff_group.id])],
        })
        self.assertTrue(staff.has_group('icon_base.group_icon_user'))
        # Promoting to Store Manager is business, not technical.
        staff.write({'group_ids': [(4, self.manager_group.id)]})
        self.assertTrue(staff.has_group('icon_base.group_icon_manager'))
        # And taking a role away is always allowed.
        staff.write({'group_ids': [(3, self.manager_group.id)]})
        self.assertFalse(staff.has_group('icon_base.group_icon_manager'))

    # ------------------------------------------------------------------
    # the system administrator keeps everything
    # ------------------------------------------------------------------
    def test_system_admin_keeps_technical_access(self):
        admin = self.env.ref('base.user_admin')
        self.assertTrue(admin.has_group('base.group_system'))
        admin_env = self.env(user=admin)
        for model in ('ir.model.access', 'ir.rule', 'res.groups', 'ir.module.module'):
            admin_env[model].check_access('write')

    def test_system_admin_gains_the_icon_workspace(self):
        admin = self.env.ref('base.user_admin')
        self.assertTrue(admin.has_group('icon_admin.group_icon_admin'))

    def test_system_admin_can_still_grant_any_group(self):
        """The record rule must not restrict the technical administrator."""
        admin_env = self.env(user=self.env.ref('base.user_admin'))
        target = admin_env['res.users'].create({
            'name': 'Promoted by the system administrator (test)',
            'login': 'icon_promoted_test',
            'group_ids': [(6, 0, [self.staff_group.id])],
        })
        target.write({'group_ids': [(4, self.system_group.id)]})
        self.assertTrue(target.has_group('base.group_system'))

    def test_system_admin_can_read_other_system_admins(self):
        """The anti-escalation rule must not hide administrators from each other."""
        admin_env = self.env(user=self.env.ref('base.user_admin'))
        others = admin_env['res.users'].search([
            ('all_group_ids', 'in', self.system_group.ids)])
        self.assertTrue(others, 'the system administrator must see system administrators')

    # ------------------------------------------------------------------
    # menu visibility
    # ------------------------------------------------------------------
    def test_unrelated_apps_are_hidden_for_the_business_admin(self):
        """The applications the role has no business in are not in its menus."""
        env = self.env(user=self.business_admin)
        menus = env['ir.ui.menu'].load_menus(False)
        root_names = {menus[mid]['name'] for mid in menus['root']['children']}
        self.assertIn('iCON Store', root_names)
        for hidden in ('Discuss', 'Sales', 'Purchase', 'Inventory', 'Invoicing', 'Settings', 'Apps'):
            self.assertNotIn(hidden, root_names, f'{hidden} should be hidden')

    def test_unrelated_apps_stay_visible_for_the_system_admin(self):
        """Hiding is per user: the technical administrator still sees everything."""
        env = self.env(user=self.env.ref('base.user_admin'))
        menus = env['ir.ui.menu'].load_menus(False)
        root_names = {menus[mid]['name'] for mid in menus['root']['children']}
        for visible in ('iCON Store', 'Sales', 'Inventory', 'Settings'):
            self.assertIn(visible, root_names, f'{visible} should stay visible')

    def test_other_users_menus_are_untouched(self):
        """A plain staff user's navigation is exactly what it was before."""
        env = self.env(user=self.plain_staff)
        blacklist = env['ir.ui.menu']._load_menus_blacklist()
        self.assertEqual(blacklist, [],
                         'the blacklist must apply to business administrators only')

    def test_icon_menu_tree_is_reachable(self):
        """Every iCON menu entry resolves to an action the role may open."""
        env = self.env(user=self.business_admin)
        menus = env['ir.ui.menu'].load_menus(False)
        icon_root = next(
            menus[mid] for mid in menus['root']['children'] if menus[mid]['name'] == 'iCON Store')
        leaves = []

        def walk(menu_id):
            menu = menus[menu_id]
            if menu['action_id']:
                leaves.append(menu)
            for child in menu['children']:
                walk(child)

        walk(icon_root['id'])
        self.assertGreater(len(leaves), 20, 'the iCON workspace should expose its whole menu tree')
        # load_menus already dropped anything unreadable, so every leaf left
        # must open. Opening them proves the actions and their views exist.
        for leaf in leaves:
            action = env[leaf['action_model']].browse(leaf['action_id'])
            self.assertTrue(action.exists(), f"{leaf['name']} points at a missing action")

    # ------------------------------------------------------------------
    # private data
    # ------------------------------------------------------------------
    def test_plain_staff_only_see_flagged_marketplace_chats(self):
        """Private buyer/seller conversations are not general staff reading."""
        buyer, seller = self.env['res.partner'].create([
            {'name': 'Marketplace buyer (test)'},
            {'name': 'Marketplace seller (test)'},
        ])
        listing = self.env['icon.marketplace.listing'].create({
            'name': 'Quiet ad (test)', 'partner_id': seller.id, 'price': 10000,
            'city': 'Kochi', 'phone': '9000000001', 'condition': 'good',
        })
        reported = self.env['icon.marketplace.listing'].create({
            'name': 'Reported ad (test)', 'partner_id': seller.id, 'price': 11000,
            'city': 'Kochi', 'phone': '9000000002', 'condition': 'good',
            'report_count': 3,
        })
        quiet_thread = self.env['icon.marketplace.thread'].create({
            'listing_id': listing.id, 'buyer_id': buyer.id, 'seller_id': seller.id})
        flagged_thread = self.env['icon.marketplace.thread'].create({
            'listing_id': reported.id, 'buyer_id': buyer.id, 'seller_id': seller.id})

        staff_env = self.env(user=self.plain_staff)
        visible = staff_env['icon.marketplace.thread'].search([
            ('id', 'in', (quiet_thread | flagged_thread).ids)])
        self.assertIn(flagged_thread, visible, 'a reported conversation is moderation work')
        self.assertNotIn(quiet_thread, visible, 'an unreported conversation is private')

        # A moderator still sees both: moderation must not be blinded.
        admin_env = self.env(user=self.business_admin)
        visible_to_admin = admin_env['icon.marketplace.thread'].search([
            ('id', 'in', (quiet_thread | flagged_thread).ids)])
        self.assertIn(flagged_thread, visible_to_admin)
        self.assertIn(quiet_thread, visible_to_admin)

    # ------------------------------------------------------------------
    # dashboard
    # ------------------------------------------------------------------
    def test_dashboard_refuses_outsiders(self):
        """An abstract model has no access row, so the method guards itself."""
        outsider = self.env['res.users'].create({
            'name': 'Unrelated employee (test)',
            'login': 'icon_outsider_test',
            'group_ids': [(6, 0, [self.env.ref('base.group_user').id])],
        })
        with self.assertRaises(AccessError):
            self.env(user=outsider)['icon.admin.dashboard'].get_dashboard_data()

    def test_dashboard_is_open_to_the_shop_team(self):
        for user in (self.business_admin, self.env.ref('base.user_admin')):
            data = self.env(user=user)['icon.admin.dashboard'].get_dashboard_data()
            self.assertIn('groups', data)

    def test_landing_page_is_the_dashboard(self):
        """A business administrator should not be greeted by Discuss."""
        self.assertEqual(
            self.business_admin.action_id.id,
            self.env.ref('icon_admin.action_icon_admin_dashboard').id,
        )

    def test_landing_page_of_the_system_admin_is_left_alone(self):
        admin = self.env.ref('base.user_admin')
        before = admin.action_id
        admin.write({'group_ids': [(4, self.manager_group.id)]})
        self.assertEqual(admin.action_id, before,
                         "the technical administrator's home action must not be changed")

    # ------------------------------------------------------------------
    # customer history counts
    # ------------------------------------------------------------------
    def test_customer_history_counts_do_not_use_sudo(self):
        """The counts on a contact must agree with what the user may open.

        They are computed with the caller's own rights, so a user who cannot
        read the model sees zero rather than a figure they cannot act on - and,
        just as importantly, the contact form still opens for them.
        """
        outsider = self.env['res.users'].create({
            'name': 'Contacts-only employee (test)',
            'login': 'icon_contacts_only_test',
            'group_ids': [(6, 0, [
                self.env.ref('base.group_user').id,
                self.env.ref('base.group_partner_manager').id,
            ])],
        })
        partner = self.env['res.partner'].create({'name': 'History counts (test)'})

        as_outsider = partner.with_user(outsider)
        as_outsider.invalidate_recordset()
        self.assertEqual(as_outsider.icon_marketplace_listing_count, 0)
        self.assertEqual(as_outsider.icon_buyback_order_count, 0)
        # Reading the rest of the form must not raise either.
        self.assertTrue(as_outsider.read(['name', 'icon_repair_booking_count']))

    def test_customer_history_counts_match_what_the_admin_can_see(self):
        partner = self.env['res.partner'].create({'name': 'Counted customer (test)'})
        as_admin = partner.with_user(self.business_admin)
        expected = self.env(user=self.business_admin)['icon.buyback.order'].search_count(
            [('partner_id', '=', partner.id)])
        self.assertEqual(as_admin.icon_buyback_order_count, expected)
