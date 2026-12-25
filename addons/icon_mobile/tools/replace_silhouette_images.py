r"""Give the blank black phones in Exchange a real photo.

``load_real_catalog.py`` put a front-only picture, a dark screen and nothing
else, on 14 phones, and ``import_gsmarena_catalog.py`` only fills phones that
have no picture at all, so the photos it brought were never used for them.

A picture is replaced only while it is still that dark one. Odoo re-encodes what
is uploaded, so the pixels are compared and not the files. A photo that staff
uploaded is never touched, and no other field is written. The other 17 pictures
in ``phone_images`` are real photos and stay.

Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\replace_silhouette_images.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. It can be run again: a phone already done is skipped.

It also lists the variants whose exchange price is still the sample price from
``real_catalog_data.py``. It never changes a price.
"""
import base64
import io
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

#: The pictures in ``phone_images`` that show nothing but a dark front.
DARK_PICTURES = (
    'iphone_16_pro_max', 'iphone_16', 'iphone_15_pro_max', 'iphone_15_pro', 'iphone_15', 'iphone_14_pro_max',
    'iphone_14_pro', 'iphone_14', 'iphone_13_pro', 'iphone_13', 'iphone_12', 'iphone_11', 'iphone_se_2022',
    'pixel_7a',
)

#: Largest average difference per colour, out of 255, between two copies of one
#: picture. Re-encoding moves a pixel by a step or two; two different photos of
#: a phone are tens apart.
SAME_PICTURE = 3.0


def _pixels(data):
    from PIL import Image
    with Image.open(io.BytesIO(data)) as image:
        rgba = image.convert('RGBA')
    # On white, because what a fully transparent pixel is "really" coloured is
    # arbitrary and changes when a picture is re-encoded.
    return Image.alpha_composite(Image.new('RGBA', rgba.size, 'white'), rgba).convert('RGB')


def difference(first, second):
    """Average difference between two pictures, or None if they cannot be the same one."""
    from PIL import ImageChops, ImageStat
    try:
        first, second = _pixels(first), _pixels(second)
    except Exception:
        # Not readable here (an SVG, a damaged file), so not one of ours.
        return None
    # Odoo shrinks an upload to 1920. The shape stays the same.
    if abs(first.width * second.height - second.width * first.height) > max(first.width, second.width) * 2:
        return None
    if first.size != second.size:
        first = first.resize(second.size)
    return sum(ImageStat.Stat(ImageChops.difference(first, second)).mean) / 3


def _photo(record):
    try:
        value = record.with_context(bin_size=False).image_1920
    except OSError:
        return None
    return base64.b64decode(value) if value else None


def _is_dark(record, dark):
    photo = _photo(record)
    if not photo:
        return False
    apart = difference(dark, photo)
    return apart is not None and apart <= SAME_PICTURE


def _name(text):
    return ' '.join((text or '').split()).casefold()


def _load():
    from real_catalog_data import PHONES
    credits = json.loads((TOOLS_DIR / 'phone_images' / 'credits.json').read_text(encoding='utf-8'))
    catalogue = {}
    for row in json.loads((TOOLS_DIR / 'gsmarena_catalog.json').read_text(encoding='utf-8'))['models']:
        catalogue.setdefault((_name(row['brand']), _name(row['model'])), row)
    return PHONES, credits, catalogue


def replace_pictures(env, apply=False, echo=print):
    """Replace the dark pictures. Returns what was, or would be, changed and what was not."""
    phones, credits, catalogue = _load()
    by_key = {phone[0]: phone for phone in phones}
    Model = env['icon.device.model'].with_context(active_test=False)
    Product = env['product.template'].with_context(active_test=False)
    changed, no_photo, not_found = [], [], []

    echo('\nPICTURES')
    for key in credits:
        _key, brand, name = by_key[key][:3]
        row = catalogue.get((_name(brand), _name(name)))
        source = TOOLS_DIR / 'catalog_images' / row['image_file'] if row and row.get('image_file') else None
        if not source or not source.exists():
            no_photo.append(key)
            source = None
        if key not in DARK_PICTURES:
            continue
        model = Model.search([('brand_id.name', '=ilike', brand), ('name', '=ilike', name)], limit=1)
        if not model:
            not_found.append(key)
            echo(f'  {brand} {name}: this phone is not in the database')
            continue
        dark = (TOOLS_DIR / 'phone_images' / credits[key]['file']).read_bytes()
        products = Product.search([('device_model_id', '=', model.id)], order='id')
        # Products first. Saving one copies its picture to the device model.
        targets = [record for record in (*products, model) if _is_dark(record, dark)]
        if not targets:
            echo(f'  {brand} {name}: already has another picture, left alone')
            continue
        if not source:
            echo(f'  {brand} {name}: still dark, and no exact match to replace it with')
            continue
        for record in targets:
            kind = 'exchange list' if record._name == 'icon.device.model' else 'store product'
            echo(f'  {brand} {name}: {kind} {record.id} "{record.display_name}"  <-  {source.name}')
            changed.append((record._name, record.id))
        if apply:
            kept = None if model in targets else model.image_1920
            picture = base64.b64encode(source.read_bytes())
            for record in targets:
                record.image_1920 = picture
            if kept and model.image_1920 != kept:
                # Staff had given the model its own photo, and saving the
                # product has just copied over it.
                model.image_1920 = kept

    echo(f'\n  {len(changed)} picture(s) ' + ('replaced.' if apply else 'would be replaced.'))
    if no_photo:
        echo('  No exact match in gsmarena_catalog.json, so nothing was guessed:')
        for key in no_photo:
            brand, name = by_key[key][1:3]
            echo(f'    {brand} {name}' + ('' if key in DARK_PICTURES else '  (its picture is a real photo and stays)'))
    return {'changed': changed, 'no_photo': no_photo, 'not_found': not_found}


def sample_prices(env, echo=print):
    """List the variants still carrying the illustrative exchange price. Changes nothing."""
    phones, _credits, _catalogue = _load()
    Variant = env['icon.device.variant'].with_context(active_test=False)
    found = []
    echo('\nEXCHANGE PRICES STILL EQUAL TO THE SAMPLE')
    for _key, brand, name, *_rest in phones:
        for ram, storage, price in _rest[4]:
            variant = Variant.search([
                ('model_id.brand_id.name', '=ilike', brand), ('model_id.name', '=ilike', name),
                ('ram', '=', ram), ('storage', '=', storage)], limit=1)
            if variant and variant.buyback_base_price == price:
                found.append(variant.id)
                echo(f'  {brand} {name}, {ram} / {storage}: ₹{price:,.0f}')
    echo(f'\n  {len(found)} variant(s). Confirm or change these before the new exchange screen goes live. '
         'This script does not change prices.')
    return found


def run(env, apply=False, echo=print):
    result = replace_pictures(env, apply, echo)
    result['sample_prices'] = sample_prices(env, echo)
    return result


if __name__ == '__main__':
    from _odoo_script import main
    main(__doc__.splitlines()[0], run)
