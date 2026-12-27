r"""Add brand new phones, with a variant for each storage size and colour.

Print what would be added (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_new_phones.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. A model that already has a brand new phone in the shop
is left alone, so running it again is safe and never touches staff's own work.

Add ``--small-photos`` to give the phones already added their small photos, and
do nothing else. Only photos that are still exactly the ones in this folder are
saved again; one that staff uploaded is left as it is.

The phones are in ``new_phones/phones.json``. The prices are what the makers'
own Indian shops asked on 26 December 2026; ``source`` is where each was read.
The pictures beside it are WebP with a transparent background.

Two things are left out on purpose. A brand new phone has no Condition: that is
for refurbished ones, which add_refurbished_phones.py adds. And no stock is made up: a phone shows as sold out until
somebody enters a real IMEI.
"""
import base64
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from functools import cache
from io import BytesIO
from pathlib import Path

from PIL import Image
# Odoo limits Pillow to a few formats when it starts, and WebP is not one of
# them. Without this line the pictures cannot be opened inside Odoo.
from PIL import WebPImagePlugin  # noqa: F401

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
FOLDER = TOOLS_DIR / 'new_phones'


#: The sizes Odoo keeps of every product photo, besides the photo itself.
SIZES = (1024, 512, 256, 128)


def read_phones(folder):
    """The phones listed in a folder, with each picture as the path of its file."""
    phones = json.loads((folder / 'phones.json').read_text(encoding='utf-8'))
    for phone in phones:
        for colour in phone['colours']:
            colour['pictures'] = [folder / 'pictures' / name for name in colour['pictures']]
    return phones


@cache
def _picture(path):
    return base64.b64encode(path.read_bytes())


@cache
def _small(path):
    """The small copies of a picture as {size: WebP}, without the sizes it already fits in."""
    image = Image.open(BytesIO(base64.b64decode(_picture(path))))
    copies = {}
    for size in SIZES:
        if max(image.size) > size:
            small = image.copy()
            small.thumbnail((size, size), Image.Resampling.LANCZOS)
            out = BytesIO()
            small.save(out, 'WEBP', quality=88)
            copies[size] = base64.b64encode(out.getvalue())
    return copies


def _save_small(env, path):
    """Save the small copies of one picture where Odoo looks for them.

    Odoo never shrinks a WebP itself. In the back office the browser does it
    when a photo is uploaded, and Odoo then finds the copies through an
    attachment that holds the same picture. A script has no browser, and without
    this every card in the app would be sent the full-size photo.
    """
    Attachment = env['ir.attachment']
    original = Attachment.browse(Attachment.create_unique([{
        'name': path.name, 'datas': _picture(path), 'mimetype': 'image/webp'}])[0])
    have = set(Attachment.search([
        ('id', '!=', False), ('res_model', '=', 'ir.attachment'), ('res_id', '=', original.id)]).mapped('description'))
    Attachment.create([{
        'name': path.name, 'datas': data, 'mimetype': 'image/webp',
        'res_model': 'ir.attachment', 'res_id': original.id, 'description': f'resize: {size}',
    } for size, data in _small(path).items() if f'resize: {size}' not in have])


def small_photos(env, phone, apply):
    """Give a phone that is in the shop already its small photos."""
    template = env['product.template'].search([
        ('device_model_id.brand_id.name', '=ilike', phone['brand']),
        ('device_model_id.name', '=ilike', phone['model']), ('phone_type', '=', 'new')], limit=1)
    ours = {base64.b64decode(_picture(path)): path for c in phone['colours'] for path in c['pictures']}
    places = [(template, 'image_1920')] if template else []
    for variant in template.product_variant_ids:
        places.append((variant, 'image_variant_1920'))
        places += [(extra, 'image_1920') for extra in variant.product_variant_image_ids]
    done = 0
    for record, field in places:
        path = ours.get(base64.b64decode(record[field] or b''))
        if not path:
            continue
        done += 1
        if apply:
            _save_small(env, path)
            # The same photo again: saving it is what makes Odoo look for the copies.
            record[field] = _picture(path)
    env.flush_all()
    return f"{'SAVED' if apply else 'WOULD SAVE'} small photos for {done} of {len(places)} photos: " \
        f"{phone['brand']} {phone['model']}"


def _values(env, attribute, rows, apply):
    """The attribute values called ``rows`` = [(name, colour)], made when missing.

    Shared by every phone in the shop, so one that exists keeps its own colour.
    """
    Value = env['product.attribute.value']
    found = {value.name.strip().lower(): value for value in Value.search([('attribute_id', '=', attribute.id)])}
    result, new = Value, []
    for name, colour in rows:
        value = found.get(name.lower())
        if not value:
            new.append(name)
            if not apply:
                continue
            value = Value.create({'attribute_id': attribute.id, 'name': name, 'html_color': colour})
        result |= value
    return result, new


