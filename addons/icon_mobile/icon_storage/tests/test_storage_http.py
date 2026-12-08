"""Delivery through the real HTTP stack.

The unit tests build the stream object directly. These go through Odoo's own
``/web/image`` route -- the one the Flutter apps call -- with an actual request, which
is the only way to prove what the ``_to_http_stream`` override exists for: core builds
a local-path stream whenever ``store_fname`` is set, and under a remote backend that
path is not on disk at all.
"""
import base64
import hashlib
import os

from odoo.tests.common import HttpCase, tagged

from .common import R2BackendCase

# A real 1x1 GIF: the image routes post-process what they serve, so the bytes have to
# be decodable or Odoo substitutes its placeholder and the test proves nothing.
GIF = base64.b64decode(b'R0lGODdhAQABAIAAAP///////ywAAAAAAQABAAACAkQBADs=')


@tagged('post_install', '-at_install')
class TestStorageHttp(HttpCase, R2BackendCase):

    def _attachment(self):
        self._forget_local_copy()
        return self.env['ir.attachment'].create({
            'name': 'delivered.gif',
            'type': 'binary',
            'raw': GIF,
            'mimetype': 'image/gif',
            'public': True,
        })

    def _forget_local_copy(self):
        """Drop a copy a sibling test left on disk.

        These tests deliberately share one payload, so they share its
        content-addressed name -- and the filestore is a real directory that does not
        roll back with the transaction. Without this, "the bytes are only in the
        bucket" would depend on test order.
        """
        digest = hashlib.sha1(GIF, usedforsecurity=False).hexdigest()
        path = self.env['ir.attachment']._full_path(digest[:2] + '/' + digest)
        if os.path.exists(path):
            os.unlink(path)

    def test_proxy_delivery_serves_the_bytes_over_http(self):
        self.setup_r2(delivery='proxy')
        attachment = self._attachment()
        self.assertFalse(self.env['ir.attachment']._local_exists(attachment.store_fname),
                         'the bytes must only be in the bucket for this to mean anything')
        response = self.url_open('/web/image/%s' % attachment.id)
        self.assertEqual(response.status_code, 200, response.text[:300])
        self.assertEqual(response.content, GIF)

    def test_public_delivery_answers_a_redirect_to_the_bucket(self):
        self.setup_r2(delivery='public', public_base_url='https://images.example.com',
                      prefix='prod/')
        attachment = self._attachment()
        response = self.url_open('/web/image/%s' % attachment.id, allow_redirects=False)
        self.assertEqual(response.status_code, 302,
                         'a 301 would be cached forever; got %s' % response.text[:300])
        self.assertEqual(response.headers['Location'],
                         'https://images.example.com/prod/%s' % attachment.store_fname)
        self.assertIn('max-age=0', response.headers.get('Cache-Control', ''))

    def test_signed_delivery_redirects_to_a_presigned_url(self):
        self.setup_r2(delivery='signed')
        attachment = self._attachment()
        response = self.url_open('/web/image/%s' % attachment.id, allow_redirects=False)
        self.assertEqual(response.status_code, 302, response.text[:300])
        self.assertIn('X-Amz-Signature', response.headers['Location'])

    def test_an_image_still_on_local_disk_is_served_from_there(self):
        """The fall-through has to work over HTTP too, not only in a unit test."""
        self.setup_r2(backend='file')
        attachment = self._attachment()
        self.assertTrue(self.env['ir.attachment']._local_exists(attachment.store_fname))
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'r2')
        response = self.url_open('/web/image/%s' % attachment.id)
        self.assertEqual(response.status_code, 200, response.text[:300])
        self.assertEqual(response.content, GIF)
