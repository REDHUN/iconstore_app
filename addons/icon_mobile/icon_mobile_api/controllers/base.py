"""Shared plumbing for the iCON mobile REST API."""
import functools
import json
import logging
import math

from psycopg2 import DataError
from psycopg2.errors import LockNotAvailable
from werkzeug.exceptions import NotFound

from odoo import fields, http, modules
from odoo.exceptions import AccessDenied, AccessError, ConcurrencyError, MissingError, UserError, ValidationError
from odoo.http import request
from odoo.service.model import PG_CONCURRENCY_EXCEPTIONS_TO_RETRY

from odoo.addons.icon_refurb.models.product_template import STOREFRONT_PHONE_TYPE_LABELS

_logger = logging.getLogger(__name__)
API_PREFIX = '/api/v1'


class ApiError(Exception):
    def __init__(self, message, code='bad_request', status=400):
        super().__init__(message)
        self.message, self.code, self.status = message, code, status


def json_response(payload, status=200):
    return request.make_json_response(payload, status=status)


def api_route(path, methods=('GET',), login=False, app=None, retry_concurrency=False, queue_products=False):
    """Declare an API endpoint.

    :param login: a valid Bearer token is required
    :param app: 'customer' or 'staff' - restrict the token type
    :param queue_products: requests with the same products in ``lines`` wait for each other
    The decorated method receives ``payload`` (parsed JSON body or query params) and the route kwargs,
    and returns plain data; errors are converted to JSON and the transaction is rolled back.
    """
    def decorator(func):
        @http.route(API_PREFIX + path, type='http', auth='public', methods=list(methods), csrf=False,
                    cors='*', save_session=False, sitemap=False)
        @functools.wraps(func)
        def wrapper(self, **kwargs):
            try:
                session = authenticate(required=login, app=app)
                payload = parse_payload(kwargs)
                if queue_products:
                    wait_for_products(payload)
                route_kwargs = {k: v for k, v in kwargs.items() if k in func.__code__.co_varnames}
                data = func(self, payload=payload, session=session, **route_kwargs)
                return json_response({'ok': True, 'data': data})
            except ApiError as exc:
                return error(exc.message, exc.code, exc.status)
            except (UserError, ValidationError) as exc:
                return error(str(exc.args[0] if exc.args else exc), 'validation_error', 400)
            except AccessDenied:
                return error('Invalid credentials.', 'access_denied', 401)
            except AccessError:
                return error('You do not have access to this resource.', 'forbidden', 403)
            except (MissingError, NotFound):
                return error('Not found.', 'not_found', 404)
            except (*PG_CONCURRENCY_EXCEPTIONS_TO_RETRY, ConcurrencyError):
                if retry_concurrency:
                    raise  # Odoo retries the entire HTTP transaction with a fresh snapshot.
                _logger.exception('Concurrent database update on %s', path)
                return error('Something went wrong. Please try again.', 'server_error', 500)
            except DataError:
                # A value the database cannot hold is the caller's mistake, not a crash.
                _logger.warning('iCON API: unusable value sent to %s', path, exc_info=True)
                return error('One of the values sent is not valid.', 'validation_error', 400)
            except Exception:
                _logger.exception('iCON API error on %s', path)
                return error('Something went wrong. Please try again.', 'server_error', 500)
        return wrapper
    return decorator


# Any constant will do; it keeps these locks apart from other advisory locks.
PRODUCT_LOCK = 1230128462
PRODUCT_LOCK_SECONDS = 15


