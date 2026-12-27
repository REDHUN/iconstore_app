from odoo import _, api, fields, models
from odoo.exceptions import UserError


class StockQuant(models.Model):
    _inherit = 'stock.quant'

    serial_missing = fields.Boolean(
        compute='_compute_serial_missing',
        help='Saved without a serial number and holding no stock, so the number can still be chosen.')

    @api.depends('lot_id', 'quantity', 'product_id.tracking')
    def _compute_serial_missing(self):
        for quant in self:
            # The saved row, not the one on screen. Choosing the IMEI must not
            # lock its own box: the web client does not send a read-only field.
            saved = quant._origin
            quant.serial_missing = bool(
                saved and saved.product_id.tracking == 'serial' and not saved.lot_id and not saved.quantity)

    def write(self, vals):
        """Let staff choose the IMEI on a row that was saved without one.

        Stock refuses to change the serial number of any saved row, because the
        row may stand for a real unit. An empty row stands for nothing yet, so
        giving it a number rewrites no history; the quantity still goes through
        the usual inventory move.
        """
        if vals.get('lot_id') and self._is_inventory_mode() and all(quant.serial_missing for quant in self):
            self.ensure_one()
            lot = self.env['stock.lot'].browse(vals['lot_id'])
            if lot.product_id != self.product_id:
                raise UserError(_('%(imei)s belongs to %(product)s.',
                                  imei=lot.name, product=lot.product_id.display_name))
            if self.sudo().search_count([('lot_id', '=', lot.id), ('quantity', '>', 0),
                                         ('location_id.usage', 'in', ('internal', 'transit'))], limit=1):
                raise UserError(_('%s is already in stock.', lot.name))
            super(StockQuant, self.sudo().with_context(inventory_mode=False)).write({'lot_id': lot.id})
            vals = {key: value for key, value in vals.items() if key != 'lot_id'}
        return super().write(vals)
