"""The request path itself: signing a real call, reading the answer, handling failure.

The other tests check the signing maths and replace the whole client with a fake, so
between them they never execute ``_request``. That gap let a NameError in the signing
path reach a running server, where the only symptom was a traceback on *Test
connection*. These drive the real client against a stub transport instead.
"""
import hashlib
from unittest.mock import patch

from odoo.tests.common import BaseCase

from odoo.addons.icon_storage.models import r2_client
from odoo.addons.icon_storage.models.r2_client import R2Client, R2Error

LIST_XML = """<?xml version="1.0" encoding="UTF-8"?>
<ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">
  <IsTruncated>true</IsTruncated>
  <NextContinuationToken>page2</NextContinuationToken>
  <Contents><Key>ab/abcdef</Key><Size>12</Size></Contents>
  <Contents><Key>cd/cdefgh</Key><Size>34</Size></Contents>
</ListBucketResult>"""


class StubResponse:
    def __init__(self, status_code=200, content=b'', headers=None, text=None):
        self.status_code = status_code
        self.content = content
        self.headers = headers or {}
        self.text = text if text is not None else content.decode('utf-8', 'replace')


class StubSession:
    """Captures what the client sent and answers with what it was told to."""

    def __init__(self, *responses):
        self.responses = list(responses) or [StubResponse()]
        self.calls = []

    def request(self, method, url, data=None, headers=None, timeout=None):
        self.calls.append({'method': method, 'url': url, 'data': data,
                           'headers': headers, 'timeout': timeout})
        answer = self.responses.pop(0) if len(self.responses) > 1 else self.responses[0]
        if isinstance(answer, Exception):
            raise answer
        return answer


