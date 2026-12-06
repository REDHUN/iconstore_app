{
    'name': 'iCON Store - Base',
    'version': '19.0.1.0.0',
    'summary': 'Device catalog (brands, models, variants), stores and security for the iCON mobile store',
    'description': """
iCON Store base module
======================
Shared foundation for the iCON re-commerce platform (sell used phones, buy refurbished phones,
repair phones):

* Device catalog: brands, models (with specs) and RAM/storage variants
* Physical stores (store locator)
* iCON security groups and main menu
* Shared frontend styles used by the iCON website pages
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['base', 'mail', 'website'],
    'data': [
        'security/icon_security.xml',
        'security/ir.model.access.csv',
        'data/icon_device_brand_data.xml',
        'views/icon_device_brand_views.xml',
        'views/icon_device_model_views.xml',
        'views/icon_device_variant_views.xml',
        'views/icon_store_views.xml',
        'views/icon_templates.xml',
        'views/icon_menus.xml',
    ],
    'demo': [
        'demo/icon_device_demo.xml',
        'demo/icon_store_demo.xml',
    ],
    'assets': {
        'web.assets_frontend': [
            'icon_base/static/src/scss/icon_frontend.scss',
        ],
    },
    'application': True,
    'installable': True,
}
