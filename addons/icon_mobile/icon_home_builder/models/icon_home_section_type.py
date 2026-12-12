"""The catalogue of section kinds an administrator may pick from.

A word on what this model is and is not. The seventeen keys are not free text:
the mobile app switches on ``type`` in the published payload, the studio sketch
in ``section_rules.js`` draws from it, and the serializer decides from it which
data source to resolve. A key the app has never heard of would publish a
section that simply does not appear on anybody's phone -- so this model will
not let a new key be invented, and says so when somebody tries.

What it does let an administrator do, without a developer and without a new app
release, is the part that is genuinely editorial:

* rename a kind, so the picker speaks the shop's language rather than ours;
* explain a kind, so whoever builds the page next knows what it is for;
* reorder the picker, so the kinds this shop actually uses come first;
* take a kind out of circulation when the shop has decided against it;
* set the values a brand new section of that kind starts with.
"""
import json

from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

from .home_constants import (
    SECTION_TYPES,
    VALID_SECTION_TYPE_KEYS,
    parse_json_config,
)

# The fields a kind is allowed to pre-fill on a new section. Presentation only:
# a starting value may decide how a section looks, never what it is wired to
# (its collection, its campaign, its navigation action) and never whether it is
# published. Those are decisions about one section, not about a whole kind.
ALLOWED_DEFAULT_FIELDS = frozenset({
    'show_header',
    'show_view_all',
    'view_all_label',
    'card_style',
    'card_size',
    'column_count',
    'product_limit',
    'card_width',
    'show_ranking',
    'show_discount',
    'editorial_label',
    'bg_color',
    'bg_color_end',
    'accent_color',
    'text_color',
    'aspect_ratio',
    'padding_top',
    'padding_bottom',
    'padding_horizontal',
    'border_radius',
    'auto_scroll',
    'scroll_interval',
    'divider_height',
    'show_divider_line',
})


