from odoo import http
from odoo.http import request


class IconRefurbController(http.Controller):

    def _refurb_domain(self):
        website = request.website
        return [('is_refurbished', '=', True), ('sale_ok', '=', True)] + website.website_domain() \
            + [('is_published', '=', True)]

    @http.route(['/buy-refurbished-phones', '/refurbished'], type='http', auth='public', website=True, sitemap=True)
    def refurbished_landing(self, brand=None, **kw):
        Product = request.env['product.template']
        domain = self._refurb_domain()
        all_products = Product.search(domain)
        products = all_products.sorted(lambda p: (-p.refurb_saving_pct, p.id))[:12]
        brands = all_products.mapped('device_model_id.brand_id').sorted('sequence')
        category = request.env.ref('icon_refurb.public_category_refurbished', raise_if_not_found=False)
        return request.render('icon_refurb.refurbished_landing', {
            'products': products,
            'brands': brands,
            'category': category.sudo() if category else False,
            'currency': request.website.currency_id,
            'product_count': len(all_products),
        })
