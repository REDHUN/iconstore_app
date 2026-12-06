{
    'name': 'iCON Store - Phone Repair',
    'version': '19.0.1.0.0',
    'summary': 'Online repair booking with fixed prices per model and issue, technicians and warranty',
    'description': """
Phone repair for the iCON store
===============================
* Repair issues (screen, battery, camera, ...) with a price list per device model
* Website flow: brand -> model -> issues -> service mode, slot & address -> booking
* Doorstep, store visit or pickup &amp; drop service modes
* Booking workflow: Booked -> Confirmed -> Repairing -> Ready -> Delivered
* Technician assignment, IMEI, warranty end date
* One click quotation (sale order) and link to the standard Repair order (spare parts)
* Customer portal: track repairs
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['icon_base', 'repair', 'sale_management', 'portal', 'website'],
    'data': [
        'security/icon_repair_security.xml',
        'security/ir.model.access.csv',
        'data/icon_repair_data.xml',
        'data/mail_template_data.xml',
        'views/icon_repair_issue_views.xml',
        'views/icon_repair_booking_views.xml',
        'views/icon_device_model_views.xml',
        'views/icon_repair_menus.xml',
        'views/website_repair_templates.xml',
        'views/portal_templates.xml',
    ],
    'demo': [
        'demo/icon_repair_demo.xml',
    ],
    'installable': True,
}
