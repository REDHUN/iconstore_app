from datetime import timedelta

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError

PICKUP_SLOTS = [
    ('09_12', '09:00 AM - 12:00 PM'),
    ('12_15', '12:00 PM - 03:00 PM'),
    ('15_18', '03:00 PM - 06:00 PM'),
    ('18_21', '06:00 PM - 09:00 PM'),
]


class IconBuybackOption(models.Model):
    _inherit = 'icon.buyback.option'

    @api.depends('name', 'question_id.section')
    def _compute_display_name(self):
        sections = dict(self.env['icon.buyback.question']._fields['section']._description_selection(self.env))
        for option in self:
            prefix = sections.get(option.question_id.section)
            option.display_name = f"{prefix}: {option.name}" if prefix else option.name


class IconBuybackOrder(models.Model):
    _name = 'icon.buyback.order'
    _description = 'Sell Request (Buyback Order)'
    _inherit = ['portal.mixin', 'mail.thread', 'mail.activity.mixin']
    _order = 'create_date desc, id desc'

    name = fields.Char('Reference', default=lambda self: _('New'), readonly=True, copy=False, index='trigram')
    state = fields.Selection(string='Status', selection=[
        ('new', 'Pickup Requested'),
        ('scheduled', 'Pickup Scheduled'),
        ('inspected', 'Inspected'),
        ('purchased', 'Device Collected'),
        ('paid', 'Paid'),
        ('cancel', 'Cancelled'),
    ], default='new', required=True, tracking=True, copy=False, index=True)
    source = fields.Selection([
        ('website', 'Website'),
        ('app', 'Mobile App'),
        ('store', 'Walk-in Store'),
        ('backend', 'Backend'),
    ], default='backend', required=True)
    company_id = fields.Many2one('res.company', default=lambda self: self.env.company, required=True)
    currency_id = fields.Many2one(related='company_id.currency_id')

    # Customer
    partner_id = fields.Many2one('res.partner', string='Customer', required=True, tracking=True, index=True)
    phone = fields.Char()
    email = fields.Char()
    street = fields.Char('Address')
    street2 = fields.Char('Landmark')
    city = fields.Char()
    zip = fields.Char('PIN Code')
    state_id = fields.Many2one('res.country.state', string='State',
                               domain="[('country_id.code', '=', 'IN')]")

    # Device
    variant_id = fields.Many2one('icon.device.variant', string='Device', required=True, tracking=True)
    model_id = fields.Many2one(related='variant_id.model_id', store=True, string='Model')
    brand_id = fields.Many2one(related='variant_id.brand_id', store=True, string='Brand')
    imei = fields.Char('IMEI / Serial', tracking=True, copy=False)
    option_ids = fields.Many2many(
        'icon.buyback.option', 'icon_buyback_order_option_rel', 'order_id', 'option_id',
        string='Customer Answers', help='Condition declared by the customer when requesting the quote.')
    inspection_option_ids = fields.Many2many(
        'icon.buyback.option', 'icon_buyback_order_inspection_rel', 'order_id', 'option_id',
        string='Inspection Findings', help='Condition found by the agent during inspection.')

    # Pricing
    quoted_price = fields.Monetary(readonly=True, copy=False, tracking=True,
                                   help='Offer shown to the customer when booking.')
    inspection_price = fields.Monetary(compute='_compute_inspection_price',
                                       help='Offer recomputed from the inspection findings.')
    final_price = fields.Monetary(tracking=True, copy=False, help='Amount actually paid to the customer.')

    # Pickup
    service_mode = fields.Selection([
        ('pickup', 'Doorstep Pickup'),
        ('store', 'Drop at Store'),
    ], default='pickup', required=True)
    store_id = fields.Many2one('icon.store', string='Store')
    pickup_date = fields.Date(tracking=True)
    pickup_slot = fields.Selection(PICKUP_SLOTS)
    agent_id = fields.Many2one('res.users', string='Pickup Agent', tracking=True,
                               domain=lambda self: [('group_ids', 'in', self.env.ref('icon_base.group_icon_user').id)])

    # Payout
    payout_method = fields.Selection([
        ('upi', 'UPI'),
        ('bank', 'Bank Transfer'),
        ('cash', 'Cash'),
    ], default='upi', tracking=True)
    upi_id = fields.Char('UPI ID')
    bank_account_holder = fields.Char()
    bank_account_number = fields.Char()
    bank_ifsc = fields.Char('IFSC')
    payout_reference = fields.Char(help='UPI transaction / UTR reference', copy=False, tracking=True)
    paid_date = fields.Datetime(readonly=True, copy=False)

    purchase_id = fields.Many2one('purchase.order', readonly=True, copy=False)
    customer_note = fields.Text()
    internal_note = fields.Html()

    # ------------------------------------------------------------------
    # Computes / constraints
    # ------------------------------------------------------------------
    @api.depends('variant_id', 'inspection_option_ids', 'option_ids')
    def _compute_inspection_price(self):
        for order in self:
            if not order.variant_id:
                order.inspection_price = 0.0
                continue
            options = order.inspection_option_ids or order.option_ids
            order.inspection_price = order.variant_id._icon_buyback_quote(options)['price']

    def _compute_access_url(self):
        super()._compute_access_url()
        for order in self:
            order.access_url = f'/my/sell-requests/{order.id}'

    @api.constrains('imei')
    def _check_imei(self):
        for order in self:
            if order.imei and order.model_id.device_type == 'phone':
                imei = order.imei.replace(' ', '')
                if not (imei.isdigit() and len(imei) == 15):
                    raise ValidationError(_('The IMEI of a phone must contain exactly 15 digits.'))

    @api.onchange('partner_id')
    def _onchange_partner_id(self):
        partner = self.partner_id
        if partner:
            self.phone = partner.phone
            self.email = partner.email
            self.street = partner.street
            self.street2 = partner.street2
            self.city = partner.city
            self.zip = partner.zip
            self.state_id = partner.state_id

    @api.model_create_multi
    def create(self, vals_list):
        for vals in vals_list:
            if vals.get('name', _('New')) == _('New'):
                vals['name'] = self.env['ir.sequence'].next_by_code('icon.buyback.order') or _('New')
            if 'quoted_price' not in vals and vals.get('variant_id'):
                variant = self.env['icon.device.variant'].browse(vals['variant_id'])
                options = self.env['icon.buyback.option'].browse(self._ids_from_m2m(vals.get('option_ids')))
                vals['quoted_price'] = variant._icon_buyback_quote(options)['price']
        return super().create(vals_list)

    @api.model
    def _ids_from_m2m(self, commands):
        ids = []
        for command in commands or []:
            if isinstance(command, int):
                ids.append(command)
            elif command[0] == 6:
                ids = list(command[2])
            elif command[0] == 4:
                ids.append(command[1])
        return ids

    # ------------------------------------------------------------------
    # Workflow
    # ------------------------------------------------------------------
    def action_schedule(self):
        for order in self:
            if order.state != 'new':
                continue
            if order.service_mode == 'pickup' and not order.pickup_date:
                raise UserError(_('Set a pickup date before scheduling %s.', order.name))
            order.state = 'scheduled'
            if order.agent_id:
                order.activity_schedule(
                    'mail.mail_activity_data_todo', date_deadline=order.pickup_date,
                    summary=_('Pick up %s', order.variant_id.display_name), user_id=order.agent_id.id)

    def action_start_inspection(self):
        """Copy the customer's answers as starting point for the inspection."""
        for order in self:
            if not order.inspection_option_ids:
                order.inspection_option_ids = order.option_ids

    def action_inspect(self):
        for order in self:
            if order.state not in ('new', 'scheduled'):
                raise UserError(_('Only open requests can be inspected.'))
            if not order.imei:
                raise UserError(_('Enter the IMEI / serial number found on the device.'))
            if not order.inspection_option_ids:
                order.inspection_option_ids = order.option_ids
            order.final_price = order.inspection_price
            order.state = 'inspected'
            if order.final_price < order.quoted_price:
                order.message_post(body=_(
                    'Inspection price %(new)s is lower than the quoted price %(old)s.',
                    new=order._fmt(order.final_price), old=order._fmt(order.quoted_price)))

    def action_create_purchase(self):
        for order in self:
            if order.state != 'inspected':
                raise UserError(_('Inspect the device before buying it.'))
            if order.final_price <= 0:
                raise UserError(_('The final price must be positive.'))
            product = order.model_id._get_buyback_product()
            po = self.env['purchase.order'].create({
                'partner_id': order.partner_id.id,
                'origin': order.name,
                'partner_ref': order.imei,
                'company_id': order.company_id.id,
                'order_line': [(0, 0, {
                    'product_id': product.id,
                    'name': f"{order.variant_id.display_name}\nIMEI: {order.imei}",
                    'product_qty': 1,
                    'price_unit': order.final_price,
                    'tax_ids': [(5, 0, 0)],
                })],
            })
            po.button_confirm()
            order._assign_imei_to_receipt(po)
            order.write({'purchase_id': po.id, 'state': 'purchased'})

    def _assign_imei_to_receipt(self, po):
        """Pre-fill the serial number (IMEI) on the incoming receipt."""
        self.ensure_one()
        for move in po.picking_ids.move_ids.filtered(lambda m: m.product_id.tracking == 'serial'):
            lot = self.env['stock.lot'].search([
                ('name', '=', self.imei), ('product_id', '=', move.product_id.id),
                ('company_id', 'in', (False, self.company_id.id))], limit=1)
            if not lot:
                lot = self.env['stock.lot'].create({
                    'name': self.imei, 'product_id': move.product_id.id, 'company_id': self.company_id.id})
            if move.move_line_ids:
                move.move_line_ids[:1].write({'lot_id': lot.id, 'quantity': 1})
            else:
                self.env['stock.move.line'].create({
                    'move_id': move.id, 'picking_id': move.picking_id.id, 'product_id': move.product_id.id,
                    'location_id': move.location_id.id, 'location_dest_id': move.location_dest_id.id,
                    'lot_id': lot.id, 'quantity': 1, 'product_uom_id': move.product_uom.id,
                })

    def action_mark_paid(self):
        for order in self:
            if order.state != 'purchased':
                raise UserError(_('Collect the device (create the purchase) before paying.'))
            if order.payout_method in ('upi', 'bank') and not order.payout_reference:
                raise UserError(_('Enter the UPI / bank transaction reference.'))
            order.write({'state': 'paid', 'paid_date': fields.Datetime.now()})
            order.message_post(body=_('Paid %(amount)s via %(method)s.', amount=order._fmt(order.final_price),
                                      method=dict(order._fields['payout_method'].selection)[order.payout_method]))

    def action_cancel(self):
        for order in self:
            if order.state == 'paid':
                raise UserError(_('A paid request cannot be cancelled.'))
            if order.purchase_id and order.purchase_id.state != 'cancel':
                order.purchase_id.button_cancel()
        self.state = 'cancel'

    def action_reset(self):
        self.filtered(lambda o: o.state == 'cancel').write({'state': 'new', 'purchase_id': False})

    def action_view_purchase(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'res_model': 'purchase.order',
            'res_id': self.purchase_id.id,
            'view_mode': 'form',
        }

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------
    def _fmt(self, amount):
        self.ensure_one()
        return self.currency_id.format(amount) if self.currency_id else str(amount)

    def _get_status_class(self):
        self.ensure_one()
        return {
            'new': 'is-info', 'scheduled': 'is-warning', 'inspected': 'is-warning',
            'purchased': 'is-info', 'paid': 'is-success', 'cancel': 'is-danger',
        }.get(self.state, '')

    @api.model
    def _get_pickup_dates(self, days=7):
        today = fields.Date.context_today(self)
        return [today + timedelta(days=i) for i in range(days)]

    def _get_report_base_filename(self):
        self.ensure_one()
        return f'Sell Request {self.name}'
