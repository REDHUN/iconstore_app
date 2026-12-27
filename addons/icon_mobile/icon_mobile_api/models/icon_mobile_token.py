import hashlib
import secrets
from datetime import timedelta

from odoo import _, api, fields, models
from odoo.exceptions import AccessError

TOKEN_TTL_DAYS = 90


class IconMobileToken(models.Model):
    _name = 'icon.mobile.token'
    _description = 'Mobile App Session'
    _order = 'last_used desc, id desc'

    user_id = fields.Many2one('res.users', required=True, ondelete='cascade', index=True)
    partner_id = fields.Many2one(related='user_id.partner_id', store=True)
    app = fields.Selection([('customer', 'Customer App'), ('staff', 'Staff App')], required=True)
    token_hash = fields.Char(required=True, index=True, groups='base.group_system')
    device_name = fields.Char()
    platform = fields.Selection([('android', 'Android'), ('ios', 'iOS'), ('web', 'Web')])
    push_token = fields.Char('Push Token (FCM)', groups='base.group_system')
    expires_at = fields.Datetime(required=True)
    last_used = fields.Datetime()
    active = fields.Boolean(default=True)

    def write(self, vals):
        # A session row decides who a phone is logged in as. The back office may
        # end one; pointing it at another user, or giving it a known token,
        # would be a login as that user.
        if not self.env.su and (set(vals) != {'active'} or vals['active']):
            raise AccessError(_('A session can only be ended, not changed.'))
        return super().write(vals)

    @staticmethod
    def _hash(token):
        return hashlib.sha256(token.encode()).hexdigest()

    @api.model
    def issue(self, user, app, device_name=None, platform=None):
        token = secrets.token_urlsafe(40)
        self.sudo().create({
            'user_id': user.id, 'app': app, 'token_hash': self._hash(token),
            'device_name': (device_name or '')[:120] or False,
            'platform': platform if platform in ('android', 'ios', 'web') else False,
            'expires_at': fields.Datetime.now() + timedelta(days=TOKEN_TTL_DAYS),
            'last_used': fields.Datetime.now(),
        })
        return token

    @api.model
    def find(self, token):
        if not token:
            return self.browse()
        session = self.sudo().search([('token_hash', '=', self._hash(token)),
                                      ('expires_at', '>', fields.Datetime.now())], limit=1)
        if session and session.user_id.active:
            if not session.last_used or session.last_used < fields.Datetime.now() - timedelta(minutes=10):
                session.last_used = fields.Datetime.now()
            return session
        return self.browse()

    @api.autovacuum
    def _gc_tokens(self):
        self.sudo().with_context(active_test=False).search(
            ['|', ('expires_at', '<', fields.Datetime.now()), ('active', '=', False)]).unlink()
