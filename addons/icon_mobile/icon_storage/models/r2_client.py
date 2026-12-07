"""Minimal S3-compatible client for Cloudflare R2, signed with AWS Signature Version 4.

Why not boto3: the attachment store needs single-object GET / PUT / HEAD / DELETE, a
prefix listing and a presigned GET. Signing those by hand costs about 150 lines and
keeps this addon on ``requests``, which the project already ships. boto3 would mean a
new system package in the Docker image and a manual pip install into the bundled
Python of the native Windows Odoo.

The module holds no Odoo imports on purpose: it is plain Python, so the signing can be
unit-tested (and was, against the published AWS test suite) without a database.
"""
import datetime
import hashlib
import hmac
import logging
import time
import xml.etree.ElementTree as ElementTree
from urllib.parse import quote, urlsplit

import requests

_logger = logging.getLogger(__name__)

ALGORITHM = 'AWS4-HMAC-SHA256'
SERVICE = 's3'
EMPTY_SHA256 = hashlib.sha256(b'').hexdigest()
UNSIGNED_PAYLOAD = 'UNSIGNED-PAYLOAD'
S3_NS = '{http://s3.amazonaws.com/doc/2006-03-01/}'
# A network blip or a 5xx is worth one more go; a 4xx never is.
RETRY_KINDS = ('network', 'server')
RETRY_DELAYS = (0.5, 1.5)


class R2Error(Exception):
    """An R2 call that did not work, and why.

    ``kind`` tells the caller what to do about it:
    ``config``    credentials or bucket missing -- nothing will work until an admin fixes it.
    ``auth``      the keys are wrong or lack permission on this bucket/prefix.
    ``not_found`` the object is not there (a normal answer for a read-through miss).
    ``request``   we sent something malformed; a bug, not a transient fault.
    ``network``   timeout or connection failure, worth retrying.
    ``server``    R2 answered 5xx, worth retrying.
    """

    def __init__(self, kind, message, status=None):
        super().__init__(message)
        self.kind = kind
        self.status = status


def quote_segment(value):
    """URI-encode one path segment the way SigV4 wants it (``/`` encoded too)."""
    return quote(value, safe='')


def canonical_query(query):
    """``X-Amz-*`` and friends, sorted and encoded as the canonical request requires."""
    pairs = sorted((quote_segment(str(k)), quote_segment(str(v))) for k, v in (query or {}).items())
    return '&'.join(f'{k}={v}' for k, v in pairs)


def signing_key(secret, datestamp, region, service=SERVICE):
    key = ('AWS4' + secret).encode()
    for part in (datestamp, region, service, 'aws4_request'):
        key = hmac.new(key, part.encode(), hashlib.sha256).digest()
    return key


def signature(secret, datestamp, region, string_to_sign, service=SERVICE):
    return hmac.new(
        signing_key(secret, datestamp, region, service),
        string_to_sign.encode(),
        hashlib.sha256,
    ).hexdigest()


def canonical_request(method, uri, query, headers, payload_hash):
    """The canonical request, plus the signed-header list and query string it implies."""
    folded = {k.lower().strip(): ' '.join(str(v).split()) for k, v in headers.items()}
    signed_headers = ';'.join(sorted(folded))
    canonical_headers = ''.join(f'{k}:{folded[k]}\n' for k in sorted(folded))
    cquery = canonical_query(query)
    creq = '\n'.join([method, uri, cquery, canonical_headers, signed_headers, payload_hash])
    return creq, signed_headers, cquery


def string_to_sign(amz_date, scope, creq):
    return '\n'.join([ALGORITHM, amz_date, scope, hashlib.sha256(creq.encode()).hexdigest()])


