"""Extend icon.store.banner to support home builder placements and dynamic navigation."""
from odoo import api, fields, models
from odoo.fields import Domain

from .home_constants import APP_SCREENS, validate_external_url, validate_hex_color

BANNER_PLACEMENTS = [
    ('hero', 'Hero Carousel'),
    ('hero_card', 'Hero Card (portrait)'),
    ('promo_strip', 'Promotional Strip'),
    ('large_promo', 'Large Promotional Banner'),
    ('countdown', 'Countdown Campaign Banner'),
]


class IconStoreBanner(models.Model):
    _inherit = 'icon.store.banner'

    placement = fields.Selection(BANNER_PLACEMENTS, default='hero', required=True)
    media_id = fields.Many2one('icon.home.media', string='Media Library Asset', ondelete='set null')
    starting_price = fields.Float('Starting Price', help='Optional starting price displayed on large promo banners.')
    action = fields.Selection(
        selection_add=[
            ('collection', 'Product Collection'),
            ('price_range', 'Price Filtered Listing'),
            ('condition', 'Condition / Phone Type Listing'),
            ('search', 'Search Query'),
            ('screen', 'App Screen'),
        ],
        ondelete={
            'collection': 'set default',
            'price_range': 'set default',
            'condition': 'set default',
            'search': 'set default',
            'screen': 'set default',
        },
    )
    collection_id = fields.Many2one('icon.product.collection', 'Product Collection', ondelete='set null')
    min_price = fields.Float('Min Price')
    max_price = fields.Float('Max Price')
    phone_type = fields.Selection([
        ('new', 'New'),
        ('refurbished', 'Refurbished'),
    ], string='Condition / Phone Type')
    search_query = fields.Char('Search Query')
    app_screen = fields.Selection(APP_SCREENS, string='Target Screen')

    @api.model
    def _classic_home_domain(self):
        """Keep hero cards off the endpoints that list every live banner.

        A hero card is a portrait picture made for one layout. The apps that
        still read ``/shop/home`` would crop it into a wide strip -- and would
        show it the moment it was saved, while the layout it belongs to is a
        draft nobody has approved.
        """
        return super()._classic_home_domain() & Domain('placement', '!=', 'hero_card')

    @api.onchange('media_id')
    def _onchange_media_id(self):
        if self.media_id and self.media_id.image_1920:
            self.image_1920 = self.media_id.image_1920

    @api.constrains('bg_color', 'bg_color_end', 'text_color', 'url', 'action')
    def _check_banner_builder_fields(self):
        for rec in self:
            validate_hex_color(rec.bg_color, 'Banner background color')
            validate_hex_color(rec.bg_color_end, 'Banner gradient end color')
            validate_hex_color(rec.text_color, 'Banner text color')
            if rec.action == 'url' and rec.url:
                validate_external_url(rec.url)
