import hashlib
import hmac
import logging
import os
import secrets
from datetime import timedelta

import requests

from odoo import _, api, fields, models
from odoo.exceptions import UserError
from odoo.http import request
from odoo.tools import str2bool

_logger = logging.getLogger(__name__)

OTP_TTL_MINUTES = 5
OTP_MAX_ATTEMPTS = 5
OTP_RESEND_SECONDS = 30
# Codes one number may ask for, and codes one address may ask for, per hour.
# Mobile operators put many customers behind one address, so the second limit is
# generous and can be changed with icon_mobile_api.otp_ip_hourly_limit.
OTP_PHONE_HOURLY_LIMIT = 5
OTP_IP_HOURLY_LIMIT = 30


def normalize_phone(phone):
    """Return a 10 digit Indian mobile number or False."""
    digits = ''.join(c for c in str(phone or '') if c.isdigit())
    if len(digits) == 12 and digits.startswith('91'):
        digits = digits[2:]
    elif len(digits) == 11 and digits.startswith('0'):
        digits = digits[1:]
    if len(digits) == 10 and digits[0] in '6789':
        return digits
    return False


class IconMobileOtp(models.Model):
    _name = 'icon.mobile.otp'
    _description = 'Mobile OTP'
    _order = 'id desc'

    phone = fields.Char(required=True, index=True)
    ip_address = fields.Char(index=True)
    code_hash = fields.Char(required=True)
    expires_at = fields.Datetime(required=True)
    attempts = fields.Integer(default=0)
    used = fields.Boolean()

    def _hash(self, phone, code):
        secret = self.env['ir.config_parameter'].sudo().get_param('database.secret', '')
        return hashlib.sha256(f'{secret}:{phone}:{code}'.encode()).hexdigest()

    @api.model
    def _is_test_mode(self):
        """Whether codes may be shown instead of sent. Never true in production.

        Two switches have to agree: the system parameter and the
        ICON_OTP_TEST_MODE environment variable of the server process. A
        parameter alone travels with a database dump, so restoring a
        development copy on a public server would let anybody log in as anybody.
        """
        if not str2bool(os.environ.get('ICON_OTP_TEST_MODE') or '0', False):
            return False
        return self.env['ir.config_parameter'].sudo().get_param('icon_mobile_api.otp_test_mode', '0') == '1'

    @api.model
    def _client_ip(self):
        return request.httprequest.remote_addr if request else False

    @api.model
    def _check_rate_limit(self, phone, ip_address):
        hour_ago = fields.Datetime.now() - timedelta(hours=1)
        Otp = self.sudo()
        if Otp.search_count([('phone', '=', phone), ('create_date', '>', hour_ago)]) >= OTP_PHONE_HOURLY_LIMIT:
            raise UserError(_('Too many codes were requested for this number. Please try again in an hour.'))
        if not ip_address:
            return
        try:
            ip_limit = int(self.env['ir.config_parameter'].sudo().get_param(
                'icon_mobile_api.otp_ip_hourly_limit') or OTP_IP_HOURLY_LIMIT)
        except ValueError:
            ip_limit = OTP_IP_HOURLY_LIMIT
        if Otp.search_count([('ip_address', '=', ip_address), ('create_date', '>', hour_ago)]) >= ip_limit:
            raise UserError(_('Too many codes were requested from this connection. Please try again later.'))

    @api.model
    def request_otp(self, phone):
        phone = normalize_phone(phone)
        if not phone:
            raise UserError(_('Enter a valid 10 digit mobile number.'))
        last = self.sudo().search([('phone', '=', phone)], limit=1)
        if last and last.create_date > fields.Datetime.now() - timedelta(seconds=OTP_RESEND_SECONDS):
            raise UserError(_('Please wait %s seconds before requesting a new code.', OTP_RESEND_SECONDS))
        ip_address = self._client_ip()
        self._check_rate_limit(phone, ip_address)
        code = f'{secrets.randbelow(1000000):06d}'
        self.sudo().create({
            'phone': phone,
            'ip_address': ip_address,
            'code_hash': self._hash(phone, code),
            'expires_at': fields.Datetime.now() + timedelta(minutes=OTP_TTL_MINUTES),
        })
        self._send_otp(phone, code)
        return {'phone': phone, 'dev_code': code if self._is_test_mode() else None,
                'expires_in': OTP_TTL_MINUTES * 60}

    @api.model
    def verify_otp(self, phone, code):
        phone = normalize_phone(phone)
        otp = self.sudo().search([('phone', '=', phone), ('used', '=', False),
                                  ('expires_at', '>', fields.Datetime.now())], limit=1)
        if not otp:
            raise UserError(_('The code has expired. Please request a new one.'))
        if otp.attempts >= OTP_MAX_ATTEMPTS:
            raise UserError(_('Too many wrong attempts. Please request a new code.'))
        if not hmac.compare_digest(otp.code_hash, self._hash(phone, str(code or '').strip())):
            otp.attempts += 1
            # keep the attempt counter even though the request fails
            self.env.cr.commit()
            raise UserError(_('Wrong code. Please try again.'))
        otp.used = True
        return phone

    @api.model
    def _send_otp(self, phone, code):
        ICP = self.env['ir.config_parameter'].sudo()
        provider = ICP.get_param('icon_mobile_api.sms_provider', 'test')
        if provider == 'msg91':
            # MSG91 OTP API v5 - configure the auth key and a DLT approved template id.
            resp = requests.post('https://control.msg91.com/api/v5/otp', timeout=10, params={
                'template_id': ICP.get_param('icon_mobile_api.msg91_template_id'),
                'mobile': f'91{phone}',
                'authkey': ICP.get_param('icon_mobile_api.msg91_auth_key'),
                'otp': code,
            })
            if resp.status_code >= 400:
                _logger.error('MSG91 OTP failed for %s: %s', phone[-4:], resp.text[:200])
                raise UserError(_('Could not send the SMS. Please try again.'))
        elif self._is_test_mode():
            _logger.info('iCON OTP (test mode) for %s: %s', phone, code)
        else:
            _logger.error('iCON OTP: no SMS provider is configured, so nobody can log in. '
                          'Set icon_mobile_api.sms_provider and its keys.')
            raise UserError(_('Login codes cannot be sent right now. Please contact iCON.'))

    @api.autovacuum
    def _gc_otps(self):
        self.sudo().search([('create_date', '<', fields.Datetime.now() - timedelta(days=1))]).unlink()
