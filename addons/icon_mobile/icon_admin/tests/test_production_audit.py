"""One test per finding of the December 2026 production audit.

Each of these reproduced a way to lose money, gain access or get stuck. They
live in icon_admin because it is the one module that sees all the others.
"""
import hashlib
import hmac
import json
import os
from unittest.mock import patch

from odoo import Command, fields
from odoo.exceptions import AccessError, UserError, ValidationError
from odoo.tests import HttpCase, TransactionCase, tagged
from odoo.tools import mute_logger

IMEI = '356938035643809'
SECRET = 'audit-secret'


class AuditCommon:

    @classmethod
    def _audit_setup(cls):
        env = cls.env
        cls.users = {}
        for key, xmlid in (('staff', 'icon_base.group_icon_user'), ('manager', 'icon_base.group_icon_manager'),
                           ('admin', 'icon_admin.group_icon_admin')):
            cls.users[key] = env['res.users'].create({
                'name': f'Audit {key}', 'login': f'audit_{key}', 'password': f'audit_{key}_pw',
                'group_ids': [Command.set([env.ref(xmlid).id])]})
        cls.customer = env['res.users'].with_context(no_reset_password=True).create({
            'name': 'Audit customer', 'login': '9811100001', 'phone': '9811100001',
            'group_ids': [Command.set([env.ref('base.group_portal').id])]})
        cls.partner = cls.customer.partner_id
        brand = env['icon.device.brand'].create({'name': 'Audit brand'})
        cls.model = env['icon.device.model'].create({
            'name': 'Audit phone', 'brand_id': brand.id, 'device_type': 'phone', 'is_published': True})
        cls.variant = env['icon.device.variant'].create({
            'model_id': cls.model.id, 'storage': '128 GB', 'buyback_base_price': 5000})
        cls.template = env['product.template'].create({
            'name': 'Audit store phone', 'phone_type': 'refurbished', 'device_model_id': cls.model.id,
            'list_price': 1000, 'is_published': True, 'sale_ok': True, 'taxes_id': [Command.clear()]})
        cls.product = cls.template.product_variant_id
        cls.options = env['icon.buyback.question'].search([
            ('device_type', 'in', (False, 'phone')), ('question_type', '=', 'single')]).mapped(
                lambda q: q.option_ids.sorted('deduction')[:1])

    @classmethod
    def _stock(cls, *names, **vals):
        lots = cls.env['stock.lot'].create([
            {'name': name, 'product_id': cls.product.id, 'company_id': cls.env.company.id, **vals} for name in names])
        for lot in lots:
            cls.env['stock.quant']._update_available_quantity(
                cls.product, cls.env.ref('stock.stock_location_stock'), 1, lot_id=lot)
        cls.env.flush_all()
        cls.product.invalidate_recordset()
        return lots

    def _request(self, user=None, **vals):
        order = self.env['icon.buyback.order'].create({
            'partner_id': self.partner.id, 'variant_id': self.variant.id,
            'pickup_date': fields.Date.today(), 'pickup_slot': '09_12', **vals})
        return order.with_user(user) if user else order

    def _inspected(self, user=None, **vals):
        order = self._request(user, **vals)
        order.action_schedule()
        order.imei = IMEI
        order.action_inspect()
        return order


