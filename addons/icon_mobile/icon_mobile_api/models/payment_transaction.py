from odoo import fields, models


class PaymentTransaction(models.Model):
    _inherit = 'payment.transaction'

    # Razorpay's own order id ("order_xxx"). The app's checkout sheet is opened
    # against it and hands it back on success, so it — not the payment id,
    # which does not exist yet when the sheet opens — is how a returning
    # payment finds its transaction again.
    icon_razorpay_order_id = fields.Char(index=True, copy=False, readonly=True)
