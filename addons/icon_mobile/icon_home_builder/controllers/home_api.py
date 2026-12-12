"""REST API endpoints for the server-driven iCON Store home page."""
from inspect import unwrap
import json

from odoo import _, fields, http
from odoo.fields import Domain
from odoo.http import request

from odoo.addons.icon_mobile_api.controllers.base import (
    ApiError,
    api_route,
    ser_brand,
    to_int,
)
from odoo.addons.icon_mobile_api.controllers.customer import IconMobileCustomerApi, PAGE_SIZE
from ..models.home_serializer import serialize_product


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
    if phone_type and phone_type not in ('new', 'used', 'refurbished'):
        raise ApiError(_('Invalid phone type.'), 'validation_error')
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
        limit=0, sort_override=sort_override)
    # The chips describe the collection, so they are read before the filters.
    brands = everything.mapped('device_model_id.brand_id').sorted('sequence')

    # The same conditions resolve_products would have put in the domain.
    # Filtering keeps the order it sorted them into.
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
        'items': [serialize_product(request.env, p, promo_map.get(p.id)) for p in prods],
        'page': page,
        'limit': limit,
        'total': total,
        'has_more': page * limit < total,
        'brands': [ser_brand(b) for b in brands],
    }


class IconHomeBuilderApi(IconMobileCustomerApi):

    def _active_layout_and_snapshot(self, layout_key='store_home', platform='all'):
        Layout = request.env['icon.home.layout'].sudo()
        # Prefer platform-specific published layout, else 'all'
        layout = Layout.search([
            ('layout_key', '=', layout_key),
            ('platform', '=', platform),
            ('active', '=', True),
            ('active_version_id', '!=', False),
        ], limit=1)
        if not layout and platform != 'all':
            layout = Layout.search([
                ('layout_key', '=', layout_key),
                ('platform', '=', 'all'),
                ('active', '=', True),
                ('active_version_id', '!=', False),
            ], limit=1)
        if not layout or not layout.active_version_id:
            raise ApiError(_('No published home layout found.'), 'not_found', 404)
        try:
            snapshot = json.loads(layout.active_version_id.snapshot_json or '{}')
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
        if app_version and layout.min_app_version:
            upgrade_required = _parse_version(app_version) < _parse_version(layout.min_app_version)

        data = request.env['icon.home.builder.serializer'].resolve_snapshot(snapshot, is_preview=False)
        data['upgrade_recommended'] = upgrade_required
        return {**legacy, **data}

    @api_route('/home/version')
    def home_version(self, payload, session):
        """Lightweight metadata check so the mobile app can validate its local cache."""
        platform = _normalize_platform(payload.get('platform'))
        layout_key = (payload.get('layout_key') or 'store_home').strip() or 'store_home'
        layout, _snap = self._active_layout_and_snapshot(layout_key=layout_key, platform=platform)
        ver = layout.active_version_id
        return {
            'schema_version': ver.schema_version,
            'layout_version': ver.version,
            'layout_key': layout.layout_key,
            'min_app_version': layout.min_app_version,
            'cache_ttl': layout.cache_ttl,
            'published_date': fields.Datetime.to_string(ver.published_date) if ver.published_date else None,
            'server_time': fields.Datetime.to_string(fields.Datetime.now()),
        }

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
            ('phone_type', 'in', ('new', 'used', 'refurbished')),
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
            'items': [serialize_product(request.env, p) for p in sliced],
            'page': page,
            'limit': limit,
            'total': total,
            'has_more': page * limit < total,
            'brands': [ser_brand(b) for b in brands],
        }


class IconShopProductsExtended(IconMobileCustomerApi):
    """Extend /api/v1/shop/products with optional collection_id, min_discount and discount sort."""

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
        # Re-enrich items with extended card fields when requested from upgraded clients,
        # without breaking existing keys (additive keys only).
        if result and isinstance(result.get('items'), list) and result['items']:
            ids = [item['id'] for item in result['items'] if isinstance(item, dict) and item.get('id')]
            if ids:
                templates = {p.id: p for p in request.env['product.template'].sudo().browse(ids).exists()}
                enriched = []
                for item in result['items']:
                    tmpl = templates.get(item.get('id'))
                    enriched.append(serialize_product(request.env, tmpl) if tmpl else item)
                if payload.get('sort') == 'discount':
                    enriched.sort(key=lambda x: (-(x.get('saving_pct') or 0), x.get('id') or 0))
                result['items'] = enriched
        return result
