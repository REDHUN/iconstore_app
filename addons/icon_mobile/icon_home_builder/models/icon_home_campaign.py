"""Promotional campaigns with start/end scheduling for the home page builder."""
from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

from .home_constants import validate_hex_color


class IconHomeCampaign(models.Model):
    _name = 'icon.home.campaign'
    _description = 'iCON Store Promotional Campaign'
    _order = 'date_start desc, id desc'

    name = fields.Char(required=True)
    code = fields.Char(required=True, copy=False)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Active Campaign', default=True)
    date_start = fields.Datetime('Starts On', required=True, default=fields.Datetime.now)
    date_end = fields.Datetime('Ends On')
    is_live = fields.Boolean(compute='_compute_is_live', string='Live Now')

    badge_text = fields.Char('Badge Label', help='e.g. FLASH SALE, DEAL OF THE DAY')
    discount_label = fields.Char('Discount Callout', help='e.g. Up to 45% Off')
    bg_color = fields.Char('Accent Background', default='#0D3225')
    text_color = fields.Char('Text Color', default='#FFFFFF')

    banner_id = fields.Many2one('icon.store.banner', string='Campaign Banner', ondelete='set null')
    collection_id = fields.Many2one('icon.product.collection', string='Campaign Collection', ondelete='set null')
    notes = fields.Text()

    _code_uniq = models.Constraint('UNIQUE(code)', 'Campaign code must be unique.')

    @api.depends('is_published', 'date_start', 'date_end', 'active')
    def _compute_is_live(self):
        now = fields.Datetime.now()
        for rec in self:
            rec.is_live = bool(
                rec.active
                and rec.is_published
                and (not rec.date_start or rec.date_start <= now)
                and (not rec.date_end or rec.date_end >= now)
            )

    @api.constrains('date_start', 'date_end')
    def _check_dates(self):
        for rec in self:
            if rec.date_start and rec.date_end and rec.date_end < rec.date_start:
                raise ValidationError(_('Campaign end date must be after start date.'))

    @api.constrains('bg_color', 'text_color')
    def _check_colors(self):
        for rec in self:
            validate_hex_color(rec.bg_color, 'Campaign background color')
            validate_hex_color(rec.text_color, 'Campaign text color')
