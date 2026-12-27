r"""Put made-up units in stock, to try the app, and take them out again.

Five units for every variant that has none, of brand new and refurbished phones.
A variant with stock already is left alone. A refurbished unit gets the grade of
its variant, but no battery health, and its quality check stays pending: nobody
checked it, and Odoo refuses to ship it. Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_test_stock.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save.

BEFORE THE SHOP OPENS run it with ``--remove --apply``. Until then a customer
can order a phone that does not exist. It takes out only the units made here:
their IMEIs all start with 000009, which no real phone's does.
"""
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

PREFIX = '000009'
UNITS = 5


def _set(quants, quantity):
    """The same as typing a counted quantity and pressing Apply."""
    quants.inventory_quantity = quantity
    quants.action_apply_inventory()


def remove(env, apply):
    quants = env['stock.quant'].with_context(inventory_mode=True).search([
        ('lot_id.name', '=like', PREFIX + '%'), ('location_id.usage', '=', 'internal'), ('quantity', '>', 0)])
    held = quants.filtered('reserved_quantity')
    for quant in held:
        print(f'LEFT  {quant.lot_id.name}  {quant.product_id.display_name}: an order is holding it, cancel that first')
    quants -= held
    print(f"{'Removed' if apply else 'Would remove'} {len(quants)} test units")
    if apply and quants:
        _set(quants, 0)


def run(env, apply, take_out=False):
    if take_out:
        return remove(env, apply)
    warehouse = env['stock.warehouse'].search([('company_id', '=', env.company.id)], limit=1)
    last = env['stock.lot'].search([('name', '=like', PREFIX + '%')], order='name desc', limit=1)
    number = int(last.name[len(PREFIX):]) if last else 0
    condition = env.ref('icon_refurb.product_attribute_condition')
    rows, total = [], 0
    for template in env['product.template'].search([('phone_type', 'in', ('new', 'refurbished'))], order='name'):
        empty = template.product_variant_ids.filtered(lambda variant: variant.qty_available <= 0)
        for variant in empty:
            grade = variant.product_template_attribute_value_ids.filtered(
                lambda value: value.attribute_id == condition).name if template.phone_type == 'refurbished' else None
            for _unit in range(UNITS):
                number += 1
                rows.append({'name': f'{PREFIX}{number:09d}', 'product_id': variant.id,
                             'refurb_grade': grade.lower() if grade else False})
        total += len(empty)
        print(f'{template.name}: {len(empty)} of {len(template.product_variant_ids)} variants, {len(empty) * UNITS} units')
    print(f"{'Added' if apply else 'Would add'} {len(rows)} test units to {total} variants in {warehouse.lot_stock_id.complete_name}")
    if apply and rows:
        lots = env['stock.lot'].create(rows)
        _set(env['stock.quant'].with_context(inventory_mode=True).create([
            {'product_id': lot.product_id.id, 'lot_id': lot.id, 'location_id': warehouse.lot_stock_id.id}
            for lot in lots]), 1)


if __name__ == '__main__':
    from _odoo_script import main
    main('Add made-up units to try the app, or remove them.',
         lambda env, apply, remove: run(env, apply, remove),
         {'--remove': 'take out the units this tool added'})
