"""Log in with Google: whose word is believed, and what an account may see."""
import base64
import json
import time
from datetime import datetime, timedelta
from types import SimpleNamespace
from unittest.mock import Mock, patch

import requests
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding, rsa
from cryptography.x509.oid import NameOID

from odoo import Command
from odoo.addons.icon_base.controllers import utils
from odoo.exceptions import AccessError
from odoo.tests import HttpCase, TransactionCase, tagged
from odoo.tools import mute_logger

from ..models import icon_mobile_google as google

PROJECT = 'shop-test'
LOGGER = 'odoo.addons.icon_mobile_api.models.icon_mobile_google'


def new_key():
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, 'test')])
    now = datetime.utcnow()
    certificate = (x509.CertificateBuilder().subject_name(name).issuer_name(name).public_key(key.public_key())
                   .serial_number(1).not_valid_before(now - timedelta(days=1))
                   .not_valid_after(now + timedelta(days=1)).sign(key, hashes.SHA256()))
    return key, certificate.public_bytes(serialization.Encoding.PEM).decode()


KEY, CERTIFICATE = new_key()
OTHER_KEY, _other = new_key()


def pack(data):
    return base64.urlsafe_b64encode(data if isinstance(data, bytes) else json.dumps(data).encode()).rstrip(b'=').decode()


def make_token(key=KEY, header=None, drop=(), **changes):
    now = int(time.time())
    claims = {
        'iss': f'https://securetoken.google.com/{PROJECT}', 'aud': PROJECT, 'sub': 'firebase-uid',
        'iat': now, 'auth_time': now, 'exp': now + 3600, 'name': 'Asha Menon',
        'email': 'asha@example.com', 'email_verified': True,
        'firebase': {'sign_in_provider': 'google.com', 'identities': {'google.com': ['1001']}},
        **changes}
    for name in drop:
        del claims[name]
    words = f"{pack({'alg': 'RS256', 'kid': 'k1', **(header or {})})}.{pack(claims)}"
    return f'{words}.{pack(key.sign(words.encode(), padding.PKCS1v15(), hashes.SHA256()))}'


class GoogleKeys:
    """Stands in for the page where Google keeps its keys."""

    def _start_keys(self):
        google._CERTS.update(keys={}, until=0, fetched=0)
        self.addCleanup(google._CERTS.update, keys={}, until=0, fetched=0)
        answer = Mock(headers={'Cache-Control': 'public, max-age=600'})
        answer.json.return_value = {'k1': CERTIFICATE}
        self.keys = self.startPatcher(patch.object(google.requests, 'get', return_value=answer))


@tagged('post_install', '-at_install')
class TestToken(GoogleKeys, TransactionCase):

    def setUp(self):
        super().setUp()
        self._start_keys()

    def test_a_good_token_is_read(self):
        self.assertEqual(google.read_token(make_token(), PROJECT),
                         {'google_id': '1001', 'email': 'asha@example.com', 'name': 'Asha Menon'})

    def test_everything_else_is_refused(self):
        now = int(time.time())
        good = make_token()
        head, body, signature = good.split('.')
        firebase = {'sign_in_provider': 'google.com', 'identities': {'google.com': ['1001']}}
        for why, token in {
            'another key': make_token(key=OTHER_KEY),
            'changed after signing': f"{head}.{pack({'sub': 'x'})}.{signature}",
            'no signature': f'{head}.{body}.',
            'no check at all': make_token(header={'alg': 'none'}),
            'our own key as a password': make_token(header={'alg': 'HS256'}),
            'an unknown key': make_token(header={'kid': 'k2'}),
            'another project': make_token(aud='other'),
            'another maker': make_token(iss='https://accounts.google.com'),
            'too old': make_token(exp=now - 120),
            'from the future': make_token(iat=now + 600),
            'signed in in the future': make_token(auth_time=now + 600),
            'no account': make_token(sub=''),
            'a password and not Google': make_token(firebase={**firebase, 'sign_in_provider': 'password'}),
            'no Google account': make_token(firebase={**firebase, 'identities': {}}),
            'an unchecked address': make_token(email_verified=False),
            'an address checked in words only': make_token(email_verified='false'),
            'no address': make_token(drop=['email']),
            'no end': make_token(drop=['exp']),
            'a list': f'{head}.{pack([])}.{signature}',
            'nothing': '', 'one word': 'hello', 'not ASCII': 'é.é.é', 'very long': good + 'A' * 9000,
        }.items():
            with self.subTest(why), self.assertRaises(google.BadToken):
                google.read_token(token, PROJECT)

    def test_the_keys_are_kept(self):
        for _i in range(3):
            google.read_token(make_token(), PROJECT)
            with self.assertRaises(google.BadToken):
                google.read_token(make_token(header={'kid': 'made-up'}), PROJECT)
        self.assertEqual(self.keys.call_count, 1, "made-up keys do not make us ask Google each time")
        google._CERTS['fetched'] -= google.CERTS_RETRY + 1
        with self.assertRaises(google.BadToken):
            google.read_token(make_token(header={'kid': 'new'}), PROJECT)
        self.assertEqual(self.keys.call_count, 2, "but a new key of Google is found")


