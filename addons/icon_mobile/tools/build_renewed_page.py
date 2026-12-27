r"""Add sections to the iCON Renewed page, as a draft. It never publishes.

Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\build_renewed_page.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. Customers keep the published version until somebody
presses "Publish to the app" in Home Page Studio. Nothing is deleted, moved or
switched off, and a section that is there already is left as it is.

``build_new_home_drafts.py`` also has a page for this tab, but it replaces the
present one and promises what the shop did not have when this was written: tiles
for OnePlus and OPPO without a renewed phone behind them, and 12 months of
warranty where every phone had 6.

Every tile opens a list of refurbished phones only. The app shows brand new
phones too when a tile opens a brand or a price range, so the tiles open
collections made here, which name the condition.
"""
import base64
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
from build_new_home_drafts import CHECKS, PREFIX, RENEWED, _picture  # noqa: E402

#: code -> name, brand, lowest and highest price. The name is the title above the list.
COLLECTIONS = {
    'renewed_iphones': ('Renewed iPhones', 'Apple', 0, 0),
    'renewed_galaxy': ('Renewed Samsung Galaxy', 'Samsung', 0, 0),
    'renewed_under_30k': ('Renewed under ₹30,000', None, 0, 30000),
    'renewed_30k_45k': ('Renewed ₹30,000 to ₹45,000', None, 30000, 45000),
    'renewed_45k_60k': ('Renewed ₹45,000 to ₹60,000', None, 45000, 60000),
    'renewed_above_60k': ('Renewed above ₹60,000', None, 60000, 0),
    'renewed_under_45k': ('Renewed under ₹45,000', None, 0, 45000),
}

#: What the present section said while every renewed phone had 6 months.
OLD_CLAIM = 'Quality tested & certified with 12-month warranty'


def _warranty(env):
    """The warranty of the renewed phones on sale, in words that are true for all of them."""
    months = env['product.template'].search([
        ('phone_type', '=', 'refurbished'), ('is_published', '=', True), ('sale_ok', '=', True),
    ]).mapped('refurb_warranty_months')
    if not months or not min(months):
        return None
    return f'{min(months)}-month warranty' if min(months) == max(months) else f'Up to {max(months)}-month warranty'


def _phone_picture(name):
    """A phone the shop has renewed. The tiles of the design show newer ones."""
    return base64.b64encode((TOOLS_DIR / 'refurbished_phones' / 'pictures' / f'{name}.webp').read_bytes())


def _collections(env, apply, echo):
    """The lists the tiles open, made when missing. Returns {code: collection}."""
    Collection = env['icon.product.collection'].with_context(active_test=False)
    found = {}
    for code, (name, brand, low, high) in COLLECTIONS.items():
        collection = there = Collection.search([('code', '=', code)], limit=1)
        values = {
            'code': code, 'name': name, 'collection_type': 'auto', 'auto_preset': 'custom', 'phone_type': 'refurbished',
            'sort_by': 'price_asc', 'limit': 50, 'min_price': low, 'max_price': high,
            'brand_ids': [(6, 0, env['icon.device.brand'].search([('name', '=ilike', brand)], limit=1).ids)] if brand else [],
        }
        if collection:
            echo(f'  keep  list "{collection.name}": already there, left as it is')
        elif apply:
            collection = Collection.create(values)
        # A record that is not saved still answers how many phones it would list.
        count = (collection or Collection.new(values)).resolve_products(limit=1, phone_types=('refurbished',))[1]
        if not there:
            echo(f'  {"added" if apply else "add"}   list "{name}": {count} phones')
        found[code] = (collection, count)
    return found


