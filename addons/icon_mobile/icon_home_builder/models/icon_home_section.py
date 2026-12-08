"""Home page sections and section items for the server-driven iCON Store home."""
import json

from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

from .home_constants import (
    ACTION_TYPES,
    APP_SCREENS,
    CARD_STYLES,
    SECTION_TYPES,
    VALID_SECTION_TYPE_KEYS,
    parse_json_config,
    validate_external_url,
    validate_hex_color,
)


def _nav_action_dict(record):
    """Build a normalized navigation action dictionary from any record with action_type fields."""
    action_type = record.action_type or 'none'
    data = {'type': action_type}
    if action_type == 'collection' and record.action_collection_id:
        data['target_id'] = record.action_collection_id.id
        data['title'] = record.action_collection_id.name
    elif action_type == 'category' and record.action_category_id:
        data['target_id'] = record.action_category_id.id
        data['title'] = record.action_category_id.name
        if record.action_category_id.phone_type:
            data['phone_type'] = record.action_category_id.phone_type
    elif action_type == 'brand' and record.action_brand_id:
        data['target_id'] = record.action_brand_id.id
        data['title'] = record.action_brand_id.name
    elif action_type == 'product' and record.action_product_id:
        data['target_id'] = record.action_product_id.id
        data['title'] = record.action_product_id.name
    elif action_type == 'price_range':
        if record.action_min_price:
            data['min_price'] = record.action_min_price
        if record.action_max_price:
            data['max_price'] = record.action_max_price
        if getattr(record, 'title', False):
            data['title'] = record.title
    elif action_type == 'condition':
        if record.action_phone_type:
            data['phone_type'] = record.action_phone_type
        if getattr(record, 'title', False):
            data['title'] = record.title
    elif action_type == 'search':
        data['query'] = record.action_query or ''
    elif action_type == 'screen':
        data['screen'] = record.action_screen or 'store'
    elif action_type == 'url':
        data['url'] = record.action_url or ''
    return data


