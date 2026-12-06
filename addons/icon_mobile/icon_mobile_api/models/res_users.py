from odoo import api, fields, models

from .icon_mobile_otp import normalize_phone


class ResUsers(models.Model):
    _inherit = 'res.users'

    icon_is_staff = fields.Boolean(
        'iCON App Staff', compute='_compute_icon_is_staff', inverse='_inverse_icon_is_staff',
        help='Show the staff screens (pickups, inspections, repair jobs) when this user logs in to the iCON app '
             'with the mobile number below. Grants the "iCON Store / Staff / Technician" access.')

    @api.depends('all_group_ids')
    def _compute_icon_is_staff(self):
        group = self.env.ref('icon_base.group_icon_user')
        for user in self:
            user.icon_is_staff = group in user.all_group_ids

    def _inverse_icon_is_staff(self):
        group = self.env.ref('icon_base.group_icon_user')
        for user in self.filtered(lambda u: not u.share):
            if user.icon_is_staff and group not in user.all_group_ids:
                user.group_ids = [(4, group.id)]
            elif not user.icon_is_staff and group in user.group_ids:
                user.group_ids = [(3, group.id)]

    @api.model
    def _icon_find_staff_by_phone(self, phone):
        """Internal iCON staff user whose login or phone matches this 10 digit number."""
        phone = normalize_phone(phone)
        if not phone:
            return self.browse()
        group = self.env.ref('icon_base.group_icon_user')
        staff = self.sudo().search([('share', '=', False), ('all_group_ids', 'in', group.id)])
        return staff.filtered(lambda u: phone in (normalize_phone(u.login), normalize_phone(u.phone)))[:1]
