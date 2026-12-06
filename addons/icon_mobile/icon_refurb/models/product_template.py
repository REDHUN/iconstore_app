from odoo import api, fields, models


class ProductTemplate(models.Model):
    _inherit = 'product.template'

    is_refurbished = fields.Boolean('Refurbished Device', index=True)
    device_model_id = fields.Many2one('icon.device.model', string='Device Model', index=True)
    refurb_warranty_months = fields.Integer('Warranty (months)', default=6)
    new_price = fields.Monetary(
        'Price When New', compute='_compute_new_price', store=True, readonly=False,
        help='Price of a brand-new unit, used to show savings on the website.')
    refurb_saving_pct = fields.Integer('Saving vs New (%)', compute='_compute_refurb_saving_pct')

    @api.depends('device_model_id.launch_price')
    def _compute_new_price(self):
        for product in self:
            if product.device_model_id.launch_price and not product.new_price:
                product.new_price = product.device_model_id.launch_price

    @api.depends('new_price', 'list_price')
    def _compute_refurb_saving_pct(self):
        for product in self:
            product.refurb_saving_pct = round((1 - product.list_price / product.new_price) * 100) \
                if product.new_price and product.list_price and product.new_price > product.list_price else 0

    @api.onchange('is_refurbished')
    def _onchange_is_refurbished(self):
        if self.is_refurbished:
            self.type = 'consu'
            self.is_storable = True
            self.tracking = 'serial'
            category = self.env.ref('icon_refurb.public_category_refurbished', raise_if_not_found=False)
            if category:
                self.public_categ_ids |= category

    @api.onchange('device_model_id')
    def _onchange_device_model_id(self):
        if self.device_model_id and not self.name:
            self.name = f"{self.device_model_id.display_name} (Refurbished)"

    @api.model
    def _icon_demo_apply_price_extras(self, template_ids):
        """Demo helper: better condition and bigger storage cost more."""
        condition_pct = {'Fair': 0.0, 'Good': 0.06, 'Excellent': 0.12}
        for template in self.browse(template_ids):
            storage_values = template.attribute_line_ids.filtered(
                lambda l: l.attribute_id == self.env.ref('icon_refurb.product_attribute_storage')
            ).product_template_value_ids.sorted(lambda v: v.product_attribute_value_id.sequence)
            for ptav in template.attribute_line_ids.product_template_value_ids:
                name = ptav.product_attribute_value_id.name
                if name in condition_pct:
                    ptav.price_extra = round(template.list_price * condition_pct[name], -2)
            for index, ptav in enumerate(storage_values):
                ptav.price_extra = index * round(template.list_price * 0.08, -2)
