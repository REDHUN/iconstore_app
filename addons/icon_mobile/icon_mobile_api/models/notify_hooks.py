from odoo import models

BUYBACK_MESSAGES = {
    'scheduled': ('Pickup scheduled', 'Your pickup for {device} is scheduled. Our agent will call you before arriving.'),
    'inspected': ('Device inspected', 'Final price for {device}: {price}.'),
    'purchased': ('Device collected', 'We have collected your {device}. Payment is on its way.'),
    'paid': ('Payment sent', '{price} has been paid for your {device}. Thank you for choosing iCON!'),
    'cancel': ('Sell request cancelled', 'Your sell request {name} was cancelled.'),
}
REPAIR_MESSAGES = {
    'confirmed': ('Repair confirmed', 'Your {device} repair is confirmed.'),
    'in_progress': ('Repair started', 'Our technician has started repairing your {device}.'),
    'ready': ('Repair ready', 'Your {device} is repaired and ready.'),
    'done': ('Repair delivered', 'Your {device} has been delivered. Warranty is active.'),
    'cancel': ('Repair cancelled', 'Your repair booking {name} was cancelled.'),
}


class IconBuybackOrder(models.Model):
    _inherit = 'icon.buyback.order'

    def write(self, vals):
        old_states = {o.id: o.state for o in self}
        old_agents = {o.id: o.agent_id for o in self}
        res = super().write(vals)
        Notification = self.env['icon.mobile.notification']
        for order in self:
            if 'state' in vals and old_states.get(order.id) != order.state and order.state in BUYBACK_MESSAGES:
                title, body = BUYBACK_MESSAGES[order.state]
                Notification.notify(order.partner_id, title, body.format(
                    device=order.variant_id.display_name, name=order.name,
                    price=order._fmt(order.final_price or order.quoted_price)), order)
            if 'agent_id' in vals and order.agent_id and order.agent_id != old_agents.get(order.id):
                Notification.notify(order.agent_id.partner_id, 'New pickup assigned',
                                    f'{order.name}: {order.variant_id.display_name}, {order.city or ""}', order)
        return res


class IconRepairBooking(models.Model):
    _inherit = 'icon.repair.booking'

    def write(self, vals):
        old_states = {b.id: b.state for b in self}
        old_techs = {b.id: b.technician_id for b in self}
        res = super().write(vals)
        Notification = self.env['icon.mobile.notification']
        for booking in self:
            if 'state' in vals and old_states.get(booking.id) != booking.state and booking.state in REPAIR_MESSAGES:
                title, body = REPAIR_MESSAGES[booking.state]
                Notification.notify(booking.partner_id, title, body.format(
                    device=booking.model_id.display_name, name=booking.name), booking)
            if 'technician_id' in vals and booking.technician_id and booking.technician_id != old_techs.get(booking.id):
                Notification.notify(booking.technician_id.partner_id, 'New repair job assigned',
                                    f'{booking.name}: {booking.model_id.display_name}', booking)
        return res