def wait_for_products(payload):
    """Let checkouts of the same phone go one after the other.

    Without this, buyers of one phone all reserve it at once, PostgreSQL lets
    one through and the others redo the entire checkout after a random sleep
    that doubles every time. Waiting in line costs far less than redoing it.

    The lock lives on a connection of its own and is released once this
    request's transaction has ended, whichever way it ends.
    """
    lines = payload.get('lines')
    products = sorted({to_int(line.get('product_id'), 0) for line in lines if isinstance(line, dict)}
                      if isinstance(lines, list) else [])[:50]
    if not products or modules.module.current_test:
        return
    cr = request.env.cr
    lock_cr = request.env.registry.cursor()
    try:
        lock_cr.execute("SELECT set_config('lock_timeout', %s, true)", [f'{PRODUCT_LOCK_SECONDS}s'])
        for product_id in products:
            lock_cr.execute('SELECT pg_advisory_xact_lock(%s, %s)', [PRODUCT_LOCK, product_id], log_exceptions=False)
    except LockNotAvailable:
        lock_cr.close()
        raise ApiError('Many customers are ordering this phone right now. Please try again.', 'busy', 503)
    except BaseException:
        lock_cr.close()
        raise
    # Nothing but the session's last-used date was written so far. Ending the
    # transaction here makes the next read see what the previous buyer left.
    cr.commit()
    cr.postcommit.add(lock_cr.close)
    cr.postrollback.add(lock_cr.close)


def error(message, code, status):
    request.env.cr.rollback()
    return json_response({'ok': False, 'error': {'code': code, 'message': message}}, status=status)


def parse_payload(kwargs):
    # Query string first (Odoo drops unknown kwargs based on the endpoint signature), then route kwargs.
    payload = dict(request.httprequest.args.items())
    payload.update(kwargs)
    if request.httprequest.method in ('POST', 'PUT', 'PATCH'):
        raw = request.httprequest.get_data(as_text=True)
        if raw:
            try:
                body = json.loads(raw)
            except ValueError:
                raise ApiError('Invalid JSON body.')
            if isinstance(body, dict):
                payload.update(body)
    for key in TEXT_KEYS & set(payload):
        payload[key] = to_text(payload[key], key)
    return payload


# Every key the endpoints read as text. They call .strip() on these or compare
# them with words, so anything but text is turned away before it gets there.
TEXT_KEYS = {
    'action', 'age', 'body', 'booking_date', 'booking_slot', 'city', 'code', 'condition', 'description',
    'device_name', 'email', 'id_token', 'imei', 'login', 'name', 'note', 'password', 'payment_method', 'payout_method',
    'payout_reference', 'phone', 'phone_type', 'pickup_date', 'pickup_slot', 'place_city', 'place_id',
    'place_name', 'platform', 'push_token', 'q', 'reason', 'scope', 'series', 'service', 'service_mode',
    'sort', 'storage', 'street', 'street2', 'title', 'upi_id', 'zip',
}


def to_text(value, key='value'):
    if value is None or isinstance(value, str):
        # PostgreSQL text cannot hold a NUL byte.
        return value.replace('\x00', '') if value else value
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        return str(value)
    raise ApiError(f'"{key}" must be text.', 'validation_error')


def authenticate(required=False, app=None):
    header = request.httprequest.headers.get('Authorization', '')
    token = header[7:].strip() if header.lower().startswith('bearer ') else None
    session = request.env['icon.mobile.token'].sudo().find(token) if token else request.env['icon.mobile.token']
    if session and app and session.app != app:
        session = session.browse()
    if not session:
        if required:
            raise ApiError('Please log in again.', 'unauthorized', 401)
        return session
    request.update_env(user=session.user_id.id)
    return session


# ----------------------------------------------------------------------
# helpers
# ----------------------------------------------------------------------
# The largest number a PostgreSQL integer column, and so any record id, can hold.
MAX_INT = 2 ** 31 - 1


def to_int(value, default=None):
    try:
        number = int(value)
    except (TypeError, ValueError, OverflowError):
        return default
    return number if abs(number) <= MAX_INT else default


def to_float(value, default=None):
    try:
        number = float(value)
    except (TypeError, ValueError, OverflowError):
        return default
    return number if math.isfinite(number) else default


def to_limit(value, default, maximum):
    return min(max(to_int(value, default), 1), maximum)


def to_date(value):
    try:
        return fields.Date.to_date(value) or None
    except (TypeError, ValueError):
        return None


#: The conditions a phone in the store can be in.
PHONE_TYPE_KEYS = ('new', 'refurbished')


