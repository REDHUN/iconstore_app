from odoo import fields, models


class IconRefurbCheck(models.Model):
    _name = 'icon.refurb.check'
    _description = 'Refurbishment Quality Check Point'
    _order = 'sequence, id'

    name = fields.Char(required=True, translate=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    category = fields.Selection([
        ('hardware', 'Hardware'),
        ('software', 'Software'),
        ('cosmetic', 'Cosmetic'),
        ('security', 'Data & Security'),
    ], default='hardware', required=True)
