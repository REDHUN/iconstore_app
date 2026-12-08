"""Home page layouts, atomic publication, versioning and rollback."""
import json

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError

LAYOUT_STATES = [
    ('draft', 'Draft'),
    ('published', 'Published'),
    ('archived', 'Archived'),
]

PLATFORMS = [
    ('all', 'All Platforms'),
    ('android', 'Android'),
    ('ios', 'iOS'),
    ('web', 'Web'),
]


class IconHomeLayout(models.Model):
    _name = 'icon.home.layout'
    _description = 'iCON Home Page Layout'
    _order = 'id'

    name = fields.Char(required=True)
    layout_key = fields.Char('Layout Identifier', required=True, default='store_home', copy=False)
    target_screen = fields.Selection([
        ('store_home', 'Store Home'),
    ], default='store_home', required=True)
    platform = fields.Selection(PLATFORMS, default='all', required=True)
    min_app_version = fields.Char('Minimum App Version', default='1.0.0', required=True)
    schema_version = fields.Integer('Schema Version', default=1, required=True)
    version = fields.Integer('Published Version', default=0, readonly=True, copy=False)
    cache_ttl = fields.Integer('Cache TTL (seconds)', default=300, required=True)

    state = fields.Selection(LAYOUT_STATES, default='draft', required=True, readonly=True, copy=False)
    active = fields.Boolean(default=True)
    published_date = fields.Datetime('Published Date', readonly=True, copy=False)
    published_by = fields.Many2one('res.users', string='Published By', readonly=True, copy=False)

    section_ids = fields.One2many(
        'icon.home.section', 'layout_id', string='Sections', copy=True,
        context={'active_test': False},
    )
    version_ids = fields.One2many('icon.home.layout.version', 'layout_id', string='Version History', readonly=True)
    active_version_id = fields.Many2one('icon.home.layout.version', string='Live Published Version', readonly=True, copy=False)

    section_count = fields.Integer(compute='_compute_counts', string='Section Count')
    version_count = fields.Integer(compute='_compute_counts', string='Versions')
    has_unpublished_changes = fields.Boolean(compute='_compute_unpublished_changes')

    _key_platform_uniq = models.Constraint(
        'UNIQUE(layout_key, platform)',
        'A layout with this identifier and platform already exists.',
    )

    @api.depends('section_ids', 'version_ids')
    def _compute_counts(self):
        for rec in self:
            rec.section_count = len(rec.section_ids)
            rec.version_count = len(rec.version_ids)

    def _compute_unpublished_changes(self):
        for rec in self:
            if not rec.active_version_id or not rec.active_version_id.snapshot_json:
                rec.has_unpublished_changes = bool(rec.section_ids)
                continue
            current_snapshot = json.dumps(rec._build_snapshot_dict(), sort_keys=True)
            try:
                published_obj = json.loads(rec.active_version_id.snapshot_json)
                published_snapshot = json.dumps(published_obj, sort_keys=True)
            except ValueError:
                published_snapshot = ''
            rec.has_unpublished_changes = current_snapshot != published_snapshot

    @api.constrains('cache_ttl', 'schema_version')
    def _check_numbers(self):
        for rec in self:
            if rec.cache_ttl < 0 or rec.cache_ttl > 86400:
                raise ValidationError(_('Cache TTL must be between 0 and 86400 seconds.'))
            if rec.schema_version < 1:
                raise ValidationError(_('Schema version must be at least 1.'))

    def _validate_for_publish(self):
        self.ensure_one()
        active_sections = self.section_ids.filtered('active').sorted('sequence')
        if not active_sections:
            raise ValidationError(_('Add and enable at least one section before publishing.'))
        for sec in active_sections:
            sec._check_section_validity()
            for item in sec.item_ids.filtered('active'):
                item._check_item_validity()
            if sec.section_type in ('product_carousel', 'product_grid') and not (
                sec.collection_id or sec.product_tmpl_ids
            ):
                raise ValidationError(_(
                    'Section "%s" (%s) requires a Product Collection or selected products.',
                    sec.name, sec.section_type,
                ))
            if sec.section_type == 'banner_carousel' and not (sec.banner_ids or sec.item_ids.filtered('active')):
                raise ValidationError(_(
                    'Banner Carousel section "%s" requires at least one banner or item.',
                    sec.name,
                ))

    def _build_snapshot_dict(self):
        self.ensure_one()
        active_sections = self.section_ids.filtered('active').sorted('sequence')
        return {
            'layout_id': self.id,
            'layout_key': self.layout_key,
            'name': self.name,
            'target_screen': self.target_screen,
            'platform': self.platform,
            'schema_version': self.schema_version,
            'min_app_version': self.min_app_version,
            'cache_ttl': self.cache_ttl,
            'sections': [sec.to_snapshot_dict() for sec in active_sections],
        }

    def action_validate(self):
        for rec in self:
            rec._validate_for_publish()
        return {
            'type': 'ir.actions.client',
            'tag': 'display_notification',
            'params': {
                'title': _('Validation Passed'),
                'message': _('Layout configuration is valid and ready to publish.'),
                'type': 'success',
                'sticky': False,
            },
        }

    def action_publish(self, notes=None):
        """Atomically validate and publish a new immutable layout version."""
        for rec in self:
            with self.env.cr.savepoint():
                rec._validate_for_publish()
                next_version = (rec.version or 0) + 1
                now = fields.Datetime.now()
                snapshot = rec._build_snapshot_dict()
                snapshot['version'] = next_version
                version_rec = self.env['icon.home.layout.version'].create({
                    'layout_id': rec.id,
                    'version': next_version,
                    'schema_version': rec.schema_version,
                    'published_date': now,
                    'published_by': self.env.user.id,
                    'notes': notes or _('Published v%s', next_version),
                    'snapshot_json': json.dumps(snapshot, indent=2),
                    'section_count': len(snapshot['sections']),
                })
                rec.write({
                    'version': next_version,
                    'state': 'published',
                    'published_date': now,
                    'published_by': self.env.user.id,
                    'active_version_id': version_rec.id,
                })
        return True

    def action_archive_layout(self):
        self.write({'state': 'archived', 'active': False})

    def action_set_draft(self):
        """Keep the current published active_version_id live for customers while editing draft."""
        self.write({'state': 'draft'})

    def action_preview(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.client',
            'tag': 'icon_home_builder.preview',
            'name': _('Preview: %s', self.name),
            'params': {'layout_id': self.id},
        }

    def action_view_versions(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': _('Publication History — %s', self.name),
            'res_model': 'icon.home.layout.version',
            'view_mode': 'list,form',
            'domain': [('layout_id', '=', self.id)],
        }

    def get_preview_payload(self):
        """Return resolved draft payload for the Odoo mobile preview widget."""
        self.ensure_one()
        snapshot = self._build_snapshot_dict()
        snapshot['version'] = self.version or 1
        return self.env['icon.home.builder.serializer'].resolve_snapshot(snapshot, is_preview=True)


