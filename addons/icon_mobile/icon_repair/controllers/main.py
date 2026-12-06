from odoo import http, _
from odoo.http import request
from odoo.fields import Domain

from odoo.addons.icon_base.controllers import utils

REPAIR_STEPS = ['Device', 'Select Repairs', 'Schedule']


class IconRepairController(http.Controller):

    def _repairable_models_domain(self):
        return Domain('is_published', '=', True) & Domain('repair_price_ids', '!=', False)

    def _check_published(self, record):
        if not record.exists() or not record.sudo().is_published:
            raise request.not_found()
        return record.sudo()

    def _values(self, **kw):
        return dict(repair_steps=REPAIR_STEPS, currency=request.env.company.currency_id, **kw)

    @http.route('/repair', type='http', auth='public', website=True, sitemap=True)
    def repair_index(self, q='', **kw):
        Model = request.env['icon.device.model'].sudo()
        domain = self._repairable_models_domain()
        brands = request.env['icon.device.brand'].sudo().search([
            ('is_published', '=', True), ('model_ids.repair_price_ids', '!=', False)])
        search_results = Model.search(domain & Domain('display_name', 'ilike', q), limit=48) if q else Model
        return request.render('icon_repair.repair_index', self._values(
            brands=brands, search=q, search_results=search_results,
            popular_models=Model.search(domain & Domain('is_popular', '=', True), limit=12),
            issues=request.env['icon.repair.issue'].sudo().search([])))

    @http.route('/repair/brand/<model("icon.device.brand"):brand>', type='http', auth='public',
                website=True, sitemap=True)
    def repair_brand(self, brand, **kw):
        brand = self._check_published(brand)
        device_models = request.env['icon.device.model'].sudo().search(
            self._repairable_models_domain() & Domain('brand_id', '=', brand.id))
        return request.render('icon_repair.repair_brand', self._values(brand=brand, device_models=device_models))

    @http.route('/repair/model/<model("icon.device.model"):device>', type='http', auth='public',
                website=True, sitemap=True)
    def repair_model(self, device, error=None, **kw):
        device = self._check_published(device)
        return request.render('icon_repair.repair_model', self._values(
            device=device, prices=device.repair_price_ids, error=error))

    @http.route('/repair/schedule/<model("icon.device.model"):device>', type='http', auth='public',
                website=True, methods=['POST'], sitemap=False)
    def repair_schedule(self, device, **post):
        device = self._check_published(device)
        prices = self._parse_prices(device)
        if not prices:
            return self.repair_model(device, error=_('Select at least one repair.'))
        return self._render_schedule(device, prices)

    def _parse_prices(self, device, raw=None):
        if raw is None:
            raw = request.httprequest.form.getlist('price_ids')
        if isinstance(raw, str):
            raw = raw.split(',')
        ids = [utils.to_int(x) for x in raw if utils.to_int(x)]
        return request.env['icon.repair.price'].sudo().browse(ids).exists().filtered(
            lambda p: p.model_id == device)

    def _render_schedule(self, device, prices, errors=None, values=None):
        defaults = utils.default_contact_values()
        defaults.update(values or {})
        return request.render('icon_repair.repair_schedule', self._values(
            device=device, prices=prices, price_ids=','.join(map(str, prices.ids)),
            total=sum(prices.mapped('price')),
            compare_total=sum((p.compare_price or p.price) for p in prices),
            states=utils.india_states(), dates=utils.booking_dates(),
            slots=request.env['icon.repair.booking']._fields['booking_slot'].selection,
            stores=request.env['icon.store'].sudo().search([('is_published', '=', True), ('offers_repair', '=', True)]),
            errors=errors or {}, values=defaults))

    @http.route('/repair/book', type='http', auth='public', website=True, methods=['POST'], sitemap=False)
    def repair_book(self, **post):
        device = request.env['icon.device.model'].sudo().browse(utils.to_int(post.get('model_id')))
        device = self._check_published(device)
        prices = self._parse_prices(device, post.get('price_ids', ''))
        if not prices:
            return request.redirect(f'/repair/model/{request.env["ir.http"]._slug(device)}')

        mode = post.get('service_mode') if post.get('service_mode') in ('doorstep', 'store', 'pickup') else 'doorstep'
        errors = utils.validate_contact(post, address_required=mode != 'store', date_field='booking_date')
        if mode == 'store' and not utils.to_int(post.get('store_id')):
            errors['store_id'] = _('Choose a store.')
        if not post.get('booking_slot'):
            errors['booking_slot'] = _('Choose a time slot.')
        if errors:
            return self._render_schedule(device, prices, errors=errors, values=post)

        partner = utils.get_or_create_partner(post)
        vals = dict(utils.contact_values(post), **{
            'partner_id': partner.id,
            'model_id': device.id,
            'source': 'app' if post.get('source') == 'app' else 'website',
            'service_mode': mode,
            'store_id': utils.to_int(post.get('store_id')) if mode == 'store' else False,
            'booking_date': post.get('booking_date'),
            'booking_slot': post.get('booking_slot'),
            'customer_note': (post.get('customer_note') or '').strip() or False,
            'line_ids': [(0, 0, {
                'repair_price_id': p.id, 'issue_id': p.issue_id.id,
                'price': p.price, 'warranty_months': p.warranty_months,
            }) for p in prices],
        })
        booking = request.env['icon.repair.booking'].sudo().create(vals)
        booking.message_subscribe(partner_ids=partner.ids)
        template = request.env.ref('icon_repair.mail_template_repair_confirmation', raise_if_not_found=False)
        if template and booking.email:
            template.sudo().send_mail(booking.id)
        return request.redirect(booking.get_portal_url(query_string='&booked=1'))
