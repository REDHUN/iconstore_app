"""Media library for iCON Store home page builder assets."""
import base64
import io
import uuid

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError

try:
    from PIL import Image
    # Odoo limits Pillow to a few formats when it starts, and WebP is not one of
    # them: it is in ALLOWED_FORMATS below, and every WebP was still refused as
    # "not a valid image".
    from PIL import WebPImagePlugin  # noqa: F401
except ImportError:  # pragma: no cover
    Image = None

MAX_MEDIA_BYTES = 5 * 1024 * 1024  # 5 MB
ALLOWED_FORMATS = {'PNG', 'JPEG', 'WEBP', 'GIF'}

MEDIA_CATEGORIES = [
    ('hero_banner', 'Hero Banner (1200 x 600 px)'),
    ('hero_card', 'Hero Card (1000 x 1200 px)'),
    ('promo_strip', 'Promotional Strip (1200 x 200 px)'),
    ('large_promo', 'Large Promo Banner (1200 x 600 px)'),
    ('category', 'Category Tile (600 x 600 px)'),
    ('budget', 'Budget Card (600 x 360 px)'),
    ('product', 'Product Artwork (800 x 800 px)'),
    ('brand', 'Brand Asset'),
    ('other', 'Other'),
]

RECOMMENDED_DIMENSIONS = {
    'hero_banner': '1200 × 600 px (2:1)',
    'hero_card': '1000 × 1200 px (5:6, portrait)',
    'promo_strip': '1200 × 200 px (6:1)',
    'large_promo': '1200 × 600 px (2:1)',
    'category': '600 × 600 px (1:1)',
    'budget': '600 × 360 px (5:3)',
    'product': '800 × 800 px (1:1)',
    'brand': '256 × 256 px (1:1)',
    'other': 'Flexible',
}


class IconHomeMedia(models.Model):
    _name = 'icon.home.media'
    _description = 'iCON Home Builder Media Asset'
    _inherit = ['image.mixin']
    _order = 'create_date desc, id desc'

    name = fields.Char(required=True)
    media_uid = fields.Char(
        'Media Identifier', readonly=True, copy=False, index=True,
        default=lambda self: uuid.uuid4().hex[:16],
    )
    category = fields.Selection(MEDIA_CATEGORIES, default='hero_banner', required=True)
    recommended_size = fields.Char(compute='_compute_recommended_size', string='Recommended Dimensions')
    alt_text = fields.Char('Alt Text')
    mime_type = fields.Char(compute='_compute_meta', store=True)
    file_size = fields.Integer('File Size (bytes)', compute='_compute_meta', store=True)
    width = fields.Integer(compute='_compute_meta', store=True)
    height = fields.Integer(compute='_compute_meta', store=True)
    active = fields.Boolean(default=True)
    usage_count = fields.Integer(compute='_compute_usage_count', string='References')

    _media_uid_uniq = models.Constraint('UNIQUE(media_uid)', 'Media identifier must be unique.')

    @api.depends('category')
    def _compute_recommended_size(self):
        for rec in self:
            rec.recommended_size = RECOMMENDED_DIMENSIONS.get(rec.category, 'Flexible')

    @api.depends('image_1920')
    def _compute_meta(self):
        for rec in self:
            if not rec.image_1920:
                rec.mime_type = False
                rec.file_size = 0
                rec.width = 0
                rec.height = 0
                continue
            try:
                raw = base64.b64decode(rec.image_1920)
            except Exception:
                rec.mime_type = False
                rec.file_size = 0
                rec.width = 0
                rec.height = 0
                continue
            rec.file_size = len(raw)
            if Image:
                try:
                    with Image.open(io.BytesIO(raw)) as img:
                        fmt = (img.format or '').upper()
                        rec.width, rec.height = img.size
                        rec.mime_type = f'image/{fmt.lower()}' if fmt else 'application/octet-stream'
                        continue
                except Exception:
                    pass
            rec.mime_type = 'image/unknown'
            rec.width = 0
            rec.height = 0

    @api.constrains('image_1920')
    def _check_image_validity(self):
        for rec in self:
            if not rec.image_1920:
                continue
            try:
                raw = base64.b64decode(rec.image_1920)
            except Exception as exc:
                raise ValidationError(_('Invalid image payload: %s', exc))
            if len(raw) > MAX_MEDIA_BYTES:
                raise ValidationError(_('Image exceeds maximum allowed size of 5 MB.'))
            if Image:
                try:
                    with Image.open(io.BytesIO(raw)) as img:
                        fmt = (img.format or '').upper()
                        if fmt not in ALLOWED_FORMATS:
                            raise ValidationError(
                                _('Unsupported image format "%s". Allowed: PNG, JPEG, WebP, GIF.', fmt)
                            )
                except ValidationError:
                    raise
                except Exception as exc:
                    raise ValidationError(_('File is not a valid image: %s', exc))

    def _compute_usage_count(self):
        Banner = self.env['icon.store.banner'].sudo().with_context(active_test=False)
        Item = self.env['icon.home.section.item'].sudo().with_context(active_test=False)
        Section = self.env['icon.home.section'].sudo().with_context(active_test=False)
        for rec in self:
            count = (
                Banner.search_count([('media_id', '=', rec.id)])
                + Item.search_count([('media_id', '=', rec.id)])
                + Section.search_count([('media_id', '=', rec.id)])
            )
            rec.usage_count = count

    def _check_not_referenced(self):
        Version = self.env['icon.home.layout.version'].sudo()
        live_versions = Version.search([('layout_id.active_version_id', '!=', False)])
        for rec in self:
            rec._compute_usage_count()
            if rec.usage_count > 0:
                raise UserError(_(
                    'Cannot delete media "%s" because it is still referenced by %d banner(s) or section(s).',
                    rec.name, rec.usage_count,
                ))
            marker = f'/web/image/icon.home.media/{rec.id}/'
            for v in live_versions:
                if v.snapshot_json and marker in v.snapshot_json:
                    raise UserError(_(
                        'Cannot delete media "%s" because it is referenced by published layout version v%s.',
                        rec.name, v.version,
                    ))

    def unlink(self):
        self._check_not_referenced()
        return super().unlink()