class IconHomeSection(models.Model):
    _name = 'icon.home.section'
    _description = 'iCON Home Page Section'
    _order = 'sequence, id'

    layout_id = fields.Many2one('icon.home.layout', required=True, ondelete='cascade', index=True)
    name = fields.Char('Internal Name', required=True)
    section_type = fields.Selection(SECTION_TYPES, required=True, default='product_carousel')
    sequence = fields.Integer(default=10)
    active = fields.Boolean('Enabled', default=True)

    title = fields.Char(translate=True)
    subtitle = fields.Char(translate=True)
    show_header = fields.Boolean('Show Section Header', default=True)
    show_view_all = fields.Boolean('Show "View All"', default=True)
    view_all_label = fields.Char('View All Label', default='View all', translate=True)

    # Data sources
    collection_id = fields.Many2one('icon.product.collection', string='Product Collection', ondelete='set null')
    campaign_id = fields.Many2one('icon.home.campaign', string='Promotional Campaign', ondelete='set null')
    banner_ids = fields.Many2many('icon.store.banner', string='Banners')
    category_ids = fields.Many2many('icon.store.category', string='Categories')
    brand_ids = fields.Many2many('icon.device.brand', string='Brands')
    product_tmpl_ids = fields.Many2many(
        'product.template', string='Featured Products',
        domain="[('phone_type', 'in', ('new', 'used', 'refurbished')), ('sale_ok', '=', True)]",
    )
    media_id = fields.Many2one('icon.home.media', string='Media Asset', ondelete='set null')
    image_1920 = fields.Image('Section Image', max_width=1920, max_height=1920)
    item_ids = fields.One2many(
        'icon.home.section.item', 'section_id', string='Section Items', copy=True,
        context={'active_test': False},
    )

    # Presentation & layout
    card_style = fields.Selection(CARD_STYLES, default='standard', required=True)
    column_count = fields.Integer('Columns', default=2)
    product_limit = fields.Integer('Item / Product Limit', default=10)
    card_width = fields.Float('Carousel Card Width (dp)', default=0.0,
                              help='Optional fixed width for horizontal cards (0 = responsive default).')
    bg_color = fields.Char('Background Color', default='#FFFFFF')
    bg_color_end = fields.Char('Gradient End Color')
    text_color = fields.Char('Text Color')
    aspect_ratio = fields.Float('Aspect Ratio', default=2.0)
    padding_top = fields.Integer('Top Padding (dp)', default=8)
    padding_bottom = fields.Integer('Bottom Padding (dp)', default=8)
    padding_horizontal = fields.Integer('Horizontal Padding (dp)', default=16)
    border_radius = fields.Integer('Corner Radius (dp)', default=16)

    # Carousel / Spacer / Announcement specifics
    auto_scroll = fields.Boolean('Auto Scroll', default=True)
    scroll_interval = fields.Integer('Scroll Interval (sec)', default=5)
    divider_height = fields.Integer('Spacer Height (dp)', default=16)
    show_divider_line = fields.Boolean('Show Hairline Divider', default=False)

    # Scheduling
    date_start = fields.Datetime('Visible From')
    date_end = fields.Datetime('Visible Until')

    # Section-level tap action (for View All, Promo Strip, Large Banner, Announcement)
    action_type = fields.Selection(ACTION_TYPES, string='Navigation Action', default='none', required=True)
    action_collection_id = fields.Many2one('icon.product.collection', string='Target Collection', ondelete='set null')
    action_category_id = fields.Many2one('icon.store.category', string='Target Category', ondelete='set null')
    action_brand_id = fields.Many2one('icon.device.brand', string='Target Brand', ondelete='set null')
    action_product_id = fields.Many2one('product.template', string='Target Product', ondelete='set null')
    action_min_price = fields.Float('Target Min Price')
    action_max_price = fields.Float('Target Max Price')
    action_phone_type = fields.Selection([
        ('new', 'New'),
        ('used', 'Second-hand'),
        ('refurbished', 'Refurbished'),
    ], string='Target Condition')
    action_query = fields.Char('Target Search Query')
    action_screen = fields.Selection(APP_SCREENS, string='Target App Screen')
    action_url = fields.Char('Target External URL')

    config_json = fields.Text(
        'Advanced JSON Config',
        help='Optional validated JSON object for section-specific settings (e.g. {"row_pattern": [2, 3], "icon": "local_offer"}).',
    )

    @api.onchange('media_id')
    def _onchange_media_id(self):
        if self.media_id and self.media_id.image_1920:
            self.image_1920 = self.media_id.image_1920

    @api.onchange('section_type')
    def _onchange_section_type(self):
        defaults = {
            'announcement_strip': {'bg_color': '#0D3225', 'text_color': '#C8F531', 'show_header': False, 'padding_top': 0, 'padding_bottom': 8},
            'banner_carousel': {'aspect_ratio': 2.0, 'show_header': False, 'auto_scroll': True, 'scroll_interval': 5},
            'promotional_strip': {'aspect_ratio': 5.5, 'show_header': False, 'border_radius': 14},
            'large_promo_banner': {'aspect_ratio': 2.0, 'show_header': False, 'bg_color': '#0D3225', 'bg_color_end': '#1B4135', 'text_color': '#FFFFFF'},
            'mixed_category_grid': {'column_count': 3, 'aspect_ratio': 1.0, 'show_view_all': True},
            'budget_grid': {'column_count': 3, 'aspect_ratio': 1.45, 'show_view_all': False},
            'brand_grid': {'column_count': 4, 'aspect_ratio': 1.0, 'show_view_all': True},
            'product_carousel': {'card_style': 'standard', 'product_limit': 10, 'show_view_all': True},
            'product_grid': {'card_style': 'standard', 'column_count': 2, 'product_limit': 6},
            'featured_product': {'card_style': 'featured', 'show_view_all': False},
            'countdown_sale': {'card_style': 'discount', 'product_limit': 10, 'bg_color': '#0D3225', 'text_color': '#FFFFFF'},
            'video_carousel': {'card_style': 'video', 'product_limit': 8},
            'spacer_divider': {'show_header': False, 'divider_height': 16, 'show_divider_line': True},
            'trust_benefits': {'show_header': False},
        }
        for k, v in defaults.get(self.section_type, {}).items():
            setattr(self, k, v)

    @api.constrains(
        'section_type', 'column_count', 'product_limit', 'aspect_ratio',
        'scroll_interval', 'divider_height', 'bg_color', 'bg_color_end',
        'text_color', 'action_url', 'action_type', 'date_start', 'date_end', 'config_json',
    )
    def _check_section_validity(self):
        for rec in self:
            if rec.section_type not in VALID_SECTION_TYPE_KEYS:
                raise ValidationError(_('Unsupported section type: %s', rec.section_type))
            if rec.column_count < 1 or rec.column_count > 6:
                raise ValidationError(_('Columns must be between 1 and 6.'))
            if rec.product_limit < 1 or rec.product_limit > 50:
                raise ValidationError(_('Product limit must be between 1 and 50.'))
            if rec.aspect_ratio <= 0 or rec.aspect_ratio > 12:
                raise ValidationError(_('Aspect ratio must be between 0.1 and 12.'))
            if rec.scroll_interval < 2 or rec.scroll_interval > 60:
                raise ValidationError(_('Scroll interval must be between 2 and 60 seconds.'))
            if rec.divider_height < 0 or rec.divider_height > 120:
                raise ValidationError(_('Spacer height must be between 0 and 120 dp.'))
            validate_hex_color(rec.bg_color, 'Section background color')
            validate_hex_color(rec.bg_color_end, 'Section gradient end color')
            validate_hex_color(rec.text_color, 'Section text color')
            if rec.action_type == 'url' and rec.action_url:
                validate_external_url(rec.action_url)
            if rec.date_start and rec.date_end and rec.date_end < rec.date_start:
                raise ValidationError(_('Section "Visible Until" must be after "Visible From".'))
            parse_json_config(rec.config_json, f'Section "{rec.name}" config')

    def action_duplicate_section(self):
        for rec in self:
            rec.copy({
                'name': _('%s (Copy)', rec.name),
                'sequence': rec.sequence + 1,
            })
        return True

    def _effective_action(self):
        self.ensure_one()
        if self.action_type and self.action_type != 'none':
            return _nav_action_dict(self)
        if self.collection_id:
            return {'type': 'collection', 'target_id': self.collection_id.id, 'title': self.title or self.collection_id.name}
        if self.section_type in ('product_carousel', 'product_grid', 'recommended_products'):
            return {'type': 'products', 'title': self.title or 'All phones'}
        return {'type': 'none'}

    def to_snapshot_dict(self):
        """Serialize section blueprint into JSON-serializable snapshot (no transient URLs)."""
        self.ensure_one()
        extra_cfg = parse_json_config(self.config_json, f'Section "{self.name}" config')
        config = {
            'card_style': self.card_style,
            'columns': self.column_count,
            'limit': self.product_limit,
            'card_width': self.card_width or None,
            'show_header': self.show_header,
            'show_view_all': self.show_view_all,
            'view_all_label': self.view_all_label or 'View all',
            'bg_color': self.bg_color or None,
            'bg_color_end': self.bg_color_end or None,
            'text_color': self.text_color or None,
            'aspect_ratio': self.aspect_ratio,
            'padding': {
                'top': self.padding_top,
                'bottom': self.padding_bottom,
                'horizontal': self.padding_horizontal,
            },
            'border_radius': self.border_radius,
            'auto_scroll': self.auto_scroll,
            'interval_seconds': self.scroll_interval,
            'divider_height': self.divider_height,
            'show_divider_line': self.show_divider_line,
            **extra_cfg,
        }
        return {
            'id': self.id,
            'name': self.name,
            'type': self.section_type,
            'sequence': self.sequence,
            'title': self.title or None,
            'subtitle': self.subtitle or None,
            'collection_id': self.collection_id.id or None,
            'campaign_id': self.campaign_id.id or None,
            'banner_ids': self.banner_ids.ids,
            'category_ids': self.category_ids.ids,
            'brand_ids': self.brand_ids.ids,
            'product_ids': self.product_tmpl_ids.ids,
            'media_id': self.media_id.id or None,
            'has_image': bool(self.image_1920),
            'date_start': fields.Datetime.to_string(self.date_start) if self.date_start else None,
            'date_end': fields.Datetime.to_string(self.date_end) if self.date_end else None,
            'action': self._effective_action(),
            'config': config,
            'items': [item.to_snapshot_dict() for item in self.item_ids.filtered('active').sorted('sequence')],
        }


