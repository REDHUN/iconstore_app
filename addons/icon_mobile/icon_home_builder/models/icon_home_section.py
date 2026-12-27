"""Home page sections and section items for the server-driven iCON Store home."""
import json

from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

from .home_constants import (
    ACTION_TYPES,
    APP_SCREENS,
    CARD_STYLES,
    VALID_SECTION_TYPE_KEYS,
    parse_json_config,
    validate_display_style,
    validate_external_url,
    validate_hex_color,
    validate_points,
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
    # image.mixin, because the payload asks for resized pictures
    # (`image_1024` for a promo strip, `image_512` for a tile) and a bare
    # `fields.Image` has none of them: the serializer raised KeyError on every
    # section that carried its own picture, which took out the studio preview
    # and the published /home endpoint alike.
    _inherit = ['image.mixin']
    _order = 'sequence, id'

    layout_id = fields.Many2one('icon.home.layout', required=True, ondelete='cascade', index=True)
    name = fields.Char('Internal Name', required=True)
    # The dropdown is built from the icon.home.section.type catalogue rather
    # than from the constant, so an administrator can rename a kind, reorder
    # the picker and withdraw a kind they have decided against. The keys are
    # still the constant's keys -- the catalogue refuses to invent one, because
    # the app would not know how to draw it.
    section_type = fields.Selection(
        selection='_selection_section_type', string='Kind of section',
        required=True, default='product_carousel')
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
        domain="[('phone_type', 'in', ('new', 'refurbished')), ('sale_ok', '=', True)]",
    )
    featured_product_id = fields.Many2one(
        'product.template', string='Main Featured Product', ondelete='set null',
        domain="[('phone_type', 'in', ('new', 'refurbished')), ('sale_ok', '=', True)]",
        help='Primary hero product for Editorial Featured Collection or Featured Product Offer.',
    )
    media_id = fields.Many2one('icon.home.media', string='Media Asset', ondelete='set null')
    image_1920 = fields.Image('Section Image', max_width=1920, max_height=1920)
    is_live_published = fields.Boolean(
        'In the Live Version', default=False, copy=False, index=True,
        help="Set when this section is part of the layout version customers are "
             "being served. Shoppers are allowed to read those sections -- the "
             "app fetches their pictures over /web/image -- and nothing else.",
    )
    section_type_help = fields.Text(
        'What this kind is for', compute='_compute_section_type_help',
        help="The note written against this kind in App Management > Kinds of "
             "Section. Shown here because choosing the kind is where somebody "
             "actually needs to know what it does.",
    )
    has_image = fields.Boolean(
        string='Has a picture', compute='_compute_has_image',
        help="Whether this section carries a picture of its own. The builder's "
             "preview needs to know, and reading the image itself for every "
             "section on the page would be wasteful.",
    )
    item_ids = fields.One2many(
        'icon.home.section.item', 'section_id', string='Section Items', copy=True,
        context={'active_test': False},
    )

    # Presentation & layout
    card_style = fields.Selection(CARD_STYLES, default='standard', required=True)
    card_size = fields.Selection([
        ('compact', 'Compact'),
        ('medium', 'Medium'),
        ('large', 'Large'),
    ], string='Card Size', default='compact')
    column_count = fields.Integer('Columns', default=2)
    product_limit = fields.Integer('Item / Product Limit', default=10)
    card_width = fields.Float('Carousel Card Width (dp)', default=0.0,
                              help='Optional fixed width for horizontal cards (0 = responsive default).')
    show_ranking = fields.Boolean('Show Ranking Numbers', default=True)
    show_discount = fields.Boolean('Show Discount Badge', default=True)
    editorial_label = fields.Char('Editorial Label', translate=True,
                                  help='Small uppercase label above the main featured product (e.g. CUSTOMER FAVOURITE).')
    bg_color = fields.Char('Background Color', default='#FFFFFF')
    bg_color_end = fields.Char('Gradient End Color')
    accent_color = fields.Char('Accent Color', help='Optional accent hex color (e.g. #D5F478).')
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
        ('refurbished', 'Refurbished'),
    ], string='Target Condition')
    action_query = fields.Char('Target Search Query')
    action_screen = fields.Selection(APP_SCREENS, string='Target App Screen')
    action_url = fields.Char('Target External URL')

    config_json = fields.Text(
        'Advanced JSON Config',
        help='Optional validated JSON object for section-specific settings (e.g. {"row_pattern": [2, 3], "icon": "local_offer"}, or {"display_style": "hero_card"}).',
    )

    @api.depends('section_type')
    def _compute_section_type_help(self):
        Kind = self.env['icon.home.section.type'].sudo().with_context(active_test=False)
        notes = {}
        codes = [c for c in set(self.mapped('section_type')) if c]
        if codes:
            notes = {r['code']: r['description']
                     for r in Kind.search_read([('code', 'in', codes)], ['code', 'description'])}
        for rec in self:
            rec.section_type_help = notes.get(rec.section_type) or False

    @api.depends('image_1920', 'media_id')
    def _compute_has_image(self):
        for section in self:
            section.has_image = bool(section.image_1920 or section.media_id)

    @api.onchange('media_id')
    def _onchange_media_id(self):
        if self.media_id and self.media_id.image_1920:
            self.image_1920 = self.media_id.image_1920

    @api.model
    def _selection_section_type(self):
        return self.env['icon.home.section.type']._selection_for_sections()

    @api.onchange('section_type')
    def _onchange_section_type(self):
        # The starting values used to live in a dict here. They live in the
        # Kinds of Section menu now, so a shop can change what a new banner
        # carousel or budget grid begins with without a code change.
        for key, value in self.env['icon.home.section.type']._starting_values(self.section_type).items():
            setattr(self, key, value)

    @api.constrains(
        'section_type', 'column_count', 'product_limit', 'aspect_ratio',
        'scroll_interval', 'divider_height', 'bg_color', 'bg_color_end',
        'accent_color', 'text_color', 'action_url', 'action_type',
        'date_start', 'date_end', 'config_json',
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
            validate_hex_color(rec.accent_color, 'Section accent color')
            validate_hex_color(rec.text_color, 'Section text color')
            if rec.action_type == 'url' and rec.action_url:
                validate_external_url(rec.action_url)
            if rec.date_start and rec.date_end and rec.date_end < rec.date_start:
                raise ValidationError(_('Section "Visible Until" must be after "Visible From".'))
            config = parse_json_config(rec.config_json, f'Section "{rec.name}" config')
            validate_display_style(rec.section_type, config, f'Section "{rec.name}"')
            if rec.section_type == 'quality_checks':
                # Only the shape. That there is a point for every item is asked
                # at publish time: the studio creates a section empty and fills
                # it afterwards, and would never get past a check made here.
                validate_points(config, f'Section "{rec.name}"')

    @api.model_create_multi
    def create(self, vals_list):
        # During module upgrade/data load, if a layout was restored/edited and lost
        # its XML-ID link, reuse the existing matching section instead of duplicating it.
        if self.env.context.get('install_mode'):
            result = self.browse()
            to_create = []
            pending_indices = []
            existing_map = {}
            for idx, vals in enumerate(vals_list):
                layout_id = vals.get('layout_id')
                name = (vals.get('name') or '').strip()
                section_type = vals.get('section_type')
                match = False
                if layout_id and name and section_type:
                    match = self.with_context(active_test=False).search([
                        ('layout_id', '=', layout_id),
                        ('section_type', '=', section_type),
                        ('name', '=ilike', name),
                    ], limit=1)
                if match:
                    existing_map[idx] = match
                else:
                    pending_indices.append(idx)
                    to_create.append(vals)
            created = super().create(to_create) if to_create else self.browse()
            created_by_idx = dict(zip(pending_indices, created))
            for idx in range(len(vals_list)):
                result |= existing_map.get(idx) or created_by_idx[idx]
            return result
        return super().create(vals_list)

    @api.constrains('layout_id', 'name', 'section_type')
    def _check_unique_section_per_layout(self):
        for rec in self:
            if not rec.layout_id or not rec.name:
                continue
            # active_test off: a hidden section is still a section, and letting a
            # second one through with the same name is how a layout ends up with
            # a pair that "Remove duplicates" then silently halves.
            dup = self.with_context(active_test=False).search_count([
                ('id', '!=', rec.id),
                ('layout_id', '=', rec.layout_id.id),
                ('section_type', '=', rec.section_type),
                ('name', '=ilike', rec.name.strip()),
            ])
            if dup:
                raise ValidationError(_(
                    'A section named "%s" (%s) already exists in this layout.',
                    rec.name, rec.section_type,
                ))

    def action_duplicate_section(self):
        for rec in self:
            rec.copy({
                'name': _('%s (Copy)', rec.name),
                'sequence': rec.sequence + 1,
            })
        return True

    def get_preview_section(self):
        """This one section as the app would be served it, or False if it would not be.

        For the preview on the section's own form. Unlike the whole page's
        payload it also answers for a section that is switched off, because the
        time to look at one is before switching it on.
        """
        self.ensure_one()
        snapshot = {
            'layout_key': self.layout_id.layout_key,
            'sections': [self.to_snapshot_dict()],
        }
        payload = self.env['icon.home.builder.serializer'].resolve_snapshot(snapshot, is_preview=True)
        return payload['sections'][0] if payload['sections'] else False

    def _effective_action(self):
        self.ensure_one()
        if self.action_type and self.action_type != 'none':
            return _nav_action_dict(self)
        if self.collection_id:
            return {'type': 'collection', 'target_id': self.collection_id.id, 'title': self.title or self.collection_id.name}
        if self.section_type in (
            'product_carousel',
            'compact_product_carousel',
            'product_grid',
            'ranked_product_list',
            'editorial_featured_collection',
            'recommended_products',
        ):
            return {'type': 'products', 'title': self.title or 'All phones'}
        return {'type': 'none'}

    def to_snapshot_dict(self):
        """Serialize section blueprint into JSON-serializable snapshot (no transient URLs)."""
        self.ensure_one()
        extra_cfg = parse_json_config(self.config_json, f'Section "{self.name}" config')
        config = {
            'card_style': self.card_style,
            'card_size': self.card_size or 'compact',
            'columns': self.column_count,
            'limit': self.product_limit,
            'card_width': self.card_width or None,
            'show_header': self.show_header,
            'show_view_all': self.show_view_all,
            'view_all_label': self.view_all_label or 'View all',
            'show_ranking': self.show_ranking,
            'show_discount': self.show_discount,
            'editorial_label': self.editorial_label or None,
            'bg_color': self.bg_color or None,
            'bg_color_end': self.bg_color_end or None,
            'accent_color': self.accent_color or None,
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
            'featured_product_id': self.featured_product_id.id or None,
            'media_id': self.media_id.id or None,
            'has_image': bool(self.image_1920),
            'date_start': fields.Datetime.to_string(self.date_start) if self.date_start else None,
            'date_end': fields.Datetime.to_string(self.date_end) if self.date_end else None,
            'action': self._effective_action(),
            # The raw field as well as the effective action: restoring from the
            # effective action alone rewrote "none" into "products", which makes
            # a "See all" link appear on a section that never had one.
            'action_type': self.action_type,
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
        domain="[('phone_type', 'in', ('new', 'refurbished')), ('sale_ok', '=', True)]",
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
        ('refurbished', 'Refurbished'),
    ], string='Phone Type')
    action_query = fields.Char('Search Query')
    action_screen = fields.Selection(APP_SCREENS, string='App Screen')
    action_url = fields.Char('External URL')

    @api.model_create_multi
    def create(self, vals_list):
        # During module upgrade/data load, if a section was restored/edited and lost
        # its item XML-ID link, reuse the existing matching item instead of duplicating it.
        if self.env.context.get('install_mode'):
            result = self.browse()
            to_create = []
            pending_indices = []
            existing_map = {}
            for idx, vals in enumerate(vals_list):
                section_id = vals.get('section_id')
                title = (vals.get('title') or '').strip()
                icon_name = (vals.get('icon_name') or '').strip()
                match = False
                if section_id and title:
                    match = self.with_context(active_test=False).search([
                        ('section_id', '=', section_id),
                        ('title', '=ilike', title),
                    ], limit=1)
                elif section_id and icon_name:
                    match = self.with_context(active_test=False).search([
                        ('section_id', '=', section_id),
                        ('icon_name', '=', icon_name),
                    ], limit=1)
                if match:
                    existing_map[idx] = match
                else:
                    pending_indices.append(idx)
                    to_create.append(vals)
            created = super().create(to_create) if to_create else self.browse()
            created_by_idx = dict(zip(pending_indices, created))
            for idx in range(len(vals_list)):
                result |= existing_map.get(idx) or created_by_idx[idx]
            return result
        return super().create(vals_list)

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
            'action_type': self.action_type,
        }
