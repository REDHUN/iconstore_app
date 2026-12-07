"""Signature Version 4, checked against AWS's own published example.

The canonical request below is quoted verbatim from the AWS documentation's
"get-vanilla" case, and the expected signature was reproduced independently before it
was pinned here. If a refactor breaks the signing, this is the test that says so --
without it, the only symptom would be R2 answering 403 in production.
"""
import datetime
from urllib.parse import parse_qs, urlsplit

from odoo.tests.common import BaseCase

from odoo.addons.icon_storage.models.r2_client import (
    R2Client, R2Error, canonical_request, signature, string_to_sign,
)

VECTOR_SECRET = 'wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY'
VECTOR_CANONICAL = (
    'GET\n'
    '/\n'
    '\n'
    'host:example.amazonaws.com\n'
    'x-amz-date:20150830T123600Z\n'
    '\n'
    'host;x-amz-date\n'
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'
)
VECTOR_SIGNATURE = '5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31'


class TestR2Signing(BaseCase):

    def test_canonical_request_matches_aws_example(self):
        creq, signed_headers, cquery = canonical_request(
            'GET', '/', {},
            {'Host': 'example.amazonaws.com', 'X-Amz-Date': '20150830T123600Z'},
            'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855')
        self.assertEqual(creq, VECTOR_CANONICAL)
        self.assertEqual(signed_headers, 'host;x-amz-date')
        self.assertEqual(cquery, '')

    def test_signature_matches_aws_example(self):
        sts = string_to_sign(
            '20150830T123600Z', '20150830/us-east-1/service/aws4_request', VECTOR_CANONICAL)
        self.assertEqual(
            signature(VECTOR_SECRET, '20150830', 'us-east-1', sts, service='service'),
            VECTOR_SIGNATURE)

    def test_headers_are_folded_and_sorted(self):
        """Canonical headers must be lower-cased, whitespace-collapsed and sorted."""
        creq, signed_headers, _q = canonical_request(
            'PUT', '/b/k', {},
            {'X-Amz-Date': '20150830T123600Z', 'Host': 'h', 'Content-Type': 'image/png'},
            'hash')
        self.assertEqual(signed_headers, 'content-type;host;x-amz-date')
        self.assertIn('content-type:image/png\nhost:h\nx-amz-date:20150830T123600Z\n', creq)

    def test_query_is_sorted_and_encoded(self):
        _creq, _sh, cquery = canonical_request(
            'GET', '/b', {'b': '2', 'a': 'x y', 'list-type': '2'}, {'host': 'h'}, 'hash')
        self.assertEqual(cquery, 'a=x%20y&b=2&list-type=2')

    def test_object_uri_is_path_style_and_encoded(self):
        client = self._client()
        self.assertEqual(client._uri('ab/abcdef'), '/icon-test/ab/abcdef')
        self.assertEqual(client._uri(''), '/icon-test')
        self.assertEqual(client._uri('a b/c+d'), '/icon-test/a%20b/c%2Bd')

    def test_presigned_url_carries_every_required_parameter(self):
        url = self._client().presign_get(
            'ab/abcdef', expires=900,
            now=datetime.datetime(2026, 12, 7, 10, 0, tzinfo=datetime.timezone.utc))
        parts = urlsplit(url)
        query = parse_qs(parts.query)
        self.assertEqual(parts.path, '/icon-test/ab/abcdef')
        self.assertEqual(query['X-Amz-Algorithm'], ['AWS4-HMAC-SHA256'])
        self.assertEqual(query['X-Amz-Expires'], ['900'])
        self.assertEqual(query['X-Amz-SignedHeaders'], ['host'])
        self.assertEqual(query['X-Amz-Date'], ['20261207T100000Z'])
        self.assertEqual(query['X-Amz-Credential'], ['AKIAEXAMPLE/20261207/auto/s3/aws4_request'])
        self.assertEqual(len(query['X-Amz-Signature'][0]), 64)

    def test_presigned_signature_depends_on_the_secret(self):
        when = datetime.datetime(2026, 12, 7, 10, 0, tzinfo=datetime.timezone.utc)
        first = self._client().presign_get('ab/abcdef', now=when)
        other = self._client(secret='another-secret').presign_get('ab/abcdef', now=when)
        self.assertNotEqual(
            parse_qs(urlsplit(first).query)['X-Amz-Signature'],
            parse_qs(urlsplit(other).query)['X-Amz-Signature'])

    def test_missing_configuration_is_refused_at_construction(self):
        with self.assertRaises(R2Error) as caught:
            R2Client(bucket='', access_key='', secret_key='', endpoint='')
        self.assertEqual(caught.exception.kind, 'config')

    def _client(self, secret='secret'):
        return R2Client(
            bucket='icon-test', access_key='AKIAEXAMPLE', secret_key=secret,
            endpoint='https://acc.r2.cloudflarestorage.com')


