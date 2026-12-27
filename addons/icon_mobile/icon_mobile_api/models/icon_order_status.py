"""Where a store order stands, in the words the customer reads.

Odoo knows quotations, sales orders and transfers. The customer wants to know
whether the phone is packed, on its way or there. One method answers that, for
the app and for the staff, and the customer gets a message at every step.
"""
import logging
from contextlib import contextmanager

from psycopg2 import OperationalError

from odoo import _, api, fields, models
from odoo.exceptions import UserError

_logger = logging.getLogger(__name__)

ORDER_STATUS = [
    ('awaiting_payment', 'Awaiting payment'),
    ('paid', 'Payment received'),
    ('confirmed', 'Confirmed'),
    ('packed', 'Packed'),
    ('shipped', 'Shipped'),
    ('out_for_delivery', 'Out for delivery'),
    ('delivered', 'Delivered'),
    ('returned', 'Returned'),
    ('cancelled', 'Cancelled'),
]
STAGES = [('packed', 'Packed'), ('shipped', 'Shipped'), ('out_for_delivery', 'Out for Delivery')]


class SaleOrder(models.Model):
    _inherit = 'sale.order'

    icon_app_status = fields.Selection(ORDER_STATUS, 'Order Status', compute='_compute_icon_app_status')

    @api.depends('state', 'order_line.product_uom_qty', 'order_line.price_unit', 'transaction_ids.state',
                 'invoice_ids.payment_state', 'icon_app_paid_amount', 'picking_ids.state', 'picking_ids.icon_stage',
                 'order_line.move_ids.state')
    def _compute_icon_app_status(self):
        for order in self:
            order.icon_app_status = order._icon_status()

    def _icon_status(self):
        self.ensure_one()
        if self.state == 'cancel':
            return 'cancelled'
        if self.state in ('draft', 'sent'):
            # An online order stays a quotation until the payment is there; then
            # Odoo confirms it, at once or a few minutes later.
            return 'paid' if self.amount_total and self._icon_is_fully_paid() else 'awaiting_payment'
        deliveries = self._icon_deliveries()
        to_go = deliveries.filtered(lambda p: p.state != 'done')
        if deliveries and not to_go:
            return 'returned' if self._icon_is_returned() else 'delivered'
        # In two parcels, the order is as far as the last of them.
        way = [False] + [stage for stage, _label in STAGES]
        return min(to_go.mapped('icon_stage'), key=way.index, default=False) or 'confirmed'

    def _icon_way(self):
        """The steps of this order from the shop to the customer.

        A courier's parcel is shipped first. One that our own staff take to the
        door never is, and must not show a step that did not happen.
        """
        self.ensure_one()
        way = ['confirmed', 'packed', 'shipped', 'out_for_delivery', 'delivered']
        if self._icon_status() in ('out_for_delivery', 'delivered') and not self._icon_shipments():
            way.remove('shipped')
        return way

    def _icon_shipments(self):
        """The deliveries that a courier has, or had."""
        return self._icon_deliveries().filtered('icon_courier')

    def _icon_is_returned(self):
        """Everything that went to the customer has come back."""
        moves = self.order_line.move_ids.filtered(lambda m: m.state == 'done')
        sent = sum(moves.filtered(lambda m: m.location_dest_id.usage == 'customer').mapped('quantity'))
        back = sum(moves.filtered(lambda m: m.location_id.usage == 'customer').mapped('quantity'))
        return bool(sent) and back >= sent

    # ------------------------------------------------------------------
    # money
    # ------------------------------------------------------------------
    def _icon_payment_status(self):
        """``paid``, ``cod`` or ``pending``: the words the app has always known."""
        self.ensure_one()
        confirmed = self.state in ('sale', 'done')
        if self.amount_total and self._icon_is_fully_paid():
            return 'paid'
        if confirmed and self.currency_id.is_zero(self.amount_total):
            return 'paid'  # an old phone covered all of it
        if confirmed and self._icon_is_app_order() and self.require_payment:
            return 'pending'  # confirmed by the staff before the customer paid
        return 'cod' if confirmed else 'pending'

    def _icon_can_pay(self):
        """Whether the customer can still pay for this order in the app."""
        self.ensure_one()
        if self.amount_total <= 0 or self._icon_paid_amount():
            return False
        if self.state in ('draft', 'sent'):
            return True
        return (self.state == 'sale' and self._icon_payment_status() == 'pending'
                and not any(p.state == 'done' for p in self._icon_deliveries()))

    def _icon_refund_due(self):
        """What the customer has paid and not got back."""
        self.ensure_one()
        refunds = self.invoice_ids.filtered(
            lambda m: m.move_type == 'out_refund' and m.state == 'posted' and m.payment_state in ('paid', 'in_payment'))
        return max(self._icon_paid_amount() - sum(refunds.mapped('amount_total')), 0.0)

    # ------------------------------------------------------------------
    # messages to the customer
    # ------------------------------------------------------------------
    @contextmanager
    def _icon_watch_status(self):
        """Tell the customers of these orders about what changes inside."""
        orders = self.sudo().filtered(lambda order: order._icon_is_app_order())
        before = {order: order._icon_status() for order in orders}
        yield
        for order in orders:
            if order._icon_status() != before[order]:
                order._icon_tell_customer()

    def _icon_tell_customer(self):
        self.ensure_one()
        message = self._icon_status_message()
        if message:
            self._icon_notify(*message)

    def _icon_notify(self, title, body):
        """A message that cannot be made must not undo what it is about."""
        try:
            with self.env.cr.savepoint():
                self.env['icon.mobile.notification'].notify(self.partner_id, title, body, self)
        except OperationalError:
            raise
        except Exception:
            _logger.exception('iCON: the customer of order %s could not be told', self.name)

    def _icon_status_message(self):
        name, status, payment = self.name, self._icon_status(), self._icon_payment_status()
        if status == 'confirmed':
            if payment == 'cod':
                body = _('Your order %s is confirmed. You pay when it arrives.', name)
            elif payment == 'pending':
                body = _('Your order %s is confirmed. Please pay for it in the app.', name)
            elif self.amount_total:
                body = _('We have received your payment for order %s. We are getting it ready.', name)
            else:
                body = _('Your order %s is confirmed. We are getting it ready.', name)
            return _('Order confirmed'), body
        if status == 'packed':
            return _('Order packed'), _('Your order %s is packed and leaves the shop soon.', name)
        if status == 'shipped':
            shipment = self._icon_shipments()[-1:]
            if shipment.carrier_tracking_ref:
                return _('Order shipped'), _(
                    'Your order %(order)s is on its way with %(courier)s. Tracking number: %(number)s.',
                    order=name, courier=shipment.icon_courier, number=shipment.carrier_tracking_ref)
            return _('Order shipped'), _(
                'Your order %(order)s is on its way with %(courier)s.', order=name, courier=shipment.icon_courier)
        if status == 'out_for_delivery':
            if payment == 'cod':
                return _('Out for delivery'), _(
                    'Your order %(order)s is on its way. Please keep %(amount)s ready.',
                    order=name, amount=self.currency_id.format(self.amount_total))
            return _('Out for delivery'), _('Your order %s is on its way to you.', name)
        if status == 'delivered':
            return _('Order delivered'), _('Your order %s has been delivered. Thank you for choosing iCON!', name)
        if status == 'returned':
            return _('Return received'), _('We have received the phone of order %s back.', name)
        if status == 'cancelled':
            due = self._icon_refund_due()
            if due > 0:
                return _('Order cancelled'), _(
                    'Your order %(order)s was cancelled. Your payment of %(amount)s will be refunded.',
                    order=name, amount=self.currency_id.format(due))
            return _('Order cancelled'), _('Your order %s was cancelled.', name)
        return None

    # ------------------------------------------------------------------
    # the steps
    # ------------------------------------------------------------------
    def action_confirm(self):
        with self._icon_watch_status():
            return super().action_confirm()

    def _action_cancel(self):
        if self.env.context.get('icon_keep_trade_in'):
            # Not the end of the order: it goes back to a quotation to be paid.
            return super()._action_cancel()
        with self._icon_watch_status():
            going = self.filtered(lambda order: order.state != 'cancel')
            result = super()._action_cancel()
            for order in going.sudo().filtered(lambda o: o.state == 'cancel' and o._icon_is_app_order()):
                due = order._icon_refund_due()
                if due > 0:
                    order._icon_flag_for_staff(_(
                        'Cancelled after the customer paid %s: refund it.', order.currency_id.format(due)))
        return result

    def _icon_open_deliveries(self):
        deliveries = self._icon_deliveries().filtered(lambda p: p.state != 'done')
        if not deliveries:
            raise UserError(_('There is nothing left to deliver for %s.', ', '.join(self.mapped('name'))))
        return deliveries

    def action_icon_packed(self):
        return self._icon_open_deliveries().action_icon_packed()

    def _icon_ship(self, courier, tracking_number=False):
        return self._icon_open_deliveries()._icon_ship(courier, tracking_number)

    def action_icon_out_for_delivery(self):
        return self._icon_open_deliveries().action_icon_out_for_delivery()

    def action_icon_step_back(self):
        return self._icon_open_deliveries().action_icon_step_back()

    def action_icon_delivered(self):
        return self._icon_open_deliveries().button_validate()


