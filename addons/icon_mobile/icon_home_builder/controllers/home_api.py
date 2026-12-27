"""REST API endpoints for the server-driven iCON Store home page."""
from functools import lru_cache
from inspect import unwrap
import json

from odoo import _, fields, http
from odoo.fields import Domain
from odoo.http import Stream, request

from odoo.addons.icon_mobile_api.controllers.base import (
    API_PREFIX,
    ApiError,
    api_route,
    base_url,
    ser_brand,
    to_int,
    to_phone_types,
)
from odoo.addons.icon_mobile_api.controllers.customer import IconMobileCustomerApi, PAGE_SIZE
from ..models import header_files
from ..models.home_constants import phone_types_for_layout
from ..models.home_serializer import serialize_products


def _parse_version(ver_str):
    parts = []
    for chunk in str(ver_str or '0').split('+')[0].split('.'):
        try:
            parts.append(int(chunk))
        except ValueError:
            parts.append(0)
    return tuple(parts or [0])


def _normalize_platform(raw):
    """A platform the layouts can actually be keyed by, or 'all'."""
    platform = (raw or 'all').lower()
    return platform if platform in ('all', 'android', 'ios', 'web') else 'all'


@lru_cache(maxsize=16)
def _validate_version_snapshot(raw):
    """Preserve the corrupt-snapshot error without decoding unchanged JSON on every poll."""
    try:
        json.loads(raw or '{}')
    except ValueError:
        raise ApiError(_('Invalid published layout snapshot.'), 'server_error', 500)


def paginate_collection(collection, payload, name_query=None):
    """One page of a collection, plus the brands the whole collection covers.

    Resolved once, sliced here. It used to resolve twice -- once for the
    page and once more, unpaginated, only to list the brands -- which on a
    large collection is the most expensive thing either endpoint did.

    ``name_query`` is applied before the slice. Filtering the page that came
    back instead, which is what /shop/products did, searches one page and
    reports its length as the total: page 2 of a search could be empty while
    claiming there was more.

    The collection is resolved once, unfiltered, and the caller's filters are
    then applied here. That is not only cheaper than resolving twice -- it is
    also what keeps the brand chips listing every brand in the collection
    rather than only the brand already chosen, which would leave no way back.
    """
    page = max(to_int(payload.get('page'), 1), 1)
    limit = min(max(to_int(payload.get('limit'), PAGE_SIZE), 1), 50)
    offset = (page - 1) * limit

    brand_id = to_int(payload.get('brand_id'))
    phone_type = payload.get('phone_type')
    if phone_type and phone_type not in ('new', 'refurbished'):
        raise ApiError(_('Invalid phone type.'), 'validation_error')
    # The Store tab's own scope, so a collection opened from iCON Renewed
    # pages through renewed stock and nothing else.
    phone_types = to_phone_types(payload)
    min_price = to_int(payload.get('min_price'))
    max_price = to_int(payload.get('max_price'))
    sort_override = payload.get('sort')
    if sort_override and sort_override not in ('featured', 'latest', 'newest', 'price_asc', 'price_desc', 'discount', 'best_selling', 'popularity', 'rating', 'manual'):
        sort_override = None
    if sort_override == 'newest':
        sort_override = 'latest'
    if sort_override == 'featured':
        sort_override = None

    everything, _total, promo_map = collection.resolve_products(
        limit=0, sort_override=sort_override, phone_types=phone_types)
    # The chips describe the collection, so they are read before the filters.
    brands = everything.mapped('device_model_id.brand_id').sorted('sequence')

    # The same conditions resolve_products would have put in the domain.
    # Filtering keeps the order it sorted them into.
    # `everything` is already scoped to the tab by resolve_products, so the
    # brand chips above describe the scoped collection too.
    matched = everything
    if brand_id:
        matched = matched.filtered(lambda p: p.device_model_id.brand_id.id == brand_id)
    if phone_type:
        matched = matched.filtered(lambda p: p.phone_type == phone_type)
    if min_price is not None:
        matched = matched.filtered(lambda p: p.list_price >= min_price)
    if max_price is not None:
        matched = matched.filtered(lambda p: p.list_price <= max_price)
    query = (name_query or '').strip().lower()
    if query:
        matched = matched.filtered(lambda p: query in (p.name or '').lower())
    total = len(matched)
    prods = matched[offset:offset + limit]
    return {
        'collection': {
            'id': collection.id,
            'name': collection.name,
            'code': collection.code,
            'subtitle': collection.subtitle or None,
        },
        'items': serialize_products(request.env, prods, promo_map),
        'page': page,
        'limit': limit,
        'total': total,
        'has_more': page * limit < total,
        'brands': [ser_brand(b) for b in brands],
    }


