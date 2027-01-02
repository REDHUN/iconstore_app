"""When the administrator gets an e-mail. What customers do counts, not what staff enter."""
from odoo import _, api, models

FROM_CUSTOMERS = ('website', 'app')


class SaleOrder(models.Model):
    _inherit = 'sale.order'

    def action_confirm(self):
        # An order that is paid online is confirmed once the money is in, so an
        # abandoned payment sends nothing.
        waiting = self.filtered(lambda order: order.state in ('draft', 'sent'))
        result = super().action_confirm()
        for order in waiting.sudo():
            if order.state == 'sale' and (order.website_id or order._icon_is_app_order()):
                self.env['icon.admin.email']._tell_admin('order', order, _(
                    'New order %(name)s - %(total)s', name=order.name,
                    total=order.currency_id.format(order.amount_total)))
        return result

    def _icon_flag_for_staff(self, reason):
        new = self.sudo().filtered(lambda order: order.icon_needs_attention != reason)
        result = super()._icon_flag_for_staff(reason)
        for order in new:
            self.env['icon.admin.email']._tell_admin(
                'attention', order, _('Order %s needs attention', order.name), note=reason)
        return result


class IconBuybackOrder(models.Model):
    _inherit = 'icon.buyback.order'

    @api.model_create_multi
    def create(self, vals_list):
        orders = super().create(vals_list)
        for order in orders.sudo():
            # A trade-in is in the e-mail about the order it belongs to.
            if order.source in FROM_CUSTOMERS and not order.exchange_sale_order_id:
                self.env['icon.admin.email']._tell_admin('sell', order, _(
                    'New sell request %(name)s - %(device)s', name=order.name, device=order.variant_id.display_name))
        return orders

    def action_cancel(self):
        open_before = self.filtered(lambda order: order.state != 'cancel')
        result = super().action_cancel()
        if self.env.user.share:
            for order in open_before.sudo():
                self.env['icon.admin.email']._tell_admin(
                    'cancelled', order, _('Sell request %s was cancelled by the customer', order.name))
        return result


class IconRepairBooking(models.Model):
    _inherit = 'icon.repair.booking'

    @api.model_create_multi
    def create(self, vals_list):
        bookings = super().create(vals_list)
        for booking in bookings.sudo():
            if booking.source in FROM_CUSTOMERS:
                self.env['icon.admin.email']._tell_admin('repair', booking, _(
                    'New repair %(name)s - %(device)s', name=booking.name, device=booking.model_id.display_name))
        return bookings

    def action_cancel(self):
        open_before = self.filtered(lambda booking: booking.state != 'cancel')
        result = super().action_cancel()
        if self.env.user.share:
            for booking in open_before.sudo():
                self.env['icon.admin.email']._tell_admin(
                    'cancelled', booking, _('Repair %s was cancelled by the customer', booking.name))
        return result


class IconMarketplaceListing(models.Model):
    _inherit = 'icon.marketplace.listing'

    def write(self, vals):
        before = {ad: (ad.report_count, ad.state) for ad in self.sudo()} if {'report_count', 'state'} & set(vals) else {}
        result = super().write(vals)
        for ad, (reports, state) in before.items():
            # The first report, and the one that takes the ad offline. One per
            # report would let a single customer fill the mailbox.
            if not reports and ad.report_count:
                subject = _('Ad reported: %s', ad.name)
            elif ad.state == 'hidden' != state and ad.report_count and self.env.user.share:
                subject = _('Ad hidden after %(count)s reports: %(name)s', count=ad.report_count, name=ad.name)
            else:
                continue
            self.env['icon.admin.email']._tell_admin('ad_reported', ad, subject)
        return result