class TestR2Transport(BaseCase):

    def _client(self, *responses):
        session = StubSession(*responses)
        client = R2Client(
            bucket='icon-test', access_key='AKIAEXAMPLE', secret_key='secret',
            endpoint='https://acc.r2.cloudflarestorage.com', session=session)
        return client, session

    # ------------------------------------------------------------------
    # a signed request
    # ------------------------------------------------------------------
    def test_put_sends_a_signed_request_to_the_right_url(self):
        client, session = self._client()
        client.put_object('ab/abcdef', b'payload', content_type='image/png')
        call = session.calls[0]
        self.assertEqual(call['method'], 'PUT')
        self.assertEqual(call['url'],
                         'https://acc.r2.cloudflarestorage.com/icon-test/ab/abcdef')
        self.assertEqual(call['data'], b'payload')

        headers = call['headers']
        self.assertEqual(headers['host'], 'acc.r2.cloudflarestorage.com')
        self.assertEqual(headers['x-amz-content-sha256'],
                         hashlib.sha256(b'payload').hexdigest())
        self.assertEqual(headers['content-type'], 'image/png')
        self.assertRegex(headers['x-amz-date'], r'^\d{8}T\d{6}Z$')

        auth = headers['Authorization']
        self.assertTrue(auth.startswith('AWS4-HMAC-SHA256 Credential=AKIAEXAMPLE/'))
        self.assertIn('/auto/s3/aws4_request', auth)
        self.assertIn('SignedHeaders=content-type;host;x-amz-content-sha256;x-amz-date', auth)
        self.assertRegex(auth, r'Signature=[0-9a-f]{64}$')

    def test_every_signed_header_is_actually_sent(self):
        """A header that is signed but not sent, or vice versa, is a guaranteed 403."""
        client, session = self._client()
        client.put_object('ab/abcdef', b'payload', content_type='image/png')
        headers = session.calls[0]['headers']
        signed = headers['Authorization'].split('SignedHeaders=')[1].split(',')[0]
        sent = {name.lower() for name in headers}
        for name in signed.split(';'):
            self.assertIn(name, sent, '%s is signed but never sent' % name)

    def test_a_bodyless_request_signs_the_empty_payload_hash(self):
        client, session = self._client(StubResponse(content=b'bytes'))
        client.get_object('ab/abcdef')
        self.assertEqual(session.calls[0]['headers']['x-amz-content-sha256'],
                         hashlib.sha256(b'').hexdigest())

    def test_a_listing_signs_and_sends_its_query(self):
        client, session = self._client(StubResponse(content=LIST_XML.encode()))
        keys, token = client.list_objects(prefix='prod/', token='abc')
        url = session.calls[0]['url']
        self.assertIn('list-type=2', url)
        self.assertIn('prefix=prod%2F', url)
        self.assertIn('continuation-token=abc', url)
        self.assertEqual([k['key'] for k in keys], ['ab/abcdef', 'cd/cdefgh'])
        self.assertEqual(keys[0]['size'], 12)
        self.assertEqual(token, 'page2')

    # ------------------------------------------------------------------
    # answers
    # ------------------------------------------------------------------
    def test_get_returns_the_body(self):
        client, _session = self._client(StubResponse(content=b'the bytes'))
        self.assertEqual(client.get_object('ab/abcdef'), b'the bytes')

    def test_head_reports_size_and_etag(self):
        client, _session = self._client(
            StubResponse(headers={'Content-Length': '42', 'ETag': '"abc"'}))
        self.assertEqual(client.head_object('ab/abcdef')['size'], 42)

    def test_head_asks_for_an_untransformed_response(self):
        """Cloudflare gzips a compressible HEAD reply if we let it, and a compressed
        reply has no Content-Length for the stored object. Asking for identity is what
        makes the size answer mean anything."""
        client, session = self._client(
            StubResponse(headers={'Content-Length': '42', 'ETag': '"abc"'}))
        client.head_object('ab/abcdef')
        sent = {name.lower(): value for name, value in session.calls[0]['headers'].items()}
        self.assertEqual(sent.get('accept-encoding'), 'identity')

    def test_a_compressed_head_reply_reports_an_unknown_size_not_zero(self):
        """The real failure this guards: R2 answered a verified upload with a weak
        etag and no Content-Length, and reading that as 0 made a perfectly stored
        316-byte object fail with "uploaded 0 of 316 bytes"."""
        client, _session = self._client(StubResponse(headers={
            'ETag': 'W/"549cc26c5bdb5562fc102288486cc051"',
            'Content-Encoding': 'gzip',
            'Content-Type': 'application/xml',
        }))
        head = client.head_object('ab/abcdef')
        self.assertIsNone(head['size'], 'no size is not a size of zero')
        self.assertEqual(head['etag'], '549cc26c5bdb5562fc102288486cc051',
                         "a transformation's weak etag must be unwrapped")

    def test_a_missing_object_is_not_found_rather_than_an_error(self):
        client, _session = self._client(StubResponse(status_code=404))
        with self.assertRaises(R2Error) as caught:
            client.get_object('ab/abcdef')
        self.assertEqual(caught.exception.kind, 'not_found')
        self.assertFalse(client.object_exists('ab/abcdef'))

    def test_deleting_something_already_gone_is_success(self):
        client, _session = self._client(StubResponse(status_code=404))
        self.assertTrue(client.delete_object('ab/abcdef'))

    # ------------------------------------------------------------------
    # failure
    # ------------------------------------------------------------------
    def test_a_signature_rejection_is_diagnosed_not_just_repeated(self):
        body = ('<?xml version="1.0" encoding="UTF-8"?><Error>'
                '<Code>SignatureDoesNotMatch</Code><Message>no match</Message>'
                '<StringToSign>AWS4-HMAC-SHA256\nsomething\nelse\nentirely</StringToSign>'
                '</Error>')
        client, _session = self._client(StubResponse(status_code=403, text=body))
        with self.assertRaises(R2Error) as caught:
            client.put_object('ab/abcdef', b'payload')
        self.assertEqual(caught.exception.kind, 'auth')
        self.assertIn('different string', str(caught.exception))

    def test_server_errors_are_retried_then_given_up_on(self):
        with patch.object(r2_client, 'RETRY_DELAYS', (0, 0)):
            client, session = self._client(StubResponse(status_code=503, text='<Error/>'))
            with self.assertRaises(R2Error) as caught:
                client.get_object('ab/abcdef')
        self.assertEqual(caught.exception.kind, 'server')
        self.assertEqual(len(session.calls), 3, 'one try plus two retries')

    def test_a_transient_failure_is_retried_and_then_succeeds(self):
        import requests
        with patch.object(r2_client, 'RETRY_DELAYS', (0, 0)):
            client, session = self._client(
                requests.exceptions.ConnectionError('reset'),
                StubResponse(content=b'second time lucky'))
            self.assertEqual(client.get_object('ab/abcdef'), b'second time lucky')
        self.assertEqual(len(session.calls), 2)

    def test_a_client_error_is_not_retried(self):
        client, session = self._client(StubResponse(status_code=400, text='<Error/>'))
        with self.assertRaises(R2Error) as caught:
            client.get_object('ab/abcdef')
        self.assertEqual(caught.exception.kind, 'request')
        self.assertEqual(len(session.calls), 1, 'retrying a bad request only wastes time')