class IconHomeBuilderApi(IconMobileCustomerApi):

    def _published_layout(self, layout_key, platform):
        # Both records are public only through the active published version.
        # Fetch the same allowlisted columns as the former sudo lookup, using
        # the unique (layout_key, platform) index for both candidate layouts.
        env = request.env
        env['icon.home.layout'].flush_model([
            'layout_key', 'platform', 'active', 'active_version_id', 'min_app_version', 'cache_ttl'])
        env['icon.home.layout.version'].flush_model([
            'schema_version', 'version', 'published_date', 'snapshot_json'])
        env.cr.execute("""
            SELECT l.layout_key, l.min_app_version, l.cache_ttl,
                   v.schema_version, v.version AS layout_version, v.published_date, v.snapshot_json
              FROM icon_home_layout l
              JOIN icon_home_layout_version v ON v.id = l.active_version_id
             WHERE l.active AND l.layout_key = %s AND l.platform IN (%s, 'all')
             ORDER BY (l.platform = %s) DESC LIMIT 1
        """, (layout_key, platform, platform))
        data = env.cr.dictfetchone()
        if not data:
            raise ApiError(_('No published home layout found.'), 'not_found', 404)
        return data

    def _active_layout_and_snapshot(self, layout_key='store_home', platform='all'):
        layout = self._published_layout(layout_key, platform)
        try:
            snapshot = json.loads(layout.pop('snapshot_json') or '{}')
        except ValueError:
            raise ApiError(_('Invalid published layout snapshot.'), 'server_error', 500)
        return layout, snapshot

    @api_route('/home')
    def home(self, payload, session):
        """Return the active published server-driven home configuration, preserving legacy summary keys."""
        legacy = unwrap(IconMobileCustomerApi.home)(self, payload, session)
        platform = _normalize_platform(payload.get('platform'))
        layout_key = (payload.get('layout_key') or 'store_home').strip() or 'store_home'
        layout, snapshot = self._active_layout_and_snapshot(layout_key=layout_key, platform=platform)

        app_version = payload.get('app_version')
        upgrade_required = False
        if app_version and layout['min_app_version']:
            upgrade_required = _parse_version(app_version) < _parse_version(layout['min_app_version'])

        data = request.env['icon.home.builder.serializer'].resolve_snapshot(snapshot, is_preview=False)
        data['upgrade_recommended'] = upgrade_required
        # The legacy summary keys are what the app falls back to when a layout
        # has no sections, so they carry the tab's scope too -- otherwise the
        # Renewed tab's fallback is a shelf of sealed phones.
        phone_types = phone_types_for_layout(layout_key)
        if phone_types:
            legacy = dict(legacy)
            legacy['deals'] = [
                card for card in legacy.get('deals') or []
                if card.get('phone_type') in phone_types
            ]
        return {**legacy, **data, **request.env['icon.home.header']._for_app(layout_key, base_url())}

    @api_route('/home/version')
    def home_version(self, payload, session):
        """Lightweight metadata check so the mobile app can validate its local cache."""
        platform = _normalize_platform(payload.get('platform'))
        layout_key = (payload.get('layout_key') or 'store_home').strip() or 'store_home'
        data = self._published_layout(layout_key, platform)
        _validate_version_snapshot(data.pop('snapshot_json'))
        data['published_date'] = fields.Datetime.to_string(data['published_date']) if data['published_date'] else None
        data['server_time'] = fields.Datetime.to_string(fields.Datetime.now())
        # A header is changed without publishing the page, so the page's own
        # version cannot tell a phone about it.
        data['header_revision'] = request.env['icon.home.header']._for_app(layout_key)['header_revision']
        return data

    @api_route('/app/theme')
    def app_theme(self, payload, session):
        """The colours switched on under App Theme, or null for the app's own.

        On its own and not in /home: the app may open on Marketplace or Repair,
        which never ask for the home page.
        """
        return {'theme': request.env['icon.app.theme']._for_app()}

    @http.route(f'{API_PREFIX}/home/header/<int:header_id>/<string:key>/<any(picture,animation):part>',
                type='http', auth='public', methods=['GET'], cors='*', save_session=False, sitemap=False)
    def home_header_file(self, header_id, key, part, **_kwargs):
        """The picture or animation of a header that is switched on, without a login.

        Only for one that is on: next month's surprise must not be found by
        counting through the numbers. ``key`` is made from the file itself, so
        an address never shows anything else and a phone may keep it for a year.
        """
        header = request.env['icon.home.header'].sudo().browse(header_id).exists()
        field = 'image' if part == 'picture' else 'animation'
        if not header or not header.is_on or not header[field + '_key'] or header[field + '_key'] != key:
            raise request.not_found()
        if part == 'picture':
            # Through the attachment, which may live in Cloudflare.
            stream = request.env['ir.binary']._get_stream_from(header, field)
        else:
            # Read here, because a redirect to the store would send the file
            # under the type it was guessed to be when it was uploaded.
            raw = header_files.decode(header.with_context(bin_size=False)[field])
            if not raw:
                raise request.not_found()
            stream = Stream(type='data', data=raw, size=len(raw), mimetype='application/json', etag=key)
        stream.public = True
        return stream.get_response(immutable=True)

    @api_route('/collections')
    def collections_list(self, payload, session):
        """List published product collections."""
        Collections = request.env['icon.product.collection'].sudo()
        cols = Collections.search([('active', '=', True), ('is_published', '=', True)], order='sequence, name')
        return [{
            'id': c.id,
            'name': c.name,
            'code': c.code,
            'subtitle': c.subtitle or None,
            'collection_type': c.collection_type,
            'auto_preset': c.auto_preset,
            'sort_by': c.sort_by,
            'product_count': c.product_count,
        } for c in cols]

    def _paginate_collection(self, collection, payload, name_query=None):
        return paginate_collection(collection, payload, name_query=name_query)

    @api_route('/collections/<int:collection_id>/products')
    def collection_products(self, payload, session, collection_id):
        collection = request.env['icon.product.collection'].sudo().browse(collection_id).exists()
        if not collection or not collection.active or not collection.is_published:
            raise ApiError(_('Collection not found.'), 'not_found', 404)
        return self._paginate_collection(collection, payload)

    @api_route('/home/sections/<int:section_id>/products')
    def section_products(self, payload, session, section_id):
        """Return paginated products for a section inside the currently published home layout."""
        # The same whitelist the other two endpoints apply: an unknown platform
        # must mean "give me the default", not "no layout for you".
        platform = _normalize_platform(payload.get('platform'))
        layout_key = (payload.get('layout_key') or 'store_home').strip() or 'store_home'
        _layout, snapshot = self._active_layout_and_snapshot(layout_key=layout_key, platform=platform)
        sec_snap = next((s for s in snapshot.get('sections', []) if s.get('id') == section_id), None)
        if not sec_snap:
            raise ApiError(_('Section not found in published layout.'), 'not_found', 404)

        # The section belongs to a layout, and the layout says which phones it
        # may show. Taken from the key rather than from the request, so paging
        # into a section cannot reach past the tab that drew it.
        scope = phone_types_for_layout(layout_key)
        if scope:
            payload = dict(payload, phone_types=list(scope))

        col_id = sec_snap.get('collection_id')
        if col_id:
            collection = request.env['icon.product.collection'].sudo().browse(col_id).exists()
            if collection and collection.active and collection.is_published:
                return self._paginate_collection(collection, payload)

        page = max(to_int(payload.get('page'), 1), 1)
        limit = min(max(to_int(payload.get('limit'), PAGE_SIZE), 1), 50)
        offset = (page - 1) * limit
        product_ids = sec_snap.get('product_ids') or []
        website = request.env['website'].sudo().get_current_website()
        domain = Domain([
            ('id', 'in', product_ids),
            ('phone_type', 'in', scope or ('new', 'refurbished')),
            ('sale_ok', '=', True),
            ('is_published', '=', True),
        ])
        if website:
            domain &= Domain(website.website_domain())
        Product = request.env['product.template'].sudo()
        matched = Product.search(domain)
        by_id = {p.id: p for p in matched}
        ordered = [by_id[pid] for pid in product_ids if pid in by_id]
        total = len(ordered)
        sliced = ordered[offset: offset + limit]
        brands = matched.mapped('device_model_id.brand_id').sorted('sequence')
        return {
            'section_id': section_id,
            'title': sec_snap.get('title'),
            'items': serialize_products(request.env, sliced),
            'page': page,
            'limit': limit,
            'total': total,
            'has_more': page * limit < total,
            'brands': [ser_brand(b) for b in brands],
        }


class IconShopProductsExtended(IconMobileCustomerApi):
    """Extend /api/v1/shop/products with optional collection_id, min_discount and discount sort."""

    def _shop_product_cards(self, products):
        return serialize_products(request.env, products)

    @api_route('/shop/products')
    def shop_products(self, payload, session):
        collection_id = to_int(payload.get('collection_id'))
        if collection_id:
            collection = request.env['icon.product.collection'].sudo().browse(collection_id).exists()
            if not collection or not collection.active or not collection.is_published:
                raise ApiError(_('Collection not found.'), 'not_found', 404)
            paged = paginate_collection(
                collection,
                # This endpoint's page size is part of its contract; a client
                # asking for a different one must not change it here.
                dict(payload, limit=PAGE_SIZE),
                name_query=payload.get('q'),
            )
            return {
                'items': paged['items'],
                'page': paged['page'],
                'total': paged['total'],
                'has_more': paged['has_more'],
                'brands': paged['brands'],
            }

        result = unwrap(IconMobileCustomerApi.shop_products)(self, payload, session)
        if payload.get('sort') == 'discount':
            result['items'].sort(key=lambda item: (-(item.get('saving_pct') or 0), item['id']))
        return result