class IconHomeLayoutVersion(models.Model):
    _name = 'icon.home.layout.version'
    _description = 'iCON Home Layout Published Version'
    _order = 'version desc, id desc'

    layout_id = fields.Many2one('icon.home.layout', required=True, ondelete='cascade', index=True)
    version = fields.Integer(required=True, readonly=True)
    schema_version = fields.Integer(required=True, readonly=True)
    published_date = fields.Datetime(required=True, readonly=True)
    published_by = fields.Many2one('res.users', string='Published By', readonly=True)
    notes = fields.Char(readonly=True)
    section_count = fields.Integer(readonly=True)
    snapshot_json = fields.Text('Snapshot JSON', required=True, readonly=True)
    is_current = fields.Boolean(compute='_compute_is_current', string='Live Now')

    _layout_version_uniq = models.Constraint(
        'UNIQUE(layout_id, version)',
        'Layout version number must be unique per layout.',
    )

    def _compute_is_current(self):
        for rec in self:
            rec.is_current = rec.layout_id.active_version_id == rec

    def action_restore(self):
        """Restore this published version atomically without affecting business records."""
        self.ensure_one()
        layout = self.layout_id
        try:
            snapshot = json.loads(self.snapshot_json or '{}')
        except ValueError as exc:
            raise UserError(_('Corrupt version snapshot: %s', exc))
        if not isinstance(snapshot, dict) or not snapshot.get('sections'):
            raise UserError(_('Cannot restore an empty layout snapshot.'))

        with self.env.cr.savepoint():
            now = fields.Datetime.now()
            next_version = (layout.version or 0) + 1
            restored_snapshot = dict(snapshot)
            restored_snapshot['version'] = next_version

            # Rebuild draft sections so the editor matches the restored layout
            layout.section_ids.unlink()
            Section = self.env['icon.home.section']
            Item = self.env['icon.home.section.item']
            Collection = self.env['icon.product.collection'].sudo()
            Campaign = self.env['icon.home.campaign'].sudo()
            Banner = self.env['icon.store.banner'].sudo()
            Category = self.env['icon.store.category'].sudo()
            Brand = self.env['icon.device.brand'].sudo()
            Product = self.env['product.template'].sudo()
            Media = self.env['icon.home.media'].sudo()

            for sec_data in snapshot.get('sections', []):
                cfg = dict(sec_data.get('config') or {})
                padding = cfg.pop('padding', {}) if isinstance(cfg.get('padding'), dict) else {}
                action = sec_data.get('action') or {}
                known_keys = {
                    'card_style', 'columns', 'limit', 'card_width', 'show_header',
                    'show_view_all', 'view_all_label', 'bg_color', 'bg_color_end',
                    'text_color', 'aspect_ratio', 'border_radius', 'auto_scroll',
                    'interval_seconds', 'divider_height', 'show_divider_line',
                }
                extra_cfg = {k: v for k, v in cfg.items() if k not in known_keys}

                collection_id = sec_data.get('collection_id')
                if collection_id and not Collection.browse(collection_id).exists():
                    collection_id = False
                campaign_id = sec_data.get('campaign_id')
                if campaign_id and not Campaign.browse(campaign_id).exists():
                    campaign_id = False
                media_id = sec_data.get('media_id')
                if media_id and not Media.browse(media_id).exists():
                    media_id = False

                sec_vals = {
                    'layout_id': layout.id,
                    'name': sec_data.get('name') or sec_data.get('title') or sec_data.get('type'),
                    'section_type': sec_data.get('type'),
                    'sequence': sec_data.get('sequence', 10),
                    'active': True,
                    'title': sec_data.get('title') or False,
                    'subtitle': sec_data.get('subtitle') or False,
                    'collection_id': collection_id or False,
                    'campaign_id': campaign_id or False,
                    'media_id': media_id or False,
                    'banner_ids': [(6, 0, Banner.browse(sec_data.get('banner_ids') or []).exists().ids)],
                    'category_ids': [(6, 0, Category.browse(sec_data.get('category_ids') or []).exists().ids)],
                    'brand_ids': [(6, 0, Brand.browse(sec_data.get('brand_ids') or []).exists().ids)],
                    'product_tmpl_ids': [(6, 0, Product.browse(sec_data.get('product_ids') or []).exists().ids)],
                    'card_style': cfg.get('card_style') or 'standard',
                    'column_count': cfg.get('columns') or 2,
                    'product_limit': cfg.get('limit') or 10,
                    'card_width': cfg.get('card_width') or 0.0,
                    'show_header': cfg.get('show_header', True),
                    'show_view_all': cfg.get('show_view_all', True),
                    'view_all_label': cfg.get('view_all_label') or 'View all',
                    'bg_color': cfg.get('bg_color') or False,
                    'bg_color_end': cfg.get('bg_color_end') or False,
                    'text_color': cfg.get('text_color') or False,
                    'aspect_ratio': cfg.get('aspect_ratio') or 2.0,
                    'padding_top': padding.get('top', 8),
                    'padding_bottom': padding.get('bottom', 8),
                    'padding_horizontal': padding.get('horizontal', 16),
                    'border_radius': cfg.get('border_radius', 16),
                    'auto_scroll': cfg.get('auto_scroll', True),
                    'scroll_interval': cfg.get('interval_seconds', 5),
                    'divider_height': cfg.get('divider_height', 16),
                    'show_divider_line': cfg.get('show_divider_line', False),
                    'date_start': sec_data.get('date_start') or False,
                    'date_end': sec_data.get('date_end') or False,
                    'config_json': json.dumps(extra_cfg) if extra_cfg else False,
                }
                self._apply_action_vals(sec_vals, action)
                sec_rec = Section.create(sec_vals)

                for item_data in sec_data.get('items', []):
                    im_media = item_data.get('media_id')
                    if im_media and not Media.browse(im_media).exists():
                        im_media = False
                    item_vals = {
                        'section_id': sec_rec.id,
                        'sequence': item_data.get('sequence', 10),
                        'active': True,
                        'title': item_data.get('title') or False,
                        'subtitle': item_data.get('subtitle') or False,
                        'badge_text': item_data.get('badge_text') or False,
                        'cta_label': item_data.get('cta_label') or False,
                        'price_text': item_data.get('price_text') or False,
                        'icon_name': item_data.get('icon_name') or False,
                        'bg_color': item_data.get('bg_color') or False,
                        'bg_color_end': item_data.get('bg_color_end') or False,
                        'text_color': item_data.get('text_color') or False,
                        'row_group': item_data.get('row_group', 1),
                        'col_span': item_data.get('col_span', 1),
                        'tile_size': item_data.get('tile_size') or 'medium',
                        'aspect_ratio': item_data.get('aspect_ratio') or 0.0,
                        'media_id': im_media or False,
                        'image_1920': Media.browse(im_media).image_1920 if im_media else False,
                        'category_id': Category.browse(item_data.get('category_id')).exists().id or False if item_data.get('category_id') else False,
                        'brand_id': Brand.browse(item_data.get('brand_id')).exists().id or False if item_data.get('brand_id') else False,
                        'product_tmpl_id': Product.browse(item_data.get('product_id')).exists().id or False if item_data.get('product_id') else False,
                        'collection_id': Collection.browse(item_data.get('collection_id')).exists().id or False if item_data.get('collection_id') else False,
                        'banner_id': Banner.browse(item_data.get('banner_id')).exists().id or False if item_data.get('banner_id') else False,
                        'video_url': item_data.get('video_url') or False,
                        'video_duration': item_data.get('video_duration') or False,
                    }
                    self._apply_action_vals(item_vals, item_data.get('action') or {})
                    Item.create(item_vals)

            new_ver = self.create({
                'layout_id': layout.id,
                'version': next_version,
                'schema_version': self.schema_version,
                'published_date': now,
                'published_by': self.env.user.id,
                'notes': _('Restored from v%s', self.version),
                'snapshot_json': json.dumps(restored_snapshot, indent=2),
                'section_count': len(restored_snapshot.get('sections', [])),
            })
            layout.write({
                'version': next_version,
                'state': 'published',
                'published_date': now,
                'published_by': self.env.user.id,
                'active_version_id': new_ver.id,
            })
        return True

    @staticmethod
    def _apply_action_vals(vals, action):
        atype = action.get('type') or 'none'
        vals['action_type'] = atype
        tid = action.get('target_id')
        if atype == 'collection' and tid:
            vals['action_collection_id'] = tid
        elif atype == 'category' and tid:
            vals['action_category_id'] = tid
        elif atype == 'brand' and tid:
            vals['action_brand_id'] = tid
        elif atype == 'product' and tid:
            vals['action_product_id'] = tid
        elif atype == 'price_range':
            vals['action_min_price'] = action.get('min_price') or 0.0
            vals['action_max_price'] = action.get('max_price') or 0.0
        elif atype == 'condition':
            vals['action_phone_type'] = action.get('phone_type') or False
        elif atype == 'search':
            vals['action_query'] = action.get('query') or False
        elif atype == 'screen':
            vals['action_screen'] = action.get('screen') or False
        elif atype == 'url':
            vals['action_url'] = action.get('url') or False
