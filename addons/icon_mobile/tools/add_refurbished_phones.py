r"""Add refurbished phones, with a variant for each condition, storage size and colour.

Print what would be added (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\add_refurbished_phones.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. A model that already has a refurbished phone in the shop
is left alone, so running it again is safe and never touches staff's own work.
Run ``add_specifications.py`` after it: "Price When New", and with it the saving
shown in the app, comes from the launch price filled in there.

The phones are in ``refurbished_phones/phones.json``. ``prices`` is what Cashify
asked for the same phone on 27 December 2026, sale discount included, and
``source`` is the page. Its "Superb" is our Excellent. Refurbished prices fall
every few months, so look at them again now and then.

Odoo adds one amount for the condition and one for the storage, while Cashify
prices every combination by itself. The amounts that come closest are worked out
here, and the largest difference is printed.

No stock is made up: a phone shows as sold out until somebody enters a real
unit, with its IMEI, condition and quality check.
"""
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
FOLDER = TOOLS_DIR / 'refurbished_phones'


def _steps(prices):
    """{size: {condition: price}} as ({size: price in the first condition}, {condition: extra}, largest difference)."""
    sizes, conditions = list(prices), list(next(iter(prices.values())))
    first = conditions[0]

    def mean(numbers):
        # In whole hundreds, so that a price ending in 99 still does.
        return round(sum(numbers) / len(numbers) / 100) * 100

    extra = {name: mean([prices[size][name] - prices[size][first] for size in sizes]) for name in conditions}
    ending = prices[sizes[0]][first] % 100
    storage = {
        size: mean([prices[size][name] - extra[name] - ending for name in conditions]) + ending for size in sizes}
    worst = max(abs(storage[size] + extra[name] - prices[size][name]) for size in sizes for name in conditions)
    return storage, extra, worst


def run(env, apply):
    from add_new_phones import add_phones, read_phones
    phones = read_phones(FOLDER)
    for phone in phones:
        phone['storage'], phone['conditions'], phone['worst'] = _steps(phone['prices'])
    add_phones(env, phones, apply)
    print('\nLargest difference from the price at the source: ' + ', '.join(
        f"{phone['model']} Rs {phone['worst']:,.0f}" for phone in phones))


if __name__ == '__main__':
    from _odoo_script import main
    main('Add refurbished phones with their variants and pictures.', run)
