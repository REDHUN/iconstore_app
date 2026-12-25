from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

#: The specifications every phone model has as a field of its own, by the key the
#: apps read. ``icon.device.spec`` holds everything an admin adds next to them.
BUILT_IN_SPECS = ('os', 'processor', 'display', 'rear_camera', 'front_camera', 'battery', 'network')


def _tidy(name):
    """One spelling per name: no stray or doubled spaces."""
    return ' '.join((name or '').split())


class IconDeviceSpecName(models.Model):
    """What a specification is called: "Weight", "SIM", "Water resistance".

    A record of its own rather than text on every row, so that typing suggests the
    names already in use and correcting one corrects it on every phone.
    """
    _name = 'icon.device.spec.name'
    _description = 'Specification Name'
    _order = 'name'

    name = fields.Char(required=True)

    # "Weight" and "weight" would be two rows on the same page in the app.
    _name_uniq = models.UniqueIndex('(lower(name))', 'A specification with this name already exists.')

    @api.model_create_multi
    def create(self, vals_list):
        return super().create([{**vals, 'name': _tidy(vals.get('name'))} for vals in vals_list])

    def write(self, vals):
        if 'name' in vals:
            vals = {**vals, 'name': _tidy(vals['name'])}
        return super().write(vals)

    @api.model
    def name_create(self, name):
        """Typing "weight" where "Weight" exists means that one, not an error."""
        existing = self.search([('name', '=ilike', _tidy(name).replace('\\', r'\\').replace('%', r'\%').replace('_', r'\_'))], limit=1)
        return (existing.id, existing.display_name) if existing else super().name_create(name)

    @api.constrains('name')
    def _check_name(self):
        # The app is sent all specifications in one list. A second "Battery" would
        # contradict the field of that name, and nobody could say which is right.
        Model = self.env['icon.device.model']
        taken = {key.replace('_', ' ') for key in BUILT_IN_SPECS}
        taken |= {Model._fields[key].string.lower() for key in BUILT_IN_SPECS}
        for record in self:
            if not record.name:
                raise ValidationError(_('A specification needs a name.'))
            if record.name.replace('_', ' ').lower() in taken:
                raise ValidationError(_(
                    '"%s" already has its own field above the list. Fill it in there.', record.name))


class IconDeviceSpec(models.Model):
    _name = 'icon.device.spec'
    _description = 'Device Specification'
    _order = 'model_id, sequence, id'
    _rec_name = 'name_id'

    model_id = fields.Many2one('icon.device.model', required=True, ondelete='cascade', index=True)
    sequence = fields.Integer(default=10)
    name_id = fields.Many2one('icon.device.spec.name', string='Name', required=True, ondelete='restrict', index=True)
    value = fields.Char(required=True)

    _name_uniq = models.Constraint(
        'unique (model_id, name_id)',
        'That specification is already in the list of this device model.',
    )
