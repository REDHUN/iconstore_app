from odoo import api, fields, models

#: What a shopper is shown for each phone type.
#:
#: The selection labels on the field below are what staff pick from in Odoo and
#: what the dashboard groups by, and they stay as they are. These are the
#: storefront's own words for the same three values, and they are kept here,
#: next to the field, so the filter chips, the badge on a product card and the
#: Shop by Condition tiles cannot drift apart: a shopper who filters on
#: "Pre-Owned" has to see "Pre-Owned" on the cards that come back.
STOREFRONT_PHONE_TYPE_LABELS = {
    'new': 'Brand New',
    'refurbished': 'iCON Renewed',
    'used': 'Pre-Owned',
}


class ProductTemplate(models.Model):
    _inherit = 'product.template'

    is_refurbished = fields.Boolean('Refurbished Device', index=True)
    phone_type = fields.Selection([
        ('new', 'New'),
        ('used', 'Second-hand'),
        ('refurbished', 'Refurbished'),
    ], string='Phone Type', compute='_compute_phone_type', store=True,
        readonly=False, index=True,
        help='Select a type to include this product in the iCON phone store.')

    @api.depends('is_refurbished')
    def _compute_phone_type(self):
        # Populate existing refurbished products when the module is upgraded.
        for product in self:
            product.phone_type = ('refurbished' if product.is_refurbished else
                                  product.phone_type if product.phone_type in ('new', 'used') else False)

    @api.model
    def _phone_type_values(self, values):
        values = dict(values)
        if 'phone_type' in values:
            values['is_refurbished'] = values['phone_type'] == 'refurbished'
        elif 'is_refurbished' in values:
            values['phone_type'] = 'refurbished' if values['is_refurbished'] else False
        if values.get('phone_type'):
            values.update(type='consu', is_storable=True, tracking='serial')
        return values

    @api.model_create_multi
    def create(self, vals_list):
        products = super().create([self._phone_type_values(vals) for vals in vals_list])
        products._sync_device_model_image()
        return products

    def write(self, vals):
        result = super().write(self._phone_type_values(vals))
        if 'image_1920' in vals or 'device_model_id' in vals:
            self._sync_device_model_image()
        return result

    def _sync_device_model_image(self):
        """Give a device model the photo uploaded on a product that links to it.

        Device models arrive from the GSMArena catalogue import carrying a
        generic silhouette render, so "fill it in only when empty" would never
        fire. The store's own photo of a handset is the better picture, so it
        replaces the catalogue render.

        The source is the lowest-numbered linked product that has a photo, not
        whichever product was saved last. Two products can share a device model
        (a "new" and a "refurbished" listing of the same handset), and without a
        fixed rule the catalogue image would flip between them on every save.

        Note this means a photo set by hand on the device model is overwritten
        the next time a linked product's photo is saved. The product is the one
        source of truth for the picture.
        """
        Product = self.env['product.template'].sudo()
        for model in self.device_model_id:
            # image_1920 is attachment-backed and so cannot be searched on;
            # order by id in SQL, then pick the first one carrying a photo.
            linked = Product.search([('device_model_id', '=', model.id)], order='id')
            source = next((product for product in linked if product.image_1920), None)
            if source and source.image_1920 != model.image_1920:
                model.sudo().image_1920 = source.image_1920

    def _default_phone_name(self, phone_type):
        if not self.device_model_id:
            return ''
        label = dict(self._fields['phone_type'].selection).get(phone_type)
        return self.device_model_id.display_name + (f" ({label})" if label else '')

    @api.onchange('phone_type')
    def _onchange_phone_type(self):
        self.is_refurbished = self.phone_type == 'refurbished'
        if self.phone_type:
            self.type = 'consu'
            self.is_storable = True
            self.tracking = 'serial'
        category = self.env.ref('icon_refurb.public_category_refurbished', raise_if_not_found=False)
        if category:
            if self.phone_type == 'refurbished':
                self.public_categ_ids |= category
            else:
                self.public_categ_ids -= category
        if self.device_model_id:
            auto_names = {self._default_phone_name(False)} | {
                self._default_phone_name(key) for key, _label in self._fields['phone_type'].selection
            }
            if not self.name or self.name in auto_names:
                self.name = self._default_phone_name(self.phone_type)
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
            self.name = self._default_phone_name(self.phone_type)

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
