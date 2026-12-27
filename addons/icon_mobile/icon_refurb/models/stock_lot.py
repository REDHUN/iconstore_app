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

    # ------------------------------------------------------------------
    # A failed unit leaves the shelf
    # ------------------------------------------------------------------
    # Moving the unit to a location outside the warehouses is what makes every
    # stock figure agree at once: the app shows it as gone, an order cannot
    # reserve it and an order that already had it loses the reservation.

    @api.model
    def _icon_qc_hold_location(self, company):
        Location = self.env['stock.location'].sudo().with_context(active_test=False)
        location = Location.search([
            ('usage', '=', 'internal'), ('barcode', '=', f'ICON-QC-HOLD-{company.id}'),
            ('company_id', '=', company.id)], limit=1)
        return location or Location.create({
            'name': 'iCON QC Hold', 'usage': 'internal', 'company_id': company.id,
            'barcode': f'ICON-QC-HOLD-{company.id}'})

    def _icon_hold_failed_units(self):
        for lot in self.sudo():
            for quant in lot.quant_ids.filtered(
                    lambda q: q.location_id.usage == 'internal' and q.location_id.warehouse_id and q.quantity > 0):
                hold = self._icon_qc_hold_location(quant.company_id)
                quant.move_quants(location_dest_id=hold, message=_('Failed quality check'))

    def _icon_release_held_units(self):
        for lot in self.sudo():
            for quant in lot.quant_ids.filtered(
                    lambda q: q.quantity > 0 and (q.location_id.barcode or '').startswith('ICON-QC-HOLD-')):
                warehouse = self.env['stock.warehouse'].sudo().search(
                    [('company_id', '=', quant.company_id.id)], limit=1)
                quant.move_quants(location_dest_id=warehouse.lot_stock_id, message=_('Passed quality check'))

    def write(self, vals):
        result = super().write(vals)
        if vals.get('qc_state') == 'failed':
            self._icon_hold_failed_units()
        elif vals.get('qc_state') in ('passed', 'pending'):
            self._icon_release_held_units()
        return result

    def action_qc_check_all(self):
        self.qc_check_ids = self.env['icon.refurb.check'].search([])


class StockPicking(models.Model):
    _inherit = 'stock.picking'

    def _icon_check_units_passed(self):
        """Refurbished phones are shipped after they pass, not before."""
        for picking in self.filtered(lambda p: p.picking_type_code == 'outgoing'):
            unchecked = picking.move_line_ids.lot_id.sudo().filtered(
                lambda lot: lot.phone_type == 'refurbished' and lot.qc_state != 'passed')
            if unchecked:
                raise UserError(_('These units have not passed their quality check: %s',
                                  ', '.join(unchecked.mapped('name'))))

    def _action_done(self):
        self._icon_check_units_passed()
        return super()._action_done()


class StockMove(models.Model):
    _inherit = 'stock.move'

    def _action_done(self, *args, **kwargs):
        """A unit that failed before it was received goes on hold as it arrives."""
        moves = super()._action_done(*args, **kwargs)
        lots = moves.filtered(lambda m: m.location_dest_id.warehouse_id).move_line_ids.lot_id
        lots.filtered(lambda lot: lot.qc_state == 'failed')._icon_hold_failed_units()
        return moves
