"""Shared helpers for iCON website / app controllers."""
import re

from odoo import fields, _
from odoo.http import request

PHONE_RE = re.compile(r'^(\+91[\-\s]?)?[6-9]\d{9}$')
UPI_RE = re.compile(r'^[\w.\-]{2,256}@[a-zA-Z]{2,64}$')
PIN_RE = re.compile(r'^[1-9]\d{5}$')


def to_int(value):
    value = str(value or '').strip()
    return int(value) if value.isdigit() else False


def validate_contact(post, address_required=True, date_field=None):
    """Validate the common customer fields of iCON booking forms. Returns {field: message}."""
    errors = {}
    required = ['name', 'phone']
    if address_required:
        required += ['street', 'city', 'zip']
    if date_field:
        required.append(date_field)
    for field in required:
        if not (post.get(field) or '').strip():
            errors[field] = _('This field is required.')
    phone = (post.get('phone') or '').replace(' ', '')
    if phone and not PHONE_RE.match(phone):
        errors['phone'] = _('Enter a valid 10 digit Indian mobile number.')
    if address_required and post.get('zip') and not PIN_RE.match(post['zip'].strip()):
        errors['zip'] = _('Enter a valid 6 digit PIN code.')
    if post.get('email') and '@' not in post['email']:
        errors['email'] = _('Enter a valid email address.')
    if date_field and post.get(date_field):
        try:
            date = fields.Date.to_date(post[date_field])
            if date < fields.Date.context_today(request.env.user):
                errors[date_field] = _('Pick a date from today onwards.')
        except ValueError:
            errors[date_field] = _('Invalid date.')
    return errors


def contact_values(post):
    """Address values from a posted form, ready for create()."""
    return {
        'phone': (post.get('phone') or '').strip(),
        'email': (post.get('email') or '').strip() or False,
        'street': (post.get('street') or '').strip() or False,
        'street2': (post.get('street2') or '').strip() or False,
        'city': (post.get('city') or '').strip() or False,
        'zip': (post.get('zip') or '').strip() or False,
        'state_id': to_int(post.get('state_id')),
    }


def default_contact_values():
    """Pre-fill values for booking forms from the logged-in user."""
    user = request.env.user
    if user._is_public():
        return {}
    partner = user.partner_id
    return {
        'name': partner.name, 'phone': partner.phone, 'email': partner.email,
        'street': partner.street, 'street2': partner.street2, 'city': partner.city,
        'zip': partner.zip, 'state_id': partner.state_id.id,
    }


def guest_contact(field, operator, value):
    """The contact a guest's booking belongs to, by their email address or number.

    An account shows its bookings, with the address, to whoever logs in to it.
    So it only gets those of a guest when it is logged in to with this very
    address or number. One that somebody merely typed in their profile may be
    another person's.
    """
    def plain(text):
        text = (text or '').strip().lower()
        return ''.join(c for c in text if c.isdigit())[-10:] if field == 'phone' else text

    for partner in request.env['res.partner'].sudo().search([(field, operator, value)], order='id'):
        users = partner.with_context(active_test=False).user_ids
        if not users or plain(value) in [plain(user.login) for user in users]:
            return partner
    return request.env['res.partner'].sudo()


def get_or_create_partner(post):
    """Customer for a booking: the logged-in user, or a contact matched/created from the form."""
    user = request.env.user
    vals = contact_values(post)
    if not user._is_public():
        partner = user.partner_id
        updates = {k: v for k, v in vals.items() if v and not partner[k] and k != 'email'}
        if updates:
            partner.sudo().write(updates)
        return partner
    Partner = request.env['res.partner'].sudo()
    partner = Partner
    if vals['email']:
        partner = guest_contact('email', '=ilike', vals['email'])
    if not partner and vals['phone']:
        partner = guest_contact('phone', '=', vals['phone'])
    if not partner:
        partner = Partner.create(dict(vals, name=post.get('name').strip(),
                                      country_id=request.env.ref('base.in').id))
    return partner


def india_states():
    return request.env['res.country.state'].sudo().search([('country_id.code', '=', 'IN')])


def booking_dates(days=7):
    today = fields.Date.context_today(request.env.user)
    from datetime import timedelta
    return [today + timedelta(days=i) for i in range(days)]
