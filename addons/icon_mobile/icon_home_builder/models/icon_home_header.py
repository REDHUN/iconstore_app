"""The look of the app's top section: colours, a picture, an animation, and when.

Kept apart from the page layouts on purpose. A header goes up for a festival and
comes down again, and neither should publish whatever half-finished page happens
to be open in the studio. The app is told which header is on at the moment it
asks, and nothing about it is ever written into a published layout.
"""
import datetime
import hashlib
import re

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError
from odoo.fields import Domain
from odoo.tools import format_datetime

from . import header_files

#: The page of the app each layout fills. A layout that is neither has no header.
PAGE_OF_LAYOUT = {'store_home': 'new', 'store_home_renewed': 'renewed'}
PAGES = [('new', 'Brand New'), ('renewed', 'iCON Renewed')]

SOLID_COLOR_RE = re.compile(r'^#[0-9a-fA-F]{6}$')

#: All the app is told comes from these, and none of them is a file: they are
#: read in one small query each time a phone asks.
APP_FIELDS = ['name', 'show_on', 'style', 'top_color', 'bottom_color', 'text_color', 'selected_text_color',
              'icon_color', 'highlight_color', 'image_key', 'animation_key', 'play_animation', 'date_start',
              'date_end', 'write_date']

#: Empty means the app's own colour for the style, which is what most headers want.
OPTIONAL_COLORS = ('text_color', 'selected_text_color', 'icon_color', 'highlight_color')


