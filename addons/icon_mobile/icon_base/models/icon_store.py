from odoo import fields, models


class IconStore(models.Model):
    _name = 'icon.store'
    _description = 'iCON Store Location'
    _inherit = ['image.mixin']
    _order = 'sequence, name'

    name = fields.Char(required=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Published on Website', default=True)
    street = fields.Char()
    street2 = fields.Char()
    city = fields.Char()
    zip = fields.Char()
    state_id = fields.Many2one('res.country.state', domain="[('country_id', '=?', country_id)]")
    country_id = fields.Many2one('res.country', default=lambda self: self.env.ref('base.in', raise_if_not_found=False))
    phone = fields.Char()
    email = fields.Char()
    opening_hours = fields.Char(default='10:00 AM - 9:00 PM, all days')
    map_url = fields.Char('Google Maps Link')
    warehouse_partner_id = fields.Many2one('res.partner', string='Address Contact')
    offers_sell = fields.Boolean('Buys Used Phones', default=True)
    offers_buy = fields.Boolean('Sells Refurbished', default=True)
    offers_repair = fields.Boolean('Repairs Phones', default=True)

    def _get_address_line(self):
        self.ensure_one()
        parts = [self.street, self.street2, self.city, self.state_id.name, self.zip]
        return ', '.join(p for p in parts if p)
