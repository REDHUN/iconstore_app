from odoo import http
from odoo.exceptions import AccessError, MissingError
from odoo.http import request
from odoo.addons.portal.controllers.portal import CustomerPortal, pager as portal_pager


class IconRepairPortal(CustomerPortal):

    def _repair_domain(self):
        partner = request.env.user.partner_id
        return [('partner_id', 'child_of', [partner.commercial_partner_id.id])]

    def _prepare_home_portal_values(self, counters):
        values = super()._prepare_home_portal_values(counters)
        if 'repair_booking_count' in counters:
            Booking = request.env['icon.repair.booking']
            values['repair_booking_count'] = Booking.search_count(self._repair_domain()) \
                if Booking.has_access('read') else 0
        return values

    @http.route(['/my/repairs', '/my/repairs/page/<int:page>'], type='http', auth='user', website=True)
    def portal_my_repairs(self, page=1, **kw):
        Booking = request.env['icon.repair.booking']
        domain = self._repair_domain()
        pager = portal_pager(url='/my/repairs', total=Booking.search_count(domain), page=page,
                             step=self._items_per_page)
        bookings = Booking.search(domain, limit=self._items_per_page, offset=pager['offset'])
        values = self._prepare_portal_layout_values()
        values.update({'bookings': bookings, 'pager': pager, 'page_name': 'repair_booking',
                       'default_url': '/my/repairs'})
        return request.render('icon_repair.portal_my_repairs', values)

    @http.route('/my/repairs/<int:booking_id>', type='http', auth='public', website=True)
    def portal_repair(self, booking_id, access_token=None, booked=False, **kw):
        try:
            booking = self._document_check_access('icon.repair.booking', booking_id, access_token=access_token)
        except (AccessError, MissingError):
            return request.redirect('/my')
        values = self._get_page_view_values(booking, access_token, {
            'booking': booking, 'page_name': 'repair_booking', 'booked': booked,
        }, 'my_repairs_history', False)
        return request.render('icon_repair.portal_repair', values)
