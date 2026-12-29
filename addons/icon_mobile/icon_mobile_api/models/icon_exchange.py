import logging

from psycopg2 import OperationalError

from odoo import _, fields, models
from odoo.exceptions import UserError

_logger = logging.getLogger(__name__)

# The trade-in is in our hands from this point on.
TRADE_IN_COLLECTED = ('purchased', 'paid')


class IconBuybackOrder(models.Model):
    _inherit = 'icon.buyback.order'

    payout_method = fields.Selection(
        selection_add=[('exchange', 'Device Exchange Credit')],
    )
    exchange_sale_order_id = fields.Many2one(
        'sale.order', string='Exchange Order', readonly=True, copy=False,
    )

    def _icon_protected_fields(self):
        return super()._icon_protected_fields() | {'exchange_sale_order_id'}

    def action_create_purchase(self):
        for order in self.filtered('exchange_sale_order_id'):
            if order.sudo().exchange_sale_order_id.state == 'cancel':
                raise UserError(_('The order this trade-in belongs to was cancelled. Cancel %s as well.', order.name))
        result = super().action_create_purchase()
        for order in self.filtered('exchange_sale_order_id'):
            # The customer described the phone; the inspection saw it. The credit
            # follows the inspection, and never grows past what was promised.
            order.sudo().exchange_sale_order_id._icon_set_exchange_credit(
                order.final_price, _('The trade-in %s was inspected.', order.name))
        return result

    def action_cancel(self):
        exchange = self.filtered('exchange_sale_order_id').sudo()
        for order in exchange:
            if any(p.state == 'done' for p in order.exchange_sale_order_id._icon_deliveries()):
                raise UserError(_('%s paid for an order that was already delivered and cannot be cancelled.', order.name))
        result = super().action_cancel()
        for order in exchange:
            order.exchange_sale_order_id._icon_set_exchange_credit(0.0, _('The trade-in %s was cancelled.', order.name))
        return result

    def action_reset(self):
        if self.filtered(lambda o: o.state == 'cancel' and o.exchange_sale_order_id):
            raise UserError(_('An exchange trade-in cannot be reopened: its credit was already taken off the order.'))
        return super().action_reset()