class IconHomeSectionItem(models.Model):
    _name = 'icon.home.section.item'
    _description = 'iCON Home Section Item'
    _inherit = ['image.mixin']
    _order = 'sequence, id'

    section_id = fields.Many2one('icon.home.section', required=True, ondelete='cascade', index=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)

    title = fields.Char(translate=True)
    subtitle = fields.Char(translate=True)
    badge_text = fields.Char('Badge', translate=True)
    cta_label = fields.Char('CTA Label', translate=True)
    price_text = fields.Char('Price / Starting At', help='e.g. From ₹18,999')
    icon_name = fields.Char('Icon Key', help='e.g. local_offer, verified_user, autorenew, local_shipping, bolt')

    media_id = fields.Many2one('icon.home.media', string='Media Asset', ondelete='set null')
    bg_color = fields.Char('Background Color')
    bg_color_end = fields.Char('Gradient End Color')
    text_color = fields.Char('Text Color')

    # Grid / Mixed Category arrangement
    row_group = fields.Integer('Row Group', default=1, help='Used by Mixed Category Grid to group tiles into rows.')
    col_span = fields.Integer('Column Span', default=1)
    tile_size = fields.Selection([
        ('large', 'Large'),
        ('medium', 'Medium'),
        ('small', 'Small'),
    ], default='medium')
    aspect_ratio = fields.Float('Tile Aspect Ratio', default=0.0)

    # Linked business entities
    category_id = fields.Many2one('icon.store.category', string='Category', ondelete='set null')
    brand_id = fields.Many2one('icon.device.brand', string='Brand', ondelete='set null')
    product_tmpl_id = fields.Many2one(
        'product.template', string='Product', ondelete='set null',
        domain="[('phone_type', 'in', ('new', 'used', 'refurbished')), ('sale_ok', '=', True)]",
    )
    collection_id = fields.Many2one('icon.product.collection', string='Collection', ondelete='set null')
    banner_id = fields.Many2one('icon.store.banner', string='Banner', ondelete='set null')

    # Video item fields
    video_url = fields.Char('Video URL')
    video_duration = fields.Char('Duration', help='e.g. 0:45')

    # Navigation action
    action_type = fields.Selection(ACTION_TYPES, string='Navigation Action', default='none', required=True)
    action_collection_id = fields.Many2one('icon.product.collection', string='Target Collection', ondelete='set null')
    action_category_id = fields.Many2one('icon.store.category', string='Target Category', ondelete='set null')
    action_brand_id = fields.Many2one('icon.device.brand', string='Target Brand', ondelete='set null')
    action_product_id = fields.Many2one('product.template', string='Target Product', ondelete='set null')
    action_min_price = fields.Float('Min Price (₹)')
    action_max_price = fields.Float('Max Price (₹)')
    action_phone_type = fields.Selection([
        ('new', 'New'),
        ('used', 'Second-hand'),
        ('refurbished', 'Refurbished'),
    ], string='Phone Type')
    action_query = fields.Char('Search Query')
    action_screen = fields.Selection(APP_SCREENS, string='App Screen')
    action_url = fields.Char('External URL')

    @api.onchange('media_id')
    def _onchange_media_id(self):
        if self.media_id and self.media_id.image_1920:
            self.image_1920 = self.media_id.image_1920

    @api.constrains('bg_color', 'bg_color_end', 'text_color', 'action_url', 'action_type', 'video_url')
    def _check_item_validity(self):
        for rec in self:
            validate_hex_color(rec.bg_color, 'Item background color')
            validate_hex_color(rec.bg_color_end, 'Item gradient end color')
            validate_hex_color(rec.text_color, 'Item text color')
            if rec.action_type == 'url' and rec.action_url:
                validate_external_url(rec.action_url)
            if rec.video_url:
                validate_external_url(rec.video_url)

    def _effective_action(self):
        self.ensure_one()
        if self.action_type and self.action_type != 'none':
            return _nav_action_dict(self)
        if self.product_tmpl_id:
            return {'type': 'product', 'target_id': self.product_tmpl_id.id, 'title': self.product_tmpl_id.name}
        if self.collection_id:
            return {'type': 'collection', 'target_id': self.collection_id.id, 'title': self.title or self.collection_id.name}
        if self.category_id:
            action = {'type': 'category', 'target_id': self.category_id.id, 'title': self.title or self.category_id.name}
            if self.category_id.phone_type:
                action['phone_type'] = self.category_id.phone_type
            return action
        if self.brand_id:
            return {'type': 'brand', 'target_id': self.brand_id.id, 'title': self.title or self.brand_id.name}
        if self.action_min_price or self.action_max_price:
            action = {'type': 'price_range', 'title': self.title or 'Phones'}
            if self.action_min_price:
                action['min_price'] = self.action_min_price
            if self.action_max_price:
                action['max_price'] = self.action_max_price
            return action
        return {'type': 'none'}

    def to_snapshot_dict(self):
        self.ensure_one()
        return {
            'id': self.id,
            'sequence': self.sequence,
            'title': self.title or None,
            'subtitle': self.subtitle or None,
            'badge_text': self.badge_text or None,
            'cta_label': self.cta_label or None,
            'price_text': self.price_text or None,
            'icon_name': self.icon_name or None,
            'bg_color': self.bg_color or None,
            'bg_color_end': self.bg_color_end or None,
            'text_color': self.text_color or None,
            'row_group': self.row_group,
            'col_span': self.col_span,
            'tile_size': self.tile_size,
            'aspect_ratio': self.aspect_ratio or None,
            'media_id': self.media_id.id or None,
            'has_image': bool(self.image_1920),
            'category_id': self.category_id.id or None,
            'brand_id': self.brand_id.id or None,
            'product_id': self.product_tmpl_id.id or None,
            'collection_id': self.collection_id.id or None,
            'banner_id': self.banner_id.id or None,
            'video_url': self.video_url or None,
            'video_duration': self.video_duration or None,
            'min_price': self.action_min_price or None,
            'max_price': self.action_max_price or None,
            'action': self._effective_action(),
        }
