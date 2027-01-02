{
    'name': 'iCON Store - Mobile API',
    'version': '19.0.1.13.0',
    'summary': 'JSON REST API for the iCON customer and staff mobile apps (Flutter)',
    'description': """
REST API used by the iCON Flutter apps
======================================
Customer app: login with Google (Firebase) or a code by SMS, catalog, sell-phone quote and pickup booking, repair booking,
refurbished shop with cart / checkout (Razorpay paid inside the app, or cash on delivery),
order / request tracking, in-app notifications, push tokens.

Marketplace: customers post phone ads (photos, price, condition, city); buyers save ads, chat with the
seller in the app, or contact them by call or WhatsApp. Ads carry real coordinates from a Google
Places picker, so the feed is filtered by distance from where the buyer is. Staff can mark an ad
"iCON inspected".
The other customers get a message about a new ad. Ads go live immediately; staff can hide reported ads and close a chat that is being misused.

Sold-out phones: a customer can ask to be told when a variant is back, and gets one message.

Staff app: login, my pickups and repair jobs, inspection with re-pricing, buy device,
payout, repair status updates.

All responses: {"ok": true, "data": ...} or {"ok": false, "error": {"code": ..., "message": ...}}.
Authentication: "Authorization: Bearer <token>".
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['icon_buyback', 'icon_repair', 'icon_refurb', 'website_sale', 'stock_delivery', 'portal', 'payment_razorpay'],
    'external_dependencies': {'python': ['requests', 'cryptography']},
    'data': [
        'security/ir.model.access.csv',
        'security/ir_rules.xml',
        'data/ir_config_parameter_data.xml',
        'data/icon_geo_data.xml',
        'data/icon_payment_data.xml',
        'data/icon_store_content_data.xml',
        'data/icon_stock_alert_data.xml',
        'data/icon_marketplace_data.xml',
        'views/icon_mobile_views.xml',
        'views/res_users_views.xml',
        'views/icon_marketplace_views.xml',
        'views/icon_marketplace_chat_views.xml',
        'views/icon_store_content_views.xml',
        'views/icon_stock_alert_views.xml',
    ],
    'installable': True,
}
