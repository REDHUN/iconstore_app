"""The R2 backend: where settings come from, how object keys are built, what a URL is.

One place reads the configuration, so ``ir.attachment`` and the migration job cannot
disagree about which bucket they are talking to.

Settings precedence, highest first:
  1. an environment variable (``R2_BUCKET`` ...)      -- what Docker / Compose sets
  2. the same key in odoo.conf's ``[options]``        -- what an ops runbook sets
  3. ``ir.config_parameter``                          -- what the admin page writes

So a container keeps the credentials out of the database, while an admin with no shell
can still configure R2 from the browser. A value fixed by the environment is shown
read-only on the settings page rather than silently ignored.
"""
import logging
import os
import time
import uuid

from odoo import _, api, models
from odoo.tools import config

from .r2_client import R2Client, R2Error

_logger = logging.getLogger(__name__)

STORAGE_PARAM = 'ir_attachment.location'
BACKEND_ENV = 'STORAGE_BACKEND'
BACKEND_R2 = 'r2'
BACKEND_FILE = 'file'

# setting -> (ir.config_parameter key, environment variable, default)
SETTINGS = {
    'account_id': ('icon_storage.r2_account_id', 'R2_ACCOUNT_ID', ''),
    'bucket': ('icon_storage.r2_bucket', 'R2_BUCKET', ''),
    'access_key_id': ('icon_storage.r2_access_key_id', 'R2_ACCESS_KEY_ID', ''),
    'secret_access_key': ('icon_storage.r2_secret_access_key', 'R2_SECRET_ACCESS_KEY', ''),
    'endpoint': ('icon_storage.r2_endpoint', 'R2_ENDPOINT', ''),
    'region': ('icon_storage.r2_region', 'R2_REGION', 'auto'),
    'prefix': ('icon_storage.r2_prefix', 'R2_PREFIX', ''),
    'public_base_url': ('icon_storage.r2_public_base_url', 'R2_PUBLIC_BASE_URL', ''),
    'delivery': ('icon_storage.r2_delivery', 'R2_DELIVERY', 'signed'),
    'signed_ttl': ('icon_storage.r2_signed_ttl', 'R2_SIGNED_TTL', '3600'),
    'redirect_images_only': ('icon_storage.r2_redirect_images_only', 'R2_REDIRECT_IMAGES_ONLY', '1'),
    'read_fallback': ('icon_storage.r2_read_fallback', 'R2_READ_FALLBACK', '1'),
    'local_cache': ('icon_storage.r2_local_cache', 'R2_LOCAL_CACHE', '0'),
    'timeout': ('icon_storage.r2_timeout', 'R2_TIMEOUT', '20'),
}
SECRET_SETTINGS = ('secret_access_key',)

# A presigned URL is only worth caching for less than it lives; leave a margin so a
# browser never holds a redirect whose signature has already expired.
SIGNATURE_MARGIN = 300
PUBLIC_MAX_AGE = 86400

# Clients hold a keep-alive session, so they are cached per database and rebuilt only
# when the settings change.
_clients = {}
# Object presence, to keep delivery from paying a HEAD per image request. A key that
# exists never stops existing while any attachment points at it (garbage collection
# only touches keys no attachment references), so positives are cached outright;
# negatives expire, because a missing key is exactly what a migration fixes.
_present = {}
_absent = {}
PRESENT_CACHE_MAX = 100_000
ABSENT_TTL = 30


