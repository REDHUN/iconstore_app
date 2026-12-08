from odoo import http
from odoo.fields import Domain
from odoo.http import request


class IconStores(http.Controller):

    @http.route('/stores', type='http', auth='public', website=True, sitemap=True)
    def stores(self, city=None, **kw):
        Store = request.env['icon.store'].sudo()
        domain = [('is_published', '=', True)]
        cities = sorted(set(Store.search(domain).mapped('city')) - {False})
        if city:
            domain.append(('city', '=ilike', city))
        return request.render('icon_website.stores_page', {
            'stores': Store.search(domain), 'cities': cities, 'current_city': city,
        })

    @http.route('/marketplace', type='http', auth='public', website=True, sitemap=True)
    def marketplace(self, q=None, brand_id=None, condition=None, city=None,
                    min_price=None, max_price=None, inspected=None,
                    has_bill=None, has_box=None, sort='newest', **kw):
        if 'icon.marketplace.listing' not in request.env:
            return request.not_found()
        Listing = request.env['icon.marketplace.listing'].sudo()
        domain = Domain('state', '=', 'active')

        q_clean = (q or '').strip()
        if q_clean:
            domain &= (
                Domain('name', 'ilike', q_clean)
                | Domain('model_id.display_name', 'ilike', q_clean)
                | Domain('city', 'ilike', q_clean)
            )
        brand_int = int(brand_id) if str(brand_id or '').isdigit() else None
        if brand_int:
            domain &= Domain('brand_id', '=', brand_int)

        conditions = Listing._fields['condition'].selection
        if condition in dict(conditions):
            domain &= Domain('condition', '=', condition)

        city_clean = (city or '').strip()
        if city_clean:
            domain &= Domain('city', '=ilike', city_clean)

        min_p = int(min_price) if str(min_price or '').isdigit() else None
        max_p = int(max_price) if str(max_price or '').isdigit() else None
        if min_p:
            domain &= Domain('price', '>=', min_p)
        if max_p:
            domain &= Domain('price', '<=', max_p)

        if str(inspected or '') in ('1', 'true', 'on'):
            domain &= Domain('is_inspected', '=', True)
        if str(has_bill or '') in ('1', 'true', 'on'):
            domain &= Domain('has_bill', '=', True)
        if str(has_box or '') in ('1', 'true', 'on'):
            domain &= Domain('has_box', '=', True)

        orders = {
            'newest': 'published_at desc, id desc',
            'price_asc': 'price asc, id desc',
            'price_desc': 'price desc, id desc',
        }
        order = orders.get(sort, orders['newest'])
        listings = Listing.search(domain, order=order, limit=60)

        active_all = Listing.search([('state', '=', 'active')])
        brands = active_all.mapped('brand_id').sorted('name')
        cities = sorted({c for c in active_all.mapped('city') if c})

        return request.render('icon_website.marketplace_page', {
            'listings': listings,
            'brands': brands,
            'cities': cities,
            'conditions': conditions,
            'filters': {
                'q': q_clean,
                'brand_id': brand_int,
                'condition': condition,
                'city': city_clean,
                'min_price': min_p,
                'max_price': max_p,
                'inspected': bool(inspected),
                'has_bill': bool(has_bill),
                'has_box': bool(has_box),
                'sort': sort if sort in orders else 'newest',
            },
        })

    @http.route('/marketplace/<int:listing_id>', type='http', auth='public', website=True, sitemap=False)
    def marketplace_detail(self, listing_id, **kw):
        if 'icon.marketplace.listing' not in request.env:
            return request.not_found()
        listing = request.env['icon.marketplace.listing'].sudo().browse(listing_id).exists()
        if not listing or listing.state not in ('active', 'sold'):
            return request.not_found()
        if not request.env.user._is_public() and hasattr(listing, 'record_unique_event'):
            listing.record_unique_event(request.env.user.partner_id, 'view')
        return request.render('icon_website.marketplace_detail_page', {
            'listing': listing,
        })
