r"""Add storage sizes with an exchange price, so that the app can offer exchange.

The exchange and the sell page list a brand only when one of its phones has a
Max Buyback Price. Print what would be added (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_exchange_prices.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. A size that has a price keeps it: staff decided it, and
it is printed when it differs from the figure here.

The figures are in ``exchange_prices.json``. Each is the "Get Upto" price that
Cashify showed on 26 December 2026 on the page in ``source``, for that phone and
that storage, in perfect condition. The answers of the customer are taken off
it, as with any other price. They are what a competitor pays, not what we have
to: the shop's owner decides, and they go out of date.

An iPhone's RAM is left empty, because Apple does not tell its owner what it is.
"""
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
FIGURES = TOOLS_DIR / 'exchange_prices.json'


def run(env, apply):
    # An archived size still holds its place: the database allows it once only.
    Variant = env['icon.device.variant'].with_context(active_test=False)
    added = filled = 0
    for row in json.loads(FIGURES.read_text(encoding='utf-8')):
        size = ' / '.join(part for part in (row['ram'], row['storage']) if part)
        label = f"{row['brand']} {row['model']} ({size})"
        price = row['price']
        model = env['icon.device.model'].search([
            ('brand_id.name', '=ilike', row['brand']), ('name', '=ilike', row['model'])], limit=1)
        if not model:
            print(f'SKIPPED {label}: there is no such model in Catalog')
            continue
        variant = Variant.search([
            ('model_id', '=', model.id), ('storage', '=ilike', row['storage'])]).filtered(
                # Without RAM here, any row of that storage is the same phone.
                lambda v: not row['ram'] or (v.ram or '').lower() == row['ram'].lower())[:1]
        if variant and (variant.buyback_base_price > 0 or not variant.active):
            why = f'Rs {variant.buyback_base_price:,.0f}' if variant.active else 'archived'
            if not variant.active or variant.buyback_base_price != price:
                print(f'KEPT {label}: {why}, the figure here is Rs {price:,.0f}')
            continue
        print(f"{'ADDED' if apply else 'WOULD ADD'} {label}: Rs {price:,.0f}")
        if variant:
            filled += 1
            if apply:
                variant.buyback_base_price = price
        else:
            added += 1
            if apply:
                Variant.create({
                    'model_id': model.id, 'ram': row['ram'] or False, 'storage': row['storage'],
                    # Smallest first on the storage page of the app.
                    'sequence': 10 * (model.variant_count + 1), 'buyback_base_price': price})
    print(f"{'Added' if apply else 'Would add'} {added} storage sizes and {filled} missing prices")


if __name__ == '__main__':
    from _odoo_script import main
    main('Add storage sizes with an exchange price.', run)
