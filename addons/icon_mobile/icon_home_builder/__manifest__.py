{
    'name': 'iCON Store - Dynamic Home Page Builder',
    'version': '19.0.1.0.0',
    'summary': 'Server-driven home page builder, dynamic product collections, campaigns, media library, versioning & mobile API',
    'description': """
iCON Store Dynamic Home Page Builder
====================================
Lets store administrators design, preview, publish, version and roll back
the customer mobile app home page directly from Odoo without releasing a new app update.
    """,
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': [
        'icon_base',
        'icon_refurb',
        'icon_mobile_api',
        'icon_admin',
        'sale_management',
    ],
    'data': [
        'security/ir.model.access.csv',
        'security/icon_home_builder_security.xml',
        'views/icon_home_media_views.xml',
        'views/icon_home_banner_views.xml',
        'views/icon_home_campaign_views.xml',
        'views/icon_home_collection_views.xml',
        'views/icon_home_section_views.xml',
        'views/icon_home_layout_views.xml',
        'views/icon_home_builder_menus.xml',
        'data/icon_home_builder_data.xml',
    ],
    'assets': {
        'web.assets_backend': [
            'icon_home_builder/static/src/preview/home_preview.scss',
            'icon_home_builder/static/src/preview/home_preview.js',
            'icon_home_builder/static/src/preview/home_preview.xml',
        ],
    },
    'installable': True,
    'application': False,
}
