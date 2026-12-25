from odoo import api, fields, models
from odoo.fields import Domain

from .icon_device_spec import BUILT_IN_SPECS


class IconDeviceModel(models.Model):
    _name = 'icon.device.model'
    _description = 'Device Model'
    _inherit = ['image.mixin']
    _order = 'brand_sequence, sequence, release_year desc, name'

    name = fields.Char('Model Name', required=True, help='e.g. "iPhone 13" or "Galaxy S23"')
    brand_id = fields.Many2one('icon.device.brand', required=True, ondelete='restrict', index=True)
    brand_sequence = fields.Integer('Brand Sequence', related='brand_id.sequence', store=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Published on Website', default=True)
    is_popular = fields.Boolean('Popular Model')
    device_type = fields.Selection([
        ('phone', 'Mobile Phone'),
        ('tablet', 'Tablet'),
        ('watch', 'Smart Watch'),
        ('laptop', 'Laptop'),
    ], default='phone', required=True)
    series = fields.Char()
    release_year = fields.Integer()
    company_id = fields.Many2one('res.company', default=lambda self: self.env.company)
    currency_id = fields.Many2one(related='company_id.currency_id')
    launch_price = fields.Monetary('Launch Price (New)', help='Original price of a brand-new unit, '
                                   'used to show savings on refurbished listings.')
    variant_ids = fields.One2many('icon.device.variant', 'model_id', string='Variants')
    variant_count = fields.Integer(compute='_compute_variant_count')

    # Specifications
    os = fields.Char('Operating System')
    processor = fields.Char()
    display = fields.Char(help='e.g. 6.1" Super Retina XDR OLED')
    rear_camera = fields.Char()
    front_camera = fields.Char()
    battery = fields.Char(help='e.g. 3240 mAh')
    # No default: an empty field is left out of the app, a guessed "5G" is a false claim.
    network = fields.Char(help='e.g. 5G')
    spec_ids = fields.One2many('icon.device.spec', 'model_id', string='More Specifications', copy=True)
    description = fields.Html()

    @api.depends('name', 'brand_id.name')
    def _compute_display_name(self):
        for rec in self:
            brand = rec.brand_id.name
            if not brand or (rec.name or '').lower().startswith(brand.lower()):
                rec.display_name = rec.name
            else:
                rec.display_name = f"{brand} {rec.name}"

    def _spec_values(self):
        """Every specification by name, for the apps: the fields first, then the admin's own rows.

        The field keys are always there, empty or not, because the apps already read them.
        """
        self.ensure_one()
        return {**{key: self[key] or None for key in BUILT_IN_SPECS},
                **{spec.name_id.name: spec.value for spec in self.spec_ids}}

    @api.depends('variant_ids')
    def _compute_variant_count(self):
        for rec in self:
            rec.variant_count = len(rec.variant_ids)

    @api.model
    def _search_display_name(self, operator, value):
        if operator in ('ilike', 'like', '=ilike', '=like', 'not ilike') and value:
            # allow "samsung s23" style searches
            domain = []
            for word in str(value).split():
                domain.append(Domain('name', 'ilike', word) | Domain('brand_id.name', 'ilike', word))
            result = Domain.AND(domain)
            return ~result if operator == 'not ilike' else result
        return super()._search_display_name(operator, value)
