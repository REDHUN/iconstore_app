"""Customer app endpoints."""
import hashlib
import json
import logging

from psycopg2.errors import UniqueViolation

from odoo import _, fields, http
from odoo.exceptions import ConcurrencyError
from odoo.fields import Domain
from odoo.http import request

from odoo.addons.icon_base.controllers.utils import PIN_RE, UPI_RE
from .base import (ApiError, api_route, ids_list, money, prefetch_free_to_sell, ser_banner, ser_brand, ser_buyback,
                   ser_issue, ser_model,
                   ser_staff_user, ser_product_card, ser_question, ser_repair, ser_repair_price, ser_sale_order,
                   ser_store, ser_store_category, datetime_str, to_date, to_int, to_limit,
                   to_phone_types, has_image, image_url, selection_label)
from ..models.icon_mobile_otp import normalize_phone
from odoo.addons.icon_refurb.models.product_template import STOREFRONT_PHONE_TYPE_LABELS
from .market import ser_listing

_logger = logging.getLogger(__name__)

PAGE_SIZE = 20


class IconMobileCustomerApi(http.Controller):

    # ------------------------------------------------------------------
    # helpers
    # ------------------------------------------------------------------
    def _partner(self, session):
        return session.user_id.partner_id

    def _sellable_models(self):
        return Domain('is_published', '=', True) & Domain('variant_ids.buyback_base_price', '>', 0)

    def _repairable_models(self):
        return Domain('is_published', '=', True) & Domain('repair_price_ids', '!=', False)

    def _store_domain(self):
        website = request.env['website'].sudo().get_current_website()
        return Domain([('phone_type', 'in', ['new', 'refurbished']), ('sale_ok', '=', True), ('is_published', '=', True)]) \
            & Domain(website.website_domain())

    def _published_model(self, model_id):
        model = request.env['icon.device.model'].sudo().browse(to_int(model_id)).exists()
        if not model or not model.is_published:
            raise ApiError(_('Device not found.'), 'not_found', 404)
        return model

    def _address_vals(self, payload, required=True):
        vals = {k: (payload.get(k) or '').strip()[:250] or False for k in ('street', 'street2', 'city', 'zip')}
        vals['state_id'] = to_int(payload.get('state_id')) or False
        if required:
            missing = [k for k in ('street', 'city', 'zip') if not vals[k]]
            if missing:
                raise ApiError(_('Please fill in your address (%s).', ', '.join(missing)), 'validation_error')
        if vals['zip'] and not PIN_RE.match(vals['zip']):
            raise ApiError(_('Enter a valid 6 digit PIN code.'), 'validation_error')
        return vals

    def _check_date(self, value):
        date = to_date(value)
        if not date or date < fields.Date.context_today(request.env.user):
            raise ApiError(_('Choose a valid date from today onwards.'), 'validation_error')
        return date

    # ------------------------------------------------------------------
    # auth & profile
    # ------------------------------------------------------------------
    def _check_sms_login(self):
        if not request.env['icon.mobile.google']._sms_login_is_on():
            raise ApiError(_('Codes by SMS are switched off. Please update the iCON app and log in with Google.'),
                           'forbidden', 403)

    @api_route('/auth/google', methods=('POST',), retry_concurrency=True)
    def google_login(self, payload, session):
        """Log a customer in with the Firebase ID token of their Google account.

        Always as a customer: staff have a login and a password of their own.
        """
        user, is_new = request.env['icon.mobile.google'].sudo().log_in(payload.get('id_token'))
        if not user.active:
            raise ApiError(_('This account is disabled. Please contact iCON.'), 'forbidden', 403)
        if user.has_group('base.group_user'):
            raise ApiError(_('This is a staff account. Please use the staff login.'), 'forbidden', 403)
        token = request.env['icon.mobile.token'].sudo().issue(
            user, 'customer', payload.get('device_name'), payload.get('platform'))
        return {'token': token, 'role': 'customer', 'user': self._profile(user.partner_id), 'is_new': is_new}

    @api_route('/auth/otp/request', methods=('POST',))
    def otp_request(self, payload, session):
        self._check_sms_login()
        return request.env['icon.mobile.otp'].sudo().request_otp(payload.get('phone'))

    @api_route('/auth/otp/verify', methods=('POST',))
    def otp_verify(self, payload, session):
        self._check_sms_login()
        phone = request.env['icon.mobile.otp'].sudo().verify_otp(payload.get('phone'), payload.get('code'))
        Token = request.env['icon.mobile.token'].sudo()
        # One app for everyone: staff numbers get the staff role, everyone else the customer role.
        staff = request.env['res.users']._icon_find_staff_by_phone(phone)
        if staff:
            token = Token.issue(staff, 'staff', payload.get('device_name'), payload.get('platform'))
            return {'token': token, 'role': 'staff', 'user': ser_staff_user(staff), 'is_new': False}
        user = self._get_or_create_customer(phone, (payload.get('name') or '').strip()[:120])
        token = Token.issue(user, 'customer', payload.get('device_name'), payload.get('platform'))
        return {'token': token, 'role': 'customer', 'user': self._profile(user.partner_id),
                'is_new': not user.partner_id.email}

    def _get_or_create_customer(self, phone, name):
        Users = request.env['res.users'].sudo().with_context(active_test=False)
        user = Users.search([('login', '=', phone)], limit=1)
        if user:
            if not user.active:
                raise ApiError(_('This account is disabled. Please contact iCON.'), 'forbidden', 403)
            if user.has_group('base.group_user'):
                raise ApiError(_('This number belongs to an Odoo user without iCON app staff access. '
                                 'Ask your manager to enable "iCON App Staff" on your user.'), 'forbidden', 403)
            return user
        Partner = request.env['res.partner'].sudo()
        partner = Partner.search(['|', ('phone', '=', phone), ('phone', '=', f'+91{phone}')], limit=1)
        if partner and partner.with_context(active_test=False).user_ids:
            partner = Partner
        if not partner:
            partner = Partner.create({'name': name or f'Customer {phone[-4:]}', 'phone': phone,
                                      'country_id': request.env.ref('base.in').id})
        return Users.with_context(no_reset_password=True).create({
            'name': partner.name, 'login': phone, 'partner_id': partner.id,
            'group_ids': [(6, 0, [request.env.ref('base.group_portal').id])],
        })

    def _phone_is_proven(self, partner):
        """Whether the customer logs in with this number, by a code sent to it.

        The number of a customer who logs in with Google is only what they typed.
        """
        phone = normalize_phone(partner.phone)
        return bool(phone) and phone in partner.sudo().user_ids.mapped('login')

    def _need_phone(self, partner):
        if not partner.phone:
            raise ApiError(_('Please add your mobile number first, so that we can reach you.'), 'phone_required')

    def _profile(self, partner):
        return {'id': partner.id, 'name': partner.name, 'phone': partner.phone or None,
                'phone_verified': self._phone_is_proven(partner), 'email': partner.email,
                'street': partner.street, 'street2': partner.street2, 'city': partner.city,
                'zip': partner.zip, 'state_id': partner.state_id.id or None, 'state': partner.state_id.name or None}

    @api_route('/session', login=True)
    def session_info(self, payload, session):
        """Which screens the app should show for the current token."""
        user = session.user_id
        if session.app == 'staff':
            if not user.has_group('icon_base.group_icon_user'):
                raise ApiError(_('Your staff access was removed. Please log in again.'), 'unauthorized', 401)
            return {'role': 'staff', 'user': ser_staff_user(user)}
        return {'role': 'customer', 'user': self._profile(user.partner_id)}

    @api_route('/auth/logout', methods=('POST',), login=True)
    def logout(self, payload, session):
        session.sudo().active = False
        return True

    @api_route('/me', methods=('GET',), login=True, app='customer')
    def me(self, payload, session):
        return self._profile(self._partner(session))

    @api_route('/me', methods=('PUT', 'POST'), login=True, app='customer')
    def me_update(self, payload, session):
        partner = self._partner(session).sudo()
        vals = {}
        if payload.get('name'):
            vals['name'] = payload['name'].strip()[:120]
        if 'email' in payload:
            email = (payload.get('email') or '').strip()[:254]
            if email and '@' not in email:
                raise ApiError(_('Enter a valid email address.'), 'validation_error')
            vals['email'] = email or False
        if 'phone' in payload:
            phone = normalize_phone(payload.get('phone'))
            if not phone:
                raise ApiError(_('Enter a valid 10 digit mobile number.'), 'validation_error')
            if phone != normalize_phone(partner.phone):
                if self._phone_is_proven(partner):
                    raise ApiError(_('You log in with this number, so it cannot be changed here.'), 'validation_error')
                vals['phone'] = phone
        if any(k in payload for k in ('street', 'city', 'zip')):
            vals.update(self._address_vals(payload, required=False))
        partner.write(vals)
        if vals.get('name'):
            session.user_id.sudo().name = vals['name']
        return self._profile(partner)

    @api_route('/me/delete', methods=('POST',), login=True, app='customer', retry_concurrency=True)
    def me_delete(self, payload, session):
        """Delete the account of this customer. There is no way back."""
        user = session.user_id.sudo()
        if not user.share:
            raise ApiError(_('This is a staff account. Please ask your manager to remove it.'), 'forbidden', 403)
        user._deactivate_portal_user()
        return True

    @api_route('/devices', methods=('POST',), login=True)
    def register_device(self, payload, session):
        push_token = payload.get('push_token') or False
        if push_token:
            # One phone, one customer: who was logged in on it before must not
            # leave their messages here.
            session.sudo().search([('push_token', '=', push_token), ('id', '!=', session.id)]).write(
                {'push_token': False})
        session.sudo().write({'push_token': push_token,
                              'platform': payload.get('platform') if payload.get('platform') in ('android', 'ios', 'web') else session.platform})
        return True

    # ------------------------------------------------------------------
    # catalog
    # ------------------------------------------------------------------
    @api_route('/config')
    def config(self, payload, session):
        order = request.env['icon.buyback.order']
        return {
            'currency': {'symbol': request.env.company.currency_id.symbol, 'name': request.env.company.currency_id.name},
            'slots': [{'key': k, 'label': v} for k, v in order._fields['pickup_slot'].selection],
            'states': [{'id': s.id, 'name': s.name} for s in
                       request.env['res.country.state'].sudo().search([('country_id.code', '=', 'IN')])],
            'payout_methods': [{'key': 'upi', 'label': 'UPI'}, {'key': 'bank', 'label': 'Bank Transfer'},
                               {'key': 'cash', 'label': 'Cash'}],
            'support_phone': request.env.company.phone, 'support_email': request.env.company.email,
        }

    @api_route('/home')
    def home(self, payload, session):
        env = request.env
        products = env['product.template'].sudo().search(self._store_domain())
        return {
            'brands': [ser_brand(b) for b in env['icon.device.brand'].sudo().search(
                [('is_published', '=', True), ('is_popular', '=', True)], limit=12)],
            'deals': [ser_product_card(p) for p in products.sorted(lambda p: (-p.refurb_saving_pct, p.id))[:10]],
            'store_categories': [ser_store_category(c, with_count=False) for c in self._store_categories()],
        }

    @api_route('/brands')
    def brands(self, payload, session):
        service = payload.get('service', 'sell')
        domain = [('is_published', '=', True)]
        if service == 'sell':
            domain.append(('model_ids.variant_ids.buyback_base_price', '>', 0))
        elif service == 'repair':
            domain.append(('model_ids.is_published', '=', True))
        return [ser_brand(b) for b in request.env['icon.device.brand'].sudo().search(domain)]

    @api_route('/repair/series')
    def repair_series(self, payload, session):
        brand_id = to_int(payload.get('brand_id'))
        domain = [('is_published', '=', True), ('series', '!=', False)]
        if brand_id:
            domain.append(('brand_id', '=', brand_id))
        models_with_series = request.env['icon.device.model'].sudo().search(domain)
        seen = []
        seen_set = set()
        for m in models_with_series:
            s = (m.series or '').strip()
            if s and s not in seen_set:
                seen_set.add(s)
                seen.append(s)
        return seen

    @api_route('/models')
    def models(self, payload, session):
        service = payload.get('service', 'sell')
        if service in ('all', 'repair'):
            domain = Domain('is_published', '=', True)
        else:
            domain = self._sellable_models()
        if to_int(payload.get('brand_id')):
            domain &= Domain('brand_id', '=', to_int(payload['brand_id']))
        if payload.get('popular') == '1':
            domain &= Domain('is_popular', '=', True)
        if payload.get('series'):
            domain &= Domain('series', '=', payload['series'])
        if payload.get('q'):
            domain &= Domain('display_name', 'ilike', payload['q'])
        limit = to_limit(payload.get('limit'), 100, 200)
        offset = max(to_int(payload.get('offset')) or 0, 0)
        return [ser_model(m) for m in request.env['icon.device.model'].sudo().search(domain, limit=limit, offset=offset)]

    @api_route('/models/<int:model_id>')
    def model_detail(self, payload, session, model_id):
        return ser_model(self._published_model(model_id), full=True)

    @api_route('/stores')
    def stores(self, payload, session):
        domain = [('is_published', '=', True)]
        service = payload.get('service')
        if service in ('sell', 'buy', 'repair'):
            domain.append((f'offers_{service}', '=', True))
        return [ser_store(s) for s in request.env['icon.store'].sudo().search(domain)]

    # ------------------------------------------------------------------
    # sell phone
    # ------------------------------------------------------------------
    @api_route('/sell/questions')
    def sell_questions(self, payload, session):
        model = self._published_model(payload.get('model_id')) if payload.get('model_id') else None
        domain = [('device_type', 'in', (False, model.device_type))] if model else []
        return [ser_question(q) for q in request.env['icon.buyback.question'].sudo().search(domain)]

    def _quote(self, payload):
        variant = request.env['icon.device.variant'].sudo().browse(to_int(payload.get('variant_id'))).exists()
        if not variant or not variant.model_id.is_published or variant.buyback_base_price <= 0:
            raise ApiError(_('Device variant not found.'), 'not_found', 404)
        questions = request.env['icon.buyback.question'].sudo().search(
            [('device_type', 'in', (False, variant.model_id.device_type))])
        options = request.env['icon.buyback.option'].sudo().browse(ids_list(payload.get('option_ids'))).exists()
        options = options.filtered(lambda o: o.question_id in questions)
        missing = questions.filtered(lambda q: q.question_type == 'single' and q not in options.question_id)
        if missing:
            raise ApiError(_('Please answer: %s', missing[0].name), 'validation_error')
        return variant, options, variant._icon_buyback_quote(options)

    @api_route('/sell/quote', methods=('POST',))
    def sell_quote(self, payload, session):
        variant, options, quote = self._quote(payload)
        return {
            'variant': variant.display_name, 'max_price': money(quote['base']), 'price': money(quote['price']),
            'deductions': [{'label': o.name, 'amount': money(a)} for o, a in quote['lines']],
        }

    @api_route('/sell/requests', methods=('POST',), login=True, app='customer')
    def sell_create(self, payload, session):
        variant, options, quote = self._quote(payload)
        partner = self._partner(session)
        self._need_phone(partner)
        mode = 'store' if payload.get('service_mode') == 'store' else 'pickup'
        payout = payload.get('payout_method') if payload.get('payout_method') in ('upi', 'bank', 'cash') else 'upi'
        upi = (payload.get('upi_id') or '').strip()
        if upi and not UPI_RE.match(upi):
            raise ApiError(_('Enter a valid UPI ID, e.g. name@okbank.'), 'validation_error')
        vals = {
            'partner_id': partner.id, 'variant_id': variant.id, 'option_ids': [(6, 0, options.ids)],
            'source': 'app', 'service_mode': mode, 'phone': partner.phone, 'email': partner.email,
            'payout_method': payout, 'upi_id': upi or False,
            'customer_note': (payload.get('note') or '').strip() or False,
        }
        if mode == 'store':
            store = request.env['icon.store'].sudo().browse(to_int(payload.get('store_id'))).exists()
            if not store:
                raise ApiError(_('Choose a store.'), 'validation_error')
            vals['store_id'] = store.id
        else:
            vals.update(self._address_vals(payload))
            vals['pickup_date'] = self._check_date(payload.get('pickup_date'))
            slots = dict(request.env['icon.buyback.order']._fields['pickup_slot'].selection)
            if payload.get('pickup_slot') not in slots:
                raise ApiError(_('Choose a time slot.'), 'validation_error')
            vals['pickup_slot'] = payload['pickup_slot']
        order = request.env['icon.buyback.order'].sudo().create(vals)
        order.message_subscribe(partner_ids=partner.ids)
        template = request.env.ref('icon_buyback.mail_template_buyback_confirmation', raise_if_not_found=False)
        if template and order.email:
            template.sudo().send_mail(order.id)
        return ser_buyback(order, full=True)

    def _my_buyback(self, session, order_id):
        order = request.env['icon.buyback.order'].sudo().browse(order_id).exists()
        if not order or order.partner_id.commercial_partner_id != self._partner(session).commercial_partner_id:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return order

    @api_route('/sell/requests', login=True, app='customer')
    def sell_list(self, payload, session):
        orders = request.env['icon.buyback.order'].sudo().search(
            [('partner_id', 'child_of', self._partner(session).commercial_partner_id.id)], limit=100)
        return [ser_buyback(o) for o in orders]

    @api_route('/sell/requests/<int:order_id>', login=True, app='customer')
    def sell_detail(self, payload, session, order_id):
        return ser_buyback(self._my_buyback(session, order_id), full=True)

    @api_route('/sell/requests/<int:order_id>/cancel', methods=('POST',), login=True, app='customer')
    def sell_cancel(self, payload, session, order_id):
        order = self._my_buyback(session, order_id)
        if order.state not in ('new', 'scheduled'):
            raise ApiError(_('This request can no longer be cancelled. Please contact us.'), 'validation_error')
        order.action_cancel()
        order.message_post(body=_('Cancelled by the customer from the mobile app.'))
        return ser_buyback(order, full=True)

    # ------------------------------------------------------------------
    # repair
    # ------------------------------------------------------------------
    @api_route('/repair/issues')
    def repair_issues(self, payload, session):
        return [ser_issue(i) for i in request.env['icon.repair.issue'].sudo().search([])]

    @api_route('/repair/prices')
    def repair_prices(self, payload, session):
        model = self._published_model(payload.get('model_id'))
        return [ser_repair_price(p) for p in model.repair_price_ids]

    @api_route('/repair/bookings', methods=('POST',), login=True, app='customer')
    def repair_create(self, payload, session):
        model = self._published_model(payload.get('model_id'))
        prices = request.env['icon.repair.price'].sudo().browse(ids_list(payload.get('price_ids'))).exists()
        prices = prices.filtered(lambda p: p.model_id == model)
        issues = request.env['icon.repair.issue'].sudo().browse(ids_list(payload.get('issue_ids'))).exists()
        covered_issue_ids = set(prices.mapped('issue_id').ids)
        extra_issues = issues.filtered(lambda i: i.id not in covered_issue_ids)
        if not prices and not extra_issues:
            raise ApiError(_('Select at least one repair.'), 'validation_error')
        partner = self._partner(session)
        self._need_phone(partner)
        mode = payload.get('service_mode') if payload.get('service_mode') in ('doorstep', 'pickup', 'store') else 'doorstep'
        slots = dict(request.env['icon.repair.booking']._fields['booking_slot'].selection)
        if payload.get('booking_slot') not in slots:
            raise ApiError(_('Choose a time slot.'), 'validation_error')
        line_vals = [(0, 0, {
            'repair_price_id': p.id, 'issue_id': p.issue_id.id, 'price': p.price,
            'warranty_months': p.warranty_months,
        }) for p in prices]
        line_vals.extend((0, 0, {
            'issue_id': iss.id, 'price': 0.0,
            'warranty_months': iss.default_warranty_months,
        }) for iss in extra_issues)
        vals = {
            'partner_id': partner.id, 'model_id': model.id, 'source': 'app', 'service_mode': mode,
            'phone': partner.phone, 'email': partner.email,
            'booking_date': self._check_date(payload.get('booking_date')), 'booking_slot': payload['booking_slot'],
            'customer_note': (payload.get('note') or '').strip() or False,
            'line_ids': line_vals,
        }
        if mode == 'store':
            store = request.env['icon.store'].sudo().browse(to_int(payload.get('store_id'))).exists()
            if not store:
                raise ApiError(_('Choose a store.'), 'validation_error')
            vals['store_id'] = store.id
        else:
            vals.update(self._address_vals(payload))
        booking = request.env['icon.repair.booking'].sudo().create(vals)
        booking.message_subscribe(partner_ids=partner.ids)
        template = request.env.ref('icon_repair.mail_template_repair_confirmation', raise_if_not_found=False)
        if template and booking.email:
            template.sudo().send_mail(booking.id)
        return ser_repair(booking, full=True)

    def _my_repair(self, session, booking_id):
        booking = request.env['icon.repair.booking'].sudo().browse(booking_id).exists()
        if not booking or booking.partner_id.commercial_partner_id != self._partner(session).commercial_partner_id:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return booking

    @api_route('/repair/bookings', login=True, app='customer')
    def repair_list(self, payload, session):
        bookings = request.env['icon.repair.booking'].sudo().search(
            [('partner_id', 'child_of', self._partner(session).commercial_partner_id.id)], limit=100)
        return [ser_repair(b) for b in bookings]

    @api_route('/repair/bookings/<int:booking_id>', login=True, app='customer')
    def repair_detail(self, payload, session, booking_id):
        return ser_repair(self._my_repair(session, booking_id), full=True)

    @api_route('/repair/bookings/<int:booking_id>/cancel', methods=('POST',), login=True, app='customer')
    def repair_cancel(self, payload, session, booking_id):
        booking = self._my_repair(session, booking_id)
        if booking.state not in ('booked', 'confirmed'):
            raise ApiError(_('This repair can no longer be cancelled. Please contact us.'), 'validation_error')
        booking.action_cancel()
        booking.message_post(body=_('Cancelled by the customer from the mobile app.'))
        return ser_repair(booking, full=True)

    # ------------------------------------------------------------------
    # refurbished shop
    # ------------------------------------------------------------------
    def _store_categories(self):
        return request.env['icon.store.category'].sudo().search([('is_published', '=', True)])

    @api_route('/shop/home')
    def shop_home(self, payload, session):
        """Everything the store home screen shows: banners, categories, top deals, brands."""
        env = request.env
        Banner = env['icon.store.banner'].sudo()
        Product = env['product.template'].sudo()
        base_domain = self._store_domain()
        # Scoped to the Store tab, when the app said which one: everything this
        # endpoint reports -- deals, brands, the condition counts -- is then
        # about the shelf the shopper is actually looking at.
        scope = to_phone_types(payload)
        if scope:
            base_domain &= Domain('phone_type', 'in', scope)
        all_products = Product.search(base_domain)
        phone_type = payload.get('phone_type')
        if phone_type:
            if phone_type not in ('new', 'refurbished'):
                raise ApiError(_('Invalid phone type.'), 'validation_error')
            products = all_products.filtered(lambda p: p.phone_type == phone_type)
        else:
            products = all_products
        deals = products.sorted(lambda p: (-p.refurb_saving_pct, p.id))[:to_limit(payload.get('limit'), 6, 50)]
        brands = products.mapped('device_model_id.brand_id').sorted('sequence')
        section_limit = to_limit(payload.get('limit'), 6, 50)
        type_counts = {
            row[0]: row[1]
            for row in Product._read_group(base_domain, groupby=['phone_type'], aggregates=['__count'])
            if row[0]
        }
        phone_types = [
            # The storefront's wording, not the back office's: this list is
            # shown to shoppers, and it has to read the same as the badge on
            # the cards it filters down to.
            {'key': key,
             'label': STOREFRONT_PHONE_TYPE_LABELS.get(key, label),
             'count': type_counts.get(key, 0)}
            for key, label in Product._fields['phone_type'].selection
            if type_counts.get(key, 0) > 0
        ]
        def _type_section(kind):
            matched = all_products.filtered(lambda p: p.phone_type == kind)
            return [
                ser_product_card(p)
                for p in matched.sorted(lambda p: (p.create_date, p.id), reverse=True)[:section_limit]
            ]

        return {
            'banners': [ser_banner(b) for b in Banner.search(Banner._classic_home_domain())],
            'categories': [ser_store_category(c) for c in self._store_categories()],
            'phone_types': phone_types,
            'deals': [ser_product_card(p) for p in deals],
            'new_phones': _type_section('new'),
            'refurbished_phones': _type_section('refurbished'),
            'brands': [ser_brand(b) for b in brands],
            'total': len(products),
            'usps': [
                {'icon': 'warranty', 'label': '12-month warranty'},
                {'icon': 'replacement', 'label': '7-day replacement'},
                {'icon': 'delivery', 'label': 'Free delivery'},
            ],
        }

    @api_route('/shop/categories')
    def shop_categories(self, payload, session):
        return [ser_store_category(c) for c in self._store_categories()]

    @api_route('/shop/banners')
    def shop_banners(self, payload, session):
        Banner = request.env['icon.store.banner'].sudo()
        return [ser_banner(b) for b in Banner.search(Banner._classic_home_domain())]

    def _shop_product_cards(self, products):
        # Free stock for every variant on the page in one computation, so a
        # card's In stock costs no query per product.
        per_variant = prefetch_free_to_sell(products)
        return [ser_product_card(product, per_variant=per_variant) for product in products]

    @api_route('/shop/products')
    def shop_products(self, payload, session):
        domain = self._store_domain()
        # The Store tab the shopper is on, when the app said which: Brand New
        # searches sealed stock, iCON Renewed searches refurbished and
        # pre-owned. A single `phone_type` filter still works on top of it.
        phone_types = to_phone_types(payload)
        if phone_types:
            domain &= Domain('phone_type', 'in', phone_types)
        if payload.get('phone_type'):
            if payload['phone_type'] not in ('new', 'refurbished'):
                raise ApiError(_('Invalid phone type.'), 'validation_error')
            domain &= Domain('phone_type', '=', payload['phone_type'])
        if to_int(payload.get('category_id')):
            category = request.env['icon.store.category'].sudo().browse(
                to_int(payload['category_id'])).exists()
            if not category:
                raise ApiError(_('Category not found.'), 'not_found', 404)
            domain &= Domain(category._product_domain())
        if to_int(payload.get('brand_id')):
            domain &= Domain('device_model_id.brand_id', '=', to_int(payload['brand_id']))
        if payload.get('q'):
            domain &= Domain('name', 'ilike', payload['q'])
        if to_int(payload.get('min_price')):
            domain &= Domain('list_price', '>=', to_int(payload['min_price']))
        if to_int(payload.get('max_price')):
            domain &= Domain('list_price', '<=', to_int(payload['max_price']))
        order = {'price_asc': 'list_price asc', 'price_desc': 'list_price desc',
                 'newest': 'create_date desc'}.get(payload.get('sort'), 'website_sequence asc, id desc')
        page = max(to_int(payload.get('page'), 1), 1)
        Product = request.env['product.template'].sudo()
        total = Product.search_count(domain)
        products = Product.search(domain, order=order, limit=PAGE_SIZE, offset=(page - 1) * PAGE_SIZE)
        brand_domain = self._store_domain()
        if phone_types:
            brand_domain &= Domain('phone_type', 'in', phone_types)
        if payload.get('phone_type'):
            brand_domain &= Domain('phone_type', '=', payload['phone_type'])
        brands = Product.search(brand_domain).mapped('device_model_id.brand_id').sorted('sequence')
        return {'items': self._shop_product_cards(products), 'page': page, 'total': total,
                'has_more': page * PAGE_SIZE < total, 'brands': [ser_brand(b) for b in brands]}

    @api_route('/shop/products/<int:product_id>')
    def shop_product(self, payload, session, product_id):
        template = request.env['product.template'].sudo().search(
            self._store_domain() & Domain('id', '=', product_id), limit=1)
        if not template:
            raise ApiError(_('Product not found.'), 'not_found', 404)
        device = template.device_model_id
        data = ser_product_card(template)
        images = []
        # ``gallery`` is ``images`` with what the app needs to place each one:
        # a cutout floats on the navy stage, anything else gets a white card.
        # ``images`` stays exactly as it was for the apps that read it. ``large``
        # is the same photo with twice the detail, for the page's one big picture:
        # 512 pixels are fewer than a phone's screen is wide.
        gallery = []
        if data.get('image'):
            images.append(data['image'])
            gallery.append({'url': data['image'], 'large': image_url(template, 'image_1024'),
                            'cutout': template.image_is_cutout})
        if 'product_template_image_ids' in template._fields:
            for extra in template.product_template_image_ids.sorted('sequence'):
                extra_url = image_url(extra)
                if extra_url and extra_url not in images:
                    images.append(extra_url)
                    gallery.append({'url': extra_url, 'large': image_url(extra, 'image_1024'),
                                    'cutout': extra.image_is_cutout})
        color_value_ids = set()
        for line in template.attribute_line_ids:
            attr_name = (line.attribute_id.name or '').strip().lower()
            if line.attribute_id.display_type == 'color' or 'color' in attr_name or 'colour' in attr_name:
                color_value_ids.update(line.product_template_value_ids.ids)

        # Build fallback images per color value so e.g. uploading a Purple photo
        # on one Purple variant applies to all storage/condition Purple variants.
        color_media = {}
        serialized_raw = []
        for p in template.product_variant_ids:
            v_data = self._serialize_variant(p)
            serialized_raw.append((p, v_data))
            if v_data['images']:
                for vid in p.product_template_attribute_value_ids.ids:
                    if vid in color_value_ids and vid not in color_media:
                        color_media[vid] = (v_data['image'], v_data['images'], v_data['gallery'])

        variants_out = []
        for p, v_data in serialized_raw:
            if not v_data['images']:
                for vid in p.product_template_attribute_value_ids.ids:
                    if vid in color_media:
                        image, v_images, v_gallery = color_media[vid]
                        v_data.update(image=image, images=list(v_images), gallery=[dict(g) for g in v_gallery])
                        break
            variants_out.append(v_data)

        data.update({
            'images': images,
            'gallery': gallery,
            'description': template.description_ecommerce or '',
            'specs': device._spec_values() if device else {},
            'attributes': [{
                'id': line.attribute_id.id, 'name': line.attribute_id.name,
                'display_type': line.attribute_id.display_type,
                'values': [{'id': v.id, 'name': v.name, 'color': v.html_color or None,
                            'price_extra': money(v.price_extra)} for v in line.product_template_value_ids],
            } for line in template.attribute_line_ids],
            'variants': variants_out,
        })
        return data

    def _serialize_variant(self, variant):
        v_images = []
        v_gallery = []
        v_img = image_url(variant) if has_image(variant, 'image_variant_128') else None
        if v_img:
            v_images.append(v_img)
            v_gallery.append({'url': v_img, 'large': image_url(variant, 'image_1024'),
                              'cutout': variant.image_variant_is_cutout})
        if 'product_variant_image_ids' in variant._fields:
            for extra in variant.product_variant_image_ids.sorted('sequence'):
                u = image_url(extra)
                if u and u not in v_images:
                    v_images.append(u)
                    v_gallery.append({'url': u, 'large': image_url(extra, 'image_1024'),
                                      'cutout': extra.image_is_cutout})
        return {
            'product_id': variant.id,
            'value_ids': variant.product_template_attribute_value_ids.ids,
            'price': money(variant.lst_price),
            # free_qty, not qty_available: checkout re-checks what is free to
            # promise, so a phone already reserved for someone else must not
            # offer an Add to cart that the order would then refuse.
            'in_stock': variant.free_qty > 0,
            'qty_available': int(max(variant.free_qty, 0)),
            'image': v_img,
            'images': v_images,
            'gallery': v_gallery,
        }

    # ------------------------------------------------------------------
    # "Notify me" for a sold-out phone
    # ------------------------------------------------------------------
    def _ser_stock_alert(self, alert):
        return {'id': alert.id, 'product_id': alert.product_id.id, 'template_id': alert.product_tmpl_id.id,
                'state': alert.state, 'created_at': datetime_str(alert.create_date)}

    def _waiting_alert(self, session, product_id):
        """This customer's own waiting alert for a variant, and nobody else's."""
        return request.env['icon.stock.alert'].sudo().search([
            ('partner_id', '=', self._partner(session).id),
            ('product_id', '=', product_id), ('state', '=', 'waiting')], limit=1)

    @api_route('/shop/stock-alerts', methods=('GET',), login=True, app='customer')
    def stock_alerts(self, payload, session):
        alerts = request.env['icon.stock.alert'].sudo().search([
            ('partner_id', '=', self._partner(session).id), ('state', '=', 'waiting')])
        return {'product_ids': alerts.product_id.ids}

    @api_route('/shop/stock-alerts', methods=('POST',), login=True, app='customer', retry_concurrency=True)
    def stock_alert_create(self, payload, session):
        # The id is a product.product, as on a cart line: the customer is
        # waiting for the colour and storage they chose, not for any of them.
        variant = request.env['product.product'].sudo().browse(to_int(payload.get('product_id'))).exists()
        if not variant or not variant.active or not request.env['product.template'].sudo().search_count(
                self._store_domain() & Domain('id', '=', variant.product_tmpl_id.id)):
            raise ApiError(_('Product not found.'), 'not_found', 404)
        if variant.free_qty > 0:
            raise ApiError(_('This phone is in stock. You can order it now.'), 'in_stock')
        existing = self._waiting_alert(session, variant.id)
        if existing:
            return self._ser_stock_alert(existing)
        try:
            alert = request.env['icon.stock.alert'].sudo().create({
                'partner_id': self._partner(session).id, 'product_id': variant.id})
        except UniqueViolation as exc:
            # A double tap: the other request committed after ours began, so
            # its row is invisible here. A fresh transaction will find it.
            raise ConcurrencyError('Concurrent stock alert created') from exc
        return self._ser_stock_alert(alert)

    @api_route('/shop/stock-alerts/<int:product_id>/cancel', methods=('POST',), login=True, app='customer')
    def stock_alert_cancel(self, payload, session, product_id):
        # Nothing to cancel is not an error: the message may have gone out a
        # moment before the tap, and what the customer wanted is true either way.
        self._waiting_alert(session, product_id).write({'state': 'cancelled'})
        return {'product_id': product_id, 'state': 'cancelled'}

    @api_route('/shop/orders', methods=('POST',), login=True, app='customer', retry_concurrency=True,
               queue_products=True)
    def shop_order(self, payload, session):
        partner = self._partner(session)
        Order = request.env['sale.order'].sudo()
        key = payload.get('idempotency_key')
        digest = False
        if key is not None:
            if not isinstance(key, str) or not key.strip() or len(key) > 128:
                raise ApiError(_('Invalid checkout reference.'), 'validation_error')
            digest = hashlib.sha256(json.dumps(payload, sort_keys=True).encode()).hexdigest()
            previous = Order.search([('partner_id', '=', partner.id), ('icon_checkout_key', '=', key)], limit=1)
            if previous:
                if previous.icon_checkout_digest != digest:
                    raise ApiError(_('The checkout reference belongs to another cart.'), 'validation_error', 409)
                return ser_sale_order(previous, full=True)
        self._need_phone(partner)
        lines = payload.get('lines') or []
        if not isinstance(lines, list) or not all(isinstance(line, dict) for line in lines):
            raise ApiError(_('Invalid cart.'), 'validation_error')
        Product = request.env['product.product'].sudo()
        order_lines = []
        gross_total = 0.0
        requested = {}
        for line in lines:
            product = Product.browse(to_int(line.get('product_id'))).exists()
            qty = max(to_int(line.get('qty'), 1), 1)
            if not product or not request.env['product.template'].sudo().search_count(
                    self._store_domain() & Domain('id', '=', product.product_tmpl_id.id)):
                raise ApiError(_('A product in your cart is no longer available.'), 'validation_error')
            # product.product and product.template ids overlap, so a cart line
            # built from a template id can resolve to a real but unrelated
            # variant. When the client says which product the line came from,
            # a mismatch is a bug in the cart, not an order to place.
            claimed_template = to_int(line.get('template_id'))
            if claimed_template and claimed_template != product.product_tmpl_id.id:
                raise ApiError(_('A product in your cart is no longer available.'), 'validation_error')
            requested[product.id] = requested.get(product.id, 0) + qty
            if product.free_qty < requested[product.id]:
                raise ApiError(_('%s is out of stock.', product.display_name), 'out_of_stock')
            order_lines.append((0, 0, {'product_id': product.id, 'product_uom_qty': qty}))
            gross_total += (product.lst_price or 0.0) * qty
        if not order_lines:
            raise ApiError(_('Your cart is empty.'), 'validation_error')
        exchange_payload = payload.get('exchange')
        exchange_info = None
        exchange_credit = 0.0
        if exchange_payload:
            if not isinstance(exchange_payload, dict):
                raise ApiError(_('Invalid exchange details.'), 'validation_error')
            ex_variant, ex_options, ex_quote = self._quote(exchange_payload)
            exchange_credit = money(min(ex_quote['price'], gross_total))
            if exchange_credit > 0:
                credit_product = request.env['sale.order'].sudo()._get_exchange_credit_product()
                order_lines.append((0, 0, {
                    'product_id': credit_product.id,
                    'name': _('Exchange Credit (%s)', ex_variant.display_name),
                    'product_uom_qty': 1,
                    'price_unit': -exchange_credit,
                    'tax_ids': [(5, 0, 0)],
                }))
            exchange_info = (ex_variant, ex_options)
        address = self._address_vals(payload)
        changes = {k: v for k, v in address.items() if v and
                   (partner[k].id if partner._fields[k].type == 'many2one' else partner[k]) != v}
        if changes:
            partner.sudo().write(changes)
        payment = payload.get('payment_method') if payload.get('payment_method') in ('online', 'cod') else 'online'
        website = request.env['website'].sudo().get_current_website()
        order_vals = {
            'partner_id': partner.id, 'website_id': website.id, 'order_line': order_lines,
            'require_payment': payment == 'online', 'client_order_ref': 'iCON App',
            'note': _('Cash on delivery') if payment == 'cod' else False,
            'exchange_credit': exchange_credit,
        }
        if key is not None:
            order_vals.update(icon_checkout_key=key, icon_checkout_digest=digest)
        try:
            order = Order.create(order_vals)
        except UniqueViolation as exc:
            if key is not None and exc.diag.constraint_name == 'sale_order_icon_checkout_unique':
                # A simultaneous request committed this key after our transaction began.
                raise ConcurrencyError('Concurrent checkout completed') from exc
            raise
        if exchange_info:
            ex_variant, ex_options = exchange_info
            buyback_vals = {
                'partner_id': partner.id,
                'variant_id': ex_variant.id,
                'option_ids': [(6, 0, ex_options.ids)],
                'source': 'app',
                'service_mode': 'pickup',
                'phone': partner.phone,
                'email': partner.email,
                'payout_method': 'exchange',
                'exchange_sale_order_id': order.id,
                'customer_note': _('Exchange applied to order %s', order.name),
            }
            buyback_vals.update({k: v for k, v in address.items() if v})
            buyback = request.env['icon.buyback.order'].sudo().create(buyback_vals)
            buyback.message_subscribe(partner_ids=partner.ids)
            order.write({'exchange_buyback_id': buyback.id})
        if payment == 'cod' or order.amount_total <= 0:
            order.action_confirm()
        order.message_subscribe(partner_ids=partner.ids)
        return ser_sale_order(order, full=True)

    def _my_sale_order(self, session, order_id):
        order = request.env['sale.order'].sudo().browse(order_id).exists()
        if not order or order.partner_id.commercial_partner_id != self._partner(session).commercial_partner_id:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return order

    @api_route('/shop/orders', login=True, app='customer')
    def shop_orders(self, payload, session):
        orders = request.env['sale.order'].sudo().search(
            [('partner_id', 'child_of', self._partner(session).commercial_partner_id.id),
             ('order_line', '!=', False)], limit=100)
        return [ser_sale_order(o) for o in orders]

    @api_route('/shop/orders/<int:order_id>', login=True, app='customer')
    def shop_order_detail(self, payload, session, order_id):
        return ser_sale_order(self._my_sale_order(session, order_id), full=True)

    # ------------------------------------------------------------------
    # in-app payment (Razorpay)
    # ------------------------------------------------------------------
    # The app opens Razorpay's own sheet rather than the website's payment
    # page: /razorpay hands it what it needs to open, /verify is the word of
    # the server on what came back out of it, and /cancel closes the loop on a
    # sheet the buyer dismissed. Nothing the sheet reports is trusted on its
    # own — only a signature this server recomputes confirms an order.

    def _razorpay_tx(self, order, rzp_order_id):
        Tx = request.env['payment.transaction'].sudo()
        if not rzp_order_id:
            return Tx.browse()
        tx = Tx.search([('icon_razorpay_order_id', '=', rzp_order_id)], limit=1)
        if tx and order not in tx.sale_order_ids:
            raise ApiError(_('That payment belongs to another order.'), 'validation_error')
        if not tx and order.icon_razorpay_order_id != rzp_order_id:
            # The signature covers the Razorpay order, not ours. A payment made
            # somewhere else on the same account has a perfectly valid one.
            raise ApiError(_('That payment was not made for this order.'), 'validation_error')
        return tx

    @api_route('/shop/orders/<int:order_id>/razorpay', methods=('POST',), login=True, app='customer')
    def shop_order_razorpay(self, payload, session, order_id):
        order = self._my_sale_order(session, order_id)
        # The staff can confirm an order before it is paid. It can still be paid then.
        if order.state not in ('draft', 'sent') and not order._icon_can_pay():
            raise ApiError(_('This order has already been confirmed.'), 'validation_error')
        if order.amount_total <= 0:
            raise ApiError(_('This order has nothing left to pay.'), 'validation_error')
        if order._icon_amount_due() <= 0:
            raise ApiError(_('A payment for this order is already being processed.'), 'validation_error')
        # Nothing is reserved while an order waits for payment, so look again
        # before taking the money. A confirmed order has its phone already.
        for product, qty in order._icon_wanted_quantities().items():
            if order.state in ('draft', 'sent') and product.free_qty < qty:
                raise ApiError(_('%s is out of stock.', product.display_name), 'out_of_stock')
        return request.env['icon.razorpay'].sudo().create_order(order)

    @api_route('/shop/orders/<int:order_id>/razorpay/verify', methods=('POST',), login=True, app='customer')
    def shop_order_razorpay_verify(self, payload, session, order_id):
        order = self._my_sale_order(session, order_id)
        rzp_order_id = str(payload.get('razorpay_order_id') or '').strip()
        payment_id = str(payload.get('razorpay_payment_id') or '').strip()
        signature = str(payload.get('razorpay_signature') or '').strip()
        missing = [name for name, value in (
            ('razorpay_order_id', rzp_order_id), ('razorpay_payment_id', payment_id),
            ('razorpay_signature', signature)) if not value]
        if missing:
            # Naming the field turns an opaque refusal into something the app
            # log, and the person reading it, can act on.
            raise ApiError(_('Incomplete payment details: %s.', ', '.join(missing)), 'validation_error')
        tx = self._razorpay_tx(order, rzp_order_id)
        gateway = request.env['icon.razorpay'].sudo()
        if not gateway.verify_signature(rzp_order_id, payment_id, signature):
            _logger.warning('Razorpay signature mismatch on order %s for payment %s', order.name, payment_id)
            if tx and tx.state not in ('done', 'cancel'):
                tx._set_error(_('Razorpay signature mismatch for payment %s.', payment_id))
            raise ApiError(
                _('We could not verify that payment. If money has left your account it will be '
                  'refunded, or reach out to us with the payment id %s.', payment_id),
                'payment_unverified')
        amount = tx.amount if tx else order.icon_razorpay_amount
        if not (tx and tx.state == 'done') and not gateway.settle_payment(
                rzp_order_id, payment_id, amount, order.currency_id.name):
            raise ApiError(
                _('That payment has not completed. If money has left your account it will be '
                  'refunded, or reach out to us with the payment id %s.', payment_id),
                'payment_unverified')
        if tx and tx.state != 'done':
            tx.write({'provider_reference': payment_id})
            tx._set_done(extra_allowed_states=('cancel',))
        elif not tx:
            # Added to what was paid before. The sheet is then worth nothing more,
            # so an app that reports the same payment again does not pay twice.
            order.write({'icon_app_paid_amount': order.icon_app_paid_amount + amount, 'icon_razorpay_amount': 0.0})
            order._icon_difference_collected()
        # Everything after the money is a side effect: reconciliation, the
        # confirmation mail and its PDF, delivery orders. Each runs in its own
        # savepoint, because a server without wkhtmltopdf, or a mail server
        # that is down, must not roll back a payment the buyer has made. What
        # fails here is logged and picked up by Odoo's own post-processing
        # cron; what the buyer sees is that they have paid.
        if tx:
            # Post-processing reconciles the transaction; its name has moved
            # between Odoo versions.
            post_process = getattr(tx, '_post_process', None) or getattr(tx, '_finalize_post_processing', None)
            if post_process:
                self._quietly(post_process, 'post-processing transaction %s' % tx.reference)
        if order.state in ('draft', 'sent'):
            if order._icon_is_fully_paid():
                self._quietly(order.action_confirm, 'confirming order %s' % order.name)
            if order.state in ('draft', 'sent'):
                order._icon_flag_for_staff(_('Paid in the app, but the order could not be confirmed.'))
        self._quietly(
            lambda: order.message_post(
                body=_('Paid in the iCON app through Razorpay (payment %s).', payment_id)),
            'logging payment %s' % payment_id)
        return ser_sale_order(order, full=True)

    def _quietly(self, action, what):
        """Run a side effect of a settled payment; never let it undo one."""
        try:
            with request.env.cr.savepoint():
                action()
        except Exception:
            _logger.exception('iCON Razorpay: %s failed after the payment settled', what)
            return False
        return True

    @api_route('/shop/orders/<int:order_id>/razorpay/cancel', methods=('POST',), login=True, app='customer')
    def shop_order_razorpay_cancel(self, payload, session, order_id):
        """The buyer closed the sheet, or it failed. The order waits for payment."""
        order = self._my_sale_order(session, order_id)
        tx = self._razorpay_tx(order, str(payload.get('razorpay_order_id') or '').strip())
        if tx and tx.state in ('draft', 'pending'):
            reason = str(payload.get('reason') or '')[:200]
            tx._set_canceled(_('Payment closed in the app.%s', f' {reason}' if reason else ''))
        return ser_sale_order(order, full=True)

    # ------------------------------------------------------------------
    # notifications
    # ------------------------------------------------------------------
    @api_route('/notifications', login=True)
    def notifications(self, payload, session):
        notes = request.env['icon.mobile.notification'].sudo().search(
            [('partner_id', '=', session.user_id.partner_id.id)], limit=50)
        return {'unread': len(notes.filtered(lambda n: not n.is_read)), 'items': [{
            'id': n.id, 'title': n.title, 'body': n.body, 'is_read': n.is_read,
            'res_model': n.res_model or None, 'res_id': n.res_id or None,
            'created_at': fields.Datetime.to_string(n.create_date),
        } for n in notes]}

    @api_route('/notifications/read', methods=('POST',), login=True)
    def notifications_read(self, payload, session):
        domain = [('partner_id', '=', session.user_id.partner_id.id), ('is_read', '=', False)]
        if payload.get('ids'):
            domain.append(('id', 'in', ids_list(payload['ids'])))
        request.env['icon.mobile.notification'].sudo().search(domain).write({'is_read': True})
        return True