def to_phone_types(payload, key='phone_types'):
    """The conditions a request is scoped to, validated; empty means unscoped.

    The Store's two tabs are the reason this takes a list where ``phone_type``
    takes one value: iCON Renewed covers refurbished *and* pre-owned stock, so
    a single value could not express it. Accepts a list or a comma-separated
    string, which is what a GET query gives.
    """
    raw = payload.get(key)
    if not raw:
        return []
    values = raw if isinstance(raw, (list, tuple)) else str(raw).split(',')
    types = []
    for value in values:
        value = str(value).strip().lower()
        if not value:
            continue
        if value not in PHONE_TYPE_KEYS:
            raise ApiError('Invalid phone type.', 'validation_error')
        if value not in types:
            types.append(value)
    return types


def ids_list(value):
    if isinstance(value, str):
        value = value.split(',')
    if not isinstance(value, (list, tuple)):
        value = []
    return [i for i in (to_int(v) for v in (value or [])) if i]


def base_url():
    return request.httprequest.host_url.rstrip('/')


def has_image(record, field):
    """Whether there is a photo, without reading the photo itself.

    ``bin_size`` answers from the attachment's row, but only for a stored field.
    A variant's ``image_*`` are worked out from its own photo or the phone's,
    and Odoo reads the whole file to do so. With the photos in Cloudflare that
    is a download for every variant, and a phone with 60 of them took 11 seconds
    to open. The two stored fields behind it give the same answer.
    """
    record = record.with_context(bin_size=True)
    own = field.replace('image_', 'image_variant_')
    if record._name == 'product.product' and own in record._fields:
        return bool(record[own] or record.product_tmpl_id[field])
    return bool(record[field])


def image_url(record, field='image_512'):
    check_field = field.replace('512', '128') if '512' in field else field
    if not record or not has_image(record, check_field):
        return None
    unique = fields.Datetime.to_string(record.write_date).replace(' ', '').replace(':', '').replace('-', '')
    return f'{base_url()}/web/image/{record._name}/{record.id}/{field}?unique={unique}'


def money(amount):
    return round(amount or 0.0, 2)


def date_str(value):
    return fields.Date.to_string(value) if value else None


def datetime_str(value):
    return fields.Datetime.to_string(value) if value else None


def selection_label(record, field):
    value = record[field]
    if not value:
        return None
    return dict(record._fields[field]._description_selection(record.env)).get(value, value)


def phone_type_label(template):
    """The phone's condition in the storefront's words, not the back office's.

    Falls back to the field's own label for a value that has no storefront
    wording yet, so a new phone type shows something rather than nothing.
    """
    if not template.phone_type:
        return None
    return STOREFRONT_PHONE_TYPE_LABELS.get(
        template.phone_type, selection_label(template, 'phone_type'))


def card_look(template):
    """How a product card is dressed: its brand's colours, and what its photo is.

    One function because two serializers build cards -- ``ser_product_card``
    here and the home builder's own, for a page resolved without a request --
    and a card must not change colour depending on which one drew it.
    """
    brand = template.device_model_id.brand_id
    return {
        'card_tint': brand.app_tint or None,
        'glow': brand.app_glow or None,
        'image_is_cutout': template.image_is_cutout,
    }


# ----------------------------------------------------------------------
# serializers
# ----------------------------------------------------------------------
def ser_staff_user(user):
    return {'id': user.id, 'name': user.name, 'login': user.login, 'phone': user.phone or None,
            'is_manager': user.has_group('icon_base.group_icon_manager'),
            'image': f'{base_url()}/web/image/res.users/{user.id}/avatar_128'}


def ser_brand(brand):
    return {'id': brand.id, 'name': brand.name, 'logo': image_url(brand, 'logo')}


def ser_variant(variant):
    return {'id': variant.id, 'name': variant.name, 'ram': variant.ram, 'storage': variant.storage,
            'max_price': money(variant.buyback_base_price)}


def ser_model(model, full=False):
    data = {
        'id': model.id, 'name': model.name, 'display_name': model.display_name,
        'series': model.series or None,
        'brand': ser_brand(model.brand_id), 'image': image_url(model), 'release_year': model.release_year,
        'max_buyback_price': money(max(model.variant_ids.mapped('buyback_base_price') or [0])),
    }
    if full:
        data.update({
            'launch_price': money(model.launch_price),
            'specs': model._spec_values(),
            'variants': [ser_variant(v) for v in model.variant_ids if v.buyback_base_price > 0],
            'repair_prices': [ser_repair_price(p) for p in model.repair_price_ids],
        })
    return data