class R2Client:
    """One bucket on one R2 account. Cheap to build; holds a keep-alive session."""

    def __init__(self, bucket, access_key, secret_key, endpoint,
                 region='auto', timeout=20, session=None):
        missing = [name for name, value in (
            ('bucket', bucket), ('access key', access_key),
            ('secret key', secret_key), ('endpoint', endpoint),
        ) if not value]
        if missing:
            raise R2Error('config', 'Cloudflare R2 is not configured: missing %s.' % ', '.join(missing))
        # Credentials arrive by copy-paste. A trailing newline or a stray space is
        # invisible in the form and produces SignatureDoesNotMatch, which reads as a
        # wrong key, so strip them here rather than let anybody hunt for it.
        self.bucket = bucket.strip()
        self.access_key = access_key.strip()
        self.secret_key = secret_key.strip()
        self.endpoint = endpoint.strip().rstrip('/')
        self.region = (region or 'auto').strip()
        self.timeout = timeout
        self.host = urlsplit(self.endpoint).netloc
        self.session = session or requests.Session()

    # ------------------------------------------------------------------
    # signing
    # ------------------------------------------------------------------
    def _uri(self, key):
        """Path-style object URI: ``/<bucket>/<key>``, each segment encoded."""
        if not key:
            return '/' + quote_segment(self.bucket)
        encoded = '/'.join(quote_segment(part) for part in key.split('/'))
        return '/%s/%s' % (quote_segment(self.bucket), encoded)

    def _authorized_headers(self, method, key, query, headers, payload_hash, now=None):
        now = now or datetime.datetime.now(datetime.timezone.utc)
        amz_date = now.strftime('%Y%m%dT%H%M%SZ')
        datestamp = amz_date[:8]
        signed = {'host': self.host, 'x-amz-date': amz_date, 'x-amz-content-sha256': payload_hash}
        signed.update(headers or {})
        creq, signed_headers, cquery = canonical_request(
            method, self._uri(key), query, signed, payload_hash)
        scope = f'{datestamp}/{self.region}/{SERVICE}/aws4_request'
        sts = string_to_sign(amz_date, scope, creq)
        sig = signature(self.secret_key, datestamp, self.region, sts)
        signed['Authorization'] = (
            f'{ALGORITHM} Credential={self.access_key}/{scope}, '
            f'SignedHeaders={signed_headers}, Signature={sig}'
        )
        return signed, cquery, sts

    def presign_get(self, key, expires=3600, response_headers=None, now=None):
        """A URL that serves ``key`` for ``expires`` seconds without credentials."""
        now = now or datetime.datetime.now(datetime.timezone.utc)
        amz_date = now.strftime('%Y%m%dT%H%M%SZ')
        datestamp = amz_date[:8]
        scope = f'{datestamp}/{self.region}/{SERVICE}/aws4_request'
        query = {
            'X-Amz-Algorithm': ALGORITHM,
            'X-Amz-Credential': f'{self.access_key}/{scope}',
            'X-Amz-Date': amz_date,
            'X-Amz-Expires': str(int(expires)),
            'X-Amz-SignedHeaders': 'host',
        }
        query.update(response_headers or {})
        creq, _signed_headers, cquery = canonical_request(
            'GET', self._uri(key), query, {'host': self.host}, UNSIGNED_PAYLOAD)
        sig = signature(self.secret_key, datestamp, self.region, string_to_sign(amz_date, scope, creq))
        return f'{self.endpoint}{self._uri(key)}?{cquery}&X-Amz-Signature={sig}'

    # ------------------------------------------------------------------
    # transport
    # ------------------------------------------------------------------
    def _request(self, method, key, data=None, query=None, headers=None):
        payload_hash = hashlib.sha256(data).hexdigest() if data else EMPTY_SHA256
        last = None
        for attempt in range(len(RETRY_DELAYS) + 1):
            try:
                return self._request_once(method, key, data, query, headers, payload_hash)
            except R2Error as error:
                last = error
                if error.kind not in RETRY_KINDS or attempt == len(RETRY_DELAYS):
                    raise
                _logger.info('R2 %s %s failed (%s), retrying: %s', method, key, error.kind, error)
                time.sleep(RETRY_DELAYS[attempt])
        raise last

    def _request_once(self, method, key, data, query, headers, payload_hash):
        signed, cquery, sts = self._authorized_headers(method, key, query, headers, payload_hash)
        url = self.endpoint + self._uri(key) + (('?' + cquery) if cquery else '')
        try:
            response = self.session.request(
                method, url, data=data, headers=signed, timeout=self.timeout)
        except requests.exceptions.RequestException as error:
            raise R2Error('network', str(error) or error.__class__.__name__)
        status = response.status_code
        if status in (401, 403):
            raise R2Error('auth', self._explain_auth(response, sts), status)
        if status == 404:
            raise R2Error('not_found', 'No such object: %s' % key, status)
        if status >= 500:
            raise R2Error('server', self._explain(response, 'R2 is unavailable'), status)
        if status >= 400:
            raise R2Error('request', self._explain(response, 'R2 rejected the request'), status)
        return response

    @classmethod
    def _explain_auth(cls, response, our_sts):
        """Say *why* a 403 happened, which the raw error cannot.

        On ``SignatureDoesNotMatch`` the service echoes the string it signed. That
        string ends in the hash of the canonical request, so comparing it with ours
        separates the only two possible causes: if the strings match, the request was
        built identically on both sides and only the secret can differ; if they do not,
        the request was canonicalised differently and the secret is irrelevant.
        """
        body = response.text or ''
        if 'SignatureDoesNotMatch' not in body:
            return cls._explain(response, 'R2 refused the credentials')
        their_sts = cls._element_text(body, 'StringToSign')
        if not their_sts:
            return cls._explain(response, 'R2 refused the credentials')
        if their_sts.split() == (our_sts or '').split():
            return (
                'The secret access key is wrong. Everything else about the request is '
                'correct: R2 rebuilt exactly the same string to sign from it, and only '
                'the key used to sign that string differs. Copy the Secret Access Key '
                'from the R2 API token screen again -- it is shown once, it is not the '
                '"Token value", and it is not the Access Key ID. If you no longer have '
                'it, create a new R2 API token with Object Read & Write.'
            )
        return (
            'The request was signed with a different string than R2 expected, so this '
            'is not about the key, and re-pasting it will not help.'
            '\nR2 signed:   %s'
            '\nWe signed:   %s'
            % (' | '.join(their_sts.split('\n')),
               ' | '.join((our_sts or '').split('\n')))
        )

    @staticmethod
    def _element_text(body, tag):
        try:
            return (ElementTree.fromstring(body).findtext(tag) or '').strip()
        except ElementTree.ParseError:
            return ''

    @staticmethod
    def _explain(response, fallback):
        """R2 answers errors as XML; surface its own message, it is usually precise."""
        body = (response.text or '')[:500]
        try:
            root = ElementTree.fromstring(body)
            code = (root.findtext('Code') or '').strip()
            message = (root.findtext('Message') or '').strip()
            if code or message:
                return f'{fallback} ({response.status_code} {code}): {message}'.strip()
        except ElementTree.ParseError:
            pass
        return f'{fallback} ({response.status_code}): {body}'.strip()

    # ------------------------------------------------------------------
    # objects
    # ------------------------------------------------------------------
    def put_object(self, key, data, content_type=None):
        headers = {'content-type': content_type} if content_type else {}
        self._request('PUT', key, data=data, headers=headers)
        return len(data)

    def get_object(self, key, size=None):
        response = self._request('GET', key)
        return response.content[:size] if size else response.content

    def head_object(self, key):
        """``{'size': int|None, 'etag': str}``, or raises ``R2Error('not_found')``.

        ``accept-encoding: identity`` is not politeness, it is what makes the answer
        usable. ``requests`` asks for gzip by default; Cloudflare then compresses the
        response for a compressible content type, and a compressed response carries no
        ``Content-Length`` for the stored object and only a *weak* ETag (``W/"..."``),
        because both now describe a transformation of the object rather than the object.
        Reading that reply as ``size: 0`` makes a correctly stored file look empty --
        which is exactly how a verified migration reports "uploaded 0 of 316 bytes"
        about an object it has stored perfectly.

        ``size`` is ``None``, never ``0``, when the header is missing: no size and a
        size of zero are different answers, and only one of them is a reason to worry.
        """
        response = self._request('HEAD', key, headers={'accept-encoding': 'identity'})
        length = response.headers.get('Content-Length')
        etag = (response.headers.get('ETag') or '').strip()
        if etag.startswith('W/'):  # a transformation's etag is not the object's
            etag = etag[2:]
        return {
            'size': int(length) if length is not None else None,
            'etag': etag.strip('"'),
            'mimetype': response.headers.get('Content-Type') or '',
        }

    def object_exists(self, key):
        try:
            self.head_object(key)
            return True
        except R2Error as error:
            if error.kind == 'not_found':
                return False
            raise

    def delete_object(self, key):
        try:
            self._request('DELETE', key)
        except R2Error as error:
            if error.kind != 'not_found':  # already gone is the outcome we wanted
                raise
        return True

    def list_objects(self, prefix='', token=None, max_keys=1000):
        """One page: ``(keys, next_token)``. ``next_token`` is None on the last page."""
        query = {'list-type': '2', 'max-keys': str(max_keys)}
        if prefix:
            query['prefix'] = prefix
        if token:
            query['continuation-token'] = token
        response = self._request('GET', '', query=query)
        root = ElementTree.fromstring(response.content)
        keys = [
            {'key': node.findtext(S3_NS + 'Key'), 'size': int(node.findtext(S3_NS + 'Size') or 0)}
            for node in root.findall(S3_NS + 'Contents')
        ]
        truncated = (root.findtext(S3_NS + 'IsTruncated') or '').lower() == 'true'
        return keys, (root.findtext(S3_NS + 'NextContinuationToken') if truncated else None)
