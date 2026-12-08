"""A bucket that lives in a dict, so the storage branch can be tested without network.

It answers exactly what ``R2Client`` answers, including ``R2Error('not_found')`` for a
missing key, because the attachment layer treats that as a normal read-through miss.
"""
from unittest.mock import patch

from odoo.addons.icon_storage.models.r2_client import R2Error


class FakeR2Client:
    def __init__(self):
        self.objects = {}
        self.calls = []

    # -- the surface ir.attachment and the migration use ---------------
    def put_object(self, key, data, content_type=None):
        self.calls.append(('put', key))
        self.objects[key] = bytes(data)
        return len(data)

    def get_object(self, key, size=None):
        self.calls.append(('get', key))
        if key not in self.objects:
            raise R2Error('not_found', 'No such object: %s' % key, 404)
        data = self.objects[key]
        return data[:size] if size else data

    def head_object(self, key):
        self.calls.append(('head', key))
        if key not in self.objects:
            raise R2Error('not_found', 'No such object: %s' % key, 404)
        return {'size': len(self.objects[key]), 'etag': 'x', 'mimetype': ''}

    def object_exists(self, key):
        try:
            self.head_object(key)
            return True
        except R2Error:
            return False

    def delete_object(self, key):
        self.calls.append(('delete', key))
        self.objects.pop(key, None)
        return True

    def presign_get(self, key, expires=3600, response_headers=None, now=None):
        return f'https://fake.r2/{key}?X-Amz-Expires={expires}&X-Amz-Signature=deadbeef'

    def list_objects(self, prefix='', token=None, max_keys=1000):
        keys = [{'key': k, 'size': len(v)} for k, v in sorted(self.objects.items())
                if k.startswith(prefix)]
        return keys, None


class R2BackendCase:
    """Mixin: configure R2 against a dict bucket, and select it as the backend."""

    def setup_r2(self, backend='r2', **settings):
        params = self.env['ir.config_parameter'].sudo()
        params.set_param('icon_storage.r2_account_id', 'acc')
        params.set_param('icon_storage.r2_bucket', 'icon-test')
        params.set_param('icon_storage.r2_access_key_id', 'AKIAEXAMPLE')
        params.set_param('icon_storage.r2_secret_access_key', 'secret')
        params.set_param('icon_storage.r2_prefix', settings.pop('prefix', ''))
        for key, value in settings.items():
            params.set_param('icon_storage.r2_%s' % key, value)
        params.set_param('ir_attachment.location', backend)

        self.fake = FakeR2Client()
        r2 = self.env['icon.storage.r2']
        r2.forget_client()
        patcher = patch.object(type(r2), 'client', lambda _self: self.fake)
        patcher.start()
        self.addCleanup(patcher.stop)
        self.addCleanup(r2.forget_client)
        return self.fake