class IconStorageR2(models.AbstractModel):
    _name = 'icon.storage.r2'
    _description = 'Cloudflare R2 Attachment Backend'

    # ------------------------------------------------------------------
    # settings
    # ------------------------------------------------------------------
    @api.model
    def setting_source(self, name):
        """``'env'``, ``'conf'`` or ``'db'``: who decides this setting's value."""
        _key, env_var, _default = SETTINGS[name]
        if os.environ.get(env_var):
            return 'env'
        if config.get(env_var.lower()):
            return 'conf'
        return 'db'

    @api.model
    def setting(self, name):
        key, env_var, default = SETTINGS[name]
        value = os.environ.get(env_var) or config.get(env_var.lower())
        if not value:
            value = self.env['ir.config_parameter'].sudo().get_param(key, default)
        return (value or '').strip()

    @api.model
    def flag(self, name):
        return self.setting(name) in ('1', 'true', 'True', 'yes', 'on')

    @api.model
    def settings(self):
        return {name: self.setting(name) for name in SETTINGS}

    @api.model
    def endpoint_url(self):
        """R2's S3 endpoint: explicit if given, otherwise derived from the account id."""
        endpoint = self.setting('endpoint')
        if endpoint:
            return endpoint.rstrip('/')
        account = self.setting('account_id')
        return f'https://{account}.r2.cloudflarestorage.com' if account else ''

    @api.model
    def is_configured(self):
        return all(self.setting(name) for name in ('bucket', 'access_key_id', 'secret_access_key')) \
            and bool(self.endpoint_url())

    @api.model
    def backend_source(self):
        """``'env'``, ``'conf'`` or ``'db'``: who decides which backend is in force."""
        if (os.environ.get(BACKEND_ENV) or '').strip() in (BACKEND_FILE, BACKEND_R2):
            return 'env'
        if (config.get(BACKEND_ENV.lower()) or '').strip() in (BACKEND_FILE, BACKEND_R2):
            return 'conf'
        return 'db'

    @api.model
    def backend(self):
        """The selected backend. ``STORAGE_BACKEND`` wins, so a container can come up on
        R2 without anyone opening the settings page."""
        fixed = (os.environ.get(BACKEND_ENV) or config.get(BACKEND_ENV.lower()) or '').strip()
        if fixed in (BACKEND_FILE, BACKEND_R2):
            return fixed
        return self.env['ir.config_parameter'].sudo().get_param(STORAGE_PARAM, BACKEND_FILE)

    @api.model
    def is_enabled(self):
        """R2 is the selected backend and usable."""
        return self.backend() == BACKEND_R2 and self.is_configured()

    @api.model
    def delivery_mode(self):
        mode = self.setting('delivery')
        return mode if mode in ('signed', 'public', 'proxy') else 'signed'

    @api.model
    def signed_ttl(self):
        try:
            return max(60, int(self.setting('signed_ttl')))
        except ValueError:
            return 3600

    # ------------------------------------------------------------------
    # keys and client
    # ------------------------------------------------------------------
    @api.model
    def object_key(self, store_fname):
        """The R2 key for a filestore name. The scattered ``<ab>/<sha1>`` shape is kept
        as-is under the configured prefix, so one name addresses the same bytes in both
        backends and switching storage never rewrites ``store_fname``."""
        prefix = self.setting('prefix').strip('/')
        name = (store_fname or '').strip('/')
        return f'{prefix}/{name}' if prefix else name

    @api.model
    def client(self):
        settings = self.settings()
        fingerprint = (
            self.endpoint_url(), settings['bucket'], settings['access_key_id'],
            settings['secret_access_key'], settings['region'], settings['timeout'],
        )
        cached = _clients.get(self.env.cr.dbname)
        if cached and cached[0] == fingerprint:
            return cached[1]
        try:
            timeout = max(5, int(settings['timeout']))
        except ValueError:
            timeout = 20
        client = R2Client(
            bucket=settings['bucket'],
            access_key=settings['access_key_id'],
            secret_key=settings['secret_access_key'],
            endpoint=self.endpoint_url(),
            region=settings['region'] or 'auto',
            timeout=timeout,
        )
        _clients[self.env.cr.dbname] = (fingerprint, client)
        return client

    @api.model
    def forget_client(self):
        """Drop cached clients and presence after a settings change."""
        _clients.pop(self.env.cr.dbname, None)
        _present.clear()
        _absent.clear()

    # ------------------------------------------------------------------
    # objects
    # ------------------------------------------------------------------
    @api.model
    def _cache_key(self, store_fname):
        return (self.env.cr.dbname, self.object_key(store_fname))

    @api.model
    def note_present(self, store_fname):
        if len(_present) >= PRESENT_CACHE_MAX:
            _present.clear()
        _present[self._cache_key(store_fname)] = True
        _absent.pop(self._cache_key(store_fname), None)

    @api.model
    def has_object(self, store_fname, use_cache=True):
        """Is this object in the bucket? Cached, because delivery asks on every request."""
        cache_key = self._cache_key(store_fname)
        if use_cache:
            if cache_key in _present:
                return True
            seen_at = _absent.get(cache_key)
            if seen_at and time.time() - seen_at < ABSENT_TTL:
                return False
        try:
            exists = self.client().object_exists(self.object_key(store_fname))
        except R2Error as error:
            _logger.warning('R2 presence check failed for %s: %s', store_fname, error)
            return False
        if exists:
            self.note_present(store_fname)
        else:
            _absent[cache_key] = time.time()
        return exists

    @api.model
    def read_object(self, store_fname, size=None):
        """Bytes, or ``b''`` when the object is not there."""
        try:
            data = self.client().get_object(self.object_key(store_fname), size=size)
        except R2Error as error:
            if error.kind != 'not_found':
                _logger.warning('R2 read failed for %s: %s', store_fname, error)
            return b''
        self.note_present(store_fname)
        return data

    @api.model
    def write_object(self, store_fname, data, mimetype=None):
        self.client().put_object(self.object_key(store_fname), data, content_type=mimetype)
        self.note_present(store_fname)
        return store_fname

    @api.model
    def delete_object(self, store_fname):
        key = self.object_key(store_fname)
        self.client().delete_object(key)
        _present.pop((self.env.cr.dbname, key), None)
        return True

    # ------------------------------------------------------------------
    # delivery
    # ------------------------------------------------------------------
    @api.model
    def object_url(self, store_fname, mode=None, mimetype=None):
        """The URL a browser should be redirected to, or None if we cannot build one."""
        mode = mode or self.delivery_mode()
        key = self.object_key(store_fname)
        if mode == 'public':
            base = self.setting('public_base_url').rstrip('/')
            return f'{base}/{key}' if base else None
        if mode == 'signed':
            response_headers = {'response-content-type': mimetype} if mimetype else None
            try:
                return self.client().presign_get(
                    key, expires=self.signed_ttl(), response_headers=response_headers)
            except R2Error as error:
                _logger.warning('R2 presign failed for %s: %s', store_fname, error)
        return None

    @api.model
    def redirect_max_age(self, mode=None):
        """How long a redirect may be cached. Never longer than its signature lives."""
        mode = mode or self.delivery_mode()
        if mode == 'public':
            return PUBLIC_MAX_AGE
        return max(60, self.signed_ttl() - SIGNATURE_MARGIN)

    # ------------------------------------------------------------------
    # diagnostics
    # ------------------------------------------------------------------
    @api.model
    def probe(self):
        """Round-trip a throwaway object: PUT, GET, compare, DELETE.

        Returns ``(ok, message)``. Never raises: it exists to explain failures.
        """
        if not self.is_configured():
            return False, _('Cloudflare R2 is not configured yet: set the account id, bucket and keys.')
        key = self.object_key('_probe/%s' % uuid.uuid4().hex)
        payload = b'icon-storage-probe'
        client = self.client()
        started = time.time()
        try:
            client.put_object(key, payload, content_type='application/octet-stream')
        except R2Error as error:
            return False, _('Upload failed (%(kind)s): %(message)s', kind=error.kind, message=str(error))
        try:
            echoed = client.get_object(key)
        except R2Error as error:
            return False, _('Upload worked, download failed (%(kind)s): %(message)s',
                            kind=error.kind, message=str(error))
        finally:
            try:
                client.delete_object(key)
            except R2Error as error:
                _logger.warning('R2 probe left %s behind: %s', key, error)
        elapsed = int((time.time() - started) * 1000)
        if echoed != payload:
            return False, _('The bucket returned different bytes than were written.')
        return True, _('Connected to bucket "%(bucket)s" in %(ms)s ms: upload, download and delete all worked.',
                       bucket=self.setting('bucket'), ms=elapsed)
