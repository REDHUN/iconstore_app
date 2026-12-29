"""Razorpay Orders API, for the in-app checkout the Flutter apps use.

The website pays through ``payment_razorpay``'s hosted page. A phone cannot:
sending the buyer out to a browser loses the session, the UPI app hand-off and
any chance of returning them to the order. So the app opens Razorpay's native
sheet itself, and that sheet needs three things this model provides — a
Razorpay *order id*, the publishable key, and, once the buyer has paid, a
verdict on the signature the sheet hands back.

Credentials come from the configured ``payment.provider`` when
``payment_razorpay`` is installed, so the app and the website bill through one
account; failing that, from system parameters, which is what a staging
database without the provider module has.
"""
import hashlib
import hmac
import logging

import requests

from odoo import _, api, models
from odoo.exceptions import UserError

_logger = logging.getLogger(__name__)

API_BASE = 'https://api.razorpay.com/v1'
TIMEOUT = 20


class IconRazorpay(models.AbstractModel):
    _name = 'icon.razorpay'
    _description = 'Razorpay in-app checkout'

    # ------------------------------------------------------------------
    # configuration
    # ------------------------------------------------------------------
    @api.model
    def _provider(self):
        """The Razorpay payment.provider, or an empty recordset."""
        return self.env['payment.provider'].sudo().search(
            [('code', '=', 'razorpay'), ('state', 'in', ('enabled', 'test'))], limit=1)

    @api.model
    def _credentials(self):
        """Return ``(provider, key_id, key_secret)`` or raise."""
        provider = self._provider()
        key_id = key_secret = ''
        if provider:
            # The fields only exist when payment_razorpay is installed.
            key_id = provider._fields.get('razorpay_key_id') and provider.razorpay_key_id or ''
            key_secret = provider._fields.get('razorpay_key_secret') and provider.razorpay_key_secret or ''
        params = self.env['ir.config_parameter'].sudo()
        key_id = key_id or params.get_param('icon_mobile_api.razorpay_key_id', '')
        key_secret = key_secret or params.get_param('icon_mobile_api.razorpay_key_secret', '')
        if not key_id or not key_secret:
            raise UserError(_(
                'Online payment is not set up yet. Please choose cash on delivery, '
                'or try again later.'))
        return provider, key_id, key_secret

    @api.model
    def _is_configured(self):
        try:
            self._credentials()
        except UserError:
            return False
        return True

    # ------------------------------------------------------------------
    # HTTP
    # ------------------------------------------------------------------
    @api.model
    def _call(self, method, path, key_id, key_secret, **kwargs):
        try:
            resp = requests.request(
                method, f'{API_BASE}{path}', auth=(key_id, key_secret), timeout=TIMEOUT, **kwargs)
        except OSError as exc:  # every requests error is one, and so is a broken certificate store
            _logger.warning('Razorpay %s %s failed: %s', method, path, exc)
            raise UserError(_('We could not reach the payment gateway. Please try again.')) from exc
        try:
            body = resp.json()
        except ValueError:
            body = {}
        if resp.status_code >= 400:
            message = (body.get('error') or {}).get('description') or _('The payment gateway refused the request.')
            _logger.warning('Razorpay %s %s returned %s: %s', method, path, resp.status_code, body)
            raise UserError(message)
        return body

    # ------------------------------------------------------------------
    # orders and payments
    # ------------------------------------------------------------------
    @api.model
    def create_order(self, sale_order):
        """Open a Razorpay order for ``sale_order`` and return the sheet's input.

        Also records a pending ``payment.transaction``, so an abandoned sheet
        leaves a trail and a paid one can be matched back on verification.
        """
        provider, key_id, key_secret = self._credentials()
        # Less than the total when part is paid already and a trade-in was refused.
        amount = sale_order._icon_amount_due()
        if amount <= 0:
            raise UserError(_('This order has nothing left to pay.'))
        currency = sale_order.currency_id.name or 'INR'
        # Razorpay counts in the currency's smallest unit: paise, not rupees.
        amount_minor = int(round(amount * 100))
        partner = sale_order.partner_id
        body = self._call('POST', '/orders', key_id, key_secret, json={
            'amount': amount_minor,
            'currency': currency,
            # Razorpay caps the receipt at 40 characters.
            'receipt': (sale_order.name or str(sale_order.id))[:40],
            'notes': {
                'sale_order_id': str(sale_order.id),
                'sale_order': sale_order.name or '',
                'partner_id': str(partner.id),
                'source': 'icon_app',
            },
        })
        rzp_order_id = body.get('id')
        if not rzp_order_id:
            raise UserError(_('The payment gateway did not return an order. Please try again.'))
        # What this order was opened for. Verification only accepts a payment
        # that was made against it, for this amount.
        sale_order.sudo().write({
            'icon_razorpay_order_id': rzp_order_id,
            'icon_razorpay_amount': amount,
        })
        tx = self._open_transaction(sale_order, provider, rzp_order_id, amount)
        return {
            'key_id': key_id,
            'razorpay_order_id': rzp_order_id,
            'amount': amount_minor,
            'amount_display': amount,
            'currency': currency,
            'name': sale_order.company_id.name or 'iCON Store',
            'description': sale_order.name or '',
            'reference': tx.reference if tx else (sale_order.name or ''),
            'order_id': sale_order.id,
            'prefill': {
                'name': partner.name or '',
                'email': partner.email or '',
                # Odoo 19 dropped res.partner.mobile into phone; older
                # databases still carry both.
                'contact': partner.phone or getattr(partner, 'mobile', '') or '',
            },
        }

    @api.model
    def _open_transaction(self, sale_order, provider, rzp_order_id, amount):
        """A pending payment.transaction carrying the Razorpay order id.

        Without a provider record there is nothing valid to write, so the
        payment still goes through and the sale order is confirmed on
        verification — it simply is not mirrored as a transaction.
        """
        if not provider:
            return self.env['payment.transaction'].sudo().browse()
        Tx = self.env['payment.transaction'].sudo()
        method = provider.payment_method_ids[:1]
        vals = {
            'provider_id': provider.id,
            'reference': Tx._compute_reference(provider.code, prefix=sale_order.name or 'ICON'),
            'amount': amount,
            'currency_id': sale_order.currency_id.id,
            'partner_id': sale_order.partner_id.id,
            'icon_razorpay_order_id': rzp_order_id,
            'operation': 'online_direct',
        }
        if 'payment_method_id' in Tx._fields and method:
            vals['payment_method_id'] = method.id
        if 'sale_order_ids' in Tx._fields:
            vals['sale_order_ids'] = [(6, 0, sale_order.ids)]
        # The staff may have invoiced the order already. Odoo looks for the payment
        # when an invoice is made, not for the invoice when a payment comes in.
        open_invoices = sale_order.invoice_ids.filtered(
            lambda m: m.move_type == 'out_invoice' and m.state == 'posted' and m.payment_state in ('not_paid', 'partial'))
        if open_invoices and not sale_order.currency_id.compare_amounts(
                sum(open_invoices.mapped('amount_residual')), amount):
            vals['invoice_ids'] = [(6, 0, open_invoices.ids)]
        tx = Tx.create(vals)
        tx._set_pending()
        return tx

    @api.model
    def verify_signature(self, rzp_order_id, payment_id, signature):
        """True when the signature proves Razorpay sent this payment."""
        _provider, _key_id, key_secret = self._credentials()
        expected = hmac.new(
            key_secret.encode(), f'{rzp_order_id}|{payment_id}'.encode(), hashlib.sha256,
        ).hexdigest()
        return hmac.compare_digest(expected, str(signature or ''))

    @api.model
    def settle_payment(self, rzp_order_id, payment_id, amount, currency):
        """Check with Razorpay that the money is really there, capturing it if needed.

        A valid signature proves the payment belongs to the Razorpay order. It
        does not say that it was captured: an account without automatic capture
        only holds the money, and gives it back after a few days. When Razorpay
        cannot be reached the signature is all there is, and it is enough.
        """
        payment = self.fetch_payment(payment_id)
        if not payment:
            return True
        amount_minor = int(round(amount * 100))
        if payment.get('order_id') != rzp_order_id or int(payment.get('amount') or 0) < amount_minor:
            _logger.warning('Razorpay payment %s does not match order %s for %s', payment_id, rzp_order_id, amount)
            return False
        if payment.get('status') == 'authorized':
            _provider, key_id, key_secret = self._credentials()
            payment = self._call('POST', f'/payments/{payment_id}/capture', key_id, key_secret,
                                 json={'amount': int(payment['amount']), 'currency': currency})
        return payment.get('status') == 'captured'

    @api.model
    def fetch_order_payments(self, rzp_order_id):
        """Every payment attempt Razorpay recorded against one of its orders."""
        _provider, key_id, key_secret = self._credentials()
        return self._call('GET', f'/orders/{rzp_order_id}/payments', key_id, key_secret).get('items') or []

    @api.model
    def fetch_payment(self, payment_id):
        """The payment as Razorpay sees it, or ``{}`` if it cannot be read."""
        try:
            _provider, key_id, key_secret = self._credentials()
            return self._call('GET', f'/payments/{payment_id}', key_id, key_secret)
        except UserError:
            # The signature has already been checked; a read-back failure is
            # worth a log line, not a refused payment the buyer has made.
            _logger.warning('Razorpay payment %s could not be read back', payment_id)
            return {}
