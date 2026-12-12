"""User-to-user marketplace endpoints (post an ad, browse ads, contact the seller)."""
import base64
import binascii
import re
from datetime import timedelta

from odoo import _, fields, http
from odoo.exceptions import UserError
from odoo.fields import Domain
from odoo.http import request

from .base import (API_PREFIX, ApiError, api_route, base_url, date_str, datetime_str, money,
                   ser_brand, selection_label, to_int)

PAGE_SIZE = 20
DEFAULT_RADIUS_KM = 25
MAX_RADIUS_KM = 500
# A radius search sorts and pages in Python, so the prefilter is capped. At 2000 ads
# inside one circle the far edge is of no interest to anyone scrolling a phone.
GEO_SCAN_LIMIT = 2000
MAX_ACTIVE_PER_SELLER = 20
MAX_IMAGE_BYTES = 6 * 1024 * 1024
AUTO_HIDE_REPORTS = 5
PUBLIC_STATES = ('active', 'sold')
SORTS = {'newest': 'published_at desc, id desc', 'price_asc': 'price asc, id desc', 'price_desc': 'price desc, id desc'}
PHONE_RE = re.compile(r'^[6-9]\d{9}$')


def to_float(value, default=None):
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def _centre(payload):
    """The (lat, lng, radius_km) the browse request is centred on, or None for all India."""
    lat, lng = to_float(payload.get('lat')), to_float(payload.get('lng'))
    if lat is None or lng is None or not (-90 <= lat <= 90) or not (-180 <= lng <= 180):
        return None
    radius = to_float(payload.get('radius_km'), DEFAULT_RADIUS_KM) or DEFAULT_RADIUS_KM
    return lat, lng, max(1.0, min(radius, MAX_RADIUS_KM))


def _image_url(image):
    unique = fields.Datetime.to_string(image.write_date).replace(' ', '').replace(':', '').replace('-', '')
    return f'{base_url()}{API_PREFIX}/market/images/{image.id}?unique={unique}'


def ser_listing(listing, viewer=None, full=False, saved_ids=None, distance_km=None):
    """``saved_ids``: the viewer's saved ad ids, passed in so a page of cards costs one query.
    ``distance_km``: how far the ad is from where the buyer is looking, when that is known."""
    mine = bool(viewer) and listing.partner_id.commercial_partner_id == viewer.commercial_partner_id
    if saved_ids is None:
        saved_ids = listing.is_saved_by(viewer) if viewer else set()
    renew_cutoff = fields.Datetime.now() - timedelta(days=14)
    needs_renewal = bool(
        mine and listing.state == 'active' and listing.published_at and listing.published_at <= renew_cutoff
    )
    data = {
        'id': listing.id, 'title': listing.name, 'price': money(listing.price),
        'condition': listing.condition, 'condition_label': selection_label(listing, 'condition'),
        'city': listing.city, 'storage': listing.storage or None,
        'brand': listing.brand_id.name or None, 'brand_id': listing.brand_id.id or None,
        'model': listing.model_id.display_name or None, 'model_id': listing.model_id.id or None,
        'image': _image_url(listing.image_ids[0]) if listing.image_ids else None,
        'image_count': len(listing.image_ids), 'state': listing.state,
        'state_label': selection_label(listing, 'state'),
        'published_at': datetime_str(listing.published_at), 'is_mine': mine,
        'is_inspected': listing.is_inspected, 'is_saved': listing.id in saved_ids,
        'has_bill': listing.has_bill, 'has_box': listing.has_box,
        'needs_renewal': needs_renewal,
        'lat': listing.latitude if listing.has_location else None,
        'lng': listing.longitude if listing.has_location else None,
        'distance_km': round(distance_km, 1) if distance_km is not None else None,
    }
    if full:
        seller = listing.partner_id
        data.update({
            'description': listing.description or '', 'age': listing.age or None,
            'place_label': listing.place_label or None,
            'inspection_note': listing.inspection_note or None,
            'inspected_on': date_str(listing.inspected_on),
            'favourite_count': listing.favourite_count,
            'has_bill': listing.has_bill, 'has_box': listing.has_box,
            'images': [{'id': i.id, 'url': _image_url(i)} for i in listing.image_ids],
            'seller': {
                'name': seller.name, 'member_since': datetime_str(seller.create_date),
                'active_listings': request.env['icon.marketplace.listing'].sudo().search_count(
                    [('partner_id', '=', seller.id), ('state', '=', 'active')]),
            },
            # Contact details only for logged-in users, to keep numbers away from scrapers.
            'contact': {'phone': listing.phone, 'whatsapp': listing.whatsapp} if viewer else None,
            'view_count': listing.view_count if mine else None,
            'contact_count': listing.contact_count if mine else None,
        })
    return data


