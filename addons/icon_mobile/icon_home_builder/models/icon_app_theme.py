"""The colours of the whole app: four of them, saved under a name, one set at a time.

Like the header it is kept apart from the page layouts, and is told to the app
when it asks. The app works out everything else from the four, in
lib/theme/app_theme_colors.dart: a second list of thirty colours here would be
one more place to forget.
"""
from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

from . import header_files
from .icon_home_header import SOLID_COLOR_RE

#: What the app wears without a theme. A new theme starts from it.
OWN_COLORS = {'main_color': '#1A3263', 'accent_color': '#C2410C', 'page_color': '#FFFFFF', 'text_color': '#111C36'}

#: The cards of the app are white with dark words, so the page behind them has
#: to be light. The app has the same number and ignores a theme below it.
MIN_PAGE_LIGHT = 0.70
#: Below this nobody can read the words, and the app ignores the theme as well.
MIN_TEXT_CONTRAST = 3


class IconAppTheme(models.Model):
    _name = 'icon.app.theme'
    _description = 'iCON App Theme'
    _order = 'is_on desc, name, id'

    name = fields.Char(required=True, help='For you only, such as "Onam". Customers never see it.')
    main_color = fields.Char(
        'Main colour', default=OWN_COLORS['main_color'], required=True,
        help='Buttons and dark blocks. The app makes a darker one from it for the blocks.')
    accent_color = fields.Char(
        'Accent colour', default=OWN_COLORS['accent_color'], required=True,
        help='Small marks: the open tab, the line under it, small headings.')
    page_color = fields.Char(
        'Page background', default=OWN_COLORS['page_color'], required=True,
        help='Behind the cards. The cards themselves stay white. It has to be a light colour.')
    text_color = fields.Char(
        'Text colour', default=OWN_COLORS['text_color'], required=True,
        help='Names, prices and headings. The app makes the lighter greys from it.')
    # Off in a copy as well: making next year's theme must not switch it on.
    is_on = fields.Boolean('Switched on', default=False, copy=False, readonly=True)
    warnings = fields.Text(compute='_compute_warnings')

    @api.constrains(*OWN_COLORS)
    def _check_colors(self):
        for rec in self:
            for field in OWN_COLORS:
                if not SOLID_COLOR_RE.match(rec[field] or ''):
                    raise ValidationError(_(
                        '%s must be a colour like #1A3263.', rec._fields[field]._description_string(self.env)))
            if header_files.lightness(rec.page_color) < MIN_PAGE_LIGHT:
                raise ValidationError(self._page_is_dark())
            if self._contrast(rec.text_color, rec.page_color) < MIN_TEXT_CONTRAST:
                raise ValidationError(_('Nobody could read this text colour. Choose a much darker one.'))

    @api.model
    def _page_is_dark(self):
        return _('This page background is too dark. The cards on it are white with dark words. '
                 'Choose a very light colour.')

    @staticmethod
    def _contrast(one, other):
        return header_files.contrast(header_files._rgb(one), header_files._rgb(other))

    @api.depends(*OWN_COLORS)
    def _compute_warnings(self):
        """Things that may be meant. They are said, and never stop a save."""
        for rec in self:
            colors = {field: rec[field] for field in OWN_COLORS}
            if not all(SOLID_COLOR_RE.match(color or '') for color in colors.values()):
                rec.warnings = False  # still being typed
                continue
            if header_files.lightness(rec.page_color) < MIN_PAGE_LIGHT:
                # It cannot be saved like this. Better said now than after "Save".
                rec.warnings = self._page_is_dark()
                continue
            found = []
            for field, words in (
                ('text_color', _('Words may be hard to read in this text colour. Use a darker one.')),
                ('main_color', _('Links and icons in this main colour may be hard to see on the page. '
                                 'Use a darker one. Buttons are safe: the app chooses white or dark words for them.')),
                ('accent_color', _('Small words in this accent colour may be hard to read. Use a darker one.')),
            ):
                if self._contrast(colors[field], colors['page_color']) < header_files.MIN_CONTRAST:
                    found.append(words)
            rec.warnings = '\n'.join(found) or False

    # ------------------------------------------------------------------
    # what the app gets
    # ------------------------------------------------------------------
    @api.model
    def _for_app(self):
        """The colours that are switched on, or None for the app's own."""
        theme = self.sudo().search_fetch([('is_on', '=', True)], list(OWN_COLORS), limit=1)
        return {field: theme[field] for field in OWN_COLORS} if theme else None

    # ------------------------------------------------------------------
    # buttons
    # ------------------------------------------------------------------
    def copy_data(self, default=None):
        copies = super().copy_data(default)
        if 'name' not in (default or {}):
            for rec, vals in zip(self, copies):
                vals['name'] = _('%s (copy)', rec.name)
        return copies

    def action_use_in_app(self):
        """One at a time: the one that was on goes off."""
        self.ensure_one()
        self.search([('is_on', '=', True), ('id', '!=', self.id)]).is_on = False
        self.is_on = True

    def action_switch_off(self):
        self.is_on = False

    def action_duplicate(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'res_model': self._name,
            'res_id': self.copy().id,
            'views': [(False, 'form')],
        }
