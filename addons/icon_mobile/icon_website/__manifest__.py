{
    'name': 'iCON Store - Website',
    'version': '19.0.1.3.0',
    'summary': 'iCON homepage, navigation, store locator and branding',
    'description': """
Website layer of the iCON store
===============================
* Homepage: Sell / Buy Refurbished / Repair entry points, quote search, top brands, deals,
  repair services, how it works, trust badges, store teaser and app download banner
* Main menu: Sell Phone, Buy Refurbished, Repair, Stores
* Store locator page (/stores)
* Privacy policy, terms of use and how to delete an account
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['icon_base', 'icon_buyback', 'icon_repair', 'icon_refurb', 'website_sale'],
    'data': [
        'data/website_data.xml',
        'views/homepage_templates.xml',
        'views/store_templates.xml',
        'views/marketplace_templates.xml',
        'views/legal_templates.xml',
        'data/website_legal_pages.xml',
    ],
    'assets': {
        'web.assets_frontend': [
            'icon_website/static/src/scss/icon_website.scss',
            'icon_website/static/src/scss/icon_revibe_style.scss',
        ],
    },
    'installable': True,
}