def ser_message(message, viewer):
    return {
        'id': message.id, 'body': message.body,
        'mine': message.author_id.commercial_partner_id == viewer.commercial_partner_id,
        'sent_at': datetime_str(message.create_date), 'is_read': message.is_read,
    }


def ser_thread(thread, viewer, with_messages=False):
    buyer = thread.is_buyer(viewer)
    other = thread.other_party(viewer)
    listing = thread.listing_id
    data = {
        'id': thread.id, 'role': 'buyer' if buyer else 'seller',
        'other_name': other.name or _('iCON user'),
        'unread': thread.buyer_unread if buyer else thread.seller_unread,
        'last_message': thread.last_message_body or None,
        'last_message_at': datetime_str(thread.last_message_at),
        'is_closed': thread.is_closed,
        'listing': {
            'id': listing.id, 'title': listing.name, 'price': money(listing.price),
            'image': _image_url(listing.image_ids[0]) if listing.image_ids else None,
            'state': listing.state, 'state_label': selection_label(listing, 'state'),
            'is_inspected': listing.is_inspected,
        },
    }
    if with_messages:
        data['messages'] = [ser_message(m, viewer) for m in thread.message_ids]
    return data


def ser_saved_search(search):
    return {
        'id': search.id,
        'name': search.name,
        'q': search.query or None,
        'brand_id': search.brand_id.id or None,
        'brand': search.brand_id.name or None,
        'condition': search.condition or None,
        'storage': search.storage or None,
        'min_price': search.min_price or None,
        'max_price': search.max_price or None,
        'inspected': bool(search.inspected_only),
        'has_bill': bool(search.has_bill),
        'has_box': bool(search.has_box),
        'lat': search.latitude or None,
        'lng': search.longitude or None,
        'radius_km': search.radius_km or None,
        'place_name': search.place_name or None,
        'city': search.city or None,
        'created_at': datetime_str(search.create_date),
    }


