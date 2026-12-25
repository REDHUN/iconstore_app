import re

from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

#: The same rule the home builder applies to its own colours
#: (``validate_hex_color``). Restated because that module depends on this one,
#: so it cannot be imported from here.
HEX_COLOR_RE = re.compile(r'^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$')

#: The soft lights the app ships as animation files. A value outside this list
#: would name a file that is not on the phone, and the card would draw nothing.
APP_GLOWS = [
    ('orange', 'Orange'),
    ('lilac', 'Lilac'),
    ('green', 'Green'),
    ('coral', 'Coral'),
    ('mint', 'Mint'),
]


class IconDeviceBrand(models.Model):
    _name = 'icon.device.brand'
    _description = 'Device Brand'
    _order = 'sequence, name'

    name = fields.Char(required=True, translate=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    logo = fields.Image(max_width=256, max_height=256)
    is_published = fields.Boolean('Published on Website', default=True)
    is_popular = fields.Boolean('Top Brand', help='Shown in the "Top brands" strip on the website.')
    app_tint = fields.Char(
        'Card Colour in the App',
        help='Soft background behind this brand\'s phones on the app\'s product cards, e.g. #FBE8DB. '
             'Leave empty for the app\'s plain grey.')
    app_glow = fields.Selection(
        APP_GLOWS, string='Card Light in the App',
        help='The slow, soft light behind the phone on a card. Pick the one closest to the card '
             'colour, or leave it empty for no light.')
    model_ids = fields.One2many('icon.device.model', 'brand_id', string='Models')
    model_count = fields.Integer(compute='_compute_model_count')

    _name_uniq = models.Constraint('UNIQUE(name)', 'A brand with this name already exists.')

    @api.constrains('app_tint')
    def _check_app_tint(self):
        for brand in self:
            if brand.app_tint and not HEX_COLOR_RE.match(brand.app_tint.strip()):
                raise ValidationError(_('Card Colour in the App must be a valid hex color (e.g. #FBE8DB).'))

    @api.depends('model_ids')
    def _compute_model_count(self):
        data = dict(self.env['icon.device.model']._read_group(
            [('brand_id', 'in', self.ids)], ['brand_id'], ['__count']))
        for brand in self:
            brand.model_count = data.get(brand, 0)

    def action_view_models(self):
        self.ensure_one()
        action = self.env['ir.actions.act_window']._for_xml_id('icon_base.action_icon_device_model')
        action['domain'] = [('brand_id', '=', self.id)]
        action['context'] = {'default_brand_id': self.id}
        return action
