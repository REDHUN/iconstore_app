from odoo import http, _
from odoo.http import request
from odoo.fields import Domain

from odoo.addons.icon_base.controllers import utils

SELL_STEPS = ['Device', 'Variant', 'Condition', 'Price & Pickup']


class IconBuybackController(http.Controller):

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------
    def _published_brands(self):
        return request.env['icon.device.brand'].sudo().search([
            ('is_published', '=', True), ('model_ids.variant_ids.buyback_base_price', '>', 0)])

    def _sellable_models_domain(self):
        return Domain('is_published', '=', True) & Domain('variant_ids.buyback_base_price', '>', 0)

    def _check_published(self, record):
        if not record.exists() or ('is_published' in record._fields and not record.sudo().is_published):
            raise request.not_found()
        return record.sudo()

    def _get_questions(self, device):
        return request.env['icon.buyback.question'].sudo().search([
            '|', ('device_type', '=', False), ('device_type', '=', device.device_type)])

    def _parse_options(self, questions, post):
        """Return (options recordset, missing questions) from the posted questionnaire."""
        Option = request.env['icon.buyback.option'].sudo()
        options = Option
        missing = questions.browse()
        for question in questions:
            key = f'q_{question.id}'
            if question.question_type == 'single':
                raw = post.get(key)
                option = Option.browse(int(raw)) if raw and str(raw).isdigit() else Option
                if not option.exists() or option.question_id != question:
                    missing |= question
                    continue
                options |= option
            else:
                raw = request.httprequest.form.getlist(key) or post.get(key, '')
                if isinstance(raw, str):
                    raw = raw.split(',') if raw else []
                ids = [int(x) for x in raw if str(x).isdigit()]
                options |= Option.browse(ids).exists().filtered(lambda o: o.question_id == question)
        return options, missing

    def _base_values(self, **kw):
        values = {
            'sell_steps': SELL_STEPS,
            'currency': request.env.company.currency_id,
        }
        values.update(kw)
        return values

    # ------------------------------------------------------------------
    # Pages
    # ------------------------------------------------------------------
    @http.route('/sell-phone', type='http', auth='public', website=True, sitemap=True)
    def sell_index(self, q='', **kw):
        Model = request.env['icon.device.model'].sudo()
        domain = self._sellable_models_domain()
        search_results = Model
        if q:
            search_results = Model.search(domain & Domain('display_name', 'ilike', q), limit=48)
        popular = Model.search(domain & Domain('is_popular', '=', True), limit=12)
        return request.render('icon_buyback.sell_index', self._base_values(
            brands=self._published_brands(), popular_models=popular, search=q,
            search_results=search_results))

    @http.route('/sell-phone/brand/<model("icon.device.brand"):brand>', type='http', auth='public',
                website=True, sitemap=True)
    def sell_brand(self, brand, **kw):
        brand = self._check_published(brand)
        device_models = request.env['icon.device.model'].sudo().search(
            self._sellable_models_domain() & Domain('brand_id', '=', brand.id))
        return request.render('icon_buyback.sell_brand', self._base_values(
            brand=brand, device_models=device_models, current_step=1))

    @http.route('/sell-phone/model/<model("icon.device.model"):device>', type='http', auth='public',
                website=True, sitemap=True)
    def sell_model(self, device, **kw):
        device = self._check_published(device)
        variants = device.variant_ids.filtered(lambda v: v.buyback_base_price > 0)
        if len(variants) == 1:
            return request.redirect(f'/sell-phone/evaluate/{request.env["ir.http"]._slug(variants)}')
        return request.render('icon_buyback.sell_model', self._base_values(
            device=device, variants=variants, current_step=2))

    @http.route('/sell-phone/evaluate/<model("icon.device.variant"):variant>', type='http', auth='public',
                website=True, sitemap=False)
    def sell_evaluate(self, variant, **kw):
        variant = variant.sudo()
        device = self._check_published(variant.model_id)
        if variant.buyback_base_price <= 0:
            raise request.not_found()
        questions = self._get_questions(device)
        return request.render('icon_buyback.sell_evaluate', self._base_values(
            device=device, variant=variant, questions=questions, current_step=3,
            missing=questions.browse(), selected=request.env['icon.buyback.option']))

    @http.route('/sell-phone/quote/<model("icon.device.variant"):variant>', type='http', auth='public',
                website=True, methods=['POST'], sitemap=False)
    def sell_quote(self, variant, **post):
        variant = variant.sudo()
        device = self._check_published(variant.model_id)
        questions = self._get_questions(device)
        options, missing = self._parse_options(questions, post)
        if missing:
            return request.render('icon_buyback.sell_evaluate', self._base_values(
                device=device, variant=variant, questions=questions, current_step=3,
                missing=missing, selected=options))
        return self._render_quote(variant, options)

    def _render_quote(self, variant, options, errors=None, values=None):
        defaults = utils.default_contact_values()
        defaults.update(values or {})
        quote = variant._icon_buyback_quote(options)
        return request.render('icon_buyback.sell_quote', self._base_values(
            device=variant.model_id, variant=variant, options=options, quote=quote, current_step=4,
            option_ids=','.join(str(i) for i in options.ids),
            states=utils.india_states(),
            stores=request.env['icon.store'].sudo().search([('is_published', '=', True), ('offers_sell', '=', True)]),
            pickup_dates=utils.booking_dates(),
            slots=request.env['icon.buyback.order']._fields['pickup_slot'].selection,
            errors=errors or {}, values=defaults))

    @http.route('/sell-phone/book', type='http', auth='public', website=True, methods=['POST'], sitemap=False)
    def sell_book(self, **post):
        Variant = request.env['icon.device.variant'].sudo()
        variant = Variant.browse(utils.to_int(post.get('variant_id')))
        if not variant.exists() or not variant.model_id.is_published:
            raise request.not_found()
        option_ids = [utils.to_int(x) for x in post.get('option_ids', '').split(',') if utils.to_int(x)]
        options = request.env['icon.buyback.option'].sudo().browse(option_ids).exists()

        errors = self._validate_booking(post)
        if errors:
            return self._render_quote(variant, options, errors=errors, values=post)

        partner = utils.get_or_create_partner(post)
        mode = 'store' if post.get('service_mode') == 'store' else 'pickup'
        vals = dict(utils.contact_values(post), **{
            'partner_id': partner.id,
            'variant_id': variant.id,
            'option_ids': [(6, 0, options.ids)],
            'source': 'app' if post.get('source') == 'app' else 'website',
            'service_mode': mode,
            'payout_method': post.get('payout_method') if post.get('payout_method') in ('upi', 'bank', 'cash') else 'upi',
            'upi_id': post.get('upi_id', '').strip() or False,
            'customer_note': post.get('customer_note', '').strip() or False,
        })
        if mode == 'pickup':
            vals['pickup_date'] = post.get('pickup_date')
            vals['pickup_slot'] = post.get('pickup_slot')
        else:
            vals['store_id'] = utils.to_int(post['store_id'])
        order = request.env['icon.buyback.order'].sudo().create(vals)
        order.message_subscribe(partner_ids=partner.ids)
        template = request.env.ref('icon_buyback.mail_template_buyback_confirmation', raise_if_not_found=False)
        if template and order.email:
            template.sudo().send_mail(order.id)
        return request.redirect(order.get_portal_url(query_string='&booked=1'))

    def _validate_booking(self, post):
        mode = post.get('service_mode')
        errors = utils.validate_contact(post, address_required=mode != 'store',
                                        date_field='pickup_date' if mode != 'store' else None)
        if mode == 'store' and not utils.to_int(post.get('store_id')):
            errors['store_id'] = _('Choose a store.')
        if mode != 'store' and not post.get('pickup_slot'):
            errors['pickup_slot'] = _('Choose a time slot.')
        if post.get('payout_method', 'upi') == 'upi' and post.get('upi_id') \
                and not utils.UPI_RE.match(post['upi_id'].strip()):
            errors['upi_id'] = _('Enter a valid UPI ID, e.g. name@okbank.')
        return errors
