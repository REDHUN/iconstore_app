{
    'name': 'iCON Store - Refurbished Phones Shop',
    'version': '19.0.1.6.1',
    'summary': 'Sell certified refurbished phones online: grades, IMEI tracking, QC checklist, warranty',
    'description': """
Refurbished phones e-commerce for the iCON store
================================================
* Refurbished flag on products, linked to the device catalog (specs shown on the shop)
* Condition grades (Fair / Good / Excellent), storage and colour as product attributes
* Warranty months and "save X% vs new" pricing on shop tiles and the product page
* IMEI tracking per unit (serial numbers) with grade, battery health and a QC checklist
* Landing page /buy-refurbished-phones with brand filters and featured phones
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['icon_base', 'website_sale_stock', 'stock'],
    'data': [
        'security/ir.model.access.csv',
        'data/icon_refurb_data.xml',
        'views/product_template_views.xml',
        'views/stock_lot_views.xml',
        'views/stock_quant_views.xml',
        'views/icon_refurb_menus.xml',
        'views/website_refurb_templates.xml',
    ],
    'demo': [
        'demo/icon_refurb_demo.xml',
    ],
    'installable': True,
}
