from odoo import api, fields, models


class IconRepairIssue(models.Model):
    _name = 'icon.repair.issue'
    _inherit = ['image.mixin']
    _description = 'Repair Issue / Service'
    _order = 'sequence, name'

    name = fields.Char(required=True, translate=True, help='e.g. Screen Replacement')
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    icon = fields.Char(default='fa-wrench', help='Font Awesome class, e.g. fa-mobile')
    description = fields.Char(translate=True)
    default_warranty_months = fields.Integer('Warranty (months)', default=3)
    default_duration = fields.Char('Typical Duration', default='60 mins')
    product_id = fields.Many2one(
        'product.product', string='Service Product', domain=[('type', '=', 'service')],
        help='Service product used on quotations. Created automatically if empty.')
    price_ids = fields.One2many('icon.repair.price', 'issue_id', string='Prices')

    @api.model_create_multi
    def create(self, vals_list):
        issues = super().create(vals_list)
        issues.filtered(lambda i: not i.product_id)._create_service_product()
        return issues

    def _create_service_product(self):
        category = self.env.ref('icon_repair.product_category_repair_services', raise_if_not_found=False)
        for issue in self:
            issue.product_id = self.env['product.product'].sudo().create({
                'name': f"Repair: {issue.name}",
                'type': 'service',
                'sale_ok': True,
                'purchase_ok': False,
                'list_price': 0.0,
                'categ_id': category.id if category else self.env.ref('product.product_category_all').id,
            })
