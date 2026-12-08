"""Attachment storage on Cloudflare R2, selected by ``ir_attachment.location = r2``.

Odoo already reads that parameter in ``_storage()``, so the switch itself is the
standard mechanism; what is added here is the ``r2`` branch of the four storage
primitives, plus delivery.

Two decisions shape everything below.

**The key never changes.** An attachment's ``store_fname`` stays the scattered
``<ab>/<sha1>`` name Odoo already writes, and R2 stores it under the same name
(behind the configured prefix). So the backends are two places holding the same
named bytes, and selecting one is a one-parameter flip, never a data rewrite.

**Reads fall through.** A read looks in the local filestore first (a stat is cheaper
than a network round trip, and migrated files are still there), then in R2. Because
of that, the selector is never destructive in either direction and images keep
serving while a migration is halfway done.
"""
import hashlib
import logging
import os

from odoo import api, models
from odoo.http import Stream

from .r2_client import R2Error
from .icon_storage_r2 import BACKEND_R2

_logger = logging.getLogger(__name__)


class IrAttachment(models.Model):
    _inherit = 'ir.attachment'

    # ------------------------------------------------------------------
    # helpers
    # ------------------------------------------------------------------
    @api.model
    def _r2(self):
        return self.env['icon.storage.r2']

    @api.model
    def _local_exists(self, fname):
        if not fname:
            return False
        try:
            return os.path.exists(self._full_path(fname))
        except (OSError, ValueError):
            return False

    @api.model
    def _file_read_local(self, fname, size=None):
        """Bytes from the local filestore only, whatever backend is selected.

        The migration needs to read one specific side, so it cannot use ``_file_read``,
        which deliberately falls through to the other one.
        """
        return super()._file_read(fname, size)

    @api.model
    def _local_write(self, fname, data):
        """Write bytes into the local filestore under an existing key (no re-hashing).

        Used by a migration out of R2 and by the optional local read cache, both of
        which already know the name the bytes belong under.
        """
        full_path = self._full_path(fname)
        dirname = os.path.dirname(full_path)
        if not os.path.isdir(dirname):
            os.makedirs(dirname, exist_ok=True)
        if not os.path.exists(full_path):
            with open(full_path, 'wb') as handle:
                handle.write(data)
        return fname

    @api.model
    def _r2_key_for(self, bin_value, checksum):
        """``<ab>/<sha1>``, the same name the filestore would have used."""
        return checksum[:2] + '/' + checksum

    # ------------------------------------------------------------------
    # storage primitives
    # ------------------------------------------------------------------
    @api.model
    def _get_storage_domain(self):
        # Core keys this by backend name and would raise KeyError on 'r2'. Under R2 the
        # attachments still needing a move are the ones held in the database.
        if self._storage() == BACKEND_R2:
            return [('db_datas', '!=', False)]
        return super()._get_storage_domain()

    @api.model
    def _file_write(self, bin_value, checksum):
        if self._storage() != BACKEND_R2:
            return super()._file_write(bin_value, checksum)
        r2 = self._r2()
        fname = self._r2_key_for(bin_value, checksum)
        try:
            if not r2.has_object(fname):
                r2.write_object(fname, bin_value)
            return fname
        except R2Error as error:
            # Losing an upload is worse than ignoring the backend choice: keep the bytes
            # locally and shout, so nothing a user submitted is dropped on the floor.
            _logger.error('R2 write failed for %s, falling back to the local filestore: %s',
                          fname, error)
            return super()._file_write(bin_value, checksum)

    @api.model
    def _file_read(self, fname, size=None):
        if self._local_exists(fname):
            return super()._file_read(fname, size)
        r2 = self._r2()
        if fname and r2.is_configured() and (r2.backend() == BACKEND_R2 or r2.flag('read_fallback')):
            data = r2.read_object(fname, size=size)
            if data:
                if r2.flag('local_cache') and size is None:
                    try:
                        self._local_write(fname, data)
                    except OSError:
                        _logger.info('Could not cache %s locally', fname, exc_info=True)
                return data
        return super()._file_read(fname, size)

    @api.model
    def _file_delete(self, fname):
        """Never delete straight away: several attachments can share one sha1."""
        if self._storage() == BACKEND_R2:
            return self.env['icon.storage.gc.entry'].sudo().mark(fname)
        return super()._file_delete(fname)

    # ------------------------------------------------------------------
    # delivery
    # ------------------------------------------------------------------
    def _to_http_stream(self):
        """Serve the bytes from R2 when they live there.

        Core builds a local-path stream whenever ``store_fname`` is set, which is wrong
        for a remote backend. In ``signed``/``public`` delivery this answers a redirect
        (Odoo's ``Stream(type='url')`` turns into a 302 with ``Cache-Control``), so
        Cloudflare serves the bytes and no app or API URL has to change. ``proxy``
        delivery streams them through Odoo instead, keeping every response header and
        access check exactly as it was.
        """
        self.ensure_one()
        r2 = self._r2()
        if self.store_fname and r2.is_enabled():
            stream = self._r2_redirect_stream(r2)
            if stream:
                return stream
            if not self._local_exists(self.store_fname):
                stream = self._r2_proxy_stream(r2)
                if stream:
                    return stream
        return super()._to_http_stream()

    def _r2_redirect_stream(self, r2):
        mode = r2.delivery_mode()
        if mode == 'proxy':
            return None
        if r2.flag('redirect_images_only') and not (self.mimetype or '').startswith('image/'):
            # Bundles, PDFs and downloads keep their exact headers (a redirect cannot
            # carry Content-Disposition), and only the bulky image traffic is offloaded.
            return None
        if not r2.has_object(self.store_fname):
            return None
        url = r2.object_url(self.store_fname, mode, mimetype=self.mimetype)
        if not url:
            return None
        return Stream(
            type='url',
            url=url,
            mimetype=self.mimetype,
            download_name=self.name,
            etag=self.checksum,
            public=self.public,
            # Must be non-zero: ir.binary swaps in the placeholder image for a stream
            # whose size reads as 0, which would hide every redirected image.
            size=self.file_size or 1,
            last_modified=self.write_date,
            max_age=r2.redirect_max_age(mode),
        )

    def _r2_proxy_stream(self, r2):
        data = r2.read_object(self.store_fname)
        if not data:
            return None
        return Stream(
            type='data',
            data=data,
            mimetype=self.mimetype,
            download_name=self.name,
            etag=self.checksum,
            public=self.public,
            size=len(data),
            last_modified=self.write_date,
        )

    # ------------------------------------------------------------------
    # integrity
    # ------------------------------------------------------------------
    @api.model
    def _sha1_of(self, data):
        return hashlib.sha1(data, usedforsecurity=False).hexdigest()

    @api.model
    def _key_matches_content(self, fname, data):
        """The key *is* the sha1 of the content, so a moved object verifies itself."""
        expected = (fname or '').rsplit('/', 1)[-1]
        return bool(expected) and self._sha1_of(data) == expected