class IconMobileMarketApi(http.Controller):

    def _viewer(self, session):
        return session.user_id.partner_id if session and session.app == 'customer' else None

    def _public_listing(self, listing_id, session):
        listing = request.env['icon.marketplace.listing'].sudo().browse(listing_id).exists()
        viewer = self._viewer(session)
        mine = viewer and listing and listing.partner_id.commercial_partner_id == viewer.commercial_partner_id
        if not listing or (listing.state not in PUBLIC_STATES and not mine):
            raise ApiError(_('This ad is no longer available.'), 'not_found', 404)
        return listing

    def _my_listing(self, listing_id, session):
        listing = request.env['icon.marketplace.listing'].sudo().browse(listing_id).exists()
        partner = session.user_id.partner_id
        if not listing or listing.partner_id.commercial_partner_id != partner.commercial_partner_id:
            raise ApiError(_('Not found.'), 'not_found', 404)
        return listing

    # ------------------------------------------------------------------
    # browse
    # ------------------------------------------------------------------
    @api_route('/market/listings')
    def listings(self, payload, session):
        Listing = request.env['icon.marketplace.listing'].sudo()
        domain = Domain('state', '=', 'active')
        if payload.get('q'):
            q = payload['q'].strip()
            domain &= Domain('name', 'ilike', q) | Domain('model_id.display_name', 'ilike', q) \
                | Domain('description', 'ilike', q)
        if to_int(payload.get('brand_id')):
            domain &= Domain('brand_id', '=', to_int(payload['brand_id']))
        centre = _centre(payload)
        if payload.get('city') and not centre:
            # With a centre the circle decides what is near; a city name would fight it.
            domain &= Domain('city', 'ilike', payload['city'].strip())
        if payload.get('condition') in dict(Listing._fields['condition'].selection):
            domain &= Domain('condition', '=', payload['condition'])
        if to_int(payload.get('min_price')):
            domain &= Domain('price', '>=', to_int(payload['min_price']))
        if to_int(payload.get('max_price')):
            domain &= Domain('price', '<=', to_int(payload['max_price']))
        if str(payload.get('inspected') or '').lower() in ('1', 'true'):
            domain &= Domain('is_inspected', '=', True)
        if str(payload.get('has_bill') or '').lower() in ('1', 'true'):
            domain &= Domain('has_bill', '=', True)
        if str(payload.get('has_box') or '').lower() in ('1', 'true'):
            domain &= Domain('has_box', '=', True)
        storage = (payload.get('storage') or '').strip()
        if storage:
            domain &= Domain('storage', 'ilike', storage)
        viewer = self._viewer(session)
        if str(payload.get('saved') or '').lower() in ('1', 'true'):
            if not viewer:
                raise ApiError(_('Log in to see the ads you saved.'), 'unauthorized', 401)
            saved = request.env['icon.marketplace.favourite'].sudo().search(
                [('partner_id', 'child_of', viewer.commercial_partner_id.id)])
            domain &= Domain('id', 'in', saved.listing_id.ids)
        page = max(to_int(payload.get('page'), 1), 1)
        sort = payload.get('sort') if payload.get('sort') in SORTS or payload.get('sort') == 'nearest' else 'newest'
        if centre:
            shown, has_more, distances = self._geo_page(Listing, domain, centre, sort, page, payload)
        else:
            sort = 'newest' if sort == 'nearest' else sort  # nothing to measure from
            items = Listing.search(domain, order=SORTS[sort], offset=(page - 1) * PAGE_SIZE, limit=PAGE_SIZE + 1)
            shown, has_more, distances = items[:PAGE_SIZE], len(items) > PAGE_SIZE, {}
        saved_ids = shown.is_saved_by(viewer) if viewer else set()
        data = {
            'items': [ser_listing(l, viewer, saved_ids=saved_ids, distance_km=distances.get(l.id)) for l in shown],
            'has_more': has_more,
            'sort': sort,
        }
        # The chip row and the city picker only change between sessions, so they ride
        # along with the first page instead of on every scroll.
        if page == 1:
            data['brands'] = [ser_brand(b) for b in self._active_brands().sorted('name')]
            data['cities'] = self._active_cities()
        return data

    def _geo_page(self, Listing, domain, centre, sort, page, payload):
        """One page of ads within ``radius_km`` of a point, nearest measured exactly.

        An indexed bounding box narrows the rows first, then the real great-circle
        distance decides what is inside the circle, because a box has corners and a
        circle does not. Ads that have no coordinates yet are not silently dropped:
        the ones whose city matches the centre still show, at the end, until the
        nightly geocoding gives them a position.
        """
        lat, lng, radius_km = centre
        min_lat, max_lat, min_lng, max_lng = Listing.bounding_box(lat, lng, radius_km)
        in_box = domain & Domain([
            ('has_location', '=', True),
            ('latitude', '>=', min_lat), ('latitude', '<=', max_lat),
            ('longitude', '>=', min_lng), ('longitude', '<=', max_lng),
        ])
        candidates = Listing.search(in_box, limit=GEO_SCAN_LIMIT)
        distances = {}
        near = Listing.browse()
        for listing in candidates:
            km = listing.distance_from(lat, lng)
            if km is not None and km <= radius_km:
                distances[listing.id] = km
                near |= listing

        # Ads still waiting to be geocoded, kept visible by city name. The app sends the
        # city it picked; if it did not, the reverse geocode of this point is already cached.
        city = (payload.get('place_city') or '').strip()
        if not city:
            cached = request.env['icon.geo.cache'].sudo()._get('reverse', f'{round(lat, 4)},{round(lng, 4)}')
            city = (cached or {}).get('city') or ''
        unplaced = Listing.browse()
        if city:
            unplaced = Listing.search(domain & Domain([('has_location', '=', False), ('city', 'ilike', city)]),
                                      limit=PAGE_SIZE * 3)

        if sort == 'nearest':
            ordered = near.sorted(lambda l: distances[l.id])
        elif sort == 'price_asc':
            ordered = near.sorted(lambda l: (l.price, -l.id))
        elif sort == 'price_desc':
            ordered = near.sorted(lambda l: (-l.price, -l.id))
        else:
            ordered = near.sorted(lambda l: (l.published_at, l.id), reverse=True)
        ordered += unplaced

        start = (page - 1) * PAGE_SIZE
        window = ordered[start:start + PAGE_SIZE + 1]
        return window[:PAGE_SIZE], len(window) > PAGE_SIZE, distances

    def _active_brands(self):
        return request.env['icon.marketplace.listing'].sudo().search(
            [('state', '=', 'active'), ('brand_id', '!=', False)]).brand_id

    def _active_cities(self):
        """Cities that have at least one live ad, busiest first, for the "All India" picker."""
        groups = request.env['icon.marketplace.listing'].sudo()._read_group(
            [('state', '=', 'active'), ('city', '!=', False)], groupby=['city'], aggregates=['__count'])
        cities = [{'name': city, 'count': count} for city, count in groups if city]
        cities.sort(key=lambda c: (-c['count'], c['name'].lower()))
        return cities[:40]

    @api_route('/market/listings/<int:listing_id>')
    def listing_detail(self, payload, session, listing_id):
        listing = self._public_listing(listing_id, session)
        viewer = self._viewer(session)
        data = ser_listing(listing, viewer, full=True)
        if not data['is_mine']:
            if viewer:
                listing.record_unique_event(viewer, 'view')
            else:
                listing.view_count += 1
        return data

    @http.route(API_PREFIX + '/market/images/<int:image_id>', type='http', auth='public', methods=['GET'],
                cors='*', save_session=False, sitemap=False)
    def listing_image(self, image_id, **kwargs):
        image = request.env['icon.marketplace.image'].sudo().browse(image_id).exists()
        if not image or image.listing_id.state not in PUBLIC_STATES + ('removed',) or not image.image_1024:
            return request.not_found()
        stream = request.env['ir.binary']._get_image_stream_from(image, 'image_1024')
        return stream.get_response(max_age=86400 if kwargs.get('unique') else 0)

    # ------------------------------------------------------------------
    # places (the location picker)
    # ------------------------------------------------------------------
    @api_route('/market/places')
    def places(self, payload, session):
        """Place suggestions for what the user is typing, biased to where they are."""
        Geo = request.env['icon.geo.cache'].sudo()
        return Geo.autocomplete(payload.get('q'), to_float(payload.get('lat')), to_float(payload.get('lng')))

    @api_route('/market/places/<place_id>')
    def place_details(self, payload, session, place_id):
        """Coordinates for a suggestion the user tapped."""
        place = request.env['icon.geo.cache'].sudo().details(place_id)
        if not place:
            raise ApiError(_('We could not find that place. Please pick another.'), 'not_found', 404)
        return place

    @api_route('/market/places/reverse')
    def place_reverse(self, payload, session):
        """The name of a point: the user's GPS fix, or a pin they dragged on the map."""
        lat, lng = to_float(payload.get('lat')), to_float(payload.get('lng'))
        if lat is None or lng is None or not (-90 <= lat <= 90) or not (-180 <= lng <= 180):
            raise ApiError(_('Send a valid lat and lng.'), 'validation_error')
        place = request.env['icon.geo.cache'].sudo().reverse(lat, lng)
        if not place:
            raise ApiError(_('We could not name that spot. Try moving the pin.'), 'not_found', 404)
        return place

    # ------------------------------------------------------------------
    # post & manage my ads
    # ------------------------------------------------------------------
    def _listing_vals(self, payload, partner, creating):
        Listing = request.env['icon.marketplace.listing']
        vals = {}
        title = (payload.get('title') or '').strip()
        if creating or 'title' in payload:
            if len(title) < 4:
                raise ApiError(_('Add a title, e.g. "iPhone 13, 128 GB, blue".'), 'validation_error')
            vals['name'] = title[:80]
        if creating or 'price' in payload:
            try:
                price = float(payload.get('price') or 0)
            except (TypeError, ValueError):
                price = 0
            if price <= 0 or price > 1000000:
                raise ApiError(_('Enter a price between ₹1 and ₹10,00,000.'), 'validation_error')
            vals['price'] = price
        if creating or 'condition' in payload:
            if payload.get('condition') not in dict(Listing._fields['condition'].selection):
                raise ApiError(_('Choose the condition of your phone.'), 'validation_error')
            vals['condition'] = payload['condition']
        if creating or 'phone' in payload:
            phone = re.sub(r'\D', '', payload.get('phone') or partner.phone or '')[-10:]
            if not PHONE_RE.match(phone):
                raise ApiError(_('Enter a valid 10 digit mobile number for buyers to contact you.'), 'validation_error')
            vals['phone'] = phone
        if creating or 'lat' in payload or 'place_id' in payload:
            vals.update(self._location_vals(payload, creating))
        if 'model_id' in payload:
            model = request.env['icon.device.model'].sudo().browse(to_int(payload.get('model_id'))).exists()
            vals['model_id'] = model.id or False
            if model:
                vals['brand_id'] = model.brand_id.id
        if 'brand_id' in payload and not vals.get('brand_id'):
            brand = request.env['icon.device.brand'].sudo().browse(to_int(payload.get('brand_id'))).exists()
            vals['brand_id'] = brand.id or False
        for key in ('storage', 'age'):
            if key in payload:
                vals[key] = (payload.get(key) or '').strip()[:60] or False
        if 'description' in payload:
            vals['description'] = (payload.get('description') or '').strip()[:3000] or False
        for key in ('whatsapp', 'has_bill', 'has_box'):
            if key in payload:
                vals[key] = bool(payload.get(key))
        return vals

    def _location_vals(self, payload, creating):
        """Coordinates for the ad, from the place the seller picked.

        ``place_id`` is resolved server-side rather than trusting coordinates from the
        app, so a hand-made request cannot put an ad somewhere its label does not match.
        A raw lat/lng (the seller dragged the pin) is reverse-geocoded for its label.
        """
        Geo = request.env['icon.geo.cache'].sudo()
        place = None
        lat, lng = to_float(payload.get('lat')), to_float(payload.get('lng'))
        has_coords = lat is not None and lng is not None and -90 <= lat <= 90 and -180 <= lng <= 180
        if payload.get('place_id'):
            try:
                place = Geo.details(payload['place_id'])
            except UserError:
                if not has_coords:
                    raise
                place = None
            else:
                if not place:
                    raise ApiError(_('We could not find that place. Please pick it again.'), 'validation_error')
        if not place and has_coords:
            try:
                place = Geo.reverse(lat, lng)
            except UserError:
                place = None
            place = place or {'lat': lat, 'lng': lng, 'label': '', 'city': '', 'place_id': ''}
        if not place:
            if creating:
                raise ApiError(_('Pick where the phone is, so buyers nearby can find it.'), 'validation_error')
            return {}
        city = (place.get('city') or '').strip() or (payload.get('city') or '').strip()
        if not city:
            raise ApiError(_('We could not work out the city for that spot. Please pick a nearby town.'),
                           'validation_error')
        return {
            'latitude': place['lat'], 'longitude': place['lng'],
            'place_id': place.get('place_id') or False,
            'place_label': (place.get('label') or '')[:200] or False,
            'city': city[:60],
        }

    def _image_commands(self, payload, listing=None):
        """``images`` is the full ordered list: {"id": <existing photo>} to keep, {"data": <base64>} to add."""
        if 'images' not in payload:
            return None
        entries = payload.get('images') or []
        if not isinstance(entries, list) or not entries:
            raise ApiError(_('Add at least one photo of your phone.'), 'validation_error')
        if len(entries) > 6:
            raise ApiError(_('You can add up to 6 photos.'), 'validation_error')
        existing = listing.image_ids if listing else request.env['icon.marketplace.image']
        keep, commands = set(), []
        for seq, entry in enumerate(entries):
            entry = entry if isinstance(entry, dict) else {'data': entry}
            image = existing.filtered(lambda i: i.id == to_int(entry.get('id')))
            if image:
                keep.add(image.id)
                commands.append((1, image.id, {'sequence': seq}))
                continue
            raw = entry.get('data') or ''
            if ',' in raw[:100]:  # strip a "data:image/jpeg;base64," prefix
                raw = raw.split(',', 1)[1]
            try:
                blob = base64.b64decode(raw, validate=True)
            except (binascii.Error, ValueError):
                raise ApiError(_('One of the photos could not be read. Please pick it again.'), 'validation_error')
            if not blob or len(blob) > MAX_IMAGE_BYTES:
                raise ApiError(_('Each photo must be smaller than 6 MB.'), 'validation_error')
            commands.append((0, 0, {'sequence': seq, 'image_1920': base64.b64encode(blob)}))
        commands += [(2, i.id) for i in existing if i.id not in keep]
        return commands

    @api_route('/market/listings', methods=('POST',), login=True, app='customer')
    def listing_create(self, payload, session):
        partner = session.user_id.partner_id
        Listing = request.env['icon.marketplace.listing'].sudo()
        if Listing.search_count([('partner_id', '=', partner.id), ('state', '=', 'active')]) >= MAX_ACTIVE_PER_SELLER:
            raise ApiError(_('You already have %s active ads. Mark one as sold or remove it first.',
                             MAX_ACTIVE_PER_SELLER), 'validation_error')
        vals = self._listing_vals(payload, partner, creating=True)
        images = self._image_commands({'images': payload.get('images')})
        vals.update({'partner_id': partner.id, 'image_ids': images})
        listing = Listing.create(vals)
        return ser_listing(listing, partner, full=True)

    @api_route('/market/listings/<int:listing_id>', methods=('PUT', 'POST'), login=True, app='customer')
    def listing_update(self, payload, session, listing_id):
        listing = self._my_listing(listing_id, session)
        if listing.state == 'hidden':
            raise ApiError(_('This ad was hidden by iCON. Please contact support.'), 'forbidden', 403)
        vals = self._listing_vals(payload, session.user_id.partner_id, creating=False)
        images = self._image_commands(payload, listing)
        if images is not None:
            vals['image_ids'] = images
        listing.write(vals)
        return ser_listing(listing, session.user_id.partner_id, full=True)

    @api_route('/market/listings/<int:listing_id>/renew', methods=('POST',), login=True, app='customer')
    def listing_renew(self, payload, session, listing_id):
        listing = self._my_listing(listing_id, session)
        if listing.state != 'active':
            raise ApiError(_('Only active ads can be renewed.'), 'validation_error')
        listing.write({'published_at': fields.Datetime.now()})
        return ser_listing(listing, session.user_id.partner_id, full=True)

    @api_route('/market/listings/<int:listing_id>/status', methods=('POST',), login=True, app='customer')
    def listing_status(self, payload, session, listing_id):
        listing = self._my_listing(listing_id, session)
        state = payload.get('state')
        if state not in ('active', 'sold', 'removed'):
            raise ApiError(_('Unknown status.'), 'validation_error')
        if listing.state == 'hidden':
            raise ApiError(_('This ad was hidden by iCON. Please contact support.'), 'forbidden', 403)
        vals = {'state': state}
        if state == 'active' and listing.state != 'active':
            vals['published_at'] = fields.Datetime.now()  # re-listing bumps the ad to the top
        listing.write(vals)
        return ser_listing(listing, session.user_id.partner_id, full=True)

    @api_route('/market/my-listings', login=True, app='customer')
    def my_listings(self, payload, session):
        partner = session.user_id.partner_id
        listings = request.env['icon.marketplace.listing'].sudo().search(
            [('partner_id', 'child_of', partner.commercial_partner_id.id), ('state', '!=', 'removed')], limit=100)
        return [ser_listing(l, partner) for l in listings]

    @api_route('/market/profile-summary', login=True, app='customer')
    def profile_summary(self, payload, session):
        partner = session.user_id.partner_id
        commercial = partner.commercial_partner_id
        Listing = request.env['icon.marketplace.listing'].sudo()
        listings = Listing.search([
            ('partner_id', 'child_of', commercial.id),
            ('state', '!=', 'removed'),
        ])
        active_listings = listings.filtered(lambda l: l.state == 'active')
        renew_cutoff = fields.Datetime.now() - timedelta(days=14)
        listings_to_renew = active_listings.filtered(
            lambda l: l.published_at and l.published_at <= renew_cutoff
        )
        seller_threads = request.env['icon.marketplace.thread'].sudo().search([
            ('seller_id', 'child_of', commercial.id),
            ('is_closed', '=', False),
        ])
        chats_to_answer = sum(1 for t in seller_threads if t.seller_unread > 0)
        return {
            'chats_to_answer': chats_to_answer,
            'active_listings': len(active_listings),
            'listings_to_renew': len(listings_to_renew),
            'clicks_on_listings': sum(listings.mapped('view_count')),
            'contact_taps': sum(listings.mapped('contact_count')),
            'saved_count': sum(listings.mapped('favourite_count')),
        }

    # ------------------------------------------------------------------
    # buyer actions
    # ------------------------------------------------------------------
    @api_route('/market/listings/<int:listing_id>/contact', methods=('POST',), login=True)
    def listing_contact(self, payload, session, listing_id):
        listing = self._public_listing(listing_id, session)
        listing.record_unique_event(session.user_id.partner_id, 'contact')
        return {'phone': listing.phone, 'whatsapp': listing.whatsapp}

    @api_route('/market/listings/<int:listing_id>/save', methods=('POST',), login=True, app='customer')
    def listing_save(self, payload, session, listing_id):
        """Toggle the heart. Pass ``saved`` to set it explicitly, or omit it to flip."""
        listing = self._public_listing(listing_id, session)
        partner = session.user_id.partner_id
        Favourite = request.env['icon.marketplace.favourite'].sudo()
        existing = Favourite.search([
            ('listing_id', '=', listing.id),
            ('partner_id', 'child_of', partner.commercial_partner_id.id),
        ])
        want = not existing if payload.get('saved') is None else bool(payload.get('saved'))
        if want and not existing:
            Favourite.create({'listing_id': listing.id, 'partner_id': partner.id})
        elif not want and existing:
            existing.unlink()
        return {'id': listing.id, 'is_saved': want, 'favourite_count': listing.favourite_count}

    @api_route('/market/saved', login=True, app='customer')
    def saved_listings(self, payload, session):
        partner = session.user_id.partner_id
        favourites = request.env['icon.marketplace.favourite'].sudo().search(
            [('partner_id', 'child_of', partner.commercial_partner_id.id)], limit=200)
        # A saved ad the seller has since removed or that iCON hid is dropped silently;
        # a sold one stays, so the buyer can see what happened to it.
        listings = favourites.listing_id.filtered(lambda l: l.state in PUBLIC_STATES)
        saved_ids = set(listings.ids)
        return [ser_listing(l, partner, saved_ids=saved_ids) for l in listings]

    # ------------------------------------------------------------------
    # saved searches (alerts)
    # ------------------------------------------------------------------
    @api_route('/market/saved-searches', login=True, app='customer')
    def saved_searches(self, payload, session):
        partner = session.user_id.partner_id
        searches = request.env['icon.marketplace.saved.search'].sudo().search([
            ('partner_id', 'child_of', partner.commercial_partner_id.id),
            ('active', '=', True),
        ], limit=30)
        return [ser_saved_search(s) for s in searches]

    @api_route('/market/saved-searches', methods=('POST',), login=True, app='customer')
    def saved_search_create(self, payload, session):
        partner = session.user_id.partner_id
        SavedSearch = request.env['icon.marketplace.saved.search'].sudo()
        if SavedSearch.search_count([
            ('partner_id', 'child_of', partner.commercial_partner_id.id),
            ('active', '=', True),
        ]) >= 20:
            raise ApiError(_('You can save up to 20 search alerts. Delete one first.'), 'validation_error')

        q = (payload.get('q') or '').strip()[:80]
        brand_id = to_int(payload.get('brand_id'))
        brand = request.env['icon.device.brand'].sudo().browse(brand_id).exists() if brand_id else None
        Listing = request.env['icon.marketplace.listing']
        cond = payload.get('condition')
        if cond not in dict(Listing._fields['condition'].selection):
            cond = False
        storage = (payload.get('storage') or '').strip()[:40]
        min_price = to_int(payload.get('min_price')) or 0
        max_price = to_int(payload.get('max_price')) or 0
        inspected = bool(payload.get('inspected'))
        has_bill = bool(payload.get('has_bill'))
        has_box = bool(payload.get('has_box'))
        lat = to_float(payload.get('lat'))
        lng = to_float(payload.get('lng'))
        radius_km = to_float(payload.get('radius_km')) or DEFAULT_RADIUS_KM
        place_name = (payload.get('place_name') or '').strip()[:80]
        city = (payload.get('city') or '').strip()[:60]

        parts = []
        if q:
            parts.append(q)
        if brand:
            parts.append(brand.name)
        if storage:
            parts.append(storage)
        if min_price and max_price:
            parts.append(f'₹{min_price:,}–₹{max_price:,}')
        elif max_price:
            parts.append(f'< ₹{max_price:,}')
        elif min_price:
            parts.append(f'₹{min_price:,}+')
        if cond:
            parts.append(dict(Listing._fields['condition'].selection)[cond])
        if inspected:
            parts.append('Inspected')
        if has_bill:
            parts.append('Bill')
        if has_box:
            parts.append('Box')
        if place_name:
            parts.append(place_name)

        if not parts:
            raise ApiError(_('Add a search keyword, filter, or location first.'), 'validation_error')

        label = (payload.get('name') or '').strip()[:120] or ' · '.join(parts)
        search = SavedSearch.create({
            'partner_id': partner.id,
            'name': label,
            'query': q or False,
            'brand_id': brand.id if brand else False,
            'condition': cond or False,
            'storage': storage or False,
            'min_price': min_price,
            'max_price': max_price,
            'inspected_only': inspected,
            'has_bill': has_bill,
            'has_box': has_box,
            'latitude': lat or 0.0,
            'longitude': lng or 0.0,
            'radius_km': radius_km if (lat is not None and lng is not None) else 0.0,
            'place_name': place_name or False,
            'city': city or False,
        })
        return ser_saved_search(search)

    @api_route('/market/saved-searches/<int:search_id>/delete', methods=('POST', 'DELETE'), login=True, app='customer')
    def saved_search_delete(self, payload, session, search_id):
        partner = session.user_id.partner_id
        search = request.env['icon.marketplace.saved.search'].sudo().browse(search_id).exists()
        if not search or search.partner_id.commercial_partner_id != partner.commercial_partner_id:
            raise ApiError(_('Not found.'), 'not_found', 404)
        search.unlink()
        return True

    # ------------------------------------------------------------------
    # chat
    # ------------------------------------------------------------------
    def _my_thread(self, thread_id, session):
        thread = request.env['icon.marketplace.thread'].sudo().browse(thread_id).exists()
        commercial = session.user_id.partner_id.commercial_partner_id
        parties = (thread.buyer_id | thread.seller_id).mapped('commercial_partner_id')
        if not thread or commercial not in parties:
            raise ApiError(_('This chat is no longer available.'), 'not_found', 404)
        return thread

    @api_route('/market/threads', login=True, app='customer')
    def threads(self, payload, session):
        partner = session.user_id.partner_id
        commercial = partner.commercial_partner_id.id
        threads = request.env['icon.marketplace.thread'].sudo().search(
            ['|', ('buyer_id', 'child_of', commercial), ('seller_id', 'child_of', commercial)], limit=100)
        return {
            'items': [ser_thread(t, partner) for t in threads if t.message_count],
            'unread': request.env['icon.marketplace.thread'].unread_count(partner),
        }

    @api_route('/market/threads/unread', login=True, app='customer')
    def threads_unread(self, payload, session):
        return {'unread': request.env['icon.marketplace.thread'].unread_count(session.user_id.partner_id)}

    @api_route('/market/threads', methods=('POST',), login=True, app='customer')
    def thread_open(self, payload, session):
        """Open (or create) the chat with the seller of an ad, then optionally send the first line."""
        listing = self._public_listing(to_int(payload.get('listing_id')) or 0, session)
        partner = session.user_id.partner_id
        if listing.partner_id.commercial_partner_id == partner.commercial_partner_id:
            raise ApiError(_('This is your own ad.'), 'validation_error')
        if listing.state != 'active':
            raise ApiError(_('This ad is no longer active.'), 'validation_error')
        thread = request.env['icon.marketplace.thread'].get_or_create(listing, partner)
        if payload.get('body'):
            thread.post_message(partner, payload['body'])
        thread.mark_read(partner)
        return ser_thread(thread, partner, with_messages=True)

    @api_route('/market/threads/<int:thread_id>', login=True, app='customer')
    def thread_detail(self, payload, session, thread_id):
        thread = self._my_thread(thread_id, session)
        partner = session.user_id.partner_id
        data = ser_thread(thread, partner, with_messages=True)
        thread.mark_read(partner)
        return data

    @api_route('/market/threads/<int:thread_id>/messages', methods=('POST',), login=True, app='customer')
    def thread_send(self, payload, session, thread_id):
        thread = self._my_thread(thread_id, session)
        partner = session.user_id.partner_id
        body = (payload.get('body') or '').strip()
        if not body:
            raise ApiError(_('Type a message first.'), 'validation_error')
        thread.post_message(partner, body)
        thread.mark_read(partner)
        return ser_thread(thread, partner, with_messages=True)

    @api_route('/market/listings/<int:listing_id>/report', methods=('POST',), login=True)
    def listing_report(self, payload, session, listing_id):
        listing = self._public_listing(listing_id, session)
        reason = (payload.get('reason') or '').strip()[:500] or _('No reason given')
        listing.report_count += 1
        listing.message_post(body=_('Reported by %(name)s: %(reason)s',
                                    name=session.user_id.partner_id.name, reason=reason))
        if listing.report_count >= AUTO_HIDE_REPORTS and listing.state == 'active':
            listing.state = 'hidden'
        return True
