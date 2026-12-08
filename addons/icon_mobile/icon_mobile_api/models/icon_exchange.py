from odoo import fields, models


class IconBuybackOrder(models.Model):
    _inherit = 'icon.buyback.order'

    payout_method = fields.Selection(
        selection_add=[('exchange', 'Device Exchange Credit')],
    )
    exchange_sale_order_id = fields.Many2one(
        'sale.order', string='Exchange Order', readonly=True, copy=False,
    )


class SaleOrder(models.Model):
    _inherit = 'sale.order'

    exchange_buyback_id = fields.Many2one(
        'icon.buyback.order', string='Exchange Trade-in', readonly=True, copy=False,
    )
    exchange_credit = fields.Monetary(
        string='Exchange Credit', readonly=True, copy=False,
    )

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