def ser_repair_price(price):
    return {'id': price.id, 'issue': ser_issue(price.issue_id), 'price': money(price.price),
            'compare_price': money(price.compare_price), 'warranty_months': price.warranty_months,
            'duration': price.duration, 'part_quality': selection_label(price, 'part_quality')}


def ser_issue(issue):
    return {'id': issue.id, 'name': issue.name, 'icon': issue.icon, 'image': image_url(issue),
            'description': issue.description, 'warranty_months': issue.default_warranty_months}


def ser_store(store):
    return {'id': store.id, 'name': store.name, 'address': store._get_address_line(), 'city': store.city,
            'phone': store.phone, 'opening_hours': store.opening_hours, 'map_url': store.map_url,
            'image': image_url(store), 'offers_sell': store.offers_sell, 'offers_buy': store.offers_buy,
            'offers_repair': store.offers_repair}


def ser_question(question):
    return {'id': question.id, 'question': question.name, 'help': question.help_text,
            'section': question.section, 'type': question.question_type,
            'options': [{'id': o.id, 'name': o.name, 'icon': o.icon} for o in question.option_ids]}


def ser_address(record):
    return {k: record[k] or None for k in ('street', 'street2', 'city', 'zip')} | {
        'state_id': record.state_id.id or None, 'state': record.state_id.name or None}


def ser_buyback(order, full=False):
    data = {
        'id': order.id, 'name': order.name, 'state': order.state, 'state_label': selection_label(order, 'state'),
        'device': order.variant_id.display_name, 'image': image_url(order.model_id),
        'quoted_price': money(order.quoted_price), 'final_price': money(order.final_price),
        'service_mode': order.service_mode, 'pickup_date': date_str(order.pickup_date),
        'pickup_slot': order.pickup_slot, 'pickup_slot_label': selection_label(order, 'pickup_slot'),
        'created_at': datetime_str(order.create_date),
    }
    if full:
        data.update({
            'imei': order.imei, 'store': ser_store(order.store_id) if order.store_id else None,
            'address': ser_address(order), 'phone': order.phone, 'customer': order.partner_id.name,
            'payout_method': order.payout_method, 'upi_id': order.upi_id,
            'payout_reference': order.payout_reference, 'paid_date': datetime_str(order.paid_date),
            'answers': [o.display_name for o in order.option_ids],
            'inspection_findings': [o.display_name for o in order.inspection_option_ids],
            'option_ids': order.option_ids.ids, 'inspection_option_ids': order.inspection_option_ids.ids,
            'inspection_price': money(order.inspection_price), 'variant_id': order.variant_id.id,
            'model_id': order.model_id.id, 'customer_note': order.customer_note,
            'can_cancel': order.state in ('new', 'scheduled'),
        })
    return data


def ser_repair(booking, full=False):
    data = {
        'id': booking.id, 'name': booking.name, 'state': booking.state,
        'state_label': selection_label(booking, 'state'), 'device': booking.model_id.display_name,
        'image': image_url(booking.model_id), 'amount_total': money(booking.amount_total),
        'service_mode': booking.service_mode, 'service_mode_label': selection_label(booking, 'service_mode'),
        'booking_date': date_str(booking.booking_date), 'booking_slot': booking.booking_slot,
        'booking_slot_label': selection_label(booking, 'booking_slot'),
        'created_at': datetime_str(booking.create_date),
        'issues': booking.line_ids.issue_id.mapped('name'),
    }
    if full:
        data.update({
            'imei': booking.imei, 'store': ser_store(booking.store_id) if booking.store_id else None,
            'address': ser_address(booking), 'phone': booking.phone, 'customer': booking.partner_id.name,
            'technician': booking.technician_id.name or None,
            'lines': [{'issue': l.issue_id.name, 'price': money(l.price), 'warranty_months': l.warranty_months}
                      for l in booking.line_ids],
            'warranty_end_date': date_str(booking.warranty_end_date), 'customer_note': booking.customer_note,
            'can_cancel': booking.state in ('booked', 'confirmed'),
        })
    return data