class IconHomeHeader(models.Model):
    _name = 'icon.home.header'
    _description = 'iCON App Header'
    _order = 'is_on desc, date_start desc, id desc'

    name = fields.Char(required=True, help='For you only, such as "New Year". Customers never see it.')
    show_on = fields.Selection(
        [*PAGES, ('both', 'Both')], string='Show on', default='both', required=True,
        help='The page of the Store this header is for. A page shows its own header before one for both pages.')
    style = fields.Selection(
        [('light', 'Light'), ('dark', 'Dark')], default='light', required=True,
        help='Light: white tab and dark text. Dark: blue tab and white text, as the app looks without a header.')
    top_color = fields.Char(
        'Top colour', default='#D3DFF4', required=True,
        help='At the top of the screen, behind the tabs. The picture is drawn over it.')
    bottom_color = fields.Char(
        'Bottom colour', default='#F6F9FE', required=True,
        help='At the search field. The top colour fades into it.')
    text_color = fields.Char(
        'Text colour',
        help='The names: Store, Marketplace, Repair, Brand New and iCON Renewed. '
             "Leave empty for the app's own colour.")
    selected_text_color = fields.Char(
        'Selected text colour',
        help='The name of the open tab, such as Store, and of the chosen page, such as Brand New. '
             'Leave empty for the text colour.')
    icon_color = fields.Char(
        'Icon colour',
        help='The iCON STORE logo, the bell, the bag, and the icons of the tabs and the search field. '
             "Leave empty for the app's own colour.")
    highlight_color = fields.Char(
        'Highlight colour',
        help='The icon of the open tab, and the line under the chosen page. '
             "Leave empty for the app's own orange.")
    image = fields.Binary(
        'Background picture', attachment=True,
        help='1236 x 930. PNG, JPEG or WebP, up to 1 MB. Keep it light and simple. '
             'Leave the middle clear, because the logo and names sit there.')
    animation = fields.Binary(
        attachment=True,
        help='A Lottie file (.json), 412 x 262, up to 200 KB and 12 seconds. Drawn shapes only: '
             'no pictures, fonts or expressions.')
    animation_filename = fields.Char()
    play_animation = fields.Boolean(
        'Play the animation', default=True, help='Switch off to stop the animation without removing the file.')
    date_start = fields.Datetime('Starts on', help='Leave empty to start at once.')
    date_end = fields.Datetime('Ends on', help='It stops by itself. Leave empty for no end.')
    # Off in a copy as well: next year's header must not come on by being made.
    is_on = fields.Boolean('Switched on', default=False, copy=False, readonly=True)

    state = fields.Selection(
        [('live', 'Live now'), ('scheduled', 'Scheduled'), ('ended', 'Ended'), ('off', 'Off')],
        compute='_compute_state')
    note = fields.Char(compute='_compute_note')
    warnings = fields.Text(compute='_compute_warnings')

    # A short mark of what is in each file. It stands for the file wherever the
    # question is only whether there is one, and which: in the address the app
    # is given, above all, so that phones may keep the file for a year.
    image_key = fields.Char(compute='_compute_image_key', store=True)
    animation_key = fields.Char(compute='_compute_animation_key', store=True)

    # ------------------------------------------------------------------
    # files
    # ------------------------------------------------------------------
    @staticmethod
    def _key_of(value):
        try:
            raw = header_files.decode(value)
        except ValidationError:
            return False  # the check below says so in words
        return hashlib.sha256(raw).hexdigest()[:16] if raw else False

    @api.depends('image')
    def _compute_image_key(self):
        for rec in self.with_context(bin_size=False):
            rec.image_key = self._key_of(rec.image)

    @api.depends('animation')
    def _compute_animation_key(self):
        for rec in self.with_context(bin_size=False):
            rec.animation_key = self._key_of(rec.animation)

    @api.constrains('image')
    def _check_image(self):
        for rec in self.with_context(bin_size=False):
            if raw := header_files.decode(rec.image):
                header_files.check_picture(raw)

    @api.constrains('animation')
    def _check_animation(self):
        for rec in self.with_context(bin_size=False):
            if raw := header_files.decode(rec.animation):
                header_files.check_animation(raw)

    @api.constrains('top_color', 'bottom_color', *OPTIONAL_COLORS)
    def _check_colors(self):
        for rec in self:
            for field in ('top_color', 'bottom_color', *OPTIONAL_COLORS):
                if field in OPTIONAL_COLORS and not rec[field]:
                    continue
                # Six digits: something has to be behind a picture that is partly clear.
                if not SOLID_COLOR_RE.match(rec[field] or ''):
                    raise ValidationError(_(
                        '%s must be a colour like #D3DFF4.', rec._fields[field]._description_string(self.env)))

    @api.constrains('date_start', 'date_end')
    def _check_dates(self):
        for rec in self:
            if rec.date_start and rec.date_end and rec.date_end < rec.date_start:
                raise ValidationError(_('"Ends on" must be after "Starts on".'))

    # ------------------------------------------------------------------
    # which one is showing
    # ------------------------------------------------------------------
    def _has_dates(self):
        return bool(self.date_start or self.date_end)

    def _rank(self):
        """The highest wins: with dates before without, then a page's own before one
        for both pages, then the last to start, then the newest."""
        self.ensure_one()
        newest = self._origin.id or float('inf')  # not saved yet, so newer than all
        return self._has_dates(), self._is_for_one_page(), self.date_start or datetime.datetime.min, newest

    def _is_running(self, now):
        self.ensure_one()
        return bool(
            self.is_on
            and (not self.date_start or self.date_start <= now)
            and (not self.date_end or self.date_end >= now))

    def _is_for_one_page(self):
        return self.show_on != 'both'

    def _pages(self):
        self.ensure_one()
        return {'new', 'renewed'} if self.show_on == 'both' else {self.show_on}

    @api.model
    def _live_for(self, layout_key):
        """The header the app shows on this page now, or an empty record. One query."""
        page = PAGE_OF_LAYOUT.get(layout_key)
        if not page:
            return self.sudo().browse()
        now = fields.Datetime.now()
        running = self.sudo().search_fetch(
            Domain('is_on', '=', True) & Domain('show_on', 'in', (page, 'both'))
            & (Domain('date_start', '=', False) | Domain('date_start', '<=', now))
            & (Domain('date_end', '=', False) | Domain('date_end', '>=', now)),
            APP_FIELDS)
        return max(running, key=lambda header: header._rank(), default=running)

    # ------------------------------------------------------------------
    # what the app gets
    # ------------------------------------------------------------------
    @api.model
    def _for_app(self, layout_key, base_url=''):
        """The two fields about the header in the answers to the app."""
        header = self._live_for(layout_key)
        if not header:
            return {'header_revision': '', 'header': None}
        return {'header_revision': header._revision(), 'header': header._look(base_url)}

    def _revision(self):
        """Changes with every save. When a header starts or ends another one is
        live, or none, and that changes the number in front."""
        self.ensure_one()
        return '%s-%s' % (self.id, self.write_date.strftime('%Y%m%d%H%M%S%f'))

    def _look(self, base_url=''):
        self.ensure_one()

        def address(part, key):
            return f'{base_url}/api/v1/home/header/{self.id}/{key}/{part}' if key else None

        return {
            'id': self.id,
            'style': self.style,
            'top_color': self.top_color,
            'bottom_color': self.bottom_color,
            'text_color': self.text_color or None,
            'selected_text_color': self.selected_text_color or None,
            'icon_color': self.icon_color or None,
            'highlight_color': self.highlight_color or None,
            'image': address('picture', self.image_key),
            'animation': address('animation', self.play_animation and self.animation_key),
            'date_end': fields.Datetime.to_string(self.date_end) if self.date_end else None,
        }

    # ------------------------------------------------------------------
    # what the admin is told
    # ------------------------------------------------------------------
    @api.depends('is_on', 'date_start', 'date_end')
    def _compute_state(self):
        now = fields.Datetime.now()
        for rec in self:
            if not rec.is_on:
                rec.state = 'off'
            elif rec._is_running(now):
                rec.state = 'live'
            else:
                rec.state = 'ended' if rec.date_end and rec.date_end < now else 'scheduled'

    @api.depends('is_on', 'date_start', 'date_end', 'show_on')
    def _compute_note(self):
        """A header can be on, inside its dates, and still not be the one customers see."""
        now = fields.Datetime.now()
        saved = self.search([('is_on', '=', True)])
        for rec in self:
            hidden = []
            if rec._is_running(now):
                others = [other for other in saved - rec._origin if other._is_running(now)]
                for page, label in PAGES:
                    winner = max([rec, *(other for other in others if page in other._pages())],
                                 key=lambda header: header._rank())
                    if page in rec._pages() and winner != rec:
                        hidden.append(_('%(page)s shows “%(header)s” instead.', page=label, header=winner.name))
            rec.note = ' '.join(hidden)

    @api.depends('is_on', 'date_start', 'date_end', 'show_on', 'style', 'top_color', 'image', 'animation',
                 *OPTIONAL_COLORS)
    def _compute_warnings(self):
        """Things that may be meant. They are said, and never stop a save."""
        for rec in self.with_context(bin_size=False):
            rec.warnings = '\n'.join(rec._overlap_warnings() + rec._file_warnings()) or False

    def _overlap_warnings(self):
        self.ensure_one()
        now = fields.Datetime.now()

        def running_or_to_come(header):
            return header.is_on and not (header.date_end and header.date_end < now)

        if not running_or_to_come(self):
            return []
        found = []
        labels = dict(PAGES)
        for other in self.search([('is_on', '=', True)]) - self._origin:
            pages = self._pages() & other._pages()
            # One with dates over one without is how it is meant to be used, and so
            # is a page's own over one for both.
            if not pages or not running_or_to_come(other) or other._has_dates() != self._has_dates() \
                    or other._is_for_one_page() != self._is_for_one_page():
                continue
            if (self.date_end and other.date_start and other.date_start > self.date_end) \
                    or (other.date_end and self.date_start and self.date_start > other.date_end):
                continue
            found.append(_(
                '“%(other)s” is also switched on for %(pages)s on the same dates. '
                'While both are on, the app shows “%(winner)s”.',
                other=other.name, pages=' and '.join(labels[page] for page, _label in PAGES if page in pages),
                winner=max((self, other), key=lambda header: header._rank()).name or _('this one')))
        return found

    def _file_warnings(self):
        self.ensure_one()
        found, picture = [], None
        try:
            if raw := header_files.decode(self.image):
                header_files.check_picture(raw)
                found += header_files.picture_warnings(raw)
                picture = raw
            if raw := header_files.decode(self.animation):
                header_files.check_animation(raw)
                found += header_files.animation_warnings(raw)
        except ValidationError as exc:
            # It cannot be saved like this. Better said now than after "Save".
            found.append(exc.args[0])
        if not self.style or not SOLID_COLOR_RE.match(self.top_color or ''):
            return found
        found += self._chosen_color_warnings(picture)
        if not self.text_color and not header_files.names_are_readable(self.style, self.top_color, picture):
            if self.style == 'light':
                found.append(
                    _('The names may be hard to read on this picture. Use a lighter picture, or change Style to Dark.')
                    if picture else
                    _('The names may be hard to read on this colour. '
                      'Use a lighter top colour, or change Style to Dark.'))
            else:
                found.append(
                    _('The names may be hard to read on this picture. Use a darker picture, or change Style to Light.')
                    if picture else
                    _('The names may be hard to read on this colour. '
                      'Use a darker top colour, or change Style to Light.'))
        return found

    def _chosen_color_warnings(self, picture):
        """About the colours the admin chose. The app's own are known to work on its own panel."""
        self.ensure_one()
        found = []
        text, selected, icon, highlight = (
            self[field] if SOLID_COLOR_RE.match(self[field] or '') else None for field in OPTIONAL_COLORS)
        icons = header_files.MIN_ICON_CONTRAST
        light = self.style == 'light'
        if text and not header_files.names_are_readable(self.style, self.top_color, picture, text):
            found.append(
                _('Marketplace and Repair may be hard to read in this text colour on this picture.') if picture else
                _('Marketplace and Repair may be hard to read in this text colour on this top colour.'))
        if icon and not header_files.names_are_readable(self.style, self.top_color, picture, icon, icons):
            found.append(
                _('The icons of Marketplace and Repair may be hard to see on this picture.') if picture else
                _('The icons of Marketplace and Repair may be hard to see on this top colour.'))
        if text and not header_files.panel_is_readable(self.style, text):
            found.append(
                _('Names may be hard to read on white. Use a darker text colour.') if light else
                _('Names may be hard to read on blue. Use a lighter text colour.'))
        if selected and not header_files.panel_is_readable(self.style, selected):
            found.append(
                _('The selected name may be hard to read on white. Use a darker selected text colour.') if light else
                _('The selected name may be hard to read on blue. Use a lighter selected text colour.'))
        if icon and not header_files.panel_is_readable(self.style, icon, icons):
            found.append(
                _('The bell, the bag and the search icons may be hard to see on white. Use a darker icon colour.')
                if light else
                _('The bell, the bag and the search icons may be hard to see on blue. Use a lighter icon colour.'))
        if highlight and not header_files.panel_is_readable(self.style, highlight, icons):
            found.append(
                _('The highlight colour may be hard to see on white. Use a darker one.') if light else
                _('The highlight colour may be hard to see on blue. Use a lighter one.'))
        return found

    @api.model
    def _studio_header(self, layout_key):
        """The line at the top of the studio, and what its phone draws."""
        page = PAGE_OF_LAYOUT.get(layout_key)
        header = self._live_for(layout_key)
        if not header:
            return {'line': _("Header: the app's own look"), 'look': None, 'page': page, 'also_on': False}
        if not header.date_end:
            line = _('Header: %s, live now', header.name)
        else:
            this_year = fields.Datetime.context_timestamp(self, fields.Datetime.now()).year
            ends = fields.Datetime.context_timestamp(self, header.date_end)
            day = format_datetime(
                self.env, header.date_end, dt_format='d MMMM' if ends.year == this_year else 'd MMMM y')
            line = _('Header: %(name)s, live until %(day)s', name=header.name, day=day)
        # A change made to it for this page would show on the other as well.
        also_on = False if header._is_for_one_page() else next(label for other, label in PAGES if other != page)
        return {'line': line, 'look': header._look(), 'page': page, 'also_on': also_on}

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
        now = fields.Datetime.now()
        for rec in self:
            if rec.date_end and rec.date_end < now:
                raise UserError(_('“%s” has already ended. Change "Ends on" first, or leave it empty.', rec.name))
        self.is_on = True

    def action_switch_off(self):
        self.is_on = False

    def action_separate(self):
        """One header for both pages becomes two, one for each, to be changed apart.

        The copy is switched on when this one is: otherwise iCON Renewed would lose
        its header by the press of a button that is only about settings.
        """
        self.ensure_one()
        if self._is_for_one_page():
            raise UserError(_('“%s” is already for one page.', self.name))
        name, labels = self.name, dict(PAGES)
        renewed = self.copy({
            'name': f"{name} ({labels['renewed']})", 'show_on': 'renewed', 'is_on': self.is_on})
        self.write({'name': f"{name} ({labels['new']})", 'show_on': 'new'})
        return {
            'type': 'ir.actions.act_window',
            'name': _('%s, one for each page', name),
            'res_model': self._name,
            'views': [(False, 'list'), (False, 'form')],
            'domain': [('id', 'in', (self | renewed).ids)],
        }

    def action_duplicate(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'res_model': self._name,
            'res_id': self.copy().id,
            'views': [(False, 'form')],
        }
