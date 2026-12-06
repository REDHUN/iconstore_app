from odoo import http, _
from odoo.exceptions import AccessError, MissingError
from odoo.http import request
from odoo.addons.portal.controllers.portal import CustomerPortal, pager as portal_pager


class IconBuybackPortal(CustomerPortal):

    def _prepare_home_portal_values(self, counters):
        values = super()._prepare_home_portal_values(counters)
        if 'buyback_count' in counters:
            Order = request.env['icon.buyback.order']
            values['buyback_count'] = Order.search_count(self._buyback_domain()) \
                if Order.has_access('read') else 0
        return values

    def _buyback_domain(self):
        partner = request.env.user.partner_id
        return [('partner_id', 'child_of', [partner.commercial_partner_id.id])]

    @http.route(['/my/sell-requests', '/my/sell-requests/page/<int:page>'], type='http', auth='user', website=True)
    def portal_my_sell_requests(self, page=1, **kw):
        Order = request.env['icon.buyback.order']
        domain = self._buyback_domain()
        count = Order.search_count(domain)
        pager = portal_pager(url='/my/sell-requests', total=count, page=page, step=self._items_per_page)
        orders = Order.search(domain, limit=self._items_per_page, offset=pager['offset'])
        values = self._prepare_portal_layout_values()
        values.update({'orders': orders, 'pager': pager, 'page_name': 'sell_request',
                       'default_url': '/my/sell-requests'})
        return request.render('icon_buyback.portal_my_sell_requests', values)

    @http.route('/my/sell-requests/<int:order_id>', type='http', auth='public', website=True)
    def portal_sell_request(self, order_id, access_token=None, booked=False, **kw):
        try:
            order = self._document_check_access('icon.buyback.order', order_id, access_token=access_token)
        except (AccessError, MissingError):
            return request.redirect('/my')
        values = self._get_page_view_values(order, access_token, {
            'order': order, 'page_name': 'sell_request', 'booked': booked,
        }, 'my_sell_requests_history', False)
        return request.render('icon_buyback.portal_sell_request', values)
