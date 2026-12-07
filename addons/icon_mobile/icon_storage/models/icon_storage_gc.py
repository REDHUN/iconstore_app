"""Garbage collection for R2 objects.

Odoo's own filestore collector keeps a spool directory of candidate filenames and
refuses to run unless the backend is ``file`` (``_gc_file_store``). This is the same
idea in a table, for the remote backend: deleting an attachment records its key, and
a daily cron removes the object only once nothing points at that key any more.

Two safeguards, both borrowed from core's collector:
* a key is only considered after a grace period, so a long transaction that is still
  writing an attachment with the same sha1 cannot have its bytes pulled out from under it;
* the check is "no attachment anywhere references this name", because many attachments
  share one sha1 -- deduplication is the whole point of the content-addressed name.
"""
import logging
from datetime import timedelta

from odoo import api, fields, models

from .r2_client import R2Error

_logger = logging.getLogger(__name__)

GRACE_HOURS = 24
BATCH = 500


class IconStorageGcEntry(models.Model):
    _name = 'icon.storage.gc.entry'
    _description = 'R2 Object Pending Garbage Collection'
    _order = 'create_date, id'

    key = fields.Char('Filestore name', required=True, index=True, readonly=True)
    note = fields.Char(readonly=True)

    @api.model
    def mark(self, fname):
        if not fname:
            return False
        return self.sudo().create({'key': fname})

    @api.model
    def _still_referenced(self, keys):
        """Which of these names some attachment still uses (res_field rows included)."""
        if not keys:
            return set()
        self.env.cr.execute(
            "SELECT DISTINCT store_fname FROM ir_attachment WHERE store_fname IN %s",
            [tuple(keys)],
        )
        return {row[0] for row in self.env.cr.fetchall()}

    @api.model
    def _cron_collect(self, limit=BATCH):
        """Delete unreferenced objects from R2. Safe to run with the backend on ``file``:
        it still clears entries, but only ever deletes from the bucket."""
        r2 = self.env['icon.storage.r2']
        if not r2.is_configured():
            return 0
        cutoff = fields.Datetime.now() - timedelta(hours=GRACE_HOURS)
        entries = self.sudo().search([('create_date', '<', cutoff)], limit=limit)
        if not entries:
            return 0
        referenced = self._still_referenced(entries.mapped('key'))
        deleted = 0
        done = self.browse()
        for entry in entries:
            if entry.key in referenced:
                done |= entry  # another attachment adopted the bytes; keep the object
                continue
            try:
                r2.delete_object(entry.key)
            except R2Error as error:
                _logger.warning('R2 garbage collection could not delete %s: %s', entry.key, error)
                continue  # left in the queue, retried tomorrow
            deleted += 1
            done |= entry
        done.unlink()
        if deleted:
            _logger.info('R2 garbage collection removed %s object(s)', deleted)
        return deleted
