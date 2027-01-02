"""A customer deletes the account: what goes, what stays, and when it has to wait."""
from odoo import Command
from odoo.exceptions import AccessDenied
from odoo.tests import tagged

from .test_production_audit import IMEI, AuditApiCase

PIXEL = b'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='


@tagged('post_install', '-at_install')
class TestAccountDeletion(AuditApiCase):

    def setUp(self):
        super().setUp()
        self.partner.write({'email': 'audit@example.com', 'street': 'Test street', 'city': 'Kochi', 'zip': '682001'})

    def delete(self, **vals):
        return self.api('/me/delete', {}, **vals)

    def refused(self, record):
        """It has to wait for this record, and nothing at all has happened."""
        response = self.url_open('/api/v1/me/delete', data='{}', headers={
            'Content-Type': 'application/json', 'Authorization': f'Bearer {self.token}'})
        self.env.invalidate_all()
        self.assertEqual(response.status_code, 400, response.text)
        self.assertIn(record.name, response.json()['error']['message'])
        self.assertTrue(self.customer.active)
        self.assertEqual((self.partner.name, self.partner.phone), ('Audit customer', '9811100001'))
        self.assertEqual(self.api('/me')['name'], 'Audit customer')

    def assertGone(self):
        self.assertFalse(self.customer.active)
        self.assertFalse(self.partner.active)
        self.assertNotIn('9811100001', self.customer.login)
        self.assertFalse(self.partner.phone or self.partner.email)
        self.assertFalse(self.partner.message_ids)
        self.assertEqual(self.api('/me', ok=False)[0], 401)

    # -------------------------------------------------------------- what goes
    def test_everything_goes_when_nothing_was_ever_bought(self):
        other = self.env['res.partner'].create({'name': 'Somebody else'})
        ads = self.env['icon.marketplace.listing'].create([{
            'name': name, 'partner_id': partner.id, 'phone': '9811100001', 'city': 'Kochi', 'price': 100,
            'image_ids': [Command.create({'image_1920': PIXEL})],
        } for name, partner in (('Mine', self.partner), ('Theirs', other))])
        photos = self.env['ir.attachment'].search([
            ('res_model', '=', 'icon.marketplace.image'), ('res_id', 'in', ads[0].image_ids.ids),
            ('res_field', '!=', False)])
        self.assertTrue(photos)
        thread = self.env['icon.marketplace.thread']
        chats = thread.create([
            {'listing_id': ads[0].id, 'buyer_id': other.id, 'seller_id': self.partner.id},
            {'listing_id': ads[1].id, 'buyer_id': self.partner.id, 'seller_id': other.id}])
        messages = self.env['icon.marketplace.message'].create([
            {'thread_id': chat.id, 'author_id': self.partner.id, 'recipient_id': other.id, 'body': 'Hello'}
            for chat in chats])
        rest = [
            self.env['icon.marketplace.favourite'].create({'listing_id': ads[1].id, 'partner_id': self.partner.id}),
            self.env['icon.marketplace.saved.search'].create({'name': 'Cheap', 'partner_id': self.partner.id}),
            self.env['icon.mobile.notification'].create({'title': 'Hello', 'partner_id': self.partner.id}),
            self.env['icon.stock.alert'].create({'product_id': self.product.id, 'partner_id': self.partner.id}),
            self.env['icon.mobile.token'].search([('user_id', '=', self.customer.id)])]
        home = self.env['res.partner'].create({
            'name': 'Audit home', 'parent_id': self.partner.id, 'type': 'delivery', 'street': 'Home street',
            'phone': '9811100009'})
        cancelled = self._request()
        cancelled.write({'phone': '9811100001', 'street': 'Test street', 'upi_id': 'audit@upi'})
        cancelled.action_cancel()

        self.assertTrue(self.delete())
        self.assertGone()
        self.assertEqual(self.partner.name, 'Deleted customer')
        self.assertFalse(self.partner.street or self.partner.city or self.partner.zip)
        self.assertEqual((home.active, home.name, home.street, home.phone), (False, 'Deleted customer', False, False))
        for records in (ads[0], photos, chats, messages, *rest):
            self.assertFalse(records.exists(), records)
        self.assertTrue(ads[1].exists().image_ids)
        self.assertEqual((other.active, other.name), (True, 'Somebody else'))
        self.assertFalse(cancelled.phone or cancelled.street or cancelled.upi_id)

        # Odoo removes the rows later. Nothing of ours may stand in the way.
        with self.enter_registry_test_mode():
            self.env.ref('base.ir_cron_res_users_deletion').method_direct_trigger()
        self.env.invalidate_all()
        self.assertFalse(self.customer.exists())

    def test_the_number_can_start_again(self):
        self.delete()
        user = self.env['res.users'].with_context(no_reset_password=True).create({
            'name': 'New', 'login': '9811100001', 'phone': '9811100001',
            'group_ids': [Command.set([self.env.ref('base.group_portal').id])]})
        self.assertNotEqual(user, self.customer)

    # ------------------------------------------------------------- what stays
    def test_a_delivered_order_is_kept_with_its_name(self):
        self._stock('100000000000031', qc_state='passed')
        order = self.checkout(payment_method='cod')
        self.refused(order)
        order.picking_ids.button_validate()
        self.assertEqual(order._icon_status(), 'delivered')
        said = order.with_user(self.customer).sudo().message_post(body='Thank you')
        self.assertIn('audit@example.com', said.email_from)
        self.assertTrue(self.delete())
        self.assertGone()
        self.assertEqual((self.partner.name, self.partner.street), ('Audit customer', 'Test street'))
        self.assertEqual((order.state, order.partner_id), ('sale', self.partner))
        self.assertFalse(said.email_from)

    def test_a_phone_we_paid_for_is_kept(self):
        order = self._inspected(self.users['staff'], payout_method='upi', upi_id='audit@upi')
        self.refused(order)
        order.action_create_purchase()
        self.refused(order)
        order.sudo().write({'payout_reference': 'UTR1'})
        order.action_mark_paid()
        self.assertTrue(self.delete())
        self.assertGone()
        self.assertEqual((order.state, order.imei, order.upi_id, self.partner.name),
                         ('paid', IMEI, 'audit@upi', 'Audit customer'))

    def test_a_collected_trade_in_does_not_block_for_ever(self):
        self._stock('100000000000032', qc_state='passed')
        order = self.checkout(payment_method='cod', exchange=self.exchange)
        trade_in = order.exchange_buyback_id
        self.refused(trade_in)
        trade_in.imei = IMEI
        trade_in.action_inspect()
        trade_in.action_create_purchase()
        self.refused(order)
        order.picking_ids.button_validate()
        self.assertTrue(self.delete())
        self.assertGone()
        self.assertEqual(self.partner.name, 'Audit customer')

    # ---------------------------------------------------------- when it waits
    def test_an_unpaid_order_is_cancelled_and_a_paid_one_waits(self):
        self._stock('100000000000033', '100000000000034', qc_state='passed')
        unpaid = self.checkout()
        paid = self.checkout()
        self.verify(paid, self.sheet(paid))
        self.refused(paid)
        self.assertNotEqual(unpaid.state, 'cancel', 'a refusal changes nothing')
        paid._action_cancel()
        self.assertGreater(paid._icon_refund_due(), 0)
        self.refused(paid)

    def test_only_an_unpaid_order(self):
        self._stock('100000000000035', qc_state='passed')
        order = self.checkout()
        self.assertTrue(self.delete())
        self.assertGone()
        self.assertEqual((order.state, self.partner.name), ('cancel', 'Deleted customer'))

    def test_a_repair_waits_until_it_is_done(self):
        repair = self.env['icon.repair.booking'].create({
            'partner_id': self.partner.id, 'model_id': self.model.id,
            'line_ids': [Command.create({
                'issue_id': self.env['icon.repair.issue'].create({'name': 'Audit issue'}).id, 'price': 500})]})
        self.refused(repair)
        repair.action_cancel()
        self.assertTrue(self.delete())
        self.assertGone()

    # ------------------------------------------------------------------- who
    def test_staff_cannot_be_deleted_from_the_app(self):
        self.api('/me/delete', {}, token=False, ok=False)
        staff = self.users['staff']
        token = self.env['icon.mobile.token'].issue(staff, 'customer')
        self.assertEqual(self.delete(token=token, ok=False)[0], 403)
        with self.assertRaises(AccessDenied):
            staff.sudo()._deactivate_portal_user()
        self.assertTrue(staff.active)