@tagged('post_install', '-at_install')
class TestAuditBackOffice(AuditCommon, TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._audit_setup()

    # ---------------------------------------------------------------- access
    def test_settings_cannot_be_granted_however_it_is_spelled(self):
        system = self.env.ref('base.group_system').id
        staff = self.users['staff']
        Users = self.env(user=self.users['admin'])['res.users']
        for commands in ([(4, system, 0)], [[4, system, False]], [Command.link(system)],
                         [(4, system, 'x')], [Command.set([system])]):
            with self.assertRaises(AccessError, msg=str(commands)), self.env.cr.savepoint():
                Users.browse(staff.id).write({'group_ids': commands})
            with self.assertRaises(AccessError, msg=str(commands)), self.env.cr.savepoint():
                Users.browse(self.users['admin'].id).write({'group_ids': commands})
        with self.assertRaises(AccessError), self.env.cr.savepoint():
            Users.with_context(default_group_ids=[(4, system, 0)]).create({'name': 'x', 'login': 'audit_smuggled'})
        self.env.invalidate_all()
        self.assertFalse(staff.has_group('base.group_system'))

    def test_a_session_can_be_ended_but_not_taken_over(self):
        self.env['icon.mobile.token'].issue(self.customer, 'customer')
        session = self.env['icon.mobile.token'].search([('user_id', '=', self.customer.id)])
        for user in (self.users['manager'], self.users['admin']):
            mine = session.with_user(user)
            for vals in ({'user_id': self.env.ref('base.user_admin').id}, {'token_hash': 'known'},
                         {'app': 'staff'}, {'active': True}):
                with self.assertRaises(AccessError):
                    mine.write(vals)
            with self.assertRaises(AccessError):
                mine.read(['token_hash'])
        session.with_user(self.users['manager']).active = False
        self.assertFalse(session.active)

    def test_the_manager_can_open_the_dashboard_and_the_store(self):
        env = self.env(user=self.users['manager'])
        self.assertIn('money', env['icon.admin.dashboard'].get_dashboard_data())
        env['stock.move'].search([], limit=1)
        for user in (self.users['manager'], self.users['staff']):
            self.template.with_user(user).read(['qty_available', 'virtual_available'])

    # --------------------------------------------------------------- buyback
    def test_staff_can_buy_and_pay_for_a_device_and_it_is_booked(self):
        self.env['account.journal'].search([('type', '=', 'bank')], limit=1) or self.skipTest('no bank journal')
        for key in ('staff', 'manager'):
            order = self._inspected(self.users[key], imei=False)
            order.action_create_purchase()
            self.assertEqual(order.state, 'purchased')
            order.payout_reference = 'UTR-1'
            order.action_mark_paid()
            self.assertEqual(order.state, 'paid')
            bill = order.sudo().purchase_id.invoice_ids
            self.assertEqual((bill.state, bill.amount_total), ('posted', order.final_price))
            self.assertIn(bill.payment_state, ('paid', 'in_payment'))

    def test_the_workflow_cannot_be_skipped(self):
        order = self._request()
        for key in ('staff', 'manager', 'admin'):
            mine = order.with_user(self.users[key])
            for vals in ({'state': 'paid'}, {'quoted_price': 99999}, {'purchase_id': False}):
                with self.assertRaises(AccessError):
                    mine.write(vals)
            with self.assertRaises(UserError):
                mine.write({'final_price': 99999})
            with self.assertRaises(AccessError):
                mine.copy({'state': 'paid'})
        inspected = self._inspected()
        with self.assertRaises(AccessError):
            inspected.with_user(self.users['staff']).final_price = 1
        inspected.with_user(self.users['manager']).final_price = 1234
        self.assertEqual(inspected.final_price, 1234)
        inspected.action_create_purchase()
        with self.assertRaises(UserError):
            inspected.with_user(self.users['manager']).final_price = 1
        with self.assertRaises(UserError):
            inspected.with_user(self.users['manager']).imei = IMEI[::-1]
        with self.assertRaises(UserError):
            inspected.with_user(self.users['manager']).unlink()

    def test_a_received_device_must_be_returned_before_cancelling(self):
        order = self._inspected()
        order.action_create_purchase()
        order.purchase_id.picking_ids.button_validate()
        with self.assertRaises(UserError):
            order.action_cancel()
        self.assertEqual(order.state, 'purchased')

    def test_a_reopened_request_starts_clean(self):
        order = self._inspected(self.users['staff'])
        order.action_cancel()
        order.action_reset()
        self.assertEqual((order.state, order.final_price, order.imei), ('new', 0.0, False))

    # ---------------------------------------------------------------- repair
    def _repair(self):
        issue = self.env['icon.repair.issue'].create({'name': 'Audit issue'})
        return self.env['icon.repair.booking'].create({
            'partner_id': self.partner.id, 'model_id': self.model.id, 'booking_date': fields.Date.today(),
            'line_ids': [Command.create({'issue_id': issue.id, 'price': 500})]})

    def test_the_manager_can_quote_and_cancelling_takes_the_quote_along(self):
        booking = self._repair().with_user(self.users['manager'])
        booking.action_create_sale_order()
        booking.action_create_repair_order()
        order, repair = booking.sudo().sale_order_id, booking.sudo().repair_order_id
        order.action_confirm()
        booking.action_cancel()
        self.assertEqual((booking.state, order.state, repair.state), ('cancel', 'cancel', 'cancel'))

    def test_the_repair_status_moves_through_its_buttons(self):
        booking = self._repair().with_user(self.users['staff'])
        with self.assertRaises(AccessError):
            booking.state = 'done'
        booking.action_confirm()
        booking.action_start()
        with self.assertRaises(UserError):
            booking.model_id = self.model.copy({'name': 'Other'})
        booking.action_ready()
        booking.action_done()
        self.assertEqual(booking.state, 'done')
        self.assertTrue(booking.done_date)
        with self.assertRaises(UserError):
            booking.with_user(self.users['manager']).unlink()

    # -------------------------------------------------------------------- QC
    def test_a_failed_unit_leaves_the_shelf_and_can_come_back(self):
        lot = self._stock('100000000000011')
        self.assertEqual(self.product.free_qty, 1)
        lot.with_user(self.users['manager']).action_qc_fail()
        self.product.invalidate_recordset()
        self.assertEqual(self.product.free_qty, 0)
        order = self.env['sale.order'].create({
            'partner_id': self.partner.id, 'client_order_ref': 'iCON App',
            'order_line': [Command.create({'product_id': self.product.id})]})
        with self.assertRaises(UserError):
            order.action_confirm()
        lot.write({'qc_state': 'passed'})
        self.product.invalidate_recordset()
        self.assertEqual(self.product.free_qty, 1)

    def test_a_unit_that_failed_before_it_arrived_goes_on_hold(self):
        lot = self.env['stock.lot'].create({
            'name': '100000000000014', 'product_id': self.product.id, 'company_id': self.env.company.id,
            'qc_state': 'failed'})
        self.env['stock.quant'].with_context(inventory_mode=True).create({
            'product_id': self.product.id, 'lot_id': lot.id, 'inventory_quantity': 1,
            'location_id': self.env.ref('stock.stock_location_stock').id}).action_apply_inventory()
        self.product.invalidate_recordset()
        self.assertEqual(self.product.free_qty, 0)

    def test_prices_cannot_be_negative(self):
        with self.assertRaises(ValidationError):
            self.variant.buyback_base_price = -1

    def test_a_failed_unit_is_taken_off_the_order_that_had_it(self):
        lot = self._stock('100000000000012')
        order = self.env['sale.order'].create({
            'partner_id': self.partner.id, 'order_line': [Command.create({'product_id': self.product.id})]})
        order.action_confirm()
        self.assertEqual(order.picking_ids.move_line_ids.lot_id, lot)
        lot.action_qc_fail()
        self.assertFalse(order.picking_ids.move_line_ids.lot_id)

    def test_an_unchecked_unit_is_not_shipped(self):
        lot = self._stock('100000000000013')
        order = self.env['sale.order'].create({
            'partner_id': self.partner.id, 'order_line': [Command.create({'product_id': self.product.id})]})
        order.action_confirm()
        with self.assertRaises(UserError):
            order.picking_ids.button_validate()
        lot.write({'qc_state': 'passed'})
        order.picking_ids.button_validate()
        self.assertEqual(order.picking_ids.state, 'done')


class AuditApiCase(AuditCommon, HttpCase):
    """The app's own calls, with somebody else playing Razorpay."""

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls._audit_setup()
        cls.provider = cls.env['payment.provider'].search([('code', '=', 'razorpay')], limit=1)
        cls.provider.write({'razorpay_key_id': 'rzp_test_audit', 'razorpay_key_secret': SECRET,
                            'razorpay_webhook_secret': SECRET, 'state': 'test'})
        cls.token = cls.env['icon.mobile.token'].issue(cls.customer, 'customer')

    def setUp(self):
        super().setUp()
        self.razorpay = {}   # path -> answer
        self.calls = []
        test = self

        def fake_call(self, method, path, key_id, key_secret, **kwargs):
            test.calls.append((method, path))
            if path == '/orders':
                return {'id': f'order_{len(test.calls)}'}
            if path in test.razorpay:
                return test.razorpay[path]
            raise UserError('unreachable')
        self.startPatcher(patch.object(type(self.env['icon.razorpay']), '_call', fake_call))

    def api(self, path, body=None, token=None, ok=True):
        headers = {'Content-Type': 'application/json'}
        if token is not False:
            headers['Authorization'] = f'Bearer {token or self.token}'
        response = self.url_open('/api/v1' + path, data=None if body is None else json.dumps(body), headers=headers)
        answer = response.json()
        self.env.invalidate_all()
        if ok:
            self.assertTrue(answer['ok'], answer)
            return answer['data']
        self.assertFalse(answer['ok'], answer)
        return response.status_code, answer['error']['code']

    def checkout(self, ok=True, **vals):
        answer = self.api('/shop/orders', {
            'lines': [{'product_id': self.product.id, 'qty': 1}], 'payment_method': 'online',
            'street': 'Test street', 'city': 'Kochi', 'zip': '682001', **vals}, ok=ok)
        return self.env['sale.order'].browse(answer['id']) if ok else answer

    def sheet(self, order):
        return self.api(f'/shop/orders/{order.id}/razorpay', {})['razorpay_order_id']

    def verify(self, order, rzp_order, payment='pay_1', ok=True):
        signature = hmac.new(SECRET.encode(), f'{rzp_order}|{payment}'.encode(), hashlib.sha256).hexdigest()
        return self.api(f'/shop/orders/{order.id}/razorpay/verify', {
            'razorpay_order_id': rzp_order, 'razorpay_payment_id': payment, 'razorpay_signature': signature}, ok=ok)

    @property
    def exchange(self):
        return {'variant_id': self.variant.id, 'option_ids': self.options.ids}


@tagged('post_install', '-at_install')
class TestAuditApi(AuditApiCase):

    # -------------------------------------------------------------- exchange
    def test_cancelling_the_trade_in_takes_the_credit_back(self):
        self._stock('100000000000021', qc_state='passed')
        order = self.checkout(exchange=self.exchange)
        self.assertEqual((order.state, order.amount_total), ('sale', 0.0))
        with self.assertRaises(UserError):
            order.picking_ids.button_validate()   # not before the trade-in is in our hands
        self.api(f'/sell/requests/{order.exchange_buyback_id.id}/cancel', {})
        self.assertEqual((order.state, order.amount_total, order.exchange_credit), ('draft', 1000.0, 0.0))
        self.assertEqual(self.product.free_qty, 1)
        # And the customer can still buy it, for money.
        self.verify(order, self.sheet(order))
        self.assertEqual(order.state, 'sale')

    def test_a_collected_trade_in_pays_for_the_phone(self):
        self._stock('100000000000022', qc_state='passed')
        order = self.checkout(exchange=self.exchange)
        trade_in = order.exchange_buyback_id.with_user(self.users['staff'])
        trade_in.imei = IMEI
        trade_in.action_schedule() if trade_in.pickup_date else None
        trade_in.action_inspect()
        trade_in.action_create_purchase()
        order.picking_ids.button_validate()
        self.assertEqual(order.picking_ids.state, 'done')
        with self.assertRaises(UserError):
            trade_in.action_cancel()

    def test_the_credit_follows_the_inspection(self):
        self._stock('100000000000023', qc_state='passed')
        order = self.checkout(payment_method='cod', exchange=self.exchange)
        trade_in = order.exchange_buyback_id
        trade_in.imei = IMEI
        trade_in.action_inspect()
        trade_in.with_user(self.users['manager']).final_price = 300
        trade_in.action_create_purchase()
        self.assertEqual((order.state, order.exchange_credit, order.amount_total), ('sale', 300, 700))

    def test_cancelling_the_order_cancels_the_trade_in(self):
        self._stock('100000000000024')
        order = self.checkout(payment_method='cod', exchange=self.exchange)
        order._action_cancel()
        self.assertEqual(order.exchange_buyback_id.state, 'cancel')

    # ----------------------------------------------------------------- login
    def test_codes_are_not_shown_unless_the_server_is_a_test_server(self):
        self.env['ir.config_parameter'].set_param('icon_mobile_api.otp_test_mode', '1')
        self.env['ir.config_parameter'].set_param('icon_mobile_api.sms_login', '1')
        self.env['ir.config_parameter'].set_param('icon_mobile_api.sms_provider', 'test')
        with patch.dict(os.environ, {'ICON_OTP_TEST_MODE': ''}), \
                mute_logger('odoo.addons.icon_mobile_api.models.icon_mobile_otp'):
            self.assertEqual(self.api('/auth/otp/request', {'phone': '9811100002'}, token=False, ok=False)[0], 400)
        with patch.dict(os.environ, {'ICON_OTP_TEST_MODE': '1'}):
            self.assertTrue(self.api('/auth/otp/request', {'phone': '9811100002'}, token=False)['dev_code'])
            self.env['ir.config_parameter'].set_param('icon_mobile_api.otp_test_mode', '0')
            self.assertFalse(self.env['icon.mobile.otp']._is_test_mode())

    def test_codes_are_limited_per_number_and_per_connection(self):
        self.env['ir.config_parameter'].set_param('icon_mobile_api.otp_test_mode', '1')
        self.env['ir.config_parameter'].set_param('icon_mobile_api.sms_login', '1')
        self.env['ir.config_parameter'].set_param('icon_mobile_api.otp_ip_hourly_limit', '8')
        with patch.dict(os.environ, {'ICON_OTP_TEST_MODE': '1'}):
            results = []
            for i in range(10):
                answer = self.url_open('/api/v1/auth/otp/request', headers={'Content-Type': 'application/json'},
                                       data=json.dumps({'phone': f'98111001{i:02d}'})).json()
                results.append(answer['ok'])
            self.assertEqual(results, [True] * 8 + [False] * 2)
            Otp = self.env['icon.mobile.otp']
            with patch('odoo.addons.icon_mobile_api.models.icon_mobile_otp.OTP_RESEND_SECONDS', -1):
                for _i in range(5):
                    Otp.request_otp('9811100050')
                with self.assertRaises(UserError):
                    Otp.request_otp('9811100050')

    # -------------------------------------------------------------- payments
    def _webhook(self, order_ref, payment='pay_w', **vals):
        currency = self.env['payment.transaction'].search(
            [('icon_razorpay_order_id', '=', order_ref)]).currency_id.name
        entity = {'id': payment, 'status': 'captured', 'amount': 100000, 'currency': currency, 'order_id': order_ref,
                  'method': 'upi', 'notes': [], **vals}
        body = json.dumps({'event': 'payment.captured', 'payload': {'payment': {'entity': entity}}})
        signature = hmac.new(SECRET.encode(), body.encode(), hashlib.sha256).hexdigest()
        return self.url_open('/payment/razorpay/webhook', data=body, headers={
            'Content-Type': 'application/json', 'X-Razorpay-Signature': signature})

    def test_the_webhook_settles_a_payment_the_app_never_reported(self):
        self._stock('100000000000031')
        order = self.checkout()
        rzp_order = self.sheet(order)
        self.api(f'/shop/orders/{order.id}/razorpay/cancel', {'razorpay_order_id': rzp_order})
        self.assertEqual(order.transaction_ids.state, 'cancel')
        with mute_logger('odoo.addons.icon_mobile_api.models.payment_transaction'):
            self._webhook(rzp_order, amount=100)
        self.env.invalidate_all()
        self.assertEqual(order.transaction_ids.state, 'cancel')   # a rupee does not buy the phone
        self.assertEqual(self._webhook(rzp_order).status_code, 200)
        self.env.invalidate_all()
        self.assertEqual(order.transaction_ids.state, 'done')
        order.transaction_ids._post_process()
        self.assertEqual(order.state, 'sale')

    @mute_logger('odoo.addons.payment_razorpay.controllers.main')
    def test_the_webhook_still_needs_its_signature(self):
        self._stock('100000000000032')
        order = self.checkout()
        rzp_order = self.sheet(order)
        with patch(f'{__name__}.SECRET', 'guessed'):
            self.assertEqual(self._webhook(rzp_order).status_code, 403)
        self.env.invalidate_all()
        self.assertEqual(order.transaction_ids.state, 'pending')

    def test_the_cron_finds_a_payment_nobody_reported(self):
        self._stock('100000000000033')
        order = self.checkout()
        rzp_order = self.sheet(order)
        currency = order.currency_id.name
        self.razorpay[f'/orders/{rzp_order}/payments'] = {'items': [
            {'id': 'pay_f', 'status': 'failed', 'order_id': rzp_order, 'amount': 100000, 'currency': currency},
            {'id': 'pay_c', 'status': 'captured', 'order_id': rzp_order, 'amount': 100000, 'currency': currency,
             'method': 'upi'}]}
        tx = order.transaction_ids
        tx._icon_reconcile()
        self.assertEqual((tx.state, tx.provider_reference), ('done', 'pay_c'))
        self.env['payment.transaction']._icon_cron_reconcile_razorpay()
        self.assertTrue(tx.is_post_processed)
        self.assertEqual(order.state, 'sale')

    def test_a_signature_for_another_payment_confirms_nothing(self):
        self._stock('100000000000034', '100000000000035')
        first, second = self.checkout(), self.checkout()
        paid = self.sheet(first)
        self.sheet(second)
        self.verify(first, paid)
        self.assertEqual(first.state, 'sale')
        self.verify(second, paid, ok=False)                      # the other order's payment
        self.verify(second, 'order_from_the_website', ok=False)  # a payment this app never opened
        self.assertEqual(second.state, 'draft')

    def test_a_payment_that_is_too_small_or_not_taken_confirms_nothing(self):
        self._stock('100000000000036')
        order = self.checkout()
        rzp_order = self.sheet(order)
        payment = {'id': 'pay_1', 'order_id': rzp_order, 'amount': 100, 'currency': 'INR', 'status': 'captured'}
        self.razorpay['/payments/pay_1'] = payment
        with mute_logger('odoo.addons.icon_mobile_api.models.icon_razorpay'):
            self.verify(order, rzp_order, ok=False)
        payment.update(amount=100000, status='failed')
        self.verify(order, rzp_order, ok=False)
        self.assertEqual(order.state, 'draft')
        payment['status'] = 'authorized'
        self.razorpay['/payments/pay_1/capture'] = dict(payment, status='captured')
        self.verify(order, rzp_order)
        self.assertIn(('POST', '/payments/pay_1/capture'), self.calls)
        self.assertEqual(order.state, 'sale')

    def test_a_phone_sold_while_paying_reaches_a_person(self):
        self._stock('100000000000037')
        order = self.checkout()
        rzp_order = self.sheet(order)
        self.checkout(payment_method='cod')
        self.assertEqual(self.product.free_qty, 0)
        late = self.env['sale.order'].create({
            'partner_id': self.partner.id, 'client_order_ref': 'iCON App', 'require_payment': True,
            'order_line': [Command.create({'product_id': self.product.id})]})
        self.assertEqual(self.api(f'/shop/orders/{late.id}/razorpay', {}, ok=False), (400, 'out_of_stock'))
        self.verify(order, rzp_order)
        self.assertEqual(order.state, 'sale')
        self.assertTrue(order.transaction_ids.is_post_processed)
        self.assertTrue(order.icon_needs_attention)
        self.assertTrue(order.activity_ids)
        pending = self.env(user=self.users['manager'])['icon.admin.dashboard'].get_dashboard_data()['pending']
        self.assertIn('orders_attention', str(pending))

    @mute_logger('odoo.addons.icon_mobile_api.models.icon_exchange')
    def test_a_mail_that_cannot_be_made_does_not_undo_a_payment(self):
        self._stock('100000000000038')
        order = self.checkout()
        rzp_order = self.sheet(order)

        def no_pdf(*args, **kwargs):
            raise UserError('Unable to find Wkhtmltopdf on this system.')
        with patch.object(type(self.env['ir.actions.report']), '_render_qweb_pdf', no_pdf):
            self.verify(order, rzp_order)
        self.assertEqual(order.state, 'sale')
        self.assertTrue(order.transaction_ids.is_post_processed)

    def test_an_unpaid_online_order_is_not_delivered(self):
        self._stock('100000000000039', qc_state='passed')
        order = self.checkout()
        order.action_confirm()
        with self.assertRaises(UserError):
            order.picking_ids.button_validate()

    # ------------------------------------------------------------- bad input
    def test_bad_input_is_refused_politely(self):
        staff = self.env['icon.mobile.token'].issue(self.users['staff'], 'staff')
        for path, body, token in (
            ('/shop/orders', {'lines': 'abc'}, None), ('/shop/orders', {'lines': [1]}, None),
            ('/me', {'name': {'a': 1}}, None), ('/auth/otp/verify', {'phone': '9811100001', 'code': ['x']}, False),
            ('/sell/quote', {'variant_id': '9' * 21, 'option_ids': {'a': 1}}, None),
            ('/staff/jobs?date=garbage', None, staff),
        ):
            status, _code = self.api(path, body, token=token, ok=False)
            self.assertIn(status, (400, 404), path)
        for path in ('/models?limit=-5', '/models?offset=' + '9' * 20, '/shop/home?limit=-1',
                     '/shop/products?page=' + '9' * 14, '/models?brand_id=' + '9' * 20):
            self.api(path)

    def test_the_pickup_agent_can_finish_the_job_in_the_app(self):
        staff = self.env['icon.mobile.token'].issue(self.users['staff'], 'staff')
        order = self._request(upi_id='a.b@okbank')
        self.api(f'/staff/pickups/{order.id}/assign', {}, staff)
        self.api(f'/staff/pickups/{order.id}/inspection', {'imei': IMEI}, staff)
        self.api(f'/staff/pickups/{order.id}/confirm', {}, staff)
        self.api(f'/staff/pickups/{order.id}/purchase', {}, staff)
        self.api(f'/staff/pickups/{order.id}/paid', {'payout_reference': 'UTR-2'}, staff)
        self.assertEqual(order.state, 'paid')
