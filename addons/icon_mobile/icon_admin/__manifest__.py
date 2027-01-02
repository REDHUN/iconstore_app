{
    'name': 'iCON Store - Administration',
    'version': '19.0.1.5.0',
    'summary': 'Business administration workspace for the iCON Store: dashboard, sidebar navigation, roles and reports',
    'description': """
iCON Store administration
=========================
Turns the native Odoo back office into a dedicated iCON Store business management
workspace. It adds no new business models: every screen reads the records the
existing iCON modules already own.

* **iCON Business Administrator** role, separate from the technical system
  administrator. It can run the business (buyback, repairs, store, marketplace,
  inventory, catalog, customers, staff, app content, reports) and cannot reach
  Apps, Settings, the developer tools or the security groups.
* **Sidebar navigation** for the iCON workspace, with expandable groups, active
  highlighting, a collapsed mode and permission-based visibility. Native Odoo
  actions, breadcrumbs and browser history keep working.
* **Dashboard** computed from the live database with grouped ORM aggregation:
  counts per real business state, trends, pending actions, and date/store
  filters. Every figure links to the matching filtered Odoo view.
* **Improved administration views** for sell requests, repairs, refurbished
  stock, device units, the marketplace, the catalog and the app content.
* **E-mail notifications** to the administrator, and only to the administrator, through
  Brevo: new orders, sell requests, repairs, cancellations and what needs attention.
* **Business reports** as native pivot, graph and list views over existing data.
* Unrelated Odoo applications are hidden from the business administrator only,
  through the supported menu blacklist hook. No standard menu is changed and no
  other user is affected.
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': [
        'icon_base',
        'icon_buyback',
        'icon_repair',
        'icon_refurb',
        'icon_mobile_api',
        'sale_management',
        'purchase',
        'stock',
    ],
    'external_dependencies': {'python': ['requests']},
    'data': [
        'security/icon_admin_security.xml',
        'security/ir.model.access.csv',
        'data/icon_admin_email_data.xml',
        'views/icon_admin_dashboard_views.xml',
        'views/icon_buyback_order_views.xml',
        'views/icon_repair_booking_views.xml',
        'views/icon_refurb_views.xml',
        'views/icon_marketplace_views.xml',
        'views/icon_catalog_views.xml',
        'views/icon_people_views.xml',
        'views/icon_app_views.xml',
        'views/icon_inventory_views.xml',
        'views/icon_order_views.xml',
        'views/icon_report_views.xml',
        'views/icon_admin_email_views.xml',
        'views/icon_admin_menus.xml',
    ],
    'assets': {
        'web.assets_backend': [
            'icon_admin/static/src/scss/icon_admin_variables.scss',
            'icon_admin/static/src/scss/icon_admin.scss',
            'icon_admin/static/src/sidebar/*.scss',
            'icon_admin/static/src/sidebar/*.js',
            'icon_admin/static/src/sidebar/*.xml',
            'icon_admin/static/src/dashboard/*.scss',
            'icon_admin/static/src/dashboard/*.js',
            'icon_admin/static/src/dashboard/*.xml',
        ],
        'web.assets_tests': [
            'icon_admin/static/tests/tours/**/*',
        ],
    },
    'application': False,
    'installable': True,
}
