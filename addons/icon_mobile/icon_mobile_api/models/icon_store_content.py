"""Merchandising content for the iCON Store home screen in the mobile app.

Two models the shop team edits in the back office:

* ``icon.store.banner``   - the hero carousel at the top of the store home page
* ``icon.store.category`` - the "Shop by category" strip, each with its own image

Both are plain content records: the app reads them through ``/api/v1/shop/home``.
"""
from odoo import _, api, fields, models
from odoo.exceptions import ValidationError
from odoo.fields import Domain

BANNER_TYPES = [
    ('content', 'Text & button'),
    ('image', 'Image only'),
]

BANNER_ACTIONS = [
    ('products', 'All phones'),
    ('category', 'Store category'),
    ('brand', 'Brand'),
    ('product', 'One product'),
    ('url', 'Web link'),
    ('none', 'Nothing (image only)'),
]


#: How the picture sits in its frame, in the words the app's image widget uses.
IMAGE_FITS = [
    ('cover', 'Fill the card (portrait picture)'),
    ('contain', 'Show it whole (phone on a plain background)'),
]


class IconStoreBanner(models.Model):
    _name = 'icon.store.banner'
    _description = 'iCON Store Hero Banner'
    _inherit = ['image.mixin']
    _order = 'sequence, id'

    name = fields.Char('Internal name', required=True,
                       help='Only used in the back office to recognise this banner.')
    banner_type = fields.Selection(
        BANNER_TYPES, string='Banner type', default='content', required=True,
        help='"Text & button" draws the badge, headline and button over a coloured background, '
             'with your image on the right. "Image only" shows your artwork edge to edge and the '
             'app draws no text over it, so everything the customer reads must be in the image.')
    badge = fields.Char('Badge', help='Small chip above the headline, e.g. "YEAR-END SALE".')
    headline = fields.Char(translate=True,
                           help='Big text on the banner, e.g. "Up to 50% off certified phones". '
                                'Required for a "Text & button" banner.')
    subtitle = fields.Char(translate=True, help='Optional small line under the headline.')
    cta_label = fields.Char('Button label', default='Shop now', translate=True)

    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Show in app', default=True)
    date_start = fields.Datetime('Visible from')
    date_end = fields.Datetime('Visible until')
    is_live = fields.Boolean(compute='_compute_is_live', string='Live now')

    # Where tapping the banner takes the customer
    action = fields.Selection(BANNER_ACTIONS, string='Tap opens', default='products', required=True)
    category_id = fields.Many2one('icon.store.category', 'Category', ondelete='set null')
    brand_id = fields.Many2one('icon.device.brand', 'Brand', ondelete='set null')
    product_tmpl_id = fields.Many2one('product.template', 'Product', ondelete='set null')
    url = fields.Char('Link')

    # Look
    bg_color = fields.Char('Background', default='#FF7A3D', help='Hex colour, e.g. #FF7A3D.')
    bg_color_end = fields.Char('Background (gradient end)', default='#F2621C',
                               help='Leave empty for a flat background.')
    text_color = fields.Char('Text colour', default='#FFFFFF')
    image_fit = fields.Selection(
        IMAGE_FITS, string='Picture fit', default='cover', required=True,
        help='Used by the hero card. "Fill the card" crops the picture to the card. "Show it whole" '
             'never crops, and the background colour shows around it.')

    @api.depends('is_published', 'date_start', 'date_end')
    def _compute_is_live(self):
        now = fields.Datetime.now()
        for banner in self:
            banner.is_live = bool(
                banner.is_published
                and (not banner.date_start or banner.date_start <= now)
                and (not banner.date_end or banner.date_end >= now)
            )

    @api.constrains('banner_type', 'headline', 'image_1920')
    def _check_banner_type(self):
        for banner in self:
            if banner.banner_type == 'content' and not banner.headline:
                raise ValidationError(_('A "Text & button" banner needs a headline.'))
            if banner.banner_type == 'image' and not banner.image_1920:
                raise ValidationError(
                    _('An "Image only" banner needs an image: the app draws nothing over it.'))

    @api.constrains('date_start', 'date_end')
    def _check_dates(self):
        for banner in self:
            if banner.date_start and banner.date_end and banner.date_end < banner.date_start:
                raise ValidationError(_('"Visible until" must be after "Visible from".'))

    @api.model
    def _live_domain(self):
        now = fields.Datetime.now()
        return (
            Domain('is_published', '=', True)
            & (Domain('date_start', '=', False) | Domain('date_start', '<=', now))
            & (Domain('date_end', '=', False) | Domain('date_end', '>=', now))
        )

    @api.model
    def _classic_home_domain(self):
        """The banners ``/shop/home`` and ``/shop/banners`` list.

        Those endpoints know nothing of layouts: they send every live banner
        there is. The home builder narrows this for banners that were drawn for
        one of its own layouts and would be wrong, or early, anywhere else.
        """
        return self._live_domain()


class IconStoreCategory(models.Model):
    _name = 'icon.store.category'
    _description = 'iCON Store Category'
    _inherit = ['image.mixin']
    _order = 'sequence, name'

    name = fields.Char(required=True, translate=True)
    subtitle = fields.Char(translate=True, help='Small line under the tile, e.g. "from ₹8,999".')
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Show in app', default=True)
    color = fields.Char('Tile colour', default='#F4F4F2',
                        help='Hex colour behind the category image in the app.')

    phone_type = fields.Selection([('new', 'New'),
                                   ('refurbished', 'Refurbished')], string='Phone Type')

    # What the category selects from the phone catalog
    brand_ids = fields.Many2many('icon.device.brand', string='Brands')
    tag_ids = fields.Many2many('product.tag', string='Product tags')
    min_price = fields.Float('Price from')
    max_price = fields.Float('Price up to')
    product_count = fields.Integer(compute='_compute_product_count', string='Phones')

    _name_uniq = models.Constraint('UNIQUE(name)', 'A store category with this name already exists.')

    def _product_domain(self):
        """Domain leaves (on product.template) selecting the phones in this category."""
        self.ensure_one()
        domain = []
        if self.phone_type:
            domain.append(('phone_type', '=', self.phone_type))
        if self.brand_ids:
            domain.append(('device_model_id.brand_id', 'in', self.brand_ids.ids))
        if self.tag_ids:
            domain.append(('product_tag_ids', 'in', self.tag_ids.ids))
        if self.min_price:
            domain.append(('list_price', '>=', self.min_price))
        if self.max_price:
            domain.append(('list_price', '<=', self.max_price))
        return domain

    def _compute_product_count(self):
        Product = self.env['product.template'].sudo()
        base = [('phone_type', 'in', ['new', 'refurbished']), ('sale_ok', '=', True), ('is_published', '=', True)]
        for category in self:
            category.product_count = Product.search_count(base + category._product_domain())

    @api.constrains('min_price', 'max_price')
    def _check_prices(self):
        for category in self:
            if category.min_price and category.max_price and category.max_price < category.min_price:
                raise ValidationError(_('"Price up to" must be higher than "Price from".'))

    def action_view_products(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': self.name,
            'res_model': 'product.template',
            'view_mode': 'kanban,list,form',
            'domain': [('phone_type', 'in', ['new', 'refurbished'])] + self._product_domain(),
        }