@tagged('post_install', '-at_install')
class TestGoogleLogin(GoogleKeys, HttpCase):

    def setUp(self):
        super().setUp()
        self._start_keys()
        self.params = self.env['ir.config_parameter'].sudo()
        self.params.set_param('icon_mobile_api.firebase_project_id', PROJECT)
        self.params.set_param('icon_mobile_api.sms_login', '0')
        self.env['res.partner'].search([('email', '=ilike', 'asha@example.com')]).email = False

    def call(self, path, body=None, token=None, status=200, method=None):
        answer = self.url_open(
            f'/api/v1{path}', data=None if body is None else json.dumps(body), method=method,
            headers={'Content-Type': 'application/json', **({'Authorization': f'Bearer {token}'} if token else {})})
        self.assertEqual(answer.status_code, status, answer.text)
        result = answer.json()
        return result['data'] if status == 200 else result['error']

    def log_in(self, **changes):
        return self.call('/auth/google', {'id_token': make_token(**changes), 'platform': 'android'})

    def user(self, answer):
        return self.env['res.partner'].browse(answer['user']['id']).user_ids

    def test_a_new_customer_then_the_same_one(self):
        first = self.log_in()
        self.assertEqual((first['role'], first['is_new']), ('customer', True))
        self.assertEqual({key: first['user'][key] for key in ('name', 'email', 'phone', 'phone_verified')},
                         {'name': 'Asha Menon', 'email': 'asha@example.com', 'phone': None, 'phone_verified': False})
        user = self.user(first)
        self.assertTrue(user.has_group('base.group_portal'))
        self.assertFalse(user.has_group('base.group_user'))
        # Another name or address at Google is still the same account.
        again = self.log_in(name='A. Menon', email='new@example.com')
        self.assertFalse(again['is_new'])
        self.assertEqual(again['user']['id'], first['user']['id'])
        other = self.log_in(firebase={'sign_in_provider': 'google.com', 'identities': {'google.com': ['1002']}})
        self.assertNotEqual(other['user']['id'], first['user']['id'])
        self.assertEqual(self.call('/session', token=first['token'])['user']['id'], first['user']['id'])

    def test_the_address_opens_no_account_that_is_there(self):
        staff = self.env['res.users'].create({
            'name': 'Owner', 'login': 'asha@example.com', 'email': 'asha@example.com',
            'group_ids': [Command.set([self.env.ref('icon_base.group_icon_manager').id])]})
        contact = self.env['res.partner'].create({'name': 'Walk-in', 'email': 'asha@example.com'})
        answer = self.log_in()
        self.assertEqual(answer['role'], 'customer')
        self.assertNotIn(answer['user']['id'], (staff.partner_id.id, contact.id))

    def test_who_is_refused(self):
        with mute_logger(LOGGER):
            self.call('/auth/google', {'id_token': make_token(key=OTHER_KEY)}, status=400)
            self.call('/auth/google', {}, status=400)
        user = self.user(self.log_in())
        user.active = False
        self.call('/auth/google', {'id_token': make_token()}, status=403)
        user.active = True
        user.group_ids = [Command.set([self.env.ref('base.group_user').id])]
        self.call('/auth/google', {'id_token': make_token()}, status=403)

    def test_google_cannot_be_reached(self):
        self.keys.side_effect = requests.ConnectionError('no network')
        with mute_logger(LOGGER):
            error = self.call('/auth/google', {'id_token': make_token()}, status=400)
        self.assertIn('right now', error['message'])

    def test_one_switch_for_google_and_codes(self):
        number = {'phone': '9811177001'}
        self.call('/auth/otp/request', number, status=403)
        self.call('/auth/otp/verify', {**number, 'code': '123456'}, status=403)
        self.params.set_param('icon_mobile_api.sms_login', '1')
        self.assertTrue(self.env['icon.mobile.google']._sms_login_is_on())
        # Not set up: codes work as they always did, and Google does not.
        self.params.set_param('icon_mobile_api.sms_login', '0')
        self.params.set_param('icon_mobile_api.firebase_project_id', '')
        self.assertTrue(self.env['icon.mobile.google']._sms_login_is_on())
        self.call('/auth/google', {'id_token': make_token()}, status=400)

    def test_a_number_is_asked_for_and_kept(self):
        answer = self.log_in()
        token = answer['token']
        model = self.env['icon.device.model'].create({
            'name': 'GL phone', 'device_type': 'phone', 'is_published': True,
            'brand_id': self.env['icon.device.brand'].create({'name': 'GL brand'}).id})
        variant = self.env['icon.device.variant'].create({
            'model_id': model.id, 'storage': '128 GB', 'buyback_base_price': 5000})
        options = self.env['icon.buyback.question'].search([
            ('device_type', 'in', (False, 'phone')), ('question_type', '=', 'single')]).mapped(
                lambda q: q.option_ids[:1])
        issue = self.env['icon.repair.issue'].create({'name': 'GL issue'})
        for path, body in (
            ('/shop/orders', {'lines': []}),
            ('/sell/requests', {'variant_id': variant.id, 'option_ids': options.ids}),
            ('/repair/bookings', {'model_id': model.id, 'issue_ids': issue.ids}),
        ):
            self.assertEqual(self.call(path, body, token=token, status=400)['code'], 'phone_required', path)
        for wrong in ('12345', '', '1234567890'):
            self.call('/me', {'phone': wrong}, token=token, status=400)
        profile = self.call('/me', {'phone': '+91 98111 77002'}, token=token)
        self.assertEqual((profile['phone'], profile['phone_verified'], profile['name']),
                         ('9811177002', False, 'Asha Menon'))
        self.assertNotEqual(self.call('/shop/orders', {'lines': []}, token=token, status=400)['code'],
                            'phone_required')
        # A mistake can be put right.
        self.assertEqual(self.call('/me', {'phone': '9811177003'}, token=token)['phone'], '9811177003')

    def test_a_typed_number_opens_nothing(self):
        owner = self.env['res.users'].with_context(no_reset_password=True).create({
            'name': 'Owner', 'login': '9811177004', 'phone': '9811177004',
            'group_ids': [Command.set([self.env.ref('base.group_portal').id])]})
        answer = self.log_in()
        profile = self.call('/me', {'phone': '9811177004'}, token=answer['token'])
        self.assertEqual(profile['id'], answer['user']['id'])
        self.assertNotEqual(profile['id'], owner.partner_id.id)
        # The one who logs in with a number is known by it, and keeps it.
        token = self.env['icon.mobile.token'].issue(owner, 'customer')
        self.assertTrue(self.call('/me', token=token)['phone_verified'])
        self.call('/me', {'phone': '9811177005'}, token=token, status=400)
        self.call('/me', {'phone': '9811177004', 'name': 'Same'}, token=token)

    def test_a_guests_booking_is_not_shown_to_who_typed_their_number(self):
        answer = self.log_in()
        self.call('/me', {'phone': '9811177006'}, token=answer['token'])
        public = SimpleNamespace(env=self.env(user=self.env.ref('base.public_user')))
        form = {'name': 'Guest', 'phone': '9811177006', 'email': ''}
        with patch.object(utils, 'request', public):
            guest = utils.get_or_create_partner(form)
            self.assertNotEqual(guest.id, answer['user']['id'])
            self.assertEqual(utils.get_or_create_partner(form), guest, "a contact without an account is used again")
            self.assertNotEqual(utils.get_or_create_partner({**form, 'email': 'asha@example.com', 'phone': ''}).id,
                                answer['user']['id'])
            # Whoever logs in with the number itself does see it.
            owner = self.env['res.users'].with_context(no_reset_password=True).create({
                'name': 'Owner', 'login': '9811177007', 'phone': '9811177007',
                'group_ids': [Command.set([self.env.ref('base.group_portal').id])]})
            self.assertEqual(utils.get_or_create_partner({**form, 'phone': '9811177007'}), owner.partner_id)

    def test_nobody_edits_who_is_who(self):
        self.log_in()
        row = self.env['icon.mobile.google'].search([('google_id', '=', '1001')])
        admin = self.env.ref('base.user_admin')
        with self.assertRaises(AccessError):
            row.with_user(admin).write({'user_id': admin.id})
        with self.assertRaises(AccessError):
            row.with_user(admin).unlink()

    def test_a_deleted_account_does_not_come_back(self):
        first = self.log_in()
        user = self.user(first)
        self.assertTrue(self.call('/me/delete', {}, token=first['token']))
        self.env.invalidate_all()
        self.assertFalse(user.active)
        self.assertFalse(self.env['icon.mobile.google'].search([('user_id', '=', user.id)]))
        self.call('/me', token=first['token'], status=401)
        second = self.log_in()
        self.assertTrue(second['is_new'])
        self.assertNotEqual(second['user']['id'], first['user']['id'])