def ser_banner(banner):
    # An image-only banner fills the card, so it needs more pixels than the
    # cut-out that sits beside the text on a content banner.
    image_only = banner.banner_type == 'image'
    return {
        'id': banner.id, 'type': banner.banner_type,
        'badge': banner.badge or None, 'headline': banner.headline or None,
        'subtitle': banner.subtitle or None, 'cta_label': banner.cta_label or None,
        'image': image_url(banner, 'image_1024' if image_only else 'image_512'),
        'bg_color': banner.bg_color or None, 'bg_color_end': banner.bg_color_end or None,
        'text_color': banner.text_color or None,
        'image_fit': banner.image_fit,
        'action': banner.action,
        'category_id': banner.category_id.id or None,
        'brand_id': banner.brand_id.id or None,
        'product_id': banner.product_tmpl_id.id or None,
        'url': banner.url or None,
    }


def ser_store_category(category, with_count=True):
    return {
        'id': category.id, 'name': category.name, 'subtitle': category.subtitle or None,
        'phone_type': category.phone_type or None,
        'image': image_url(category, 'image_512'), 'color': category.color or None,
        'product_count': category.product_count if with_count else None,
    }


def free_to_sell(template, per_variant=None):
    """Units of a template a buyer could actually order, across its variants.

    ``free_qty`` -- the same measure the product page reports per variant and
    the checkout re-checks before it takes money -- read in the caller's own
    context, so the warehouse scoping is the one all three agree on. A card may
    well say In stock while a particular colour or storage is sold out; what it
    must never do is say In stock when no variant is available at all.

    Each variant is clamped at zero first: one variant oversold below zero
    must not cancel out another that is genuinely available.

    ``per_variant`` is a batched reading of ``free_qty`` for a whole page,
    keyed by variant id; without it the template's own variants are read.
    """
    total = 0.0
    for variant in template.product_variant_ids:
        if variant.type == 'service':
            continue
        free = variant.free_qty if per_variant is None else per_variant.get(variant.id, 0.0)
        total += max(variant.uom_id.round(free), 0.0)
    return total


def prefetch_free_to_sell(templates):
    """One batched ``free_qty`` computation for every variant on a page."""
    variants = templates.product_variant_ids._origin
    if not variants:
        return {}
    return {row['id']: row['free_qty'] for row in variants.read(['free_qty'])}


def colour_line(template):
    """The template's colour attribute line, or an empty recordset.

    Odoo has no "this attribute is the colour" flag, so the product page and
    the card both ask the same question: a swatch display type, or an
    attribute named for colour in either spelling. Keeping the rule in one
    place is what stops the card and the page disagreeing about which options
    are colours.
    """
    for line in template.attribute_line_ids:
        name = (line.attribute_id.name or '').strip().lower()
        if line.attribute_id.display_type == 'color' or 'color' in name or 'colour' in name:
            return line
    return template.attribute_line_ids[:0]


def ser_colours(template, per_variant=None):
    """The colours a phone can be bought in right now, in attribute order.

    A colour is offered when at least one variant wearing it is free to sell,
    by the same measure as the card's own In stock. A phone whose Blue is gone
    but whose Black is not shows one swatch, not two: the card would otherwise
    promise a colour the product page then refuses.
    """
    line = colour_line(template)
    if not line:
        return []
    available = set()
    for variant in template.product_variant_ids:
        if variant.type == 'service':
            continue
        free = variant.free_qty if per_variant is None else per_variant.get(variant.id, 0.0)
        if free > 0:
            available.update(variant.product_template_attribute_value_ids.product_attribute_value_id.ids)
    return [{
        'id': value.id,
        'name': value.name,
        # No hex on the value: the app draws a neutral swatch rather than
        # dropping the colour, so the count a buyer sees stays truthful.
        'color': value.html_color or None,
    } for value in line.value_ids if value.id in available]


