from odoo import models


class Website(models.Model):
    _inherit = 'website'

    def _icon_homepage_data(self):
        """Data rendered by the iCON homepage sections (read with sudo: public catalog only)."""
        self.ensure_one()
        Brand = self.env['icon.device.brand'].sudo()
        Model = self.env['icon.device.model'].sudo()
        products = self.env['product.template'].with_context(website_id=self.id).search(
            [('is_refurbished', '=', True), ('sale_ok', '=', True), ('is_published', '=', True)]
            + self.website_domain()).sorted(lambda p: (-p.refurb_saving_pct, p.id))[:8]
        category = self.env.ref('icon_refurb.public_category_refurbished', raise_if_not_found=False)
        return {
            'brands': Brand.search([('is_published', '=', True), ('is_popular', '=', True)], limit=12),
            'sell_models': Model.search([('is_published', '=', True), ('is_popular', '=', True),
                                         ('variant_ids.buyback_base_price', '>', 0)], limit=6),
            'products': products,
            'refurb_category': category.sudo() if category else False,
            'issues': self.env['icon.repair.issue'].sudo().search([], limit=8),
            'stores': self.env['icon.store'].sudo().search([('is_published', '=', True)], limit=3),
            'currency': self.currency_id,
        }