def _plan(env, lists):
    """(name, type, place, values, banners) of every section, with only tiles that lead to a phone."""
    warranty = _warranty(env)
    checks = env['icon.refurb.check'].search_count([])

    def items(rows):
        return [(0, 0, dict(row, sequence=index * 10)) for index, row in enumerate(rows, start=1)]

    def opens(code):
        return {'action_type': 'collection', 'action_collection_id': lists[code][0].id}

    def tiles(rows):
        return items([{**row, **opens(code)} for code, row in rows if lists[code][1]])

    hero = [('renewed_1_look_closer', 'Look closer', 'Tested, certified, renewed.', False)]
    if warranty:
        hero.append(('renewed_2_covered_12_months', warranty.replace('-month w', ' months of w'),
                     'Every Renewed phone is covered.', False))
    hero.append(('renewed_3_quality_checks', f'{checks} quality checks', 'Before a phone is yours.', True))
    banners = [{
        'name': f'{PREFIX}{title} (Renewed)', 'placement': 'hero_card', 'banner_type': 'content', 'is_published': True,
        'headline': title, 'subtitle': text, 'cta_label': 'Shop Renewed', 'sequence': index * 10,
        'image_1920': _picture(f'hero/{file}.webp'), 'image_fit': 'contain' if whole else 'cover',
        'bg_color': '#FFFFFF' if whole else '#17294D', 'text_color': '#0E1730' if whole else '#FFFFFF',
        'action': 'condition', 'phone_type': 'refurbished',
    } for index, (file, title, text, whole) in enumerate(hero, start=1)]
    plain = {'show_view_all': False}
    trust = [(warranty, 'warranty')] * bool(warranty) + [
        (f'{checks} quality checks', 'tested'), ('7-day replacement', 'replacement'), ('Free delivery', 'delivery')]
    return RENEWED, [
        # The app draws the hero under its header only when it is the first section.
        ('Hero', 'banner_carousel', 'before', {
            'show_header': False, **plain, 'config_json': json.dumps({'display_style': 'hero_card'})}, banners),
        ('Trust', 'trust_benefits', 'before', {
            'show_header': False, **plain,
            'item_ids': items([{'title': title, 'icon_name': icon} for title, icon in trust])}, []),
        ('Shop by Brand', 'mixed_category_grid', 'before', {
            'title': 'Shop by Brand', **plain, 'config_json': json.dumps({'row_pattern': [2]}),
            'item_ids': tiles([
                ('renewed_iphones', {'title': 'Apple iPhones', 'subtitle': 'Certified & tested', 'bg_color': '#FBE8DB',
                                     'image_1920': _phone_picture('iphone-16-pro-desert-titanium')}),
                ('renewed_galaxy', {'title': 'Samsung Galaxy', 'subtitle': 'Certified & tested', 'bg_color': '#E4E7F6',
                                    'image_1920': _phone_picture('galaxy-s23-ultra-green')})])}, []),
        ('Checks', 'quality_checks', 'after', {
            'title': f"{checks} checks before it's yours", 'subtitle': 'Tap a point to see how we renew a phone.',
            **plain, 'bg_color': '#17294D', 'bg_color_end': '#0B1430', 'text_color': '#FFFFFF',
            'image_1920': _picture('tiles/checks_phone.webp'),
            'config_json': json.dumps({'points': [point for *_words, point in CHECKS]}),
            'item_ids': items([{'title': title, 'subtitle': text} for title, text, _point in CHECKS])}, []),
        ('Shop by Budget', 'budget_grid', 'after', {
            'title': 'Shop by Budget', 'subtitle': 'Tap a price', **plain,
            'config_json': json.dumps({'display_style': 'steps'}),
            'item_ids': tiles([(code, {'title': amount, 'subtitle': word, 'bg_color': colour, 'text_color': text})
                               for code, amount, word, colour, text in (
                ('renewed_under_30k', '₹30k', 'Under', '#E0E7F4', '#0E1730'),
                ('renewed_30k_45k', '₹30–45k', 'Between', '#C6D3EB', '#0E1730'),
                ('renewed_45k_60k', '₹45–60k', 'Between', '#3D578F', '#FFFFFF'),
                ('renewed_above_60k', '₹60k', 'Above', '#17294D', '#FFFFFF'))])}, []),
        ('Under 45,000', 'product_carousel', 'after', {
            'title': 'Under ₹45,000', 'subtitle': 'Tested phones for less', 'product_limit': 10,
            'collection_id': lists['renewed_under_45k'][0].id, **opens('renewed_under_45k')}, []),
        ('Renewed iPhones', 'product_carousel', 'after', {
            'title': 'Renewed iPhones', 'product_limit': 10,
            'collection_id': lists['renewed_iphones'][0].id, **opens('renewed_iphones')}, []),
        ('More from iCON', 'service_links', 'after', {
            'title': 'More from iCON', **plain, 'item_ids': items([
                {'title': 'Sell your old phone', 'subtitle': "See what it's worth before you upgrade.",
                 'cta_label': 'Check its value', 'image_1920': _picture('tiles/sell_phone.png'),
                 'bg_color': '#17294D', 'bg_color_end': '#0B1430', 'text_color': '#FFFFFF',
                 'action_type': 'screen', 'action_screen': 'sell'},
                {'title': 'Repair', 'subtitle': 'Screens, batteries and more', 'icon_name': 'build',
                 'action_type': 'screen', 'action_screen': 'repair'},
                {'title': 'Market', 'subtitle': 'Pre-owned phones from sellers', 'icon_name': 'local_offer',
                 'action_type': 'screen', 'action_screen': 'market'}])}, []),
    ]


