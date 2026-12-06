from odoo import api, fields, models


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
    model_ids = fields.One2many('icon.device.model', 'brand_id', string='Models')
    model_count = fields.Integer(compute='_compute_model_count')

    _name_uniq = models.Constraint('UNIQUE(name)', 'A brand with this name already exists.')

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
