"""Home page layouts, atomic publication, versioning and rollback."""
import json

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError
from odoo.tools.image import base64_to_image, image_fix_orientation

from .home_constants import QUALITY_CHECKS_MAX, QUALITY_CHECKS_MIN, parse_json_config, phone_types_for_layout
from .home_serializer import resolved_draws_something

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
        ('store_home', 'Store Home (Brand New)'),
        ('store_home_renewed', 'Store Home (iCON Renewed)'),
    ], default='store_home', required=True)

    @api.onchange('target_screen')
    def _onchange_target_screen(self):
        if self.target_screen and self.layout_key in ('store_home', 'store_home_renewed', False):
            self.layout_key = self.target_screen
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

    @api.depends('section_ids', 'active_version_id')
    def _compute_unpublished_changes(self):
        for rec in self:
            if not rec.active_version_id or not rec.active_version_id.snapshot_json:
                rec.has_unpublished_changes = bool(rec.section_ids)
                continue
            try:
                published_obj = json.loads(rec.active_version_id.snapshot_json)
            except ValueError:
                rec.has_unpublished_changes = True
                continue
            rec.has_unpublished_changes = (
                self._snapshot_fingerprint(rec._build_snapshot_dict())
                != self._snapshot_fingerprint(published_obj)
            )

    @api.model
    def _snapshot_fingerprint(self, snapshot):
        """A snapshot reduced to what a change to it would actually change.

        Two things in a snapshot move without the page moving with them, and
        both used to be read as an edit:

        * ``version``, which publishing stamps onto the stored copy and which a
          freshly built snapshot never carries, so the two could never match and
          every published layout claimed unpublished edits for ever; and
        * the database ids of sections and items, which a restore gives out
          afresh, so discarding a draft announced a new draft.

        While the form is open the ids inside are placeholders for the real
        ones. They are read as the record they stand for: left alone they
        cannot be written as JSON, and moving a row ended in an error.
        """
        def strip(node):
            if isinstance(node, dict):
                return {k: strip(v) for k, v in node.items() if k not in ('id', 'version')}
            if isinstance(node, list):
                return [strip(v) for v in node]
            return (node.origin or None) if isinstance(node, api.NewId) else node
        return json.dumps(strip(snapshot), sort_keys=True)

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
            if sec.section_type in (
                'product_carousel',
                'product_grid',
                'compact_product_carousel',
                'ranked_product_list',
            ) and not (sec.collection_id or sec.product_tmpl_ids):
                raise ValidationError(_(
                    'Section "%s" (%s) requires a Product Collection or selected products.',
                    sec.name, sec.section_type,
                ))
            if sec.section_type == 'editorial_featured_collection' and not (
                sec.featured_product_id or sec.collection_id or sec.product_tmpl_ids
            ):
                raise ValidationError(_(
                    'Editorial Featured Collection section "%s" requires a Main Featured Product, a Product Collection, or selected products.',
                    sec.name,
                ))
            if sec.section_type == 'trust_indicators' and not sec.item_ids.filtered('active'):
                raise ValidationError(_(
                    'Trust Indicators Row section "%s" requires at least one active indicator item.',
                    sec.name,
                ))
            if sec.section_type == 'banner_carousel' and not (sec.banner_ids or sec.item_ids.filtered('active')):
                raise ValidationError(_(
                    'Banner Carousel section "%s" requires at least one banner or item.',
                    sec.name,
                ))
            if sec.section_type == 'quality_checks':
                self._validate_quality_checks(sec)
            if sec.section_type == 'service_links' and not sec.item_ids.filtered('active'):
                raise ValidationError(_(
                    'Service Links section "%s" requires at least one item. The first one is the large card.',
                    sec.name,
                ))

    def _validate_quality_checks(self, section):
        """A picture, a sensible number of checks, and a point for each of them.

        The app pairs points with checks by position. One too few leaves a tab
        that lights up nothing; one too many, a dot that says nothing.
        """
        checks = section.item_ids.filtered('active')
        if not QUALITY_CHECKS_MIN <= len(checks) <= QUALITY_CHECKS_MAX:
            raise ValidationError(_(
                'Quality Checks section "%(section)s" needs %(least)s to %(most)s items, and has %(count)s.',
                section=section.name, least=QUALITY_CHECKS_MIN, most=QUALITY_CHECKS_MAX, count=len(checks)))
        if not all((check.title or '').strip() for check in checks):
            raise ValidationError(_(
                'Every item in Quality Checks section "%s" needs a title: it is the name on its tab.', section.name))
        if not section.has_image:
            raise ValidationError(_(
                'Quality Checks section "%s" needs a picture for its points to sit on.', section.name))
        points = parse_json_config(section.config_json).get('points') or []
        if len(points) != len(checks):
            raise ValidationError(_(
                'Quality Checks section "%(section)s" has %(checks)s items and %(points)s points. '
                'Give each item one point, in the same order, in "points" under Advanced.',
                section=section.name, checks=len(checks), points=len(points)))

    def _sections_not_drawing(self):
        """Active sections a customer would see nothing for, with the reason.

        Static checks pass happily on a section whose collection matches no
        published phone, which is how "Check for problems" could call a layout
        healthy while most of it was missing from the app. This resolves the
        page the way the app is served and reports what came back empty.
        """
        self.ensure_one()
        payload = self.get_preview_payload()
        resolved = {sec.get('id'): sec for sec in payload.get('sections', [])}
        empty = []
        for sec in self.section_ids.filtered('active').sorted('sequence'):
            served = resolved.get(sec.id)
            if served is None:
                empty.append((sec, _('nothing it needs could be resolved')))
            elif not resolved_draws_something(served):
                empty.append((sec, _('it resolves to no content')))
        return empty

    def _hero_card_warnings(self):
        """Hero cards that would be drawn, but not as they were designed.

        The app puts the hero under its header only when it is the first
        section, and anywhere else falls back to the ordinary wide banner. Its
        cards are portrait, so a wide picture that fills one loses its sides,
        and any words drawn into them.
        """
        self.ensure_one()
        warnings = []
        for index, sec in enumerate(self.section_ids.filtered('active').sorted('sequence')):
            if (sec.section_type != 'banner_carousel'
                    or parse_json_config(sec.config_json).get('display_style') != 'hero_card'):
                continue
            if index:
                warnings.append((sec.name, _('The hero must be the first section.')))
            for banner in sec.banner_ids:
                # The same choice of picture as the one the app is served.
                picture = (banner.media_id or banner).image_1920
                if not picture:
                    warnings.append((banner.name, _('This banner has no picture. Use 1000 x 1200.')))
                    continue
                if banner.image_fit != 'cover':
                    continue
                try:
                    width, height = image_fix_orientation(base64_to_image(picture)).size
                except UserError:
                    # Not a picture with a size, an SVG for one: nothing to say about its shape.
                    continue
                if width > height:
                    warnings.append((banner.name, _(
                        'This picture will be cropped. Use 1000 x 1200, or set Picture fit to show the whole picture.')))
        return warnings

    def _empty_list_warnings(self):
        """Tiles that open a collection with nothing in it for this page.

        The tile itself draws perfectly well, so only somebody who taps it
        would find out. The list is counted the way the app opens it: with the
        phones of this tab only. A collection that is archived or not published
        is worse than empty, the app is told there is no such list.
        """
        self.ensure_one()
        phone_types = phone_types_for_layout(self.layout_key)
        Collection = self.env['icon.product.collection'].with_context(active_test=False)
        warnings = []
        for sec in self.section_ids.filtered('active').sorted('sequence'):
            for item in sec.item_ids.filtered('active').sorted('sequence'):
                action = item._effective_action()
                if action['type'] != 'collection' or not action.get('target_id'):
                    continue
                collection = Collection.browse(action['target_id'])
                if not collection.active or not collection.is_published:
                    why = _('The collection "%s" is not published.', collection.name)
                elif not collection.resolve_products(limit=1, phone_types=phone_types)[1]:
                    why = _('The collection "%s" has no phones to show here.', collection.name)
                else:
                    continue
                warnings.append(_('%(tile)s opens an empty list on this page. %(why)s',
                                  tile=item.title or collection.name, why=why))
        return warnings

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
        empty, hero, lists = [], [], []
        for rec in self:
            rec._validate_for_publish()
            hero += ['%s: %s' % (name, why) for name, why in rec._hero_card_warnings()]
            lists += rec._empty_list_warnings()
            empty += [
                '%s (%s): %s' % (sec.name, sec.section_type, why)
                for sec, why in rec._sections_not_drawing()
            ]
        if empty or hero or lists:
            messages = []
            if empty:
                messages.append(_(
                    'The settings are valid, but a customer would see nothing for:\n%s',
                    '\n'.join('\u2022 %s' % line for line in empty),
                ))
            if hero:
                messages.append(_(
                    'The hero would not look as designed:\n%s',
                    '\n'.join('\u2022 %s' % line for line in hero),
                ))
            if lists:
                messages.append('\n'.join('\u2022 %s' % line for line in lists))
            if empty:
                title = _('%s section(s) would not appear', len(empty))
            elif hero:
                title = _('Check the hero')
            else:
                title = _('Some tiles open an empty list')
            return {
                'type': 'ir.actions.client',
                'tag': 'display_notification',
                'params': {
                    'title': title,
                    'message': '\n\n'.join(messages),
                    'type': 'warning',
                    'sticky': True,
                },
            }
        return {
            'type': 'ir.actions.client',
            'tag': 'display_notification',
            'params': {
                'title': _('Validation Passed'),
                'message': _('Every enabled section resolves to something a customer can see.'),
                'type': 'success',
                'sticky': False,
            },
        }

    def reorder_sections(self, previous_ids, ordered_ids):
        """Save the complete layout order, including hidden sections, in one transaction."""
        self.ensure_one()
        self.check_access('write')
        sections = self.with_context(active_test=False).section_ids.sorted(
            key=lambda section: (section.sequence, section.id))
        if sections.ids != previous_ids or sorted(previous_ids) != sorted(ordered_ids):
            raise UserError(_('The section list changed. Review the refreshed order and try again.'))
        by_id = {section.id: section for section in sections}
        for index, section_id in enumerate(ordered_ids, start=1):
            section = by_id[section_id]
            if section.sequence != index * 10:
                section.sequence = index * 10
        return True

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
                rec._mark_live_sections(snapshot)
        return True

    def _mark_live_sections(self, snapshot, match_by_name=False):
        """Flag the sections this snapshot published, and unflag the rest.

        Shoppers are allowed to read a published section because the app fetches
        its pictures straight from /web/image. Without this flag the only thing
        the record rule could ask was whether the *layout* had ever been
        published, which let anyone read next week's unpublished sale alongside
        it.

        A snapshot names its sections by id, which is all that is needed when it
        has just been built from them. ``match_by_name`` is for the one case
        where it is not: a layout restored before this release had every section
        deleted and recreated, so its live snapshot holds ids that no longer
        exist. Name and kind identify a section well enough there -- the model
        refuses two with the same pair in one layout -- and the alternative is a
        published page whose pictures nobody can load.

        Returns the sections marked and how many the snapshot named but could
        not be found at all.
        """
        self.ensure_one()
        sections = self.with_context(active_test=False).section_ids
        by_id = {section.id: section for section in sections}
        by_name = {
            ((section.name or '').strip().lower(), section.section_type): section
            for section in sections
        }
        live = self.env['icon.home.section']
        missing = 0
        for sec in snapshot.get('sections') or []:
            match = by_id.get(sec.get('id'))
            if not match and match_by_name:
                match = by_name.get(
                    ((sec.get('name') or '').strip().lower(), sec.get('type')))
            if match:
                live |= match
            else:
                missing += 1
        (sections - live).filtered('is_live_published').is_live_published = False
        live.filtered(lambda s: not s.is_live_published).is_live_published = True
        return live, missing

    def action_archive_layout(self):
        self.write({'state': 'archived', 'active': False})

    def action_set_draft(self):
        """Keep the current published active_version_id live for customers while editing draft."""
        self.write({'state': 'draft'})

    def action_remove_duplicate_sections(self):
        """Keep one section per (name, section_type) and remove duplicate rows."""
        removed = 0
        for layout in self:
            seen = {}
            to_unlink = self.env['icon.home.section']
            ordered = layout.section_ids.sorted(key=lambda s: (not s.active, s.id))
            for sec in ordered:
                key = ((sec.name or '').strip().lower(), sec.section_type)
                if key in seen:
                    to_unlink |= sec
                else:
                    seen[key] = sec
            if to_unlink:
                removed += len(to_unlink)
                to_unlink.unlink()
        msg = (
            _('Removed %s duplicate section(s). Click Publish to the app to update what customers see.', removed)
            if removed
            else _('No duplicate sections found.')
        )
        return {
            'type': 'ir.actions.client',
            'tag': 'display_notification',
            'params': {
                'title': _('Duplicate Check'),
                'message': msg,
                'type': 'success' if removed else 'info',
                'sticky': False,
            },
        }

    def action_open_studio(self):
        """Open this layout in the visual studio.

        Passed as a param rather than relying on the active id, so the studio
        opens on the layout the button was pressed from even when it is
        reached from a list.
        """
        self.ensure_one()
        return {
            'type': 'ir.actions.client',
            'tag': 'icon_home_builder.studio',
            'name': _('Studio: %s', self.name),
            'params': {'layout_id': self.id},
        }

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

    def get_app_header(self):
        """The header the app shows on this page now. It is not part of the page:
        it is changed under App Header, and never waits for a publish."""
        self.ensure_one()
        return self.env['icon.home.header']._studio_header(self.layout_key)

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

    @api.depends('version')
    def _compute_display_name(self):
        for rec in self:
            rec.display_name = _('Version %s', rec.version)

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

            # The draft is brought back to the snapshot in place: a section the
            # snapshot still names keeps its record, and with it the picture it
            # was uploaded with -- deleting and recreating every section threw
            # those away, and handed out new ids that then read as a fresh draft.
            # Sections the snapshot does not name go first, so a name it wants
            # back is never held by a row on its way out.
            all_sections = layout.with_context(active_test=False).section_ids
            snapshot_ids = {
                sec.get('id') for sec in snapshot.get('sections', []) if sec.get('id')
            }
            (all_sections.filtered(lambda s: s.id not in snapshot_ids)).unlink()
            existing_sections = {
                sec.id: sec for sec in layout.with_context(active_test=False).section_ids
            }
            kept_sections = self.env['icon.home.section']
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
                    'card_size', 'show_ranking', 'show_discount', 'editorial_label', 'accent_color',
                }
                # Whatever is left -- `display_style`, `points`, `cta_label`,
                # `row_pattern` -- came from Advanced JSON Config and goes back
                # there. A field missing from the list above goes back there too,
                # and then wins over its own field on the form for ever after.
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
                # Only what this snapshot recorded: one taken before a setting
                # existed has no opinion on it.
                for key in ('card_size', 'show_ranking', 'show_discount', 'editorial_label', 'accent_color'):
                    if key in cfg:
                        sec_vals[key] = cfg[key] or False
                if 'featured_product_id' in sec_data:
                    sec_vals['featured_product_id'] = Product.browse(
                        sec_data['featured_product_id'] or []).exists().id
                # `action_type` as it was recorded, so an implicit action is not
                # written back as an explicit one. Older snapshots do not carry
                # it; there the effective action is all there is to go on.
                self._apply_action_vals(sec_vals, action, sec_data.get('action_type'))
                sec_rec = existing_sections.get(sec_data.get('id'))
                if sec_rec:
                    # image_1920 is deliberately not in sec_vals: the snapshot
                    # holds no picture bytes, and writing False would delete the
                    # picture this restore is supposed to bring back.
                    sec_rec.write(sec_vals)
                else:
                    sec_rec = Section.create(sec_vals)
                kept_sections |= sec_rec
                existing_items = {
                    item.id: item
                    for item in sec_rec.with_context(active_test=False).item_ids
                }
                kept_items = Item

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
                    self._apply_action_vals(
                        item_vals, item_data.get('action') or {}, item_data.get('action_type'))
                    item_rec = existing_items.get(item_data.get('id'))
                    if item_rec:
                        if not im_media:
                            # Same reason as the section above: no bytes in the
                            # snapshot is not the same as "no picture".
                            item_vals.pop('image_1920', None)
                        item_rec.write(item_vals)
                    else:
                        item_rec = Item.create(item_vals)
                    kept_items |= item_rec

                (sec_rec.with_context(active_test=False).item_ids - kept_items).unlink()

            (layout.with_context(active_test=False).section_ids - kept_sections).unlink()

            # The sections carry their restored ids, so the snapshot that goes
            # with the new version is the one the draft would now produce.
            restored_snapshot = layout._build_snapshot_dict()
            restored_snapshot['version'] = next_version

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
            layout._mark_live_sections(restored_snapshot)
        return True

    @staticmethod
    def _apply_action_vals(vals, action, raw_type=None):
        """Write a navigation action onto section or item values.

        ``raw_type`` is the ``action_type`` field as it stood when the snapshot
        was taken. It matters because the snapshot also records the action the
        section *resolved* to, and a section with no action of its own resolves
        to one anyway -- a product row to "all phones". Restoring from that
        resolved action turned "none" into "products", which is not the same
        section: it is one with a "See all" link the shopkeeper never added.
        """
        atype = action.get('type') or 'none'
        if raw_type is not None:
            vals['action_type'] = raw_type
            if raw_type == 'none':
                return
            atype = raw_type
        else:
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
