from dateutil.relativedelta import relativedelta

from odoo import _, api, fields, models
from odoo.exceptions import AccessError, UserError

BOOKING_SLOTS = [
    ('09_12', '09:00 AM - 12:00 PM'),
    ('12_15', '12:00 PM - 03:00 PM'),
    ('15_18', '03:00 PM - 06:00 PM'),
    ('18_21', '06:00 PM - 09:00 PM'),
]


class IconRepairBooking(models.Model):
    _name = 'icon.repair.booking'
    _description = 'Repair Booking'
    _inherit = ['portal.mixin', 'mail.thread', 'mail.activity.mixin']
    _order = 'create_date desc, id desc'

    name = fields.Char('Reference', default=lambda self: _('New'), readonly=True, copy=False, index='trigram')
    state = fields.Selection(string='Status', selection=[
        ('booked', 'Booked'),
        ('confirmed', 'Confirmed'),
        ('in_progress', 'Repairing'),
        ('ready', 'Ready'),
        ('done', 'Delivered'),
        ('cancel', 'Cancelled'),
    ], default='booked', required=True, tracking=True, copy=False, index=True)
    source = fields.Selection([
        ('website', 'Website'),
        ('app', 'Mobile App'),
        ('store', 'Walk-in Store'),
        ('backend', 'Backend'),
    ], default='backend', required=True)
    company_id = fields.Many2one('res.company', default=lambda self: self.env.company, required=True)
    currency_id = fields.Many2one(related='company_id.currency_id')

    partner_id = fields.Many2one('res.partner', string='Customer', required=True, tracking=True, index=True)
    phone = fields.Char()
    email = fields.Char()
    street = fields.Char('Address')
    street2 = fields.Char('Landmark')
    city = fields.Char()
    zip = fields.Char('PIN Code')
    state_id = fields.Many2one('res.country.state', string='State', domain="[('country_id.code', '=', 'IN')]")

    model_id = fields.Many2one('icon.device.model', string='Device', required=True, tracking=True)
    brand_id = fields.Many2one(related='model_id.brand_id', store=True)
    imei = fields.Char('IMEI / Serial', copy=False)
    line_ids = fields.One2many('icon.repair.booking.line', 'booking_id', string='Repairs', copy=True)
    amount_total = fields.Monetary(compute='_compute_amount_total', store=True, string='Total')

    service_mode = fields.Selection([
        ('doorstep', 'Repair at Doorstep'),
        ('store', 'Visit Store'),
        ('pickup', 'Pickup & Drop'),
    ], default='doorstep', required=True, tracking=True)
    store_id = fields.Many2one('icon.store', string='Store')
    booking_date = fields.Date(tracking=True)
    booking_slot = fields.Selection(BOOKING_SLOTS)
    technician_id = fields.Many2one('res.users', string='Technician', tracking=True,
                                    domain=lambda self: [('group_ids', 'in', self.env.ref('icon_base.group_icon_user').id)])

    customer_note = fields.Text('Problem Description')
    internal_note = fields.Html()
    done_date = fields.Datetime('Delivered On', readonly=True, copy=False)
    warranty_end_date = fields.Date(compute='_compute_warranty_end_date', store=True)

    sale_order_id = fields.Many2one('sale.order', string='Quotation', readonly=True, copy=False)
    repair_order_id = fields.Many2one('repair.order', readonly=True, copy=False)

    @api.depends('line_ids.price')
    def _compute_amount_total(self):
        for booking in self:
            booking.amount_total = sum(booking.line_ids.mapped('price'))

    @api.depends('done_date', 'line_ids.warranty_months')
    def _compute_warranty_end_date(self):
        for booking in self:
            months = max(booking.line_ids.mapped('warranty_months') or [0])
            booking.warranty_end_date = (booking.done_date.date() + relativedelta(months=months)) \
                if booking.done_date and months else False

    def _compute_access_url(self):
        super()._compute_access_url()
        for booking in self:
            booking.access_url = f'/my/repairs/{booking.id}'

    @api.onchange('partner_id')
    def _onchange_partner_id(self):
        partner = self.partner_id
        if partner:
            self.update({
                'phone': partner.phone, 'email': partner.email, 'street': partner.street,
                'street2': partner.street2, 'city': partner.city, 'zip': partner.zip,
                'state_id': partner.state_id.id,
            })

    # The status moves through the buttons, which check the step before it. The
    # workflow methods write it through sudo(), which no client can ask for.
    _ICON_PROTECTED = {'state', 'done_date', 'sale_order_id', 'repair_order_id', 'name'}

    def _icon_may_correct_data(self):
        return self.env.su or self.env.user.has_group('base.group_system')

    def write(self, vals):
        if not self._icon_may_correct_data():
            if self._ICON_PROTECTED & set(vals):
                raise AccessError(_('The status of a repair changes through its buttons only.'))
            if {'model_id', 'partner_id', 'company_id'} & set(vals) \
                    and any(b.state not in ('booked', 'confirmed') for b in self):
                raise UserError(_('The customer and the device cannot change once the repair has started.'))
            if 'line_ids' in vals and any(b.state in ('done', 'cancel') for b in self):
                raise UserError(_('The repairs of a delivered or cancelled booking are final.'))
        return super().write(vals)

    @api.ondelete(at_uninstall=False)
    def _unlink_except_processed(self):
        if any(b.state not in ('booked', 'cancel') or b.sale_order_id or b.repair_order_id for b in self):
            raise UserError(_('A repair that was started or quoted cannot be deleted. Cancel it instead.'))

    @api.model_create_multi
    def create(self, vals_list):
        if not self._icon_may_correct_data() and any(
                vals.get('state', 'booked') != 'booked' or vals.get('done_date') or vals.get('sale_order_id')
                or vals.get('repair_order_id') for vals in vals_list):
            raise AccessError(_('A new repair starts as booked.'))
        for vals in vals_list:
            if vals.get('name', _('New')) == _('New'):
                vals['name'] = self.env['ir.sequence'].next_by_code('icon.repair.booking') or _('New')
        return super().create(vals_list)

    # ------------------------------------------------------------------
    # Workflow
    # ------------------------------------------------------------------
    def action_confirm(self):
        for booking in self.filtered(lambda b: b.state == 'booked'):
            if not booking.line_ids:
                raise UserError(_('Add at least one repair to %s.', booking.name))
            booking.check_access('write')
            booking.sudo().state = 'confirmed'
            if booking.technician_id:
                booking.activity_schedule(
                    'mail.mail_activity_data_todo', date_deadline=booking.booking_date or fields.Date.today(),
                    summary=_('Repair %s', booking.model_id.display_name), user_id=booking.technician_id.id)

    def action_start(self):
        for booking in self:
            if booking.state not in ('booked', 'confirmed'):
                raise UserError(_('Only booked or confirmed repairs can be started.'))
            booking.check_access('write')
            booking.sudo().state = 'in_progress'

    def action_ready(self):
        self.check_access('write')
        self.sudo().filtered(lambda b: b.state == 'in_progress').state = 'ready'

    def action_done(self):
        for booking in self:
            if booking.state not in ('in_progress', 'ready'):
                raise UserError(_('Start the repair before delivering it.'))
            booking.check_access('write')
            booking.sudo().write({'state': 'done', 'done_date': fields.Datetime.now()})

    def action_cancel(self):
        if any(b.state == 'done' for b in self):
            raise UserError(_('A delivered repair cannot be cancelled.'))
        self.check_access('write')
        bookings = self.sudo()
        for booking in bookings:
            order = booking.sale_order_id
            if any(move.state == 'posted' for move in order.invoice_ids):
                raise UserError(_('%s is already invoiced. Reverse the invoice first, then cancel the repair.', booking.name))
            if order and order.state != 'cancel':
                order._action_cancel()
            repair = booking.repair_order_id
            if repair.state == 'done':
                raise UserError(_('The repair order of %s is already finished.', booking.name))
            if repair and repair.state != 'cancel':
                repair.action_repair_cancel()
        bookings.state = 'cancel'

    def action_reset(self):
        self.check_access('write')
        # The cancelled quotation and repair order stay as history; a booking
        # that starts again gets new ones.
        self.sudo().filtered(lambda b: b.state == 'cancel').write({
            'state': 'booked', 'sale_order_id': False, 'repair_order_id': False})

    def action_create_sale_order(self):
        for booking in self:
            if booking.sale_order_id:
                continue
            if not booking.line_ids:
                raise UserError(_('Add at least one repair before creating a quotation.'))
            so = self.env['sale.order'].create({
                'partner_id': booking.partner_id.id,
                'origin': booking.name,
                'client_order_ref': booking.imei or False,
                'company_id': booking.company_id.id,
                'order_line': [(0, 0, {
                    'product_id': line.issue_id.product_id.id,
                    'name': f"{booking.model_id.display_name} - {line.issue_id.name}"
                            + (f" ({line.warranty_months} months warranty)" if line.warranty_months else ''),
                    'product_uom_qty': 1,
                    'price_unit': line.price,
                }) for line in booking.line_ids],
            })
            booking.sudo().sale_order_id = so
        return self.action_view_sale_order() if len(self) == 1 else True

    def action_create_repair_order(self):
        for booking in self:
            if booking.repair_order_id:
                continue
            issues = ', '.join(booking.line_ids.issue_id.mapped('name'))
            repair = self.env['repair.order'].create({
                'partner_id': booking.partner_id.id,
                'repair_request': f"{booking.model_id.display_name} - {issues}\n{booking.customer_note or ''}",
                'user_id': booking.technician_id.id or self.env.user.id,
                'schedule_date': fields.Datetime.now(),
            })
            booking.sudo().repair_order_id = repair
            if booking.state in ('booked', 'confirmed'):
                booking.sudo().state = 'in_progress'
        return self.action_view_repair_order() if len(self) == 1 else True

    def action_view_sale_order(self):
        self.ensure_one()
        return {'type': 'ir.actions.act_window', 'res_model': 'sale.order',
                'res_id': self.sale_order_id.id, 'view_mode': 'form'}

    def action_view_repair_order(self):
        self.ensure_one()
        return {'type': 'ir.actions.act_window', 'res_model': 'repair.order',
                'res_id': self.repair_order_id.id, 'view_mode': 'form'}

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------
    def _get_status_class(self):
        self.ensure_one()
        return {
            'booked': 'is-info', 'confirmed': 'is-info', 'in_progress': 'is-warning',
            'ready': 'is-success', 'done': 'is-success', 'cancel': 'is-danger',
        }.get(self.state, '')

    def _get_report_base_filename(self):
        self.ensure_one()
        return f'Repair {self.name}'


class IconRepairBookingLine(models.Model):
    _name = 'icon.repair.booking.line'
    _description = 'Repair Booking Line'
    _order = 'booking_id, id'

    booking_id = fields.Many2one('icon.repair.booking', required=True, ondelete='cascade', index=True)
    repair_price_id = fields.Many2one('icon.repair.price', string='Price List Entry',
                                      domain="[('model_id', '=', parent.model_id)]")
    issue_id = fields.Many2one('icon.repair.issue', required=True)
    part_quality = fields.Selection(related='repair_price_id.part_quality')
    currency_id = fields.Many2one(related='booking_id.currency_id')
    price = fields.Monetary()
    warranty_months = fields.Integer()

    @api.onchange('repair_price_id')
    def _onchange_repair_price_id(self):
        if self.repair_price_id:
            self.issue_id = self.repair_price_id.issue_id
            self.price = self.repair_price_id.price
            self.warranty_months = self.repair_price_id.warranty_months
