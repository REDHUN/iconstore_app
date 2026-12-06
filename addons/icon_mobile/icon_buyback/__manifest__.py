{
    'name': 'iCON Store - Sell Your Phone (Buyback)',
    'version': '19.0.1.0.0',
    'summary': 'Instant quote, doorstep pickup, inspection and payout for used phones',
    'description': """
Sell-your-phone flow for the iCON store
=======================================
* Configurable condition questionnaire (single / multiple choice) with % or fixed deductions
* Instant quote computed from the variant's max buyback price
* Website flow: brand -> model -> variant -> condition -> quote -> pickup booking
* Backend workflow: Scheduled -> Inspected -> Purchased -> Paid, agent assignment
* Inspection re-evaluation with final price, IMEI capture
* Purchase order + serial-tracked "used device" product for inventory
* UPI / bank / cash payout details
* Customer portal: track sell requests
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['icon_base', 'purchase_stock', 'portal', 'website'],
    'data': [
        'security/icon_buyback_security.xml',
        'security/ir.model.access.csv',
        'data/ir_sequence_data.xml',
        'data/icon_buyback_question_data.xml',
        'data/mail_template_data.xml',
        'views/icon_buyback_question_views.xml',
        'views/icon_buyback_order_views.xml',
        'views/icon_buyback_menus.xml',
        'views/website_buyback_templates.xml',
        'views/portal_templates.xml',
    ],
    'installable': True,
}
