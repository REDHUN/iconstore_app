from odoo import http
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