class SaleOrder(models.Model):
    _inherit = 'sale.order'

    icon_checkout_key = fields.Char(copy=False, readonly=True)
    icon_checkout_digest = fields.Char(copy=False, readonly=True)
    _icon_checkout_unique = models.Constraint(
        'UNIQUE(partner_id, icon_checkout_key)', 'This checkout has already been placed.')

    # The Razorpay order opened last for this sale order, and what for.
    icon_razorpay_order_id = fields.Char(copy=False, readonly=True)
    icon_razorpay_amount = fields.Monetary(copy=False, readonly=True)
    # Only used when the database has no Razorpay provider record, and so no
    # payment.transaction to say that the money came in.
    icon_app_paid_amount = fields.Monetary('Paid in the App', copy=False, readonly=True)
    icon_needs_attention = fields.Char('Needs Attention', copy=False, readonly=True, tracking=True)

    exchange_buyback_id = fields.Many2one(
        'icon.buyback.order', string='Exchange Trade-in', readonly=True, copy=False,
    )
    exchange_credit = fields.Monetary(
        string='Exchange Credit', readonly=True, copy=False,
    )

    # ------------------------------------------------------------------
    # money
    # ------------------------------------------------------------------
    def _icon_is_app_order(self):
        self.ensure_one()
        return self.client_order_ref == 'iCON App'

    def _icon_paid_amount(self):
        """What the customer has paid, through whichever door it came in."""
        self.ensure_one()
        invoices = self.invoice_ids.filtered(
            lambda m: m.state == 'posted' and m.payment_state in ('paid', 'in_payment'))
        invoiced = sum(invoices.mapped('amount_total_signed'))
        return max(self.amount_paid, self.icon_app_paid_amount, invoiced)

    def _icon_amount_due(self):
        """What is left to pay: all of it, or what a refused trade-in left open."""
        self.ensure_one()
        return self.currency_id.round(max(self.amount_total - self._icon_paid_amount(), 0.0))

    def _icon_wanted_quantities(self):
        """``{product: quantity}`` of the storable products on the order."""
        wanted = {}
        for line in self.order_line.filtered(lambda l: l.product_id.is_storable):
            wanted[line.product_id] = wanted.get(line.product_id, 0) + line.product_uom_qty
        return wanted

    def _icon_is_fully_paid(self):
        self.ensure_one()
        return self.currency_id.compare_amounts(self._icon_paid_amount(), self.amount_total) >= 0

    def _icon_flag_for_staff(self, reason):
        """Put an order that needs a human decision where a human will see it."""
        manager_group = self.env.ref('icon_base.group_icon_manager')
        for order in self.sudo():
            if order.icon_needs_attention == reason:
                continue
            order.icon_needs_attention = reason
            user = order.user_id.filtered(lambda u: u.active and not u.share)
            user = user or manager_group.all_user_ids.filtered(lambda u: u.active and not u._is_superuser())[:1]
            order.activity_schedule('mail.mail_activity_data_warning', summary=reason,
                                    user_id=(user or self.env.ref('base.user_admin')).id)

    def action_icon_attention_done(self):
        self.write({'icon_needs_attention': False})

    def _icon_difference_reason(self):
        return _('The exchange credit was reduced: collect the difference before delivery.')

    def _icon_difference_collected(self):
        """The customer paid the difference: nobody has to ask for it any more."""
        reason = self._icon_difference_reason()
        for order in self.sudo():
            if order.icon_needs_attention == reason and order._icon_is_fully_paid():
                order.action_icon_attention_done()
                order.activity_ids.filtered(lambda a: a.summary == reason).unlink()

    # ------------------------------------------------------------------
    # confirmation
    # ------------------------------------------------------------------
    def action_confirm(self):
        # An app order promises stock. Odoo also supports backorders, so a
        # successful confirmation alone does not guarantee that stock was reserved.
        app_orders = self.filtered(lambda order: order.client_order_ref == 'iCON App'
                                   and order.state in ('draft', 'sent'))
        if not app_orders:
            return super().action_confirm()
        with self.env.cr.savepoint():
            result = super().action_confirm()
            moves = app_orders.picking_ids.move_ids.filtered(
                lambda move: move.product_id.is_storable and not move.move_orig_ids
                and move.state not in ('done', 'cancel'))
            moves._action_assign()
            for order in app_orders:
                missing = moves.filtered(
                    lambda move: move.state != 'assigned' and move.picking_id in order.picking_ids)
                if not missing:
                    continue
                name = missing[0].product_id.display_name
                if order.amount_total and order._icon_is_fully_paid():
                    # The last unit went while the buyer was paying. Refusing now
                    # would leave a paid order looking unpaid, with nobody told.
                    order._icon_flag_for_staff(_('Paid, but %s is out of stock: restock it or refund the customer.', name))
                    continue
                raise UserError(_('Insufficient stock to reserve %s.', name))
            return result

    def _action_cancel(self):
        result = super()._action_cancel()
        if self.env.context.get('icon_keep_trade_in'):
            return result
        for trade_in in self.sudo().exchange_buyback_id:
            if trade_in.state in TRADE_IN_COLLECTED:
                trade_in.exchange_sale_order_id._icon_flag_for_staff(_(
                    'Cancelled after the trade-in %s was collected: pay the customer for it or give it back.',
                    trade_in.name))
            elif trade_in.state != 'cancel':
                trade_in.action_cancel()
        return result

    def _send_order_notification_mail(self, *args, **kwargs):
        # The confirmation mail carries a PDF. A server that cannot render or
        # send it must not undo the payment or the order it is about.
        if not self._icon_is_app_order():
            return super()._send_order_notification_mail(*args, **kwargs)
        try:
            with self.env.cr.savepoint():
                return super()._send_order_notification_mail(*args, **kwargs)
        except OperationalError:
            raise
        except Exception:
            _logger.exception('iCON: the e-mail about order %s could not be sent', self.name)
            return None

    # ------------------------------------------------------------------
    # exchange
    # ------------------------------------------------------------------
    def _icon_deliveries(self):
        return self.picking_ids.filtered(lambda p: p.picking_type_code == 'outgoing' and p.state != 'cancel')

    def _icon_set_exchange_credit(self, amount, reason):
        """Lower the exchange credit to ``amount`` and collect the difference."""
        for order in self:
            credit = min(order.exchange_credit, max(amount, 0.0))
            if order.state == 'cancel' or not order.currency_id.compare_amounts(credit, order.exchange_credit):
                continue
            line = order.order_line.filtered(lambda l: l.product_id.default_code == 'ICON-EXCHANGE-CREDIT')
            locked = order.locked
            if locked:
                order.locked = False
            line.write({'price_unit': -credit})
            order.exchange_credit = credit
            if locked:
                order.locked = True
            due = order.amount_total - order._icon_paid_amount()
            order.message_post(body=_('%(reason)s The exchange credit is now %(credit)s and %(due)s is due.',
                                      reason=reason, credit=order.currency_id.format(credit),
                                      due=order.currency_id.format(due)))
            if order.require_payment and order.state == 'sale' and due > 0:
                if not order._icon_paid_amount():
                    # Confirmed for nothing because the credit covered it. Back to
                    # a quotation, which is what the app can take a payment for.
                    order.with_context(icon_keep_trade_in=True)._action_cancel()
                    order.action_draft()
                else:
                    order._icon_flag_for_staff(order._icon_difference_reason())
            self.env['icon.mobile.notification'].notify(
                order.partner_id, _('Exchange credit updated'),
                _('%(order)s: your exchange credit is now %(credit)s. Amount due: %(due)s.', order=order.name,
                  credit=order.currency_id.format(credit), due=order.currency_id.format(max(due, 0.0))), order)

    def _icon_check_deliverable(self):
        """Nothing leaves before it is paid for, in money or in trade-in."""
        for order in self.sudo().filtered(lambda o: o._icon_is_app_order()):
            trade_in = order.exchange_buyback_id
            if order.exchange_credit and trade_in.state not in TRADE_IN_COLLECTED:
                raise UserError(_(
                    'Order %(order)s is partly paid with the trade-in %(trade_in)s, which has not been inspected '
                    'and collected yet. Use "Buy Device" on the trade-in first.',
                    order=order.name, trade_in=trade_in.name))
            if order.require_payment and not order._icon_is_fully_paid():
                due = order.currency_id.format(order._icon_amount_due())
                if trade_in.state == 'cancel':
                    raise UserError(_(
                        'The trade-in %(trade_in)s of order %(order)s was cancelled, so the customer still has to pay '
                        '%(due)s. They can do that in the app, with "Pay now" on the order. If it was paid another '
                        'way, register the payment on its invoice, or turn off online payment on the order.',
                        trade_in=trade_in.name, order=order.name, due=due))
                raise UserError(_(
                    'Order %(order)s is to be paid online and %(due)s is still due. If it was paid another way, '
                    'register the payment on its invoice, or turn off online payment on the order.',
                    order=order.name, due=due))

    def _get_exchange_credit_product(self):
        Product = self.env['product.product'].sudo()
        product = Product.search([('default_code', '=', 'ICON-EXCHANGE-CREDIT')], limit=1)
        if not product:
            product = Product.create({
                'name': 'Device Exchange Credit',
                'default_code': 'ICON-EXCHANGE-CREDIT',
                'type': 'service',
                'sale_ok': False,
                'purchase_ok': False,
                'list_price': 0.0,
                'taxes_id': [(5, 0, 0)],
            })
        return product


class StockPicking(models.Model):
    _inherit = 'stock.picking'

    def _action_done(self):
        self.filtered(lambda p: p.picking_type_code == 'outgoing').sale_id._icon_check_deliverable()
        return super()._action_done()
