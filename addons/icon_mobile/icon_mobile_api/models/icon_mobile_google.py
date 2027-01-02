"""Log in with Google, through Firebase Authentication.

The app signs the customer in with Google and hands over the ID token that
Firebase made for it. What the app says about a customer is worth nothing by
itself: the token is checked here against Google's own keys, and only what it
says is believed.

Configure Settings > Technical > System Parameters:
    icon_mobile_api.firebase_project_id = <the id of the Firebase project>
Without it nobody can log in with Google, and codes by SMS work as before. With
it, codes are off unless icon_mobile_api.sms_login is 1.
"""
import base64
import json
import logging
import re
import time

import requests
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.x509 import load_pem_x509_certificate
from psycopg2.errors import UniqueViolation

from odoo import _, api, fields, models
from odoo.exceptions import ConcurrencyError, UserError

_logger = logging.getLogger(__name__)

CERTS_URL = 'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com'
# Two clocks are never quite the same.
CLOCK_SKEW = 60
# A token with an unknown key makes us look for new keys, but not every time: a
# made-up one costs nothing to send.
CERTS_RETRY = 300
MAX_TOKEN = 8192
_CERTS = {'keys': {}, 'until': 0, 'fetched': 0}


class BadToken(Exception):
    pass


def _unpack(part):
    return base64.urlsafe_b64decode(part + '=' * (-len(part) % 4))


def _certificate(kid):
    now = time.time()
    if now >= _CERTS['until'] or (kid not in _CERTS['keys'] and now - _CERTS['fetched'] > CERTS_RETRY):
        resp = requests.get(CERTS_URL, timeout=10)
        resp.raise_for_status()
        age = re.search(r'max-age=(\d+)', resp.headers.get('Cache-Control') or '')
        _CERTS.update(keys=resp.json(), fetched=now, until=now + (int(age.group(1)) if age else 3600))
    if kid not in _CERTS['keys']:
        raise BadToken('unknown key')
    return _CERTS['keys'][kid]


def read_token(token, project_id):
    """What a Firebase ID token says, or BadToken when it is not to be believed.

    https://firebase.google.com/docs/auth/admin/verify-id-tokens
    """
    try:
        if len(token) > MAX_TOKEN:
            raise BadToken('too long')
        head, body, signature = token.split('.')
        header = json.loads(_unpack(head))
        # The token does not get to choose how it is checked.
        if header['alg'] != 'RS256':
            raise BadToken('wrong algorithm')
        certificate = load_pem_x509_certificate(_certificate(str(header['kid'])).encode())
        certificate.public_key().verify(
            _unpack(signature), f'{head}.{body}'.encode('ascii'), padding.PKCS1v15(), hashes.SHA256())
        claims = json.loads(_unpack(body))
        now = time.time()
        if claims['aud'] != project_id or claims['iss'] != f'https://securetoken.google.com/{project_id}':
            raise BadToken('made for another project')
        if claims['exp'] <= now - CLOCK_SKEW:
            raise BadToken('expired')
        if max(claims['iat'], claims['auth_time']) > now + CLOCK_SKEW:
            raise BadToken('not valid yet')
        if not claims['sub']:
            raise BadToken('no account')
        # The project may allow other ways to sign in, which prove less.
        if claims['firebase']['sign_in_provider'] != 'google.com':
            raise BadToken('not a Google account')
        google_id = str(claims['firebase']['identities']['google.com'][0])
        if not google_id or not claims['email'] or claims['email_verified'] is not True:
            raise BadToken('no checked email address')
    except InvalidSignature as exc:
        raise BadToken('wrong signature') from exc
    except (ValueError, KeyError, IndexError, TypeError, AttributeError) as exc:
        raise BadToken(f'unreadable: {exc!r}') from exc
    return {'google_id': google_id, 'email': str(claims['email'])[:254], 'name': str(claims.get('name') or '').strip()}


class IconMobileGoogle(models.Model):
    """Which customer a Google account belongs to.

    A table of its own and not a field on res.users, so that it can only be
    written here: a row decides who somebody is logged in as.
    """
    _name = 'icon.mobile.google'
    _description = 'Google Login'
    _rec_name = 'email'

    google_id = fields.Char(required=True, readonly=True)
    user_id = fields.Many2one('res.users', required=True, readonly=True, ondelete='cascade', index=True)
    email = fields.Char(readonly=True)

    _google_unique = models.Constraint('unique(google_id)', 'This Google account is already in use.')

    @api.model
    def _project_id(self):
        return (self.env['ir.config_parameter'].sudo().get_param('icon_mobile_api.firebase_project_id') or '').strip()

    @api.model
    def _sms_login_is_on(self):
        return not self._project_id() or \
            self.env['ir.config_parameter'].sudo().get_param('icon_mobile_api.sms_login') == '1'

    @api.model
    def log_in(self, token):
        """The customer this token belongs to, and whether they are new."""
        project_id = self._project_id()
        if not project_id:
            raise UserError(_('Google login is not switched on yet. Please contact iCON.'))
        try:
            account = read_token(token or '', project_id)
        except BadToken as exc:
            _logger.warning('Google login refused: %s', exc)
            raise UserError(_('Google could not confirm your account. Please try again.')) from exc
        except requests.RequestException as exc:
            _logger.exception('Google login: the keys of Google could not be read')
            raise UserError(_('Google login does not work right now. Please try again in a moment.')) from exc
        known = self.sudo().search([('google_id', '=', account['google_id'])], limit=1)
        if known:
            return known.user_id, False
        return self._create_customer(account), True

    @api.model
    def _create_customer(self, account):
        # Never joined to an account or a contact that is already there with this
        # email address: nobody proved that one is theirs.
        partner = self.env['res.partner'].sudo().create({
            'name': (account['name'] or account['email'].split('@')[0])[:120],
            'email': account['email'],
            'country_id': self.env.ref('base.in').id,
        })
        try:
            user = self.env['res.users'].sudo().with_context(no_reset_password=True).create({
                'name': partner.name, 'login': f'google_{account["google_id"]}', 'partner_id': partner.id,
                'group_ids': [(6, 0, [self.env.ref('base.group_portal').id])],
            })
            self.sudo().create({'google_id': account['google_id'], 'user_id': user.id, 'email': account['email']})
            self.env.flush_all()
        except UniqueViolation as exc:
            # A double tap: the other request committed after ours began, so its
            # rows are invisible here. A fresh transaction will find them.
            raise ConcurrencyError('Concurrent Google login') from exc
        return user