def run(env, apply=False, echo=print):
    """Add what is missing to the draft. Returns the names of the sections that were or would be added."""
    lists = _collections(env, apply, echo)
    key, plan = _plan(env, lists)
    layout = env['icon.home.layout'].search([('layout_key', '=', key)], limit=1)
    if not layout:
        echo(f'There is no page {key}. Nothing to do.')
        return []
    present = layout.with_context(active_test=False).section_ids
    mine = {row[0]: present.filtered(
        lambda section, n=PREFIX + row[0], k=row[1]: section.name == n and section.section_type == k)[:1] for row in plan}
    # Round the sections that are there, which keep their numbers.
    others = (present - present.browse().union(*mine.values())).mapped('sequence') or [10]
    before = [row[0] for row in plan if row[2] == 'before']
    after = [row[0] for row in plan if row[2] == 'after']
    places = dict(zip(before, range(min(others) - len(before), min(others))))
    places.update((name, max(others) + 10 * index) for index, name in enumerate(after, start=1))
    if any(mine.values()):
        # Somebody may have moved things since. What is missing goes right behind
        # the one it follows here: on the same number the older section comes first.
        for names, start in ((before, min(present.mapped('sequence')) - 1), (after, max(others))):
            for name in names:
                start = places[name] = mine[name].sequence if mine[name] else start
    Banner = env['icon.store.banner'].with_context(active_test=False)
    added = []
    for name, kind, _side, values, banners in plan:
        rows = [command[2] for command in values.get('item_ids', [])]
        if mine[name]:
            echo(f'  keep  {name}: already there, left as it is')
            continue
        if 'item_ids' in values and not rows:
            echo(f'  skip  {name}: no phone behind any of its tiles')
            continue
        added.append(name)
        echo(f'  {"added" if apply else "add"}  {places[name]:>4}  {name}' + ''.join(
            f'\n             - {row["title"]}' + (f': {row["subtitle"]}' if row.get('subtitle') else '')
            for row in rows + [{'title': row['headline'], 'subtitle': row['subtitle']} for row in banners]))
        if not apply:
            continue
        if banners:
            records = Banner.browse()
            for row in banners:
                records |= Banner.search([('name', '=', row['name']), ('placement', '=', 'hero_card')],
                                         limit=1) or Banner.create(row)
            values = dict(values, banner_ids=[(6, 0, records.ids)])
        env['icon.home.section'].create(dict(
            values, layout_id=layout.id, name=PREFIX + name, section_type=kind, sequence=places[name]))
    warranty = _warranty(env)
    for section in present.filtered(lambda section: section.subtitle == OLD_CLAIM):
        if warranty and warranty != '12-month warranty':
            words = f'Quality tested & certified with {warranty}'
            echo(f'  {"changed" if apply else "change"}  {section.name}: "{OLD_CLAIM}" becomes "{words}"')
            if apply:
                section.subtitle = words
    echo('\nNothing is published. Check the draft in Home Page Studio, then publish it there.')
    return added


if __name__ == '__main__':
    from _odoo_script import main
    main(__doc__.splitlines()[0], run)
