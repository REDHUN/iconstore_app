from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError


class StockLot(models.Model):
    _inherit = 'stock.lot'

    is_refurbished = fields.Boolean(related='product_id.is_refurbished', store=True)
    phone_type = fields.Selection(related='product_id.product_tmpl_id.phone_type', store=True)
    imei2 = fields.Char('IMEI 2')
    refurb_grade = fields.Selection([
        ('fair', 'Fair'),
        ('good', 'Good'),
        ('excellent', 'Excellent'),
    ], string='Grade', tracking=True)
    battery_health = fields.Integer('Battery Health (%)')
    qc_state = fields.Selection([
        ('pending', 'Pending'),
        ('passed', 'Passed'),
        ('failed', 'Failed'),
    ], string='QC Status', default='pending', tracking=True)
    qc_check_ids = fields.Many2many('icon.refurb.check', string='Checks Passed')
    qc_progress = fields.Integer('QC Progress (%)', compute='_compute_qc_progress')
    qc_date = fields.Datetime('QC Date', readonly=True)
    qc_user_id = fields.Many2one('res.users', 'QC By', readonly=True)
    qc_notes = fields.Text('QC Notes')

    @api.depends('qc_check_ids')
    def _compute_qc_progress(self):
        total = self.env['icon.refurb.check'].search_count([])
        for lot in self:
            lot.qc_progress = round(len(lot.qc_check_ids) * 100 / total) if total else 0

    @api.constrains('name', 'imei2')
    def _check_imei(self):
        for lot in self.filtered(lambda l: l.phone_type and l.product_id.device_model_id.device_type == 'phone'):
            for value in (lot.name, lot.imei2):
                if value and not (value.isdigit() and len(value) == 15):
                    raise ValidationError(_('IMEI numbers of phones must contain exactly 15 digits (%s).', value))

    def action_qc_pass(self):
        all_checks = self.env['icon.refurb.check'].search([])
        for lot in self:
            missing = all_checks - lot.qc_check_ids
            if missing:
                raise UserError(_('Complete all quality checks first. Missing: %s', ', '.join(missing.mapped('name'))))
            if not lot.refurb_grade:
                raise UserError(_('Set the grade of %s.', lot.name))
        self.write({'qc_state': 'passed', 'qc_date': fields.Datetime.now(), 'qc_user_id': self.env.uid})

    def action_qc_fail(self):
        self.write({'qc_state': 'failed', 'qc_date': fields.Datetime.now(), 'qc_user_id': self.env.uid})

    def action_qc_check_all(self):
        self.qc_check_ids = self.env['icon.refurb.check'].search([])
