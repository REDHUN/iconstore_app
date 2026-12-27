from odoo import api, fields, models


class IconOrderShip(models.TransientModel):
    """Who takes the phone, asked when an order is handed to a courier."""
    _name = 'icon.order.ship'
    _description = 'Ship an Order'

    courier = fields.Char('Courier', required=True, default=lambda self: self._default_courier())
    tracking_number = fields.Char('Tracking Number')

    @api.model
    def _default_courier(self):
        """The last one again: most shops have one, and it stays spelled the same."""
        return self.env['stock.picking'].search([('icon_courier', '!=', False)], order='id desc', limit=1).icon_courier

    def action_ship(self):
        self.ensure_one()
        records = self.env[self.env.context['active_model']].browse(self.env.context['active_ids'])
        records._icon_ship(self.courier, self.tracking_number)
        return {'type': 'ir.actions.act_window_close'}
