r"""Put made-up ads in the Marketplace, to try the app, and take them out again.

Ads come from customers, so a new shop has none and the page is empty. Print
what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_test_ads.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. Running it again adds only what is missing.

BEFORE THE SHOP OPENS run it with ``--remove --apply``. It takes out the ads of
the sellers made here, with every chat and heart on them, and those sellers.

What keeps them from being taken for real ones:

* The seller is called "Test Seller", and the text says it is not for sale.
* The phone number is all zeros. No number with a real beginning is safe: it may
  be somebody's.
* None is marked "iCON inspected", because nobody inspected anything.

The price is halfway between what the shop pays for that phone
(``exchange_prices.json``) and what it asks for it refurbished
(``refurbished_phones``). The photos are the ones of those phones.
"""
import base64
import datetime
import json
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

#: Internal reference of the sellers made here, and how they are found again.
REFERENCE = 'ICON-TEST-SELLER-'
SELLERS = 4
PHONE = '0000000000'
NOTE = 'This is a test ad to try the app. The phone is not for sale.'

#: The middle of each town. The first five are within 25 km of Alappuzha, which
#: is how far the app looks unless told otherwise.
PLACES = {
    'Alappuzha': (9.4981, 76.3388),
    'Punnapra': (9.4358, 76.3480),
    'Ambalappuzha': (9.3830, 76.3690),
    'Mararikulam': (9.6000, 76.3200),
    'Cherthala': (9.6840, 76.3360),
    'Kochi': (9.9312, 76.2673),
    'Thiruvananthapuram': (8.5241, 76.9366),
}

#: brand, model, storage, colour, condition, grade the price is looked up for,
#: age, bill, box, town.
ADS = [
    ('Apple', 'iPhone 13', '128 GB', 'Midnight', 'good', 'Good', '2 to 3 years', True, True, 'Alappuzha'),
    ('Samsung', 'Galaxy S23', '128 GB', 'Green', 'like_new', 'Excellent', '1 to 2 years', True, True, 'Punnapra'),
    ('Apple', 'iPhone 15', '128 GB', 'Pink', 'like_new', 'Excellent', '1 to 2 years', True, True, 'Cherthala'),
    ('Apple', 'iPhone 12', '64 GB', 'Blue', 'fair', 'Fair', 'More than 3 years', False, False, 'Ambalappuzha'),
    ('Apple', 'iPhone 14 Pro', '256 GB', 'Deep Purple', 'good', 'Good', '2 to 3 years', True, False, 'Alappuzha'),
    ('Samsung', 'Galaxy S23 Ultra', '256 GB', 'Phantom Black', 'good', 'Good', '2 to 3 years', False, True, 'Mararikulam'),
    ('Apple', 'iPhone 16', '128 GB', 'Ultramarine', 'like_new', 'Excellent', 'Less than 1 year', True, True, 'Alappuzha'),
    ('Apple', 'iPhone 13 Pro', '128 GB', 'Sierra Blue', 'good', 'Good', 'More than 3 years', False, True, 'Punnapra'),
    ('Apple', 'iPhone 14', '128 GB', 'Yellow', 'fair', 'Fair', '2 to 3 years', True, False, 'Cherthala'),
    ('Apple', 'iPhone 15 Pro', '256 GB', 'Natural Titanium', 'like_new', 'Excellent', '1 to 2 years', True, True, 'Mararikulam'),
    ('Samsung', 'Galaxy S23', '256 GB', 'Lavender', 'fair', 'Fair', '2 to 3 years', False, False, 'Alappuzha'),
    ('Apple', 'iPhone 16 Pro', '256 GB', 'Desert Titanium', 'like_new', 'Excellent', 'Less than 1 year', True, True, 'Ambalappuzha'),
    ('Apple', 'iPhone 12', '128 GB', 'Red', 'good', 'Good', 'More than 3 years', False, True, 'Kochi'),
    ('Apple', 'iPhone 15', '256 GB', 'Blue', 'good', 'Good', '1 to 2 years', True, False, 'Kochi'),
    ('Samsung', 'Galaxy S23 Ultra', '256 GB', 'Green', 'like_new', 'Excellent', '2 to 3 years', True, True, 'Kochi'),
    ('Apple', 'iPhone 13', '256 GB', 'Starlight', 'good', 'Good', '2 to 3 years', True, True, 'Thiruvananthapuram'),
]


