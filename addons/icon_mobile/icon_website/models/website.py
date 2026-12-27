from odoo import api, models


class Website(models.Model):
    _inherit = 'website'

    @api.depends('company_id.account_fiscal_country_id')
    def _compute_show_line_subtotals_tax_selection(self):
        """Indian shoppers are shown the price they pay, GST included.

        Odoo's own answer is "without tax", and it is worked out again whenever
        the company's address is edited. Setting it once by hand would not last:
        the website would show 8,474.58 for a phone the app sells at 10,000.
        """
        super()._compute_show_line_subtotals_tax_selection()
        for website in self:
            if website.company_id.account_fiscal_country_id.code == 'IN':
                website.show_line_subtotals_tax_selection = 'tax_included'

    def _icon_homepage_data(self):
        """Data rendered by the iCON homepage sections (read with sudo: public catalog only)."""
        self.ensure_one()
        Brand = self.env['icon.device.brand'].sudo()
        Model = self.env['icon.device.model'].sudo()
        Product = self.env['product.template'].with_context(website_id=self.id)
        base_domain = [('sale_ok', '=', True), ('is_published', '=', True)] + self.website_domain()
        products = Product.search(
            [('phone_type', '=', 'refurbished')] + base_domain
        ).sorted(lambda p: (-p.refurb_saving_pct, p.id))[:8]
        new_products = Product.search(
            [('phone_type', '=', 'new')] + base_domain, order='create_date desc, id desc', limit=8)
        category = self.env.ref('icon_refurb.public_category_refurbished', raise_if_not_found=False)
        PublicCategory = self.env['product.public.category'].sudo()
        new_category = PublicCategory.search([('name', 'ilike', 'New')], limit=1)
        market_listings = []
        if 'icon.marketplace.listing' in self.env:
            market_listings = self.env['icon.marketplace.listing'].sudo().search(
                [('state', '=', 'active')], order='published_at desc, id desc', limit=8
            )
        return {
            'brands': Brand.search([('is_published', '=', True), ('is_popular', '=', True)], limit=12),
            'sell_models': Model.search([('is_published', '=', True), ('is_popular', '=', True),
                                         ('variant_ids.buyback_base_price', '>', 0)], limit=6),
            'products': products,
            'new_products': new_products,
            'market_listings': market_listings,
            'refurb_category': category.sudo() if category else False,
            'new_category': new_category,
            'issues': self.env['icon.repair.issue'].sudo().search([], limit=8),
            'stores': self.env['icon.store'].sudo().search([('is_published', '=', True)], limit=3),
            'currency': self.currency_id,
        }