def add_phone(env, phone, apply):
    """Add one phone and return a line saying what happened.

    A refurbished one has ``conditions`` as well: {name: what it adds to the price}.
    """
    kind = 'refurbished' if phone.get('conditions') else 'new'
    label = f"{phone['brand']} {phone['model']}"
    model = env['icon.device.model'].search([
        ('brand_id.name', '=ilike', phone['brand']), ('name', '=ilike', phone['model'])], limit=1)
    if not model:
        return f'SKIPPED  {label}: there is no such model in Catalog'
    Template = env['product.template']
    # Archived ones count too: somebody took that phone off the shelf.
    if Template.with_context(active_test=False).search_count(
            [('device_model_id', '=', model.id), ('phone_type', '=', kind)], limit=1):
        return f'SKIPPED  {label}: already in the shop'

    storage = env.ref('icon_refurb.product_attribute_storage')
    colour = env.ref('icon_refurb.product_attribute_color')
    sizes, new_sizes = _values(env, storage, [(name, False) for name in phone['storage']], apply)
    colours, new_colours = _values(env, colour, [(c['name'], c['hex']) for c in phone['colours']], apply)
    base = min(phone['storage'].values())
    prices = ', '.join(f'{name} Rs {price:,.0f}' for name, price in phone['storage'].items())
    conditions = env['product.attribute.value']
    if kind == 'refurbished':
        condition = env.ref('icon_refurb.product_attribute_condition')
        conditions, _new = _values(env, condition, [(name, False) for name in phone['conditions']], apply)
        prices += ''.join(f', {name} +Rs {extra:,.0f}' for name, extra in phone['conditions'].items() if extra)
    count = len(phone['storage']) * len(phone['colours']) * len(phone.get('conditions') or [1])
    line = f"{label}: {count} variants; {prices}; " + \
        ', '.join(c['name'] for c in phone['colours'])
    if new_sizes or new_colours:
        line += f" (new choices: {', '.join(new_sizes + new_colours)})"
    if not apply:
        return f'WOULD ADD {line}'

    for picture in {name for c in phone['colours'] for name in c['pictures']}:
        _save_small(env, picture)
    template = Template.create({
        # "Motorola Moto G37 Power" is not what anybody calls it.
        'name': (phone['model'] if phone['model'].startswith('Moto ') else label)
        + (' (Refurbished)' if kind == 'refurbished' else ''),
        # The form does this when the type is chosen; a script has to do it itself.
        'public_categ_ids': [(4, env.ref('icon_refurb.public_category_refurbished').id)]
        if kind == 'refurbished' else [],
        'phone_type': kind, 'device_model_id': model.id,
        'type': 'consu', 'is_storable': True, 'tracking': 'serial',
        'sale_ok': True, 'purchase_ok': True, 'list_price': base,
        # No tax of its own: none is charged until the shop has a GSTIN, and
        # ops/setup_india_gst.py gives every phone the right one after that.
        'taxes_id': [(5, 0, 0)], 'supplier_taxes_id': [(5, 0, 0)],
        # The same phone is sold with more memory for more money.
        'description_ecommerce': f"<p>{phone['ram']} GB RAM.</p>" if phone.get('ram') else False,
        'image_1920': _picture(phone['colours'][0]['pictures'][0]),
        'is_published': True,
        'attribute_line_ids': [
            (0, 0, {'attribute_id': kinds.id, 'value_ids': [(6, 0, conditions.ids)]})
            for kinds in conditions.attribute_id
        ] + [
            (0, 0, {'attribute_id': storage.id, 'value_ids': [(6, 0, sizes.ids)]}),
            (0, 0, {'attribute_id': colour.id, 'value_ids': [(6, 0, colours.ids)]}),
        ],
    })
    for value in template.attribute_line_ids.product_template_value_ids:
        if value.attribute_id == storage:
            value.price_extra = phone['storage'][value.name] - base
        elif value.attribute_id != colour:
            value.price_extra = phone['conditions'][value.name]

    pictures = {c['name'].lower(): c['pictures'] for c in phone['colours']}
    for variant in template.product_variant_ids:
        name = variant.product_template_attribute_value_ids.filtered(lambda v: v.attribute_id == colour).name
        first, *others = pictures[name.lower()]
        variant.write({
            'image_variant_1920': _picture(first),
            'product_variant_image_ids': [
                (0, 0, {'name': f'{template.name} {name} {number}', 'sequence': number, 'image_1920': _picture(other)})
                for number, other in enumerate(others, start=2)],
        })
    return f'ADDED    {line}'


def add_phones(env, phones, apply, work=add_phone):
    if apply:
        # Side by side and before anything is saved: shrinking 127 pictures one
        # at a time takes longer than everything else together.
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(_small, [path for phone in phones for c in phone['colours'] for path in c['pictures']]))
    for phone in phones:
        print(work(env, phone, apply), flush=True)


def run(env, apply, small_photos_only=False):
    add_phones(env, read_phones(FOLDER), apply, small_photos if small_photos_only else add_phone)


if __name__ == '__main__':
    from _odoo_script import main
    main('Add brand new phones with their variants and pictures.',
         lambda env, apply, small_photos: run(env, apply, small_photos),
         {'--small-photos': 'only give the phones already added their small photos'})
