"""Staff app endpoints (pickup agents & technicians). Runs with the staff user's own access rights."""
from odoo import _, fields, http
from odoo.exceptions import AccessDenied
from odoo.http import request

from .base import ApiError, api_route, ids_list, money, ser_buyback, ser_question, ser_repair, ser_staff_user, to_date, to_float


class IconMobileStaffApi(http.Controller):

    def _check_staff(self, user):
        if not user.has_group('icon_base.group_icon_user'):
            raise ApiError(_('Your account is not allowed to use the staff app.'), 'forbidden', 403)

    @api_route('/staff/login', methods=('POST',))
    def staff_login(self, payload, session):
        login = (payload.get('login') or '').strip()
        password = payload.get('password') or ''
        if not login or not password:
            raise ApiError(_('Enter your login and password.'), 'validation_error')
        try:
            auth = request.env['res.users'].sudo().authenticate(
                {'type': 'password', 'login': login, 'password': password}, {'interactive': False})
        except AccessDenied:
            raise ApiError(_('Wrong login or password.'), 'access_denied', 401)
        user = request.env['res.users'].sudo().browse(auth['uid'])
        self._check_staff(user)
        token = request.env['icon.mobile.token'].sudo().issue(
            user, 'staff', payload.get('device_name'), payload.get('platform'))
        return {'token': token, 'role': 'staff', 'user': ser_staff_user(user)}

    @api_route('/staff/me', login=True, app='staff')
    def staff_me(self, payload, session):
        self._check_staff(request.env.user)
        return ser_staff_user(request.env.user)

    @api_route('/staff/jobs', login=True, app='staff')
    def staff_jobs(self, payload, session):
        user = request.env.user
        self._check_staff(user)
        scope = payload.get('scope', 'mine')   # mine | unassigned | all (managers)
        bb_domain = [('state', 'in', ('new', 'scheduled', 'inspected', 'purchased'))]
        rp_domain = [('state', 'in', ('booked', 'confirmed', 'in_progress', 'ready'))]
        if scope == 'unassigned':
            bb_domain.append(('agent_id', '=', False))
            rp_domain.append(('technician_id', '=', False))
        elif scope != 'all' or not user.has_group('icon_base.group_icon_manager'):
            bb_domain.append(('agent_id', '=', user.id))
            rp_domain.append(('technician_id', '=', user.id))
        if payload.get('date'):
            date = to_date(payload['date'])
            if not date:
                raise ApiError(_('Choose a valid date.'), 'validation_error')
            bb_domain.append(('pickup_date', '=', date))
            rp_domain.append(('booking_date', '=', date))
        pickups = request.env['icon.buyback.order'].search(bb_domain, order='pickup_date, pickup_slot, id')
        repairs = request.env['icon.repair.booking'].search(rp_domain, order='booking_date, booking_slot, id')
        return {
            'pickups': [ser_buyback(o) | {'customer': o.partner_id.name, 'city': o.city, 'phone': o.phone}
                        for o in pickups],
            'repairs': [ser_repair(b) | {'customer': b.partner_id.name, 'city': b.city, 'phone': b.phone}
                        for b in repairs],
            'today': fields.Date.to_string(fields.Date.context_today(user)),
        }

    # ------------------------------------------------------------------
    # pickups (buyback)
    # ------------------------------------------------------------------
    def _pickup(self, order_id):
        self._check_staff(request.env.user)
        order = request.env['icon.buyback.order'].browse(order_id).exists()
        if not order:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return order

    @api_route('/staff/pickups/<int:order_id>', login=True, app='staff')
    def pickup_detail(self, payload, session, order_id):
        order = self._pickup(order_id)
        questions = request.env['icon.buyback.question'].search(
            [('device_type', 'in', (False, order.model_id.device_type))])
        return ser_buyback(order, full=True) | {'questions': [ser_question(q) for q in questions]}

    @api_route('/staff/pickups/<int:order_id>/assign', methods=('POST',), login=True, app='staff')
    def pickup_assign(self, payload, session, order_id):
        order = self._pickup(order_id)
        if order.agent_id and order.agent_id != request.env.user:
            raise ApiError(_('This pickup is already assigned to %s.', order.agent_id.name), 'conflict', 409)
        order.agent_id = request.env.user
        if order.state == 'new' and (order.pickup_date or order.service_mode == 'store'):
            order.action_schedule()
        return ser_buyback(order, full=True)

    @api_route('/staff/pickups/<int:order_id>/inspection', methods=('POST',), login=True, app='staff')
    def pickup_inspection(self, payload, session, order_id):
        """Save IMEI + inspection findings; returns the recomputed price (does not confirm)."""
        order = self._pickup(order_id)
        if order.state not in ('new', 'scheduled'):
            raise ApiError(_('This pickup is already inspected.'), 'validation_error')
        vals = {}
        if payload.get('imei'):
            vals['imei'] = ''.join(c for c in str(payload['imei']) if c.isdigit())
        if 'option_ids' in payload:
            options = request.env['icon.buyback.option'].browse(ids_list(payload['option_ids'])).exists()
            vals['inspection_option_ids'] = [(6, 0, options.ids)]
        order.write(vals)
        return ser_buyback(order, full=True)

    @api_route('/staff/pickups/<int:order_id>/confirm', methods=('POST',), login=True, app='staff')
    def pickup_confirm(self, payload, session, order_id):
        order = self._pickup(order_id)
        order.action_inspect()
        if payload.get('final_price') is not None and request.env.user.has_group('icon_base.group_icon_manager'):
            price = to_float(payload['final_price'])
            if price is None:
                raise ApiError(_('Enter a valid price.'), 'validation_error')
            order.final_price = price
        return ser_buyback(order, full=True)

    @api_route('/staff/pickups/<int:order_id>/purchase', methods=('POST',), login=True, app='staff')
    def pickup_purchase(self, payload, session, order_id):
        order = self._pickup(order_id)
        order.action_create_purchase()
        return ser_buyback(order, full=True)

    @api_route('/staff/pickups/<int:order_id>/paid', methods=('POST',), login=True, app='staff')
    def pickup_paid(self, payload, session, order_id):
        order = self._pickup(order_id)
        vals = {}
        if payload.get('payout_method') in ('upi', 'bank', 'cash'):
            vals['payout_method'] = payload['payout_method']
        if payload.get('payout_reference'):
            vals['payout_reference'] = str(payload['payout_reference']).strip()
        if payload.get('upi_id'):
            vals['upi_id'] = str(payload['upi_id']).strip()
        order.write(vals)
        order.action_mark_paid()
        return ser_buyback(order, full=True)

    # ------------------------------------------------------------------
    # repairs
    # ------------------------------------------------------------------
    def _repair(self, booking_id):
        self._check_staff(request.env.user)
        booking = request.env['icon.repair.booking'].browse(booking_id).exists()
        if not booking:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return booking

    @api_route('/staff/repairs/<int:booking_id>', login=True, app='staff')
    def repair_detail(self, payload, session, booking_id):
        return ser_repair(self._repair(booking_id), full=True)

    @api_route('/staff/repairs/<int:booking_id>/assign', methods=('POST',), login=True, app='staff')
    def repair_assign(self, payload, session, booking_id):
        booking = self._repair(booking_id)
        if booking.technician_id and booking.technician_id != request.env.user:
            raise ApiError(_('This job is already assigned to %s.', booking.technician_id.name), 'conflict', 409)
        booking.technician_id = request.env.user
        return ser_repair(booking, full=True)

    @api_route('/staff/repairs/<int:booking_id>/status', methods=('POST',), login=True, app='staff')
    def repair_status(self, payload, session, booking_id):
        booking = self._repair(booking_id)
        if payload.get('imei'):
            booking.imei = ''.join(c for c in str(payload['imei']) if c.isdigit())
        if payload.get('note'):
            booking.message_post(body=str(payload['note'])[:2000])
        action = payload.get('action')
        actions = {'confirm': booking.action_confirm, 'start': booking.action_start,
                   'ready': booking.action_ready, 'done': booking.action_done}
        if action:
            if action not in actions:
                raise ApiError(_('Unknown action.'), 'validation_error')
            actions[action]()
        return ser_repair(booking, full=True)
