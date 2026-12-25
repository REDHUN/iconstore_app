r"""Prepare the new design as a draft on both Store tabs. It never publishes.

Adds nine sections to ``store_home`` and to ``store_home_renewed`` and switches
the present ones off. Nothing is deleted, and customers keep the published
version until somebody presses "Publish to the app".

Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\build_new_home_drafts.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. Run again, it leaves alone whatever is already there,
so edits made since in the studio are kept.

The pictures come from ``docs/new_ui/assets-odoo``. Set ICON_NEW_UI_ASSETS if
that folder is somewhere else.
"""
import base64
import json
import os
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
ASSETS = Path(os.environ.get('ICON_NEW_UI_ASSETS') or TOOLS_DIR.parents[2] / 'docs' / 'new_ui' / 'assets-odoo')

#: In front of every internal name. "Shop by Brand" and others are taken by the
#: sections being switched off, and one layout cannot hold two sections of the
#: same kind and name. It is also how a second run knows its own work.
PREFIX = 'New UI: '

NEW, RENEWED = 'store_home', 'store_home_renewed'

#: section -> its place on each tab
ORDER = {
    'Hero': (10, 10),
    'Shop by Brand': (20, 30),
    'Just Landed': (30, 40),
    'Shop by Category': (40, 60),
    'Shop by Budget': (50, 70),
    'Find Your Kind of Phone': (60, 80),
    'Trust': (70, 20),
    'Checks': (80, 50),
    'More from iCON': (90, 90),
}

#: picture, title, text, button, whether the button has somewhere to go
HERO = {
    NEW: [
        ('new_1_look_closer', 'Look closer', 'The new flagships are here.', 'Shop now', True),
        ('new_2_warmer_finish', 'A warmer finish', "See this season's new colours.", 'See colours', True),
        ('new_3_find_your_next_phone', 'Find your next phone', 'Apple, Samsung, OnePlus and more.',
         'Browse phones', True),
    ],
    RENEWED: [
        ('renewed_1_look_closer', 'Look closer', 'Tested, certified, renewed.', 'Shop Renewed', True),
        # "Up to", because the warranty is set per phone: some have 12 months
        # and some have 6.
        ('renewed_2_covered_12_months', 'Covered for up to 12 months', 'Every Renewed phone has a warranty.',
         "See what's covered", False),
        # 15 is the number of checks on the shop's own QC list, on the website
        # and in the product descriptions.
        ('renewed_3_quality_checks', '15 quality checks', 'And a 7-day replacement if you need it.',
         'How we check', False),
    ],
}
#: A phone on a plain background. Shown whole, on white; the others fill the card.
SHOWN_WHOLE = ('new_3_find_your_next_phone', 'renewed_3_quality_checks')

CHECKS = [
    ('Cameras', 'Every lens is tested for focus and clarity.', [0.22, 0.14]),
    ('Screen', 'We look for marks and dead pixels, and test touch across the whole screen.', [0.65, 0.54]),
    ('Battery', 'Battery health is measured before a phone is approved.', [0.23, 0.65]),
    ('Buttons', 'Every button, port and speaker is tested.', [0.88, 0.35]),
]


def _picture(path):
    return base64.b64encode((ASSETS / path).read_bytes())


