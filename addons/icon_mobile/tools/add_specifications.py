r"""Fill in the launch price and the specifications of the phones in the shop.

Print what would be filled in (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_specifications.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. Only what is empty is filled in. Whatever staff typed
stays, and is printed when it differs from the figure here, so that somebody can
decide which is right.

The figures are in ``specifications.json`` beside the phones, new and
refurbished. ``spec_source`` is the
maker's page they were read from on 26 and 27 December 2026. Three things a maker does
not always say come from elsewhere: Apple gives no battery size on that page, so
it is the one on its European energy label or in reviews (with a SIM card slot,
as sold in India), and Samsung's chips and charging speeds are partly from its
own news pages and from launch reports.

``launch_price`` is what the smallest storage we sell cost in India on its first
day, before any offer; ``price_source`` is where it was read. The app strikes it
through beside our price, and only when ours is lower.
"""
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
FIGURES = [TOOLS_DIR / folder / 'specifications.json' for folder in ('new_phones', 'refurbished_phones')]


def fill(env, phone, names, apply):
    """Fill in one phone model and return the lines saying what happened."""
    label = f"{phone['brand']} {phone['model']}"
    model = env['icon.device.model'].search([
        ('brand_id.name', '=ilike', phone['brand']), ('name', '=ilike', phone['model'])], limit=1)
    if not model:
        return [f'SKIPPED {label}: there is no such model in Catalog']

    vals, kept = {}, []
    for field, value in {'launch_price': phone['launch_price'], **phone['specs']}.items():
        if not model[field]:
            vals[field] = value
        elif model[field] != value:
            kept.append(f'{model._fields[field].string}: kept "{model[field]}", the figure here is "{value}"')

    have = {row.name_id.name.lower(): row.value for row in model.spec_ids}
    rows = []
    for number, (name, value) in enumerate(phone['more'].items(), start=1):
        if name.lower() not in have:
            rows.append((number * 10, name, value))
        elif have[name.lower()] != value:
            kept.append(f'{name}: kept "{have[name.lower()]}", the figure here is "{value}"')
    if not vals and not rows:
        return [f'COMPLETE ALREADY {label}'] + [f'    {line}' for line in kept]
    if apply:
        vals['spec_ids'] = [
            (0, 0, {'sequence': sequence, 'name_id': names(name), 'value': value}) for sequence, name, value in rows]
        model.write(vals)

    price = f", launch price Rs {phone['launch_price']:,.0f}" if 'launch_price' in vals else ''
    count = len(rows) + sum(field in vals for field in phone['specs'])
    lines = [f"{'FILLED IN' if apply else 'WOULD FILL IN'} {label}: {count} specifications{price}"]
    return lines + [f'    {line}' for line in kept]


def run(env, apply):
    Name = env['icon.device.spec.name']
    phones = [phone for file in FIGURES for phone in json.loads(file.read_text(encoding='utf-8'))]
    for phone in phones:
        # name_create gives the name already in use, however it was capitalised.
        print('\n'.join(fill(env, phone, lambda name: Name.name_create(name)[0], apply)), flush=True)

    # A phone in the shop that has no figures here would otherwise go unnoticed.
    known = {(phone['brand'].lower(), phone['model'].lower()) for phone in phones}
    for model in env['product.template'].search([('phone_type', '!=', False)]).device_model_id:
        if (model.brand_id.name.lower(), model.name.lower()) not in known:
            print(f'NO FIGURES HERE for {model.display_name}: fill it in by hand under Catalog')


if __name__ == '__main__':
    from _odoo_script import main
    main('Fill in the launch price and the specifications of the phones in the shop.', run)