class FakeResponse:
    def __init__(self, text, status_code=403):
        self.text = text
        self.status_code = status_code
        self.headers = {}


def error_body(string_to_sign):
    return (
        '<?xml version="1.0" encoding="UTF-8"?><Error>'
        '<Code>SignatureDoesNotMatch</Code>'
        '<Message>The request signature we calculated does not match the signature '
        'you provided.</Message>'
        '<StringToSign>%s</StringToSign></Error>' % string_to_sign
    )


class TestR2AuthDiagnosis(BaseCase):
    """A 403 has two possible causes and they need opposite answers, so the client
    separates them by comparing what R2 says it signed with what we signed."""

    STS = ('AWS4-HMAC-SHA256\n20261207T012623Z\n20261207/auto/s3/aws4_request\n'
           '7d1a42ff4c4511ce0b0520a3b7ba6a1178397686844e59389051f1c11ee78726')

    def test_a_matching_string_to_sign_means_the_secret_is_wrong(self):
        message = R2Client._explain_auth(FakeResponse(error_body(self.STS)), self.STS)
        self.assertIn('secret access key is wrong', message)
        self.assertIn('shown once', message)

    def test_whitespace_differences_do_not_change_the_verdict(self):
        """R2 returns the string with its newlines; the comparison is on the parts."""
        message = R2Client._explain_auth(
            FakeResponse(error_body(self.STS.replace('\n', ' '))), self.STS)
        self.assertIn('secret access key is wrong', message)

    def test_a_different_string_to_sign_blames_the_request_not_the_key(self):
        theirs = self.STS.replace('7d1a42ff', '0000beef')
        message = R2Client._explain_auth(FakeResponse(error_body(theirs)), self.STS)
        self.assertIn('different string', message)
        self.assertNotIn('secret access key is wrong', message)
        self.assertIn('0000beef', message)
        self.assertIn('7d1a42ff', message)

    def test_other_403s_still_report_what_r2_said(self):
        body = ('<?xml version="1.0" encoding="UTF-8"?><Error><Code>AccessDenied</Code>'
                '<Message>No permission on this bucket</Message></Error>')
        message = R2Client._explain_auth(FakeResponse(body), self.STS)
        self.assertIn('AccessDenied', message)
        self.assertIn('No permission on this bucket', message)

    def test_credentials_are_stripped_of_pasted_whitespace(self):
        client = R2Client(bucket=' icon-test\n', access_key=' AKIAEXAMPLE ',
                          secret_key='secret\r\n',
                          endpoint=' https://acc.r2.cloudflarestorage.com/ ')
        self.assertEqual(client.bucket, 'icon-test')
        self.assertEqual(client.access_key, 'AKIAEXAMPLE')
        self.assertEqual(client.secret_key, 'secret')
        self.assertEqual(client.endpoint, 'https://acc.r2.cloudflarestorage.com')
        self.assertEqual(client.host, 'acc.r2.cloudflarestorage.com')