class _Draft:
    """The new sections of one layout, as values ready to save, and what to tell the owner."""

    def __init__(self, env, layout):
        self.env, self.layout, self.notes = env, layout, []
        self.renewed = layout.layout_key == RENEWED

    def _find(self, model, domain, what):
        record = self.env[model].search(domain, limit=1)
        if not record:
            self.notes.append(f'{what} was not found, so what points at it opens nothing')
        return record

    def _to(self, kind, record):
        """An action that opens ``record``, or no action when there is none."""
        return {'action_type': kind, f'action_{kind}_id': record.id} if record else {'action_type': 'none'}

    def _nowhere(self, what):
        self.notes.append(f'"{what}" has nowhere to go yet: its action is empty')
        return {'action_type': 'none'}

    def _items(self, rows):
        return [(0, 0, dict(row, sequence=index * 10)) for index, row in enumerate(rows, start=1)]

    def banners(self):
        """Values for the three hero cards."""
        phone_type = 'refurbished' if self.renewed else 'new'
        rows = []
        for index, (file, title, text, button, goes) in enumerate(HERO[self.layout.layout_key], start=1):
            whole = file in SHOWN_WHOLE
            if not goes:
                self._nowhere(button)
            rows.append({
                'name': f'{PREFIX}{title} ({"Renewed" if self.renewed else "Brand New"})',
                # Keeps it off /shop/home, which lists every banner that is live.
                'placement': 'hero_card', 'banner_type': 'content', 'is_published': True,
                'headline': title, 'subtitle': text, 'cta_label': button, 'sequence': index * 10,
                'image_1920': _picture(f'hero/{file}.webp'), 'image_fit': 'contain' if whole else 'cover',
                'bg_color': '#FFFFFF' if whole else '#17294D', 'bg_color_end': False,
                'text_color': '#0E1730' if whole else '#FFFFFF',
                **({'action': 'condition', 'phone_type': phone_type} if goes else {'action': 'none'}),
            })
        return rows

    def sections(self):
        """(name, type, values) for the nine sections, without the hero's banners."""
        ref = self._find
        brand = lambda name: ref('icon.device.brand', [('name', '=ilike', name)], f'Brand {name}')  # noqa: E731
        category = lambda name: ref('icon.store.category', [('name', '=ilike', name)], f'Category {name}')  # noqa: E731
        arrivals = ref('icon.product.collection', [('code', '=', 'new_arrivals')], 'The New Arrivals collection')
        tiles = []
        for title, subtitle, file, colour, action in (
                ('Apple iPhones', 'Certified & tested' if self.renewed else 'See the range',
                 'apple_iphone', '#FBE8DB', ('category', category('Apple'))),
                ('Samsung Galaxy', 'Flagship & M series', 'samsung_galaxy', '#E4E7F6', ('category', category('Samsung'))),
                ('OnePlus', False, 'oneplus', '#DFEDE2', ('category', category('OnePlus'))),
                # No category covers the A series. A search for it lists exactly those phones.
                ('Galaxy A', False, 'samsung_galaxy_a', '#DDF0EE', ('search', 'Galaxy A')),
                ('OPPO', False, 'oppo', '#FBE3DC', ('brand', brand('OPPO')))):
            tile = {'title': title, 'subtitle': subtitle, 'bg_color': colour,
                    'image_1920': _picture(f'categories/{file}.png')}
            kind, target = action
            if kind == 'search':
                tile.update(action_type='search', action_query=target)
            else:
                tile.update(self._to(kind, target))
                # The link itself as well as the action: the tile takes its
                # soft light from the brand.
                if target:
                    tile[f'{kind}_id'] = target.id
            tiles.append(tile)
        budgets = [
            {'title': amount, 'subtitle': word, 'bg_color': colour, 'text_color': text, 'action_type': 'price_range',
             'action_min_price': low, 'action_max_price': high}
            for amount, word, low, high, colour, text in (
                ('₹10k', 'Under', 0, 10000, '#EDF0F6', '#0E1730'),
                ('₹20k', '₹10k to', 10000, 20000, '#D9E1F1', '#0E1730'),
                ('₹35k', '₹20k to', 20000, 35000, '#3D578F', '#FFFFFF'),
                ('₹35k', 'Above', 35000, 0, '#17294D', '#FFFFFF'))]
        # No collection picks phones for their camera, battery or games. The
        # "Gaming" category has no rules, so it would list every phone.
        kinds = [
            {'title': title, 'subtitle': text, 'text_color': colour, 'bg_color': ground,
             'image_1920': _picture(f'tiles/kind_{title.lower()}.webp'), **self._nowhere(title)}
            for title, text, colour, ground in (
                ('Camera', 'For photos and video', '#FFFFFF', '#17294D'),
                ('Battery', 'To last all day', '#0E1730', '#FBE8DB'),
                ('Gaming', 'Fast and smooth', '#0E1730', '#E4E7F6'))]
        # The shop's present trust items, with the two claims it can stand behind.
        trust = [{'title': title, 'icon_name': icon} for title, icon in (
            ('Up to 12-month warranty', 'warranty'), ('15 quality checks', 'tested'),
            ('7-day replacement', 'replacement'), ('Free delivery', 'delivery'))]
        self._nowhere('See all checks')
        everything = {'action_type': 'products'}
        plain = {'show_view_all': False}
        return [
            ('Hero', 'banner_carousel', {
                'show_header': False, **plain, 'config_json': json.dumps({'display_style': 'hero_card'})}),
            ('Shop by Brand', 'brand_grid', {
                # Every published brand. The usual limit of 10 leaves some out.
                'title': 'Shop by Brand', **everything, 'product_limit': 50,
                'config_json': json.dumps({'display_style': 'rail'})}),
            ('Just Landed', 'product_carousel', {
                'title': 'Newly Renewed' if self.renewed else 'Just Landed',
                'collection_id': arrivals.id, **self._to('collection', arrivals)}),
            ('Shop by Category', 'mixed_category_grid', {
                'title': 'Shop by Category', 'view_all_label': 'See all', **everything,
                'config_json': json.dumps({'row_pattern': [2, 3]}), 'item_ids': self._items(tiles)}),
            ('Shop by Budget', 'budget_grid', {
                'title': 'Shop by Budget', **plain,
                'config_json': json.dumps({'display_style': 'steps'}), 'item_ids': self._items(budgets)}),
            ('Find Your Kind of Phone', 'mixed_category_grid', {
                'title': 'Find Your Kind of Phone', **plain,
                'config_json': json.dumps({'display_style': 'feature'}), 'item_ids': self._items(kinds)}),
            ('Trust', 'trust_benefits', {'show_header': False, **plain, 'item_ids': self._items(trust)}),
            ('Checks', 'quality_checks', {
                'title': "15 checks before it's yours", 'subtitle': 'Tap a point to see how we renew a phone.',
                **plain, 'bg_color': '#17294D', 'bg_color_end': '#0B1430', 'text_color': '#FFFFFF',
                'image_1920': _picture('tiles/checks_phone.webp'),
                'config_json': json.dumps({'points': [point for *_words, point in CHECKS], 'cta_label': 'See all checks'}),
                'item_ids': self._items([{'title': title, 'subtitle': text} for title, text, _point in CHECKS])}),
            ('More from iCON', 'service_links', {
                'title': 'More from iCON', **plain, 'item_ids': self._items([
                    {'title': 'Sell your old phone', 'subtitle': "See what it's worth before you upgrade.",
                     'cta_label': 'Check its value', 'image_1920': _picture('tiles/sell_phone.png'),
                     'bg_color': '#17294D', 'bg_color_end': '#0B1430', 'text_color': '#FFFFFF',
                     'action_type': 'screen', 'action_screen': 'sell'},
                    {'title': 'Repair', 'subtitle': 'Screens, batteries and more', 'icon_name': 'build',
                     'action_type': 'screen', 'action_screen': 'repair'},
                    {'title': 'Market', 'subtitle': 'Pre-owned phones from sellers', 'icon_name': 'local_offer',
                     'action_type': 'screen', 'action_screen': 'market'}])}),
        ]


