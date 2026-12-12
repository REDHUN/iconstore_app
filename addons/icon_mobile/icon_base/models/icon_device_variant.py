from odoo import api, fields, models


class IconDeviceVariant(models.Model):
    _name = 'icon.device.variant'
    _description = 'Device Variant (RAM / Storage)'
    _order = 'model_id, sequence, id'

    model_id = fields.Many2one('icon.device.model', required=True, ondelete='cascade', index=True)
    brand_id = fields.Many2one(related='model_id.brand_id', store=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    ram = fields.Char('RAM', help='e.g. 8 GB')
    storage = fields.Char(required=True, help='e.g. 128 GB')
    name = fields.Char(compute='_compute_name', store=True)
    currency_id = fields.Many2one(related='model_id.currency_id')
    buyback_base_price = fields.Monetary(
        'Max Buyback Price',
        help='Price paid for a flawless unit of this variant. Condition deductions are applied on it.')

    # One row per RAM/storage combination of a model.
    #
    # A model with the same combination twice has two buyback prices for one
    # device: the app would list the storage option twice and quote whichever
    # row it read first, and nobody looking at the two rows could say which is
    # the real price. There is nothing to choose between them, so the pair is
    # refused at the point of entry instead.
    #
    # NULLS NOT DISTINCT because RAM is optional: without it PostgreSQL treats
    # every empty RAM as a different value, which is precisely the case the
    # constraint is for -- two "128 GB" rows with no RAM on them.
    _ram_storage_uniq = models.Constraint(
        'unique nulls not distinct (model_id, ram, storage)',
        'That RAM and storage combination already exists for this device model.',
    )

    @api.depends('ram', 'storage')
    def _compute_name(self):
        for rec in self:
            rec.name = ' / '.join(p for p in (rec.ram, rec.storage) if p) or '-'

    @api.depends('name', 'model_id.display_name')
    def _compute_display_name(self):
        for rec in self:
            rec.display_name = f"{rec.model_id.display_name} ({rec.name})"
