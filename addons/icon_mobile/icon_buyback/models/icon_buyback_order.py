import logging
from datetime import timedelta

from psycopg2 import OperationalError

from odoo import _, api, fields, models
from odoo.exceptions import AccessError, UserError, ValidationError

_logger = logging.getLogger(__name__)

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

    # ------------------------------------------------------------------
    # What may be edited by hand
    # ------------------------------------------------------------------
    # The buttons carry the checks: an inspection before a purchase, a purchase
    # before a payout. They are worth nothing if the status or the price can be
    # written directly, which any staff account can attempt over RPC or by
    # dragging a kanban card. The workflow methods below write these through
    # sudo(), which a client cannot ask for. The technical administrator keeps
    # a way to correct data.

    def _icon_protected_fields(self):
        return {'state', 'quoted_price', 'paid_date', 'purchase_id', 'name'}

    def _icon_may_correct_data(self):
        return self.env.su or self.env.user.has_group('base.group_system')

    def _icon_check_manual_write(self, vals):
        if self._icon_may_correct_data():
            return
        if self._icon_protected_fields() & set(vals):
            raise AccessError(_('The status and the agreed amounts of a sell request change through its buttons only.'))
        if 'final_price' in vals:
            if not self.env.user.has_group('icon_base.group_icon_manager'):
                raise AccessError(_('Only a store manager can change the final price.'))
            if any(order.state != 'inspected' for order in self):
                raise UserError(_('The final price can only be changed between the inspection and the purchase.'))
            if vals['final_price'] < 0:
                raise UserError(_('The final price must be positive.'))
        device = {'variant_id', 'partner_id', 'imei', 'option_ids', 'inspection_option_ids', 'company_id'}
        if device & set(vals) and any(order.state in ('purchased', 'paid') for order in self):
            raise UserError(_('The device was already bought: the customer, the device and its condition are final.'))
        if 'inspection_option_ids' in vals and any(order.state == 'inspected' for order in self):
            raise UserError(_('The inspection is already confirmed.'))
        payout = {'payout_method', 'payout_reference', 'upi_id', 'bank_account_holder', 'bank_account_number',
                  'bank_ifsc'}
        if payout & set(vals) and any(order.state == 'paid' for order in self):
            raise UserError(_('The payout details of a paid request are final.'))

    def write(self, vals):
        self._icon_check_manual_write(vals)
        return super().write(vals)

    @api.ondelete(at_uninstall=False)
    def _unlink_except_processed(self):
        if any(order.state not in ('new', 'cancel') or order.purchase_id for order in self):
            raise UserError(_('A sell request that was inspected, bought or paid is part of the books. Cancel it instead.'))

    @api.model_create_multi
    def create(self, vals_list):
        if not self._icon_may_correct_data():
            amounts = (self._icon_protected_fields() | {'final_price'}) - {'name', 'state'}
            for vals in vals_list:
                if vals.get('state', 'new') != 'new' or any(vals.get(name) for name in amounts):
                    raise AccessError(_('A new sell request starts as requested, at the quoted price.'))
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
            order.sudo().state = 'scheduled'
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
            order.sudo().write({'final_price': order.inspection_price, 'state': 'inspected'})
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
            order.check_access('write')
            product = order.model_id._get_buyback_product()
            # Buying the device is the agent's job; running the Purchase
            # application is not. The order is written for them.
            po = self.env['purchase.order'].sudo().create({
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
            order.sudo()._assign_imei_to_receipt(po)
            order.sudo().write({'purchase_id': po.id, 'state': 'purchased'})

    def _assign_imei_to_receipt(self, po):
        """Pre-fill the serial number (IMEI) on the incoming receipt."""
        self.ensure_one()
        imei = self.imei.replace(' ', '')
        for move in po.picking_ids.move_ids.filtered(lambda m: m.product_id.tracking == 'serial'):
            lot = self.env['stock.lot'].search([
                ('name', '=', imei), ('product_id', '=', move.product_id.id),
                ('company_id', 'in', (False, self.company_id.id))], limit=1)
            if not lot:
                lot = self.env['stock.lot'].create({
                    'name': imei, 'product_id': move.product_id.id, 'company_id': self.company_id.id})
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
            order.check_access('write')
            order.sudo().write({'state': 'paid', 'paid_date': fields.Datetime.now()})
            order.message_post(body=_('Paid %(amount)s via %(method)s.', amount=order._fmt(order.final_price),
                                      method=dict(order._fields['payout_method'].selection)[order.payout_method]))
            order.sudo()._icon_book_payout()

    def _icon_book_payout(self):
        """Post the vendor bill of the device and the payment that settles it.

        The customer has the money by now, so a missing journal or a locked
        period is reported on the request instead of refusing the payout. An
        exchange is left to the accountant: no money moved, the credit is on
        the customer's own invoice.
        """
        self.ensure_one()
        if self.payout_method not in ('upi', 'bank', 'cash') or not self.purchase_id:
            return
        today = fields.Date.context_today(self)
        line = self.purchase_id.order_line[:1]
        reference = ' '.join(filter(None, [self.name, self.payout_reference]))
        env = self.with_company(self.company_id).env
        try:
            with self.env.cr.savepoint():
                bill = env['account.move'].create({
                    'move_type': 'in_invoice',
                    'partner_id': self.partner_id.id,
                    'company_id': self.company_id.id,
                    'currency_id': self.currency_id.id,
                    'invoice_date': today,
                    'ref': reference,
                    'invoice_origin': self.purchase_id.name,
                    'invoice_line_ids': [(0, 0, {
                        'product_id': line.product_id.id, 'name': line.name, 'quantity': 1,
                        'price_unit': self.final_price, 'tax_ids': [(5, 0, 0)], 'purchase_line_id': line.id,
                    })],
                })
                bill.action_post()
                journal = env['account.journal'].search([
                    ('type', '=', 'cash' if self.payout_method == 'cash' else 'bank'),
                    ('company_id', '=', self.company_id.id)], limit=1)
                if not journal:
                    raise UserError(_('There is no cash or bank journal to pay from.'))
                env['account.payment.register'].with_context(
                    active_model='account.move', active_ids=bill.ids,
                ).create({
                    'journal_id': journal.id, 'payment_date': today, 'communication': reference,
                })._create_payments()
        except OperationalError:
            raise
        except Exception as exc:
            _logger.exception('The payout of %s could not be booked', self.name)
            self.message_post(body=_(
                'The customer was paid, but the vendor bill could not be booked (%s). Please book it by hand.', exc))
        else:
            self.message_post(body=_('Booked as vendor bill %(bill)s, paid from %(journal)s.',
                                     bill=bill.name, journal=journal.name))

    def action_cancel(self):
        for order in self:
            if order.state == 'paid':
                raise UserError(_('A paid request cannot be cancelled.'))
            purchase = order.sudo().purchase_id
            if sum(purchase.order_line.mapped('qty_received')) > 0:
                raise UserError(_(
                    'The device of %s is already in stock. Return its receipt first, then cancel the request.', order.name))
            if purchase and purchase.state != 'cancel':
                purchase.button_cancel()
        self.check_access('write')
        self.sudo().state = 'cancel'

    def action_reset(self):
        cancelled = self.filtered(lambda o: o.state == 'cancel')
        cancelled.check_access('write')
        # Whatever the previous visit found does not hold for the next one.
        cancelled.sudo().write({
            'state': 'new', 'purchase_id': False, 'final_price': 0.0, 'imei': False,
            'inspection_option_ids': [(5, 0, 0)], 'payout_reference': False,
        })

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
