r"""Make the three lists behind "Find Your Kind of Phone": camera, battery, gaming.

They start empty, because which phone is good for photos, battery or games is
the shop's own choice. To help with that, the tool also prints every phone on
sale with its camera, battery and processor, as recorded on its phone model.

Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\build_kind_collections.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. A collection that is already there is never changed,
so run it again at any time to see how many phones each tab would show.
"""
import re
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

#: code -> name. The name is the title a customer sees above the list.
COLLECTIONS = {
    'kind_camera': 'Camera phones',
    'kind_battery': 'Long battery phones',
    'kind_gaming': 'Gaming phones',
}
#: tab -> the phones it shows
TABS = {'Brand New': 'new', 'iCON Renewed': 'refurbished'}
#: heading -> the field on the phone model
DETAILS = {'Rear camera': 'rear_camera', 'Battery': 'battery', 'Processor': 'processor'}
MISSING = 'not recorded'


def battery_size(text):
    """The mAh in a battery text, or 0 when it names none. Only for sorting."""
    found = re.search(r'(\d[\d,]*)\s*mah', text or '', re.IGNORECASE) or re.search(r'(\d[\d,]{2,})', text or '')
    return int(found.group(1).replace(',', '')) if found else 0


def collections(env, apply, echo):
    """Make the ones that are missing. Returns which, and what each tab would show."""
    Collection = env['icon.product.collection'].with_context(active_test=False)
    added, counts = [], {}
    echo('\nCollections')
    for code, name in COLLECTIONS.items():
        collection = Collection.search([('code', '=', code)], limit=1)
        if collection:
            state = ', '.join(filter(None, (
                not collection.active and 'ARCHIVED', not collection.is_published and 'NOT PUBLISHED')))
            echo(f'  keep  {code}  "{collection.name}": already there, left as it is' + (f' ({state})' if state else ''))
        else:
            added.append(code)
            echo(f'  add   {code}  "{name}"  (manual, empty)')
            if apply:
                collection = Collection.create({
                    'code': code, 'name': name, 'collection_type': 'manual',
                    # The order they are dragged into, rather than newest first.
                    'sort_by': 'manual'})
        # The app answers "not found" for one that is archived or not published.
        opens = collection and collection.active and collection.is_published
        counts[code] = {tab: collection.resolve_products(limit=1, phone_types=(kind,))[1] if opens else 0
                        for tab, kind in TABS.items()}
        echo('          would show  ' + ',  '.join(f'{tab}: {count}' for tab, count in counts[code].items()))
    return added, counts


def phones(env, echo):
    """Print the phones a customer can see, biggest battery first."""
    from odoo.fields import Domain  # Odoo can be found only once main() has run
    listed = {}
    for tab, kind in TABS.items():
        # The same phones a collection may show, so nothing listed here goes missing there.
        products = env['product.template'].search(
            env['icon.product.collection']._base_store_domain() & Domain('phone_type', '=', kind))
        products = products.sorted(lambda phone: (-battery_size(phone.device_model_id.battery), phone.name or ''))
        rows = [[phone.name] + [(phone.device_model_id[field] or '').strip() or MISSING for field in DETAILS.values()]
                for phone in products]
        echo(f'\n{tab}: {len(rows)} published phones, biggest battery first')
        table = [['Name', *DETAILS], *rows]
        widths = [max(len(row[column]) for row in table) for column in range(len(table[0]))]
        for row in table:
            echo('  ' + '  '.join(text.ljust(width) for text, width in zip(row, widths)).rstrip())
        listed[tab] = rows
    return listed


def run(env, apply=False, echo=print):
    """Make the missing collections and print the phones to choose from."""
    added, counts = collections(env, apply, echo)
    return {'added': added, 'counts': counts, 'phones': phones(env, echo)}


if __name__ == '__main__':
    from _odoo_script import main
    main(__doc__.splitlines()[0], run)
