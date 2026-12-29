"""The way of a store order, as the staff press it and as the customer reads it."""
from unittest.mock import patch

from odoo.exceptions import UserError
from odoo.tests import Form, tagged
from odoo.tools import mute_logger

from .test_production_audit import SECRET, AuditApiCase


@tagged('post_install', '-at_install')
class TestOrderSteps(AuditApiCase):

    def setUp(self):
        super().setUp()
        self._stock('100000000000071', '100000000000072', qc_state='passed')

    def seen(self, order):
        """What the app gets for the order."""
        answer = self.api(f'/shop/orders/{order.id}')
        return answer['stage'], answer['state'], answer['state_label'], answer['payment_status']

    def messages(self):
        """The titles this customer was sent, oldest first."""
        return self.env['icon.mobile.notification'].search(
            [('partner_id', '=', self.partner.id)], order='id').mapped('title')

    def as_manager(self, order):
        return order.with_user(self.users['manager'])

    def ship(self, record, courier='BlueDart', number='BD 1001'):
        """The dialog behind the Shipped button of an order or a delivery."""
        dialog = Form(self.env['icon.order.ship'].with_user(self.users['manager']).with_context(
            active_model=record._name, active_id=record.id, active_ids=record.ids))
        dialog.courier = courier
        dialog.tracking_number = number
        return dialog.save().action_ship()

    def way(self, order):
        return [step['key'] for step in self.api(f'/shop/orders/{order.id}')['steps']]

    def paid_order(self):
        order = self.checkout()
        self.verify(order, self.sheet(order))
        return order

    # ---------------------------------------------------------------- the way
    def test_every_step_reaches_the_app_and_the_customer(self):
        order = self.checkout(payment_method='cod')
        self.assertEqual(self.seen(order), ('confirmed', 'sale', 'Confirmed', 'cod'))
        manager = self.as_manager(order)
        manager.action_icon_packed()
        self.assertEqual(self.seen(order), ('packed', 'sale', 'Packed', 'cod'))
        manager.action_icon_out_for_delivery()
        self.assertEqual(self.seen(order), ('out_for_delivery', 'sale', 'Out for delivery', 'cod'))
        manager.action_icon_delivered()
        self.assertEqual(order.picking_ids.state, 'done')
        self.assertEqual(self.seen(order), ('delivered', 'done', 'Delivered', 'cod'))
        self.assertEqual(self.messages(), [
            'Order confirmed', 'Order packed', 'Out for delivery', 'Order delivered'])
        with self.assertRaises(UserError):
            manager.action_icon_packed()

    def test_a_courier_takes_the_phone(self):
        order = self.checkout(payment_method='cod')
        manager = self.as_manager(order)
        whole_way = ['confirmed', 'packed', 'shipped', 'out_for_delivery', 'delivered']
        self.assertEqual(self.way(order), whole_way)
        self.assertEqual(self.api(f'/shop/orders/{order.id}')['shipments'], [])
        manager.action_icon_packed()
        self.ship(order)
        self.assertEqual(self.seen(order), ('shipped', 'sale', 'Shipped', 'cod'))
        answer = self.api(f'/shop/orders/{order.id}')
        self.assertEqual(answer['shipments'], [{'courier': 'BlueDart', 'tracking_number': 'BD 1001'}])
        self.assertEqual([step['label'] for step in answer['steps']], [
            'Order confirmed', 'Packed', 'Shipped', 'Out for delivery', 'Delivered'])
        note = self.env['icon.mobile.notification'].search([('partner_id', '=', self.partner.id)], limit=1)
        self.assertEqual(note.title, 'Order shipped')
        self.assertIn('BlueDart. Tracking number: BD 1001', note.body)
        manager.action_icon_out_for_delivery()
        manager.action_icon_delivered()
        self.assertEqual(self.way(order), whole_way)
        self.assertEqual(self.messages(), [
            'Order confirmed', 'Order packed', 'Order shipped', 'Out for delivery', 'Order delivered'])

    def test_a_parcel_can_be_shipped_without_a_number(self):
        order = self.checkout(payment_method='cod')
        self.as_manager(order).action_icon_packed()
        self.ship(order.picking_ids, number=False)
        self.assertEqual(self.api(f'/shop/orders/{order.id}')['shipments'], [
            {'courier': 'BlueDart', 'tracking_number': None}])
        note = self.env['icon.mobile.notification'].search([('partner_id', '=', self.partner.id)], limit=1)
        self.assertNotIn('racking', note.body)
        # The next parcel usually goes with the same courier.
        self.assertEqual(self.env['icon.order.ship'].with_user(self.users['manager']).new().courier, 'BlueDart')

    def test_our_own_staff_ship_nothing(self):
        order = self.checkout(payment_method='cod')
        self.as_manager(order).action_icon_packed()
        self.assertIn('shipped', self.way(order))
        self.as_manager(order).action_icon_out_for_delivery()
        self.assertEqual(self.way(order), ['confirmed', 'packed', 'out_for_delivery', 'delivered'])
        self.as_manager(order).action_icon_delivered()
        self.assertNotIn('shipped', self.way(order))

    def test_a_shipped_parcel_that_is_still_here_forgets_its_courier(self):
        order = self.checkout(payment_method='cod')
        manager = self.as_manager(order)
        manager.action_icon_packed()
        self.ship(order)
        manager.action_icon_out_for_delivery()
        manager.action_icon_step_back()
        self.assertEqual(order.icon_app_status, 'shipped')
        manager.action_icon_step_back()
        self.assertEqual(order.icon_app_status, 'packed')
        self.assertFalse(order.picking_ids.icon_courier or order.picking_ids.carrier_tracking_ref)

    def test_an_unpaid_order_is_not_shipped(self):
        order = self.checkout()
        self.as_manager(order).action_confirm()
        self.as_manager(order).action_icon_packed()
        with self.assertRaises(UserError):
            self.ship(order)
        self.assertEqual(order.icon_app_status, 'packed')

    def test_the_message_opens_the_order_and_asks_for_the_cash(self):
        order = self.checkout(payment_method='cod')
        self.as_manager(order).action_icon_packed()
        self.as_manager(order).action_icon_out_for_delivery()
        note = self.env['icon.mobile.notification'].search([('partner_id', '=', self.partner.id)], limit=1)
        self.assertEqual((note.res_model, note.res_id), ('sale.order', order.id))
        self.assertIn(order.currency_id.format(order.amount_total), note.body)

    def test_the_steps_can_be_skipped_and_taken_back(self):
        order = self.checkout(payment_method='cod')
        manager = self.as_manager(order)
        manager.action_icon_packed()
        manager.action_icon_out_for_delivery()
        manager.action_icon_step_back()
        self.assertEqual(order.icon_app_status, 'packed')
        manager.action_icon_step_back()
        self.assertEqual(order.icon_app_status, 'confirmed')
        self.assertEqual(self.messages(), ['Order confirmed', 'Order packed', 'Out for delivery'])
        order.picking_ids.with_user(self.users['manager']).button_validate()
        self.assertEqual(order.icon_app_status, 'delivered')

    def test_an_order_without_its_phone_cannot_be_packed(self):
        order = self.checkout(payment_method='cod')
        order.picking_ids.do_unreserve()
        with self.assertRaises(UserError):
            self.as_manager(order).action_icon_packed()

    def test_a_refurbished_phone_leaves_only_after_its_check(self):
        order = self.checkout(payment_method='cod')
        order.picking_ids.move_line_ids.lot_id.qc_state = 'pending'
        self.as_manager(order).action_icon_packed()
        with self.assertRaises(UserError):
            self.as_manager(order).action_icon_out_for_delivery()
        self.assertEqual(order.icon_app_status, 'packed')

    def test_two_parcels_are_as_far_as_the_last(self):
        order = self.checkout(payment_method='cod', lines=[{'product_id': self.product.id, 'qty': 2}])
        first = order.picking_ids
        first.move_ids.write({'quantity': 1, 'picked': True})
        first.with_context(cancel_backorder=False)._action_done()
        second = order.picking_ids - first
        self.assertEqual(self.seen(order)[0], 'confirmed')
        self.assertEqual(second.state, 'assigned')
        self.as_manager(order).action_icon_packed()
        self.assertEqual(self.seen(order)[0], 'packed')
        self.ship(order)
        self.assertEqual(self.seen(order)[0], 'shipped')

    def test_the_pages_show_the_next_step(self):
        order = self.checkout(payment_method='cod')
        arch = self.env['sale.order'].with_user(self.users['manager']).get_view(
            self.env.ref('sale.view_order_form').id, 'form')['arch']
        for button in ('action_icon_packed', 'action_icon_out_for_delivery', 'action_icon_delivered'):
            self.assertIn(button, arch)
        with Form(self.as_manager(order)) as form:
            self.assertEqual(form.icon_app_status, 'confirmed')
        with Form(order.picking_ids.with_user(self.users['manager'])) as form:
            self.assertTrue(form.icon_is_store_delivery)
        action = self.env.ref('icon_admin.action_icon_admin_customer_order')
        Order = self.env['sale.order'].with_user(self.users['manager'])
        self.assertIn('icon_app_status', Order.get_view(action.view_id.id, 'list')['arch'])
        to_pack = [('state', '=', 'sale'), ('picking_ids', 'any', [
            ('picking_type_code', '=', 'outgoing'), ('state', '=', 'assigned'), ('icon_stage', '=', False)])]
        self.assertIn(order, Order.search(to_pack))
        self.as_manager(order).action_icon_packed()
        self.assertNotIn(order, Order.search(to_pack))

    # ----------------------------------------------------------------- money
    def test_a_paid_order_says_so(self):
        order = self.checkout()
        self.assertEqual(self.seen(order), ('awaiting_payment', 'awaiting_payment', 'Awaiting payment', 'pending'))
        self.assertEqual(self.messages(), [])
        self.verify(order, self.sheet(order))
        self.assertEqual(self.seen(order), ('confirmed', 'sale', 'Confirmed', 'paid'))
        self.assertEqual(self.messages(), ['Order confirmed'])
        note = self.env['icon.mobile.notification'].search([('partner_id', '=', self.partner.id)], limit=1)
        self.assertIn('received your payment', note.body)

    def test_a_payment_that_waits_for_odoo_is_not_a_quotation(self):
        order = self.checkout()
        self.sheet(order)
        order.transaction_ids._set_done()
        self.assertEqual(self.seen(order), ('paid', 'sale', 'Payment received', 'paid'))

    def test_an_order_confirmed_before_it_was_paid_can_still_be_paid(self):
        order = self.checkout()
        self.as_manager(order).action_confirm()
        self.assertEqual(self.seen(order), ('confirmed', 'sale', 'Confirmed', 'pending'))
        self.assertTrue(self.api(f'/shop/orders/{order.id}')['can_pay'])
        self.as_manager(order).action_icon_packed()
        with self.assertRaises(UserError):
            self.as_manager(order).action_icon_out_for_delivery()
        # Its own phone is kept for it, and is not "out of stock" for that.
        self.product.invalidate_recordset()
        self.checkout(payment_method='cod')
        self.assertEqual(self.product.free_qty, 0)
        invoice = order._create_invoices()
        invoice.action_post()
        self.assertEqual(invoice.payment_state, 'not_paid')
        self.verify(order, self.sheet(order))
        self.assertEqual(self.seen(order), ('packed', 'sale', 'Packed', 'paid'))
        self.assertFalse(self.api(f'/shop/orders/{order.id}')['can_pay'])
        self.assertIn('Payment received', self.messages())
        self.assertIn(invoice.payment_state, ('paid', 'in_payment'))
        self.assertEqual(self.api(f'/shop/orders/{order.id}/razorpay', {}, ok=False)[0], 400)
        self.as_manager(order).action_icon_out_for_delivery()
        self.assertEqual(order.icon_app_status, 'out_for_delivery')

    def test_an_old_phone_that_pays_for_everything_is_not_cash(self):
        order = self.checkout(exchange=self.exchange)
        self.assertEqual(order.amount_total, 0)
        self.assertEqual(self.seen(order), ('confirmed', 'sale', 'Confirmed', 'paid'))
        self.assertFalse(self.api(f'/shop/orders/{order.id}')['can_pay'])

    # ------------------------------------------- an old phone that was refused
    def refused_exchange(self):
        """An order that was part phone, part money, whose phone was refused."""
        self.template.list_price = 10000
        order = self.checkout(exchange=self.exchange)
        credit = order.exchange_credit
        self.assertTrue(0 < credit < 10000)
        self.verify(order, self.sheet(order))
        self.assertEqual((order.state, self.seen(order)[3]), ('sale', 'paid'))
        self.as_manager(order).action_icon_packed()
        order.exchange_buyback_id.action_cancel()
        self.assertEqual((order.state, order.amount_total, order.exchange_credit), ('sale', 10000.0, 0.0))
        return order, credit

    def test_the_difference_of_a_refused_phone_can_be_paid_in_the_app(self):
        order, credit = self.refused_exchange()
        self.assertEqual(self.seen(order)[3], 'pending')
        self.assertTrue(order.icon_needs_attention)
        with self.assertRaisesRegex(UserError, order.exchange_buyback_id.name):   # it says why
            self.ship(order)
        answer = self.api(f'/shop/orders/{order.id}')
        self.assertEqual((answer['can_pay'], answer['amount_due']), (True, credit))
        sheet = self.api(f'/shop/orders/{order.id}/razorpay', {})
        self.assertEqual(sheet['amount'], round(credit * 100))   # the difference, not the whole phone again
        self.verify(order, sheet['razorpay_order_id'], payment='pay_2')
        self.assertEqual(order.amount_paid, 10000)
        answer = self.api(f'/shop/orders/{order.id}')
        self.assertEqual((answer['payment_status'], answer['can_pay'], answer['amount_due']), ('paid', False, 0))
        self.assertFalse(order.icon_needs_attention)
        self.assertFalse(order.activity_ids)
        self.assertEqual(self.api(f'/shop/orders/{order.id}/razorpay', {}, ok=False)[0], 400)
        self.ship(order)
        self.assertEqual(order.icon_app_status, 'shipped')

    def test_the_difference_is_counted_once_without_a_payment_provider(self):
        self.provider.state = 'disabled'
        params = self.env['ir.config_parameter']
        params.set_param('icon_mobile_api.razorpay_key_id', 'rzp_test_audit')
        params.set_param('icon_mobile_api.razorpay_key_secret', SECRET)
        order, credit = self.refused_exchange()
        self.assertFalse(order.transaction_ids)
        self.assertEqual(order.icon_app_paid_amount, 10000 - credit)
        rzp_order = self.sheet(order)
        for _again in range(2):   # the app asks again when the answer got lost
            self.verify(order, rzp_order, payment='pay_2')
            self.assertEqual(order.icon_app_paid_amount, 10000)
        self.assertFalse(order.icon_needs_attention)
        self.ship(order)

    # ------------------------------------------------------ cancelled, returned
    def test_cancelling_a_paid_order_reminds_of_the_refund(self):
        order = self.paid_order()
        self.as_manager(order).action_cancel()
        self.assertIn('refund', order.icon_needs_attention)
        self.assertTrue(order.activity_ids)
        answer = self.api(f'/shop/orders/{order.id}')
        self.assertEqual((answer['stage'], answer['state'], answer['refund_due']), ('cancelled', 'cancel', 1000.0))
        note = self.env['icon.mobile.notification'].search([('partner_id', '=', self.partner.id)], limit=1)
        self.assertEqual(note.title, 'Order cancelled')
        self.assertIn('will be refunded', note.body)

    def test_cancelling_an_unpaid_order_asks_for_no_refund(self):
        order = self.checkout(payment_method='cod')
        self.as_manager(order).action_cancel()
        self.assertFalse(order.icon_needs_attention)
        self.assertEqual(self.api(f'/shop/orders/{order.id}')['refund_due'], 0)
        self.assertEqual(self.messages(), ['Order confirmed', 'Order cancelled'])

    def test_a_cancelled_order_stays_in_the_list(self):
        order = self.checkout(payment_method='cod')
        self.as_manager(order).action_cancel()
        listed = {o['id']: o['state_label'] for o in self.api('/shop/orders')}
        self.assertEqual(listed.get(order.id), 'Cancelled')

    def test_a_phone_that_came_back_is_returned(self):
        order = self.checkout(payment_method='cod')
        delivery = order.picking_ids
        delivery.button_validate()
        wizard = self.env['stock.return.picking'].with_context(
            active_model='stock.picking', active_id=delivery.id, active_ids=delivery.ids).create({})
        wizard.product_return_moves.quantity = 1
        back = self.env['stock.picking'].browse(wizard.action_create_returns()['res_id'])
        self.assertEqual(self.seen(order)[0], 'delivered')
        back.button_validate()
        self.assertEqual(self.seen(order)[:3], ('returned', 'done', 'Returned'))
        self.assertEqual(self.messages()[-1], 'Return received')

    @mute_logger('odoo.addons.icon_mobile_api.models.icon_order_status')
    def test_a_message_that_fails_undoes_nothing(self):
        def broken(*args, **kwargs):
            raise ValueError('no messages today')
        with patch.object(type(self.env['icon.mobile.notification']), 'notify', broken):
            order = self.checkout(payment_method='cod')
        self.assertEqual(order.state, 'sale')
