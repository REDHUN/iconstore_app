"""Firebase Cloud Messaging (HTTP v1) sender.

Configure Settings > Technical > System Parameters:
    icon_mobile_api.fcm_service_account_json = <content of the Firebase service account JSON key>
Without it, push is skipped (in-app notifications still work).
"""
import base64
import json
import logging
import time

import requests

_logger = logging.getLogger(__name__)
_TOKEN_CACHE = {}


def _b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b'=').decode()


def _access_token(service_account):
    cached = _TOKEN_CACHE.get(service_account['client_email'])
    if cached and cached[1] > time.time() + 60:
        return cached[0]
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import padding
    now = int(time.time())
    header = _b64url(json.dumps({'alg': 'RS256', 'typ': 'JWT'}).encode())
    claims = _b64url(json.dumps({
        'iss': service_account['client_email'],
        'scope': 'https://www.googleapis.com/auth/firebase.messaging',
        'aud': 'https://oauth2.googleapis.com/token', 'iat': now, 'exp': now + 3600,
    }).encode())
    key = serialization.load_pem_private_key(service_account['private_key'].encode(), password=None)
    signature = key.sign(f'{header}.{claims}'.encode(), padding.PKCS1v15(), hashes.SHA256())
    assertion = f'{header}.{claims}.{_b64url(signature)}'
    resp = requests.post('https://oauth2.googleapis.com/token', timeout=10, data={
        'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer', 'assertion': assertion})
    resp.raise_for_status()
    token = resp.json()['access_token']
    _TOKEN_CACHE[service_account['client_email']] = (token, now + 3500)
    return token


def send_push(dbname, tokens, title, body, data=None):
    from odoo.modules.registry import Registry
    try:
        with Registry(dbname).cursor() as cr:
            cr.execute("SELECT value FROM ir_config_parameter WHERE key = 'icon_mobile_api.fcm_service_account_json'")
            row = cr.fetchone()
        if not row or not row[0]:
            return
        service_account = json.loads(row[0])
        access = _access_token(service_account)
        url = f"https://fcm.googleapis.com/v1/projects/{service_account['project_id']}/messages:send"
        for token in set(tokens):
            resp = requests.post(url, timeout=10, headers={'Authorization': f'Bearer {access}'}, json={
                'message': {'token': token, 'notification': {'title': title, 'body': body or ''},
                            'data': {k: str(v) for k, v in (data or {}).items()},
                            'android': {'priority': 'high'}}})
            if resp.status_code >= 400:
                _logger.warning('FCM push failed (%s): %s', resp.status_code, resp.text[:200])
    except Exception:
        _logger.exception('FCM push error')