def ser_product_card(template, free=None, per_variant=None):
    # 'id' is a product.template. A cart line is a product.product, and the two
    # sequences overlap, so a card that is added to the cart under its own id
    # lands on an unrelated variant -- usually one with no stock. 'variant_id'
    # is the line to order when there is nothing to choose; where a template
    # has options the buyer has to pick one on the product page first.
    variants = template.product_variant_ids
    if free is None:
        free = free_to_sell(template, per_variant)
    return {
        'id': template.id, 'name': template.name, 'image': image_url(template),
        'price': money(template.list_price), 'new_price': money(template.new_price),
        'phone_type': template.phone_type,
        'phone_type_label': phone_type_label(template),
        'saving_pct': template.refurb_saving_pct, 'warranty_months': template.refurb_warranty_months,
        'brand': template.device_model_id.brand_id.name or None,
        'variant_count': len(variants),
        'variant_id': variants.id if len(variants) == 1 else None,
        'in_stock': free > 0,
        'qty_available': int(free),
        'colors': ser_colours(template, per_variant),
        **card_look(template),
    }


# The four states the app has always known. Released apps draw their colours from
# these, so a new step changes the label and comes on its own in ``stage``.
ORDER_STATES = {
    'awaiting_payment': 'awaiting_payment', 'paid': 'sale', 'confirmed': 'sale', 'packed': 'sale',
    'shipped': 'sale', 'out_for_delivery': 'sale', 'delivered': 'done', 'returned': 'done', 'cancelled': 'cancel',
}


def ser_sale_order(order, full=False):
    stage = order._icon_status()
    product_lines = order.order_line.filtered(
        lambda l: not l.display_type
        and not getattr(l, 'is_delivery', False)
        and l.product_id.default_code != 'ICON-EXCHANGE-CREDIT'
    )
    delivery_lines = order.order_line.filtered(
        lambda l: not l.display_type and getattr(l, 'is_delivery', False)
    )
    delivery_fee = money(sum(delivery_lines.mapped('price_subtotal')))
    subtotal = (
        money(sum(product_lines.mapped('price_subtotal')))
        if (delivery_lines or getattr(order, 'exchange_credit', 0.0))
        else money(order.amount_untaxed)
    )
    exchange_buyback = getattr(order, 'exchange_buyback_id', False)
    exchange_credit = money(getattr(order, 'exchange_credit', 0.0))
    data = {
        'id': order.id, 'name': order.name, 'state': ORDER_STATES[stage],
        'state_label': selection_label(order, 'icon_app_status'), 'stage': stage,
        'awaiting_payment': stage == 'awaiting_payment', 'can_pay': order._icon_can_pay(),
        'refund_due': money(order._icon_refund_due()) if stage == 'cancelled' else 0.0,
        'amount_total': money(order.amount_total),
        'amount_due': 0.0 if stage == 'cancelled' else money(order._icon_amount_due()),
        'amount_tax': money(order.amount_tax),
        'amount_untaxed': subtotal, 'delivery_fee': delivery_fee,
        'exchange_credit': exchange_credit,
        'exchange': {
            'buyback_id': exchange_buyback.id,
            'buyback_name': exchange_buyback.name,
            'device': exchange_buyback.variant_id.display_name,
            'quoted_price': money(exchange_buyback.quoted_price),
            'credit': exchange_credit,
            'state': exchange_buyback.state,
            'state_label': selection_label(exchange_buyback, 'state'),
        } if exchange_buyback else None,
        'date': datetime_str(order.date_order),
        'payment_status': order._icon_payment_status(),
        'item_count': int(sum(product_lines.mapped('product_uom_qty'))),
        'image': image_url(product_lines[:1].product_id.product_tmpl_id) if product_lines else None,
    }
    if full:
        data['lines'] = [{
            'product_id': line.product_id.id, 'name': line.product_id.display_name, 'qty': line.product_uom_qty,
            'price_unit': money(line.price_unit), 'subtotal': money(line.price_subtotal),
            'image': image_url(line.product_id.product_tmpl_id),
        } for line in product_lines]
        names = dict(order._fields['icon_app_status']._description_selection(order.env))
        names['confirmed'] = order.env._('Order confirmed')  # the first step also says what is confirmed
        data['steps'] = [{'key': key, 'label': names[key]} for key in order._icon_way()]
        data['shipments'] = [{
            'courier': parcel.icon_courier, 'tracking_number': parcel.carrier_tracking_ref or None,
        } for parcel in order._icon_shipments()]
        data['delivery_address'] = ser_address(order.partner_shipping_id)
        data['pay_url'] = (base_url() + order.get_portal_url()) if order.state in ('draft', 'sent') else None
    return data
