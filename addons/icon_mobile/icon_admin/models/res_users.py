"""Keep the business administrator out of the technical administrator's chair.

A business administrator manages staff accounts, which means it can write
``res.users.group_ids``. Nothing in Odoo stops a user from granting itself a
group it does not have, so without a guard the role could promote itself to
Settings and undo every restriction this module puts in place. ``write`` and
``create`` below refuse that server-side, which covers the form view, direct
RPC, an XML-RPC client and a hand-made request alike.

The same place sets the dashboard as the landing page for business
administrators, so logging in opens the iCON dashboard instead of whichever
application happens to sort first.
"""
from odoo import _, api, models
from odoo.exceptions import AccessError

# Granting any of these turns a business administrator into a technical one.
#
# base.group_no_one ("Technical Features") is deliberately NOT here: in Odoo 19
# it is implied by base.group_user, so every employee already has it and the
# developer tools it unlocks are gated on debug mode, not on the group. Listing
# it would make every ordinary staff group look like an escalation and block the
# business administrator from doing its actual job.
TECHNICAL_GROUP_XMLIDS = (
    'base.group_system',        # Settings: Apps, the technical menu, users and groups
    'base.group_erp_manager',   # Access rights
)


class ResUsers(models.Model):
    _inherit = 'res.users'

    # ------------------------------------------------------------------
    # privilege escalation
    # ------------------------------------------------------------------
    @api.model
    def _icon_technical_group_ids(self):
        """ids of the technical groups, plus every group that implies one of them."""
        groups = self.env['res.groups']
        for xmlid in TECHNICAL_GROUP_XMLIDS:
            group = self.env.ref(xmlid, raise_if_not_found=False)
            if group:
                groups |= group
        if not groups:
            return set()
        # A group that implies group_system grants group_system, so it is just
        # as dangerous. trans_implied_ids walks the inheritance upwards.
        carriers = self.env['res.groups'].sudo().search([('all_implied_ids', 'in', groups.ids)])
        return set((groups | carriers).ids)

    def _icon_is_restricted_admin(self):
        """True when the *acting* user is a business administrator and nothing more."""
        user = self.env.user
        if self.env.su or user._is_superuser() or user._is_admin():
            return False
        return user.has_group('icon_admin.group_icon_admin') and not user.has_group('base.group_system')

    @api.model
    def _icon_check_no_technical_groups(self, group_ids):
        """Refuse a write that would hand out a technical group."""
        forbidden = self._icon_technical_group_ids() & set(group_ids)
        if not forbidden:
            return
        names = self.env['res.groups'].sudo().browse(sorted(forbidden)).mapped('name')
        raise AccessError(_(
            'Only the system administrator can grant technical access (%s).\n\n'
            'As an iCON Business Administrator you can create and manage staff accounts and '
            'their iCON roles. Ask the system administrator for anything that needs Settings.',
            ', '.join(names)))

    def write(self, vals):
        if self._icon_is_restricted_admin():
            added = self._icon_added_group_ids(vals)
            if added:
                self._icon_check_no_technical_groups(added)
        result = super().write(vals)
        self._icon_check_outcome(vals)
        if any(key in vals for key in ('group_ids', 'all_group_ids')):
            self.sudo()._icon_apply_admin_home_action()
        return result

    @api.model_create_multi
    def create(self, vals_list):
        if self._icon_is_restricted_admin():
            for vals in vals_list:
                added = self._icon_added_group_ids(vals)
                if added:
                    self._icon_check_no_technical_groups(added)
        users = super().create(vals_list)
        users._icon_check_outcome()
        users.sudo()._icon_apply_admin_home_action()
        return users

    def _icon_check_outcome(self, vals=None):
        """Refuse whatever left one of these users holding a technical group.

        Reading the commands is the first line of defence and gives the clear
        error message. This is the second: it looks at the groups the users
        actually ended up with, so a command spelled in a way nobody thought
        of, a ``default_group_ids`` in the context or a future field that
        writes groups is caught as well. The exception rolls the write back.
        """
        if vals is not None and not {'group_ids', 'all_group_ids', 'role'} & set(vals):
            return
        if not self._icon_is_restricted_admin():
            return
        self._icon_check_no_technical_groups(self.sudo().all_group_ids.ids)

    @api.model
    def _icon_added_group_ids(self, vals):
        """Group ids a write would add, from either of the two group fields.

        ``group_ids`` holds the directly assigned groups and ``all_group_ids``
        the transitive closure; both are writable, so both are checked. A
        command the guard does not recognise is treated as suspicious and its
        ids are checked too, rather than waved through.
        """
        ids = set()
        for field in ('group_ids', 'all_group_ids'):
            for command in vals.get(field) or []:
                if isinstance(command, int):
                    ids.add(command)
                elif not isinstance(command, (list, tuple)) or not command:
                    continue
                elif command[0] in (2, 3, 5):
                    continue  # delete, unlink, clear: these only take groups away
                else:
                    # (4, id), (4, id, 0), (6, 0, ids)... The id of a link is in
                    # the second place and Odoo accepts anything after it, so
                    # every id in the command is checked, wherever it stands.
                    for part in command[1:]:
                        ids.update(part if isinstance(part, (list, tuple)) else [part])
        # Removing a group is always allowed, so only genuinely new ones matter.
        ids.discard(False)
        return {i for i in ids if isinstance(i, int)}

    # ------------------------------------------------------------------
    # landing page
    # ------------------------------------------------------------------
    def _icon_apply_admin_home_action(self):
        """Point business administrators at the iCON dashboard when they log in.

        Only for users whose job is the iCON workspace: the technical
        administrator keeps whatever landing page it already has, and a user who
        has deliberately chosen a home action keeps that too.
        """
        action = self.env.ref('icon_admin.action_icon_admin_dashboard', raise_if_not_found=False)
        if not action:
            return
        admin_group = self.env.ref('icon_admin.group_icon_admin', raise_if_not_found=False)
        system_group = self.env.ref('base.group_system', raise_if_not_found=False)
        if not admin_group or not system_group:
            return
        for user in self.filtered(lambda u: not u.share and not u.action_id):
            groups = user.all_group_ids
            if admin_group in groups and system_group not in groups:
                user.action_id = action.id
