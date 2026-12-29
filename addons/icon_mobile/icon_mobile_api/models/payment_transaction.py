import logging
from datetime import timedelta

from psycopg2 import OperationalError

from odoo import _, api, fields, models
from odoo.exceptions import UserError

_logger = logging.getLogger(__name__)

# How long an unfinished in-app payment is looked up at Razorpay, and how many
# are looked up per run.
RECONCILE_DAYS = 3
RECONCILE_BATCH = 50


class PaymentTransaction(models.Model):
    _inherit = 'payment.transaction'

    # Razorpay's own order id ("order_xxx"). The app's checkout sheet is opened
    # against it and hands it back on success, so it — not the payment id,
    # which does not exist yet when the sheet opens — is how a returning
    # payment finds its transaction again.
    icon_razorpay_order_id = fields.Char(index=True, copy=False, readonly=True)
    icon_last_checked = fields.Datetime(copy=False, readonly=True)

    # ------------------------------------------------------------------
    # webhook
    # ------------------------------------------------------------------
    # payment_razorpay recognises a payment by the reference its own website
    # form puts in the payment's notes. The app opens the sheet itself and sends
    # no notes, so those notifications were refused and a buyer whose phone lost
    # the app after paying was never marked as paid. The Razorpay order id is
    # just as unambiguous; the webhook's signature is still checked as usual.

    @api.model
    def _search_by_reference(self, provider_code, payment_data):
        if provider_code == 'razorpay' and payment_data.get('entity_type', 'payment') == 'payment':
            rzp_order_id = payment_data.get('order_id')
            tx = rzp_order_id and self.search([('icon_razorpay_order_id', '=', rzp_order_id)], limit=1)
            if tx:
                return tx
        return super()._search_by_reference(provider_code, payment_data)

    def _apply_updates(self, payment_data):
        in_app = (self.icon_razorpay_order_id and self.provider_code == 'razorpay'
                  and payment_data.get('order_id') == self.icon_razorpay_order_id
                  and payment_data.get('entity_type', 'payment') == 'payment')
        if not in_app:
            return super()._apply_updates(payment_data)
        notes = payment_data.get('notes')
        payment_data = dict(payment_data, notes=dict(
            notes if isinstance(notes, dict) else {}, reference=self.reference))
        if self.state == 'done':
            return None  # already settled, a late "failed" for an earlier attempt changes nothing
        if self.state == 'cancel' and payment_data.get('status') == 'captured':
            # The buyer closed the sheet and the UPI app completed the payment anyway.
            # Odoo's own amount check cannot put a cancelled transaction in error,
            # so it would let a wrong amount through here.
            paid = self._extract_amount_data(payment_data) or {}
            if (paid.get('currency_code') != self.currency_id.name
                    or self.currency_id.compare_amounts(paid.get('amount') or 0, self.amount) != 0):
                _logger.warning('iCON Razorpay: payment %s does not match transaction %s',
                                payment_data.get('id'), self.reference)
                return None
            self._set_pending(extra_allowed_states=('cancel',))
        result = super()._apply_updates(payment_data)
        if self.state == 'done':
            self.env.ref('payment.cron_post_process_payment_tx')._trigger()
        return result

    def _post_process(self):
        paid = self.filtered(lambda tx: tx.state == 'done' and tx.icon_razorpay_order_id and not tx.is_post_processed)
        # Confirming a quotation tells the customer by itself.
        confirmed_before = paid.sale_order_ids.filtered(lambda order: order.state == 'sale')
        result = super()._post_process()
        for order in confirmed_before.sudo():
            order._icon_notify(_('Payment received'), _('We have received your payment for order %s.', order.name))
        for order in self.filtered(lambda tx: tx.state == 'done' and tx.icon_razorpay_order_id).sale_order_ids:
            order._icon_difference_collected()
            if order.currency_id.compare_amounts(order.amount_paid, order.amount_total) > 0:
                order._icon_flag_for_staff(_('Paid more than the order total: check for a double payment and refund it.'))
        return result

    # ------------------------------------------------------------------
    # reconciliation
    # ------------------------------------------------------------------
    @api.model
    def _icon_cron_reconcile_razorpay(self):
        """Ask Razorpay about the in-app payments nobody came back to report."""
        now = fields.Datetime.now()
        gateway = self.env['icon.razorpay'].sudo()
        if gateway._is_configured():
            unfinished = self.search([
                ('icon_razorpay_order_id', '!=', False),
                ('state', 'in', ('draft', 'pending', 'cancel', 'error')),
                ('create_date', '<', now - timedelta(minutes=5)),
                ('create_date', '>', now - timedelta(days=RECONCILE_DAYS)),
            ], order='icon_last_checked asc nulls first, id', limit=RECONCILE_BATCH)
            for tx in unfinished:
                tx._icon_quietly(tx._icon_reconcile)
        # Payments that settled but whose order, invoice or accounting entry
        # failed. Odoo stops retrying those after four days.
        for tx in self.search([
            ('icon_razorpay_order_id', '!=', False), ('state', '=', 'done'), ('is_post_processed', '=', False),
        ], limit=RECONCILE_BATCH):
            tx._icon_quietly(tx._post_process)

    def _icon_reconcile(self):
        self.ensure_one()
        self.icon_last_checked = fields.Datetime.now()
        try:
            payments = self.env['icon.razorpay'].sudo().fetch_order_payments(self.icon_razorpay_order_id)
        except UserError:
            return  # unreachable or refused: logged by the gateway, asked again next time
        captured = next((p for p in payments if p.get('status') == 'captured'), None)
        held = next((p for p in payments if p.get('status') == 'authorized'), None)
        if not captured and held:
            # Held but not taken: without a capture Razorpay gives it back.
            if self.env['icon.razorpay'].sudo().settle_payment(
                    self.icon_razorpay_order_id, held['id'], self.amount, self.currency_id.name):
                captured = dict(held, status='captured')
        if captured:
            self._process('razorpay', dict(captured, entity_type='payment'))

    def _icon_quietly(self, action):
        """One broken payment must not hold up the others."""
        try:
            with self.env.cr.savepoint():
                action()
        except OperationalError:
            raise
        except Exception:
            _logger.exception('iCON Razorpay: transaction %s could not be reconciled', self.reference)
