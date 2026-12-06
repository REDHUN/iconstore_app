from odoo import fields, models


class IconDeviceModel(models.Model):
    _inherit = 'icon.device.model'

    repair_price_ids = fields.One2many('icon.repair.price', 'model_id', string='Repair Prices')
    repair_price_count = fields.Integer(compute='_compute_repair_price_count')

    def _compute_repair_price_count(self):
        for rec in self:
            rec.repair_price_count = len(rec.repair_price_ids)
