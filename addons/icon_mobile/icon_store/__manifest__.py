{
    'name': 'iCON Mobile Store (All-in-one)',
    'version': '19.0.1.0.0',
    'summary': 'Installs the complete iCON platform: sell used phones, buy refurbished, repair, website, India GST and Razorpay',
    'description': """
iCON Mobile Store
=================
Meta module that installs the full iCON re-commerce platform on Odoo 19 Community:

* icon_base     - device catalog, stores, security
* icon_buyback  - sell your phone (instant quote, pickup, inspection, payout)
* icon_repair   - repair booking with price list, technicians and warranty
* icon_refurb   - refurbished phones e-commerce with IMEI and QC
* icon_website  - homepage, menus, store locator
* l10n_in       - Indian accounting and GST
* payment_razorpay - UPI, cards, net banking and EMI through Razorpay
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': [
        'icon_base',
        'icon_buyback',
        'icon_repair',
        'icon_refurb',
        'icon_website',
        'l10n_in',
        'payment_razorpay',
    ],
    'application': True,
    'installable': True,
}