def run(env, apply=False, echo=print):
    """Fill the drafts of both tabs. Returns, per layout, what was or would be done."""
    result = {}
    Section = env['icon.home.section'].with_context(active_test=False)
    Banner = env['icon.store.banner'].with_context(active_test=False)
    for place, key in enumerate((NEW, RENEWED)):
        layout = env['icon.home.layout'].search([('layout_key', '=', key)], limit=1)
        echo(f'\n{key}')
        if not layout:
            echo('  There is no layout with this key. Nothing to do.')
            continue
        draft = _Draft(env, layout)
        present = layout.with_context(active_test=False).section_ids
        ours = present.filtered(lambda section: (section.name or '').startswith(PREFIX))
        plan = [(name, kind, values) for name, kind, values in draft.sections()]
        plan.sort(key=lambda row: ORDER[row[0]][place])
        added, kept = [], []
        for name, kind, values in plan:
            full_name = PREFIX + name
            if ours.filtered(lambda section, n=full_name, k=kind: section.name == n and section.section_type == k):
                kept.append(full_name)
                echo(f'  keep  {full_name}: already there, left as it is')
                continue
            added.append(full_name)
            items = [command[2] for command in values.get('item_ids', [])]
            banners = draft.banners() if kind == 'banner_carousel' else []
            style = json.loads(values.get('config_json') or '{}').get('display_style')
            echo(f'  add   {ORDER[name][place]:>3}  {full_name}  ({kind}{", " + style if style else ""})'
                 + (f'  "{values["title"]}"' if values.get('title') else ''))
            for row in items:
                echo('             - ' + ': '.join(filter(None, (row['title'], row.get('subtitle')))))
            for row in banners:
                echo(f'             - {row["headline"]}: {row["subtitle"]} [{row["cta_label"]}]')
            if not apply:
                continue
            if banners:
                records = Banner.browse()
                for row in banners:
                    # Kept by a Restore that threw the section away: use it again.
                    records |= Banner.search([('name', '=', row['name']), ('placement', '=', 'hero_card')],
                                             limit=1) or Banner.create(row)
                values = dict(values, banner_ids=[(6, 0, records.ids)])
            Section.create(dict(values, layout_id=layout.id, name=full_name, section_type=kind,
                                sequence=ORDER[name][place]))
        # Only the first time. Afterwards the switches are the owner's, and a
        # second run must not undo what they have turned back on since.
        off = present.filtered('active') if not ours else present.browse()
        for section in off:
            echo(f'  off   {section.name}  ({section.section_type})')
        if apply:
            off.active = False
        for note in draft.notes if added else []:
            echo(f'  NOTE  {note}')
        result[key] = {'added': added, 'kept': kept, 'switched_off': off.ids, 'notes': draft.notes}
    echo('\nNothing is published. Check both drafts in the Home Studio, then publish them there.')
    return result


if __name__ == '__main__':
    from _odoo_script import main
    main(__doc__.splitlines()[0], run)
