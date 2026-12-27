"""Customers waiting for a sold-out phone.

A row is one customer asking to be told about one variant. It is kept after the
message has gone, because "how many people wanted the blue one last month" is a
question the shop asks when it decides what to buy.
"""
import logging

from odoo import _, api, fields, models
from odoo.fields import Domain

_logger = logging.getLogger(__name__)


class IconStockAlert(models.Model):
    _name = 'icon.stock.alert'
    _description = 'Back in Stock Alert'
    _order = 'id desc'

    partner_id = fields.Many2one('res.partner', 'Customer', required=True, ondelete='cascade', index=True)
    product_id = fields.Many2one('product.product', 'Phone Variant', required=True, ondelete='cascade', index=True)
    product_tmpl_id = fields.Many2one(
        'product.template', 'Phone', related='product_id.product_tmpl_id', store=True, index=True)
    state = fields.Selection([
        ('waiting', 'Waiting'),
        ('notified', 'Told'),
        ('cancelled', 'Cancelled'),
    ], default='waiting', required=True, index=True)
    notified_date = fields.Datetime('Told On', readonly=True)

    # Only waiting rows are held to it: a customer told in March may ask again
    # in June, and both are worth keeping. In the database rather than in the
    # endpoint, because two taps arrive as two transactions that cannot see
    # each other.
    _one_waiting_per_customer = models.UniqueIndex(
        "(partner_id, product_id) WHERE state = 'waiting'",
        'This customer is already waiting for this phone.')

    @api.depends('partner_id', 'product_id')
    def _compute_display_name(self):
        for alert in self:
            alert.display_name = f'{alert.partner_id.display_name} - {alert.product_id.display_name}'

    @api.model
    def _cron_notify_back_in_stock(self):
        """Tell every waiting customer whose phone can be bought again.

        "Can be bought" is the product page's own test, ``free_qty`` on the
        variant: the message must not send somebody to a page that says Sold
        out. A phone since taken off the store is left waiting for the same
        reason; its page would not open.
        """
        waiting = self.sudo().search([('state', '=', 'waiting'), ('partner_id.active', '=', True)], order='id')
        website = self.env['website'].sudo().get_current_website()
        on_sale = self.env['product.template'].sudo().search(
            Domain([('id', 'in', waiting.product_tmpl_id.ids), ('phone_type', 'in', ['new', 'refurbished']),
                    ('sale_ok', '=', True), ('is_published', '=', True)]) & Domain(website.website_domain()))
        ready = waiting.filtered(
            lambda a: a.product_id.active and a.product_tmpl_id in on_sale and a.product_id.free_qty > 0)
        # By phone, not by variant: somebody waiting for two colours of one
        # phone gets one message about it. notify() takes a set of customers.
        for template, alerts in ready.grouped('product_tmpl_id').items():
            try:
                # One phone's trouble must not cost the others their message.
                with self.env.cr.savepoint():
                    alerts.write({'state': 'notified', 'notified_date': fields.Datetime.now()})
                    self.env['icon.mobile.notification'].notify(
                        alerts.partner_id, _('Back in stock'), _('%s is available again.', template.name),
                        record=template)
            except Exception:
                _logger.exception('iCON stock alerts: could not tell customers about %s', template.display_name)