class IconHomeSectionType(models.Model):
    _name = 'icon.home.section.type'
    _description = 'iCON Home Page Section Kind'
    _order = 'sequence, code'

    code = fields.Char(
        'Technical Key', required=True, index=True, copy=False,
        help="What the mobile app receives in the payload and switches on to "
             "draw the section. It is fixed: the app, the studio sketch and "
             "the serializer all recognise this exact word.",
    )
    name = fields.Char(
        'Kind of Section', required=True, translate=True,
        help="The label shown in the studio's Add Section list and in the "
             "Kind of section dropdown on a section. Yours to change.",
    )
    sequence = fields.Integer(default=10, help="Order in the picker. Low numbers come first.")
    active = fields.Boolean(
        'Offered', default=True,
        help="Clear this to take the kind out of the picker. Sections already "
             "built with it keep working, so a kind still in use cannot be "
             "withdrawn until those sections are gone.",
    )
    description = fields.Text(
        'What it is for', translate=True,
        help="Shown as a note under the kind. Write what this kind is good for "
             "so the next person building the page does not have to guess.",
    )
    default_values = fields.Text(
        'Starting Values',
        help='A JSON object of presentation settings a brand new section of '
             'this kind starts with, e.g. {"column_count": 3, "aspect_ratio": '
             '1.0, "show_header": false}. Leave it empty for none. It only '
             'ever touches a section at the moment the kind is chosen; it '
             'never rewrites a section that already exists.',
    )
    section_count = fields.Integer(
        'Sections', compute='_compute_section_count', search='_search_section_count',
        help="How many sections are built on this kind, enabled or not.",
    )

    _code_uniq = models.Constraint('UNIQUE(code)', 'Each kind of section may appear only once.')

    def _compute_section_count(self):
        Section = self.env['icon.home.section'].with_context(active_test=False)
        # Sections are archived as a matter of course -- a section switched off
        # for the season is still a section built on this kind, and withdrawing
        # the kind under it would leave it unsavable. So count both.
        counts = {}
        codes = [r.code for r in self if r.code]
        if codes:
            counts = dict(Section._read_group(
                [('section_type', 'in', codes)],
                groupby=['section_type'], aggregates=['__count'],
            ))
        for rec in self:
            rec.section_count = counts.get(rec.code, 0)

    def _search_section_count(self, operator, value):
        # Only enough to drive the In use / Never used filters.
        used = set(self.env['icon.home.section'].with_context(active_test=False)
                   .search([]).mapped('section_type'))
        if operator in ('>', '>=') and (value == 0 or (operator == '>=' and value == 1)):
            return [('code', 'in', list(used))]
        if operator in ('=', '<=') and value == 0:
            return [('code', 'not in', list(used))]
        raise ValidationError(_('Sections can only be filtered as in use or never used.'))

    @api.constrains('code')
    def _check_code_is_known(self):
        for rec in self:
            if rec.code not in VALID_SECTION_TYPE_KEYS:
                raise ValidationError(_(
                    "“%s” is not a kind of section the app can draw.\n\n"
                    "A kind is not just a name in this list: the mobile app, the "
                    "studio preview and the published payload each have to know "
                    "how to draw it. Adding one here alone would publish a "
                    "section that never appears on a customer's phone.\n\n"
                    "The kinds available are: %s.\n\n"
                    "Rename one of those to suit the shop, or ask a developer to "
                    "teach the app a new one.",
                    rec.code, ', '.join(sorted(VALID_SECTION_TYPE_KEYS)),
                ))

    @api.constrains('active')
    def _check_not_withdrawing_a_kind_in_use(self):
        for rec in self:
            if rec.active:
                continue
            sections = self.env['icon.home.section'].with_context(active_test=False).search(
                [('section_type', '=', rec.code)], limit=5)
            if not sections:
                continue
            total = self.env['icon.home.section'].with_context(active_test=False).search_count(
                [('section_type', '=', rec.code)])
            # Not a nicety. The dropdown is built from the kinds on offer, so
            # withdrawing one that is still in use would make every section
            # built on it refuse to save: "Wrong value for section_type".
            raise ValidationError(_(
                "“%(kind)s” cannot be withdrawn while %(total)s section(s) are still "
                "built on it, because they would no longer be editable.\n\n"
                "Among them: %(names)s.\n\n"
                "Delete or re-type those sections first, then withdraw the kind.",
                kind=rec.name or rec.code,
                total=total,
                names=', '.join(sections.mapped('name')),
            ))

    @api.constrains('default_values')
    def _check_default_values(self):
        Section = self.env['icon.home.section']
        for rec in self:
            data = parse_json_config(rec.default_values, label=_('Starting values'))
            for key, value in data.items():
                if key not in ALLOWED_DEFAULT_FIELDS:
                    raise ValidationError(_(
                        "“%(key)s” is not a setting a kind of section may start with.\n\n"
                        "A starting value may decide how a section looks, never what "
                        "it is wired to or whether it is published.\n\n"
                        "Allowed: %(allowed)s.",
                        key=key, allowed=', '.join(sorted(ALLOWED_DEFAULT_FIELDS)),
                    ))
                field = Section._fields[key]
                if field.type == 'boolean' and not isinstance(value, bool):
                    raise ValidationError(_('“%s” must be true or false.', key))
                if field.type == 'integer' and (isinstance(value, bool) or not isinstance(value, int)):
                    raise ValidationError(_('“%s” must be a whole number.', key))
                if field.type == 'float' and (isinstance(value, bool) or not isinstance(value, (int, float))):
                    raise ValidationError(_('“%s” must be a number.', key))
                if field.type in ('char', 'text') and not isinstance(value, str):
                    raise ValidationError(_('“%s” must be text, in quotes.', key))
                if field.type == 'selection':
                    allowed = [k for k, _label in field.get_description(self.env)['selection']]
                    if value not in allowed:
                        raise ValidationError(_(
                            '“%(key)s” must be one of: %(allowed)s.',
                            key=key, allowed=', '.join(allowed),
                        ))

    @api.ondelete(at_uninstall=False)
    def _unlink_except_known_kind(self):
        # Every kind here is one the app can draw, so deleting one deletes
        # knowledge rather than data: the next upgrade would not bring it back
        # (the seed is noupdate), and the sections built on it would be stuck.
        raise ValidationError(_(
            "A kind of section cannot be deleted -- the app still knows how to "
            "draw it, and the kinds are restored from the module, not from this "
            "list.\n\nUncheck Offered instead: the kind leaves the picker and "
            "nothing already built is disturbed."
        ))

    def action_view_sections(self):
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': _('Sections of kind: %s', self.name),
            'res_model': 'icon.home.section',
            'view_mode': 'list,form',
            'domain': [('section_type', '=', self.code)],
            'context': {'active_test': False, 'default_section_type': self.code},
        }

    # ------------------------------------------------------------------
    # used by icon.home.section
    # ------------------------------------------------------------------
    @api.model
    def _selection_for_sections(self):
        """The Kind of section dropdown, in this shop's words and this shop's order.

        Falls back to the hard-coded list when the catalogue is missing or
        empty, which is the case for the moment between the table being created
        and the seed data being loaded -- and a section created in that moment
        must still be able to say what kind it is.
        """
        fallback = list(SECTION_TYPES)
        if 'icon.home.section.type' not in self.env:
            return fallback
        try:
            rows = self.sudo().search_read([], ['code', 'name'], order='sequence, code')
        except Exception:  # table not there yet, during the very first upgrade
            return fallback
        known = dict(SECTION_TYPES)
        pairs = [(r['code'], r['name'] or known.get(r['code']) or r['code'])
                 for r in rows if r['code'] in VALID_SECTION_TYPE_KEYS]
        return pairs or fallback

    @api.model
    def _starting_values(self, code):
        """The values a new section of `code` begins with."""
        if not code:
            return {}
        rec = self.sudo().with_context(active_test=False).search([('code', '=', code)], limit=1)
        if not rec or not rec.default_values:
            return {}
        try:
            data = json.loads(rec.default_values)
        except ValueError:
            return {}
        if not isinstance(data, dict):
            return {}
        return {k: v for k, v in data.items() if k in ALLOWED_DEFAULT_FIELDS}
