from odoo import fields, models


class IconDeviceModel(models.Model):
    _inherit = 'icon.device.model'

    buyback_product_id = fields.Many2one(
        'product.product', string='Used Device Product', copy=False,
        help='Serial-tracked product used on purchase orders when buying this model from customers. '
             'Created automatically on the first purchase.')

    def _get_buyback_product(self):
        self.ensure_one()
        if not self.buyback_product_id:
            category = self.env.ref('icon_buyback.product_category_used_devices', raise_if_not_found=False)
            self.sudo().buyback_product_id = self.env['product.product'].sudo().create({
                'name': f"Used {self.display_name}",
                'type': 'consu',
                'is_storable': True,
                'tracking': 'serial',
                'sale_ok': False,
                'purchase_ok': True,
                'categ_id': category.id if category else self.env.ref('product.product_category_all').id,
                'default_code': f"USED-{self.id}",
            })
        return self.buyback_product_id
