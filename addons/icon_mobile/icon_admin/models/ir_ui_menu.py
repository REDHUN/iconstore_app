"""Hide the applications a business administrator has no business in.

The iCON business administrator gets a dedicated workspace, not the whole Odoo
back office. The modules behind those applications stay installed and their
models stay in use -- iCON reads sale orders, purchase orders, stock quants and
invoices every day -- only their standalone application menus are taken out of
this one role's navigation.

``_load_menus_blacklist`` is Odoo's own hook for exactly this (``hr`` uses it to
hide the Employees menu). It filters per user at load time, so no standard menu
record is edited and no other user's navigation changes. The technical
administrator is explicitly exempt.
"""
from odoo import models

# Root menus a business administrator does not need. Business work that lives
# inside these applications is reached through the iCON Store menus instead:
# customer orders, returns, purchases and payments, stock movements and
# warehouses all have their own entry under iCON Store.
HIDDEN_APP_XMLIDS = (
    'mail.menu_root_discuss',
    'sale.sale_menu_root',
    'purchase.menu_purchase_root',
    'stock.menu_stock_root',
    'account.menu_finance',
    'repair.menu_repair_order',
    'website.menu_website_configuration',
    'spreadsheet_dashboard.spreadsheet_dashboard_menu_root',
    'utm.menu_link_tracker_root',
    'contacts.menu_contacts',
    # Apps is reachable by any employee in Odoo 19: the menu carries no group
    # and ir.module.module is readable, so only the install buttons are gated
    # on Settings. A business administrator has no reason to browse it, and
    # seeing a list of modules it cannot act on is misleading. Installing
    # anything still requires the system administrator regardless of menus.
    'base.menu_management',
)


class IrUiMenu(models.Model):
    _inherit = 'ir.ui.menu'

    def _load_menus_blacklist(self):
        blacklist = super()._load_menus_blacklist()
        user = self.env.user
        # The technical administrator keeps every application it has today.
        if user.has_group('base.group_system') or not user.has_group('icon_admin.group_icon_admin'):
            return blacklist
        for xmlid in HIDDEN_APP_XMLIDS:
            menu = self.env.ref(xmlid, raise_if_not_found=False)
            if menu:
                blacklist.append(menu.id)
        return blacklist
