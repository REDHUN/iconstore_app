"""Add repair prices, so that the app can say what a repair costs.

A phone and an issue without a row in Repairs > Repair Price List show "Quote
after inspection". Print what would be added (nothing is saved):

    & "C:\\Program Files\\Odoo 19.0.20261203\\python\\python.exe" `
        addons\\icon_mobile\\tools\\add_repair_prices.py `
        -c .local-native\\odoo.conf -d icon_admin_test

Add ``--apply`` to save. An issue that has a price for a phone keeps it: staff
decided it, and it is printed when it differs from the figure here.

The figures are in ``repair_prices.json``. Each is what another repair company
showed on the day in ``date`` on the page in ``source``. They are its prices, not
ours: the shop's owner decides, and they go out of date.

The part quality is left empty, because only the shop knows which parts it uses.
The warranty and the duration come from the issue, as for a price typed by hand.
"""
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
FIGURES = TOOLS_DIR / 'repair_prices.json'


def run(env, apply):
    # A price that staff archived was taken off the list on purpose.
    Price = env['icon.repair.price'].with_context(active_test=False)
    figures = json.loads(FIGURES.read_text(encoding='utf-8'))
    added = 0
    for name, prices in figures['prices'].items():
        model = env['icon.device.model'].search([
            ('brand_id.name', '=ilike', figures['brand']), ('name', '=ilike', name)], limit=1)
        if not model:
            print(f'SKIPPED {name}: there is no such model in Catalog')
            continue
        for key, price in prices.items():
            issue = env.ref(f'icon_repair.issue_{key}')
            label = f'{name}, {issue.name}'
            had = Price.search([('model_id', '=', model.id), ('issue_id', '=', issue.id)])
            if had:
                if had.filtered(lambda p: not p.active or p.price != price):
                    kept = ', '.join(f'Rs {p.price:,.0f}' + ('' if p.active else ' (archived)') for p in had)
                    print(f'KEPT {label}: {kept}, the figure here is Rs {price:,.0f}')
                continue
            print(f"{'ADDED' if apply else 'WOULD ADD'} {label}: Rs {price:,.0f}")
            added += 1
            if apply:
                Price.create({'model_id': model.id, 'issue_id': issue.id, 'price': price, 'part_quality': False})
    print(f"{'Added' if apply else 'Would add'} {added} repair prices")


if __name__ == '__main__':
    from _odoo_script import main
    main('Add repair prices.', run)