class StockPicking(models.Model):
    _inherit = 'stock.picking'

    # Odoo's own states end at "Ready" and start again at "Done". What happens in
    # between is work of the shop, and what the customer is waiting for.
    icon_stage = fields.Selection(STAGES, 'Delivery Step', copy=False, readonly=True, tracking=True)
    # The number is Odoo's own ``carrier_tracking_ref``. Its carrier is a delivery
    # method with a price, which is not what the staff want to choose here.
    icon_courier = fields.Char('Courier', copy=False, tracking=True)
    icon_is_store_delivery = fields.Boolean(compute='_compute_icon_is_store_delivery')

    @api.depends('picking_type_code', 'sale_id.website_id', 'sale_id.client_order_ref')
    def _compute_icon_is_store_delivery(self):
        for picking in self:
            order = picking.sudo().sale_id
            picking.icon_is_store_delivery = picking.picking_type_code == 'outgoing' and bool(
                order and (order.website_id or order._icon_is_app_order()))

    def _icon_check_ready(self):
        for picking in self:
            if not picking.icon_is_store_delivery:
                raise UserError(_('%s is not the delivery of a store order.', picking.name))
            if picking.state != 'assigned':
                raise UserError(_('%s is not ready: its phone is not in stock, or it is already closed.', picking.name))

    def _icon_check_may_leave(self):
        """The same questions as at the door, but before the phone is gone."""
        self._icon_check_ready()
        self.sale_id._icon_check_deliverable()
        self._icon_check_units_passed()

    def _icon_set_stage(self, stage, **values):
        with self.sale_id._icon_watch_status():
            self.write({'icon_stage': stage, **values})
        return True

    def action_icon_packed(self):
        self._icon_check_ready()
        # A parcel that is already on its way does not go back to the table.
        return self.filtered(lambda p: not p.icon_stage)._icon_set_stage('packed')

    def _icon_ship(self, courier, tracking_number=False):
        """The courier has the phone."""
        courier = (courier or '').strip()
        if not courier:
            raise UserError(_('Who takes the phone? Fill in the courier.'))
        self._icon_check_may_leave()
        parcels = self.filtered(lambda p: p.icon_stage != 'out_for_delivery')
        return parcels._icon_set_stage(
            'shipped', icon_courier=courier, carrier_tracking_ref=(tracking_number or '').strip() or False)

    def action_icon_out_for_delivery(self):
        self._icon_check_may_leave()
        return self._icon_set_stage('out_for_delivery')

    def action_icon_step_back(self):
        """Pressed too early. The customer is not told about a mistake."""
        for picking in self.filtered(lambda p: p.state not in ('done', 'cancel')):
            if picking.icon_stage == 'out_for_delivery':
                picking.icon_stage = 'shipped' if picking.icon_courier else 'packed'
            elif picking.icon_stage == 'shipped':
                # It is in the shop after all, and may go another way.
                picking.write({'icon_stage': 'packed', 'icon_courier': False, 'carrier_tracking_ref': False})
            else:
                picking.icon_stage = False
        return True

    def _action_done(self):
        with self.sale_id._icon_watch_status():
            return super()._action_done()