def _sellers(env):
    return env['res.partner'].with_context(active_test=False).search([('ref', '=like', REFERENCE + '%')], order='ref')


def _ads_of(env, sellers):
    return env['icon.marketplace.listing'].search([('partner_id', 'in', sellers.ids)])


def _prices():
    """{(brand, model, storage): what the shop pays}, and the phones it sells refurbished."""
    pays = {(row['brand'], row['model'], row['storage']): row['price']
            for row in json.loads((TOOLS_DIR / 'exchange_prices.json').read_text(encoding='utf-8'))}
    sells = json.loads((TOOLS_DIR / 'refurbished_phones' / 'phones.json').read_text(encoding='utf-8'))
    return pays, {(phone['brand'], phone['model']): phone for phone in sells}


def remove(env, apply, echo=print):
    sellers = _sellers(env)
    ads = _ads_of(env, sellers)
    echo(f"{'Removed' if apply else 'Would remove'} {len(ads)} test ads of {len(sellers)} test sellers, "
         f'with {len(ads.thread_ids)} chats')
    if apply:
        ads.unlink()
        sellers.unlink()


def run(env, apply=False, take_out=False, echo=print):
    if take_out:
        return remove(env, apply, echo)
    pays, sells = _prices()
    there = set(_ads_of(env, _sellers(env)).mapped('name'))
    now = datetime.datetime.now().replace(microsecond=0)
    rows = []
    for number, (brand, model, storage, colour, condition, grade, age, bill, box, town) in enumerate(ADS):
        phone = sells[brand, model]
        title = f'{model}, {storage}, {colour}'
        price = round((pays[brand, model, storage] + phone['prices'][storage][grade]) / 2 / 500) * 500
        if title in there:
            echo(f'THERE     {title}')
            continue
        device = env['icon.device.model'].search(
            [('brand_id.name', '=ilike', brand), ('name', '=ilike', model)], limit=1)
        if not device:
            echo(f'SKIPPED   {title}: there is no such model in Catalog')
            continue
        echo(f"{'ADDED' if apply else 'WOULD ADD':<9} {title}: Rs {price:,}, {condition}, {town}")
        picture = next(c for c in phone['colours'] if c['name'] == colour)['pictures'][0]
        lat, lng = PLACES[town]
        rows.append({
            'seller': number % SELLERS + 1, 'picture': TOOLS_DIR / 'refurbished_phones' / 'pictures' / picture,
            'name': title, 'brand_id': device.brand_id.id, 'model_id': device.id, 'storage': storage,
            'condition': condition, 'age': age, 'has_bill': bill, 'has_box': box, 'price': price,
            'description': NOTE, 'city': town, 'place_label': f'{town}, Kerala, India',
            # Not all in one spot, or on the map one would cover the others.
            'latitude': lat + number % 4 * 0.004, 'longitude': lng + number % 3 * 0.004,
            'phone': PHONE, 'whatsapp': False,
            # The first is the newest. Under 14 days, when an ad asks to be renewed.
            'published_at': now - datetime.timedelta(hours=7 + 15 * number),
        })
    echo(f"{'Added' if apply else 'Would add'} {len(rows)} test ads")
    if not apply or not rows:
        return
    sellers = {seller.ref: seller for seller in _sellers(env)}
    for row in rows:
        number, picture = row.pop('seller'), row.pop('picture')
        ref = f'{REFERENCE}{number}'
        if ref not in sellers:
            sellers[ref] = env['res.partner'].create({'name': f'Test Seller {number}', 'ref': ref})
        row['partner_id'] = sellers[ref].id
        row['image_ids'] = [(0, 0, {'image_1920': base64.b64encode(picture.read_bytes())})]
    env['icon.marketplace.listing'].create(rows)


if __name__ == '__main__':
    from _odoo_script import main
    main('Add made-up ads to try the Marketplace, or remove them.',
         lambda env, apply, remove: run(env, apply, remove),
         {'--remove': 'take out the ads and sellers this tool added'})
