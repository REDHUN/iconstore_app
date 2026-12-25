from odoo import _, api, fields, models
from odoo.exceptions import ValidationError


class IconRepairPrice(models.Model):
    _name = 'icon.repair.price'
    _description = 'Repair Price (per model and issue)'
    _order = 'model_id, issue_sequence, id'

    model_id = fields.Many2one('icon.device.model', required=True, ondelete='cascade', index=True)
    brand_id = fields.Many2one(related='model_id.brand_id', store=True)
    issue_id = fields.Many2one('icon.repair.issue', required=True, ondelete='cascade', index=True)
    issue_sequence = fields.Integer(related='issue_id.sequence', store=True, string='Issue Sequence')
    active = fields.Boolean(default=True)
    currency_id = fields.Many2one(related='model_id.currency_id')
    price = fields.Monetary(required=True)
    compare_price = fields.Monetary('Market Price', help='Typical market price, shown struck-through.')
    part_quality = fields.Selection([
        ('original', 'Original (OEM)'),
        ('premium', 'Premium Compatible'),
        ('standard', 'Standard Compatible'),
    ], default='original')
    warranty_months = fields.Integer(compute='_compute_defaults', store=True, readonly=False)
    duration = fields.Char(compute='_compute_defaults', store=True, readonly=False)

    _model_issue_quality_uniq = models.Constraint(
        'UNIQUE(model_id, issue_id, part_quality)',
        'A price already exists for this model, issue and part quality.')

    @api.constrains('price')
    def _check_price(self):
        if any(price.price < 0 for price in self):
            raise ValidationError(_('A repair price cannot be negative.'))

    @api.depends('issue_id')
    def _compute_defaults(self):
        for rec in self:
            rec.warranty_months = rec.warranty_months or rec.issue_id.default_warranty_months
            rec.duration = rec.duration or rec.issue_id.default_duration

    @api.depends('issue_id', 'part_quality')
    def _compute_display_name(self):
        qualities = dict(self._fields['part_quality'].selection)
        for rec in self:
            rec.display_name = f"{rec.issue_id.name} ({qualities.get(rec.part_quality, '')})"
