"""Moving the existing filestore into R2, or back out of it.

Shaped as a job record rather than a wizard, because a real filestore here is tens of
thousands of objects (every marketplace photo is stored at up to six resolutions) and
no HTTP request should be holding that.

How it stays safe:
* **Distinct names, not attachments.** Many attachments share one sha1; the job walks
  ``DISTINCT store_fname`` in name order, so nothing is copied twice and the cursor is
  just the last name handled -- pause, restart or crash and it resumes exactly there.
* **One batch per cron run, one transaction each.** No long transaction, no worker
  timeout, and a failure costs one batch.
* **Self-verifying.** The name is the sha1 of the content, so re-hashing what was read
  proves the bytes are the right ones; after writing, a HEAD confirms the size.
* **Nothing is overwritten and nothing is deleted.** The source copy stays. Reclaiming
  the local disk is a separate, explicit action.
"""
import logging

from odoo import _, api, fields, models
from odoo.exceptions import UserError

from .r2_client import R2Error

_logger = logging.getLogger(__name__)

BATCH_DEFAULT = 200  # one commit, and one visible progress update, per batch
LOG_LIMIT = 20_000


class IconStorageMigration(models.Model):
    _name = 'icon.storage.migration'
    _description = 'Attachment Storage Migration'
    _order = 'id desc'

    name = fields.Char(required=True, default=lambda self: self._default_name(), readonly=True)
    direction = fields.Selection(
        [('to_r2', 'Local filestore → Cloudflare R2'),
         ('to_filestore', 'Cloudflare R2 → local filestore')],
        required=True, default='to_r2',
        help='Local filestore to Cloudflare R2 fills the bucket -- the usual direction, '
             'whichever backend is currently selected. The reverse is the rollback.')
    state = fields.Selection(
        [('draft', 'Draft'), ('running', 'Running'), ('paused', 'Paused'),
         ('done', 'Done'), ('failed', 'Finished with errors')],
        default='draft', required=True, readonly=True, index=True)
    batch_size = fields.Integer(default=BATCH_DEFAULT, required=True,
                                help='Objects moved per cron run. Raise it on a fast link.')
    dry_run = fields.Boolean(
        help='Read and verify every object without writing anything to the target.')
    verify = fields.Boolean(
        default=True,
        help='Re-hash each object and compare it with its name (the name is its sha1), '
             'then confirm the written size. Leave this on.')

    cursor_key = fields.Char(readonly=True, help='Last filestore name handled.')
    total_keys = fields.Integer(readonly=True)
    done_keys = fields.Integer(readonly=True)
    skipped_keys = fields.Integer(readonly=True)
    failed_keys = fields.Integer(readonly=True)
    total_bytes = fields.Float(readonly=True, aggregator='sum')
    progress = fields.Float(compute='_compute_progress', string='Progress (%)')
    plan_hint = fields.Char(compute='_compute_plan_hint', string='This job will')
    line_ids = fields.One2many('icon.storage.migration.line', 'migration_id', readonly=True)
    log = fields.Text(readonly=True)
    date_start = fields.Datetime(readonly=True)
    date_done = fields.Datetime(readonly=True)

    @api.model
    def _default_name(self):
        return _('Storage migration %s', fields.Datetime.now().strftime('%Y-%m-%d %H:%M'))

    @api.depends('direction')
    def _compute_plan_hint(self):
        """Spell out the direction against what is actually where.

        A job pointed the wrong way does no harm and reports every object as "already
        there", which is easy to read as "nothing happened". Saying it up front is
        cheaper than explaining it afterwards.
        """
        objects = self._count_keys()
        for job in self:
            if job.direction == 'to_r2':
                job.plan_hint = _(
                    'Copy %(count)s object(s) from the local filestore into the bucket. '
                    'Local copies are kept.', count=objects)
            else:
                job.plan_hint = _(
                    'Download objects from the bucket that are missing locally. '
                    'All %(count)s known object(s) are already on local disk, so this '
                    'will most likely move nothing -- it is the rollback direction.',
                    count=objects)

    @api.depends('total_keys', 'done_keys', 'skipped_keys', 'failed_keys')
    def _compute_progress(self):
        for job in self:
            handled = job.done_keys + job.skipped_keys + job.failed_keys
            job.progress = round(100.0 * handled / job.total_keys, 1) if job.total_keys else 0.0

    # ------------------------------------------------------------------
    # controls
    # ------------------------------------------------------------------
    def action_start(self):
        self.ensure_one()
        r2 = self.env['icon.storage.r2']
        if not r2.is_configured():
            raise UserError(_('Configure Cloudflare R2 and test the connection first.'))
        if self.state == 'running':
            return True
        if self.state == 'draft':
            self.write({
                'total_keys': self._count_keys(),
                'date_start': fields.Datetime.now(),
            })
        self.write({'state': 'running', 'date_done': False})
        self._append_log(_('Started (%s).', dict(self._fields['direction'].selection)[self.direction]))
        self._cron_toggle(True)
        return True

    def action_pause(self):
        self.ensure_one()
        self.state = 'paused'
        self._append_log(_('Paused by %s.', self.env.user.display_name))
        self._cron_toggle(False)
        return True

    def action_run_batch(self):
        """Move one batch now, so an admin can watch it work before leaving it to the cron."""
        self.ensure_one()
        if self.state not in ('running', 'paused'):
            raise UserError(_('Start the migration first.'))
        moved = self._process_batch()
        if not moved:
            self._append_log(_('Nothing left to move.'))
        return True

    def action_retry_failed(self):
        """Queue the failures again: clear their lines and rewind the cursor to the first."""
        self.ensure_one()
        failures = self.line_ids
        if not failures:
            raise UserError(_('There are no failures to retry.'))
        first = min(failures.mapped('key'))
        self.write({
            'cursor_key': self._previous_key(first),
            'failed_keys': 0,
            'state': 'running',
        })
        failures.unlink()
        self._append_log(_('Retrying from %s.', first))
        self._cron_toggle(True)
        return True

    def action_reclaim_local(self):
        """Delete the local copies of objects proven to be in R2. Explicit, never automatic."""
        self.ensure_one()
        if self.direction != 'to_r2' or self.state != 'done':
            raise UserError(_('Reclaim disk only after a completed migration into R2.'))
        if self.failed_keys:
            raise UserError(_('Fix the %s failure(s) first: some objects are not in R2 yet.',
                              self.failed_keys))
        raise UserError(_(
            'Reclaiming the local filestore is deliberately manual. The runbook in '
            'docs/STORAGE_BACKENDS.md explains how to verify the bucket holds every object '
            'and then clear the volume, so that no command here can delete the only copy.'))

    def action_switch_backend(self):
        """Point Odoo at the backend this job filled."""
        self.ensure_one()
        target = 'r2' if self.direction == 'to_r2' else 'file'
        if self.state != 'done' or self.failed_keys:
            raise UserError(_('Finish the migration without failures before switching, or '
                              'switch from the storage settings page if you accept the risk.'))
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', target)
        self.env['icon.storage.r2'].forget_client()
        self._append_log(_('Storage backend switched to %s.', target))
        return True

    def _cron_toggle(self, active):
        cron = self.env.ref('icon_storage.cron_storage_migrate', raise_if_not_found=False)
        if cron and cron.sudo().active != active:
            cron.sudo().active = active

    # ------------------------------------------------------------------
    # the work
    # ------------------------------------------------------------------
    @api.model
    def _cron_run(self):
        job = self.search([('state', '=', 'running')], order='id', limit=1)
        if not job:
            self._cron_toggle(False)
            return 0
        return job._process_batch()

    def _count_keys(self):
        self.env.cr.execute(
            "SELECT COUNT(DISTINCT store_fname) FROM ir_attachment "
            "WHERE store_fname IS NOT NULL AND type = 'binary'")
        return self.env.cr.fetchone()[0] or 0

    def _next_keys(self):
        """The next page of distinct filestore names, ordered so the cursor is resumable."""
        self.env.cr.execute(
            "SELECT DISTINCT store_fname FROM ir_attachment "
            "WHERE store_fname IS NOT NULL AND type = 'binary' AND store_fname > %s "
            "ORDER BY store_fname LIMIT %s",
            [self.cursor_key or '', self.batch_size or BATCH_DEFAULT])
        return [row[0] for row in self.env.cr.fetchall()]

    @api.model
    def _previous_key(self, key):
        """A cursor value that puts ``key`` next in line."""
        return key[:-1] if key else ''

    def _process_batch(self):
        self.ensure_one()
        keys = self._next_keys()
        if not keys:
            self._finish()
            return 0
        counters = {'done': 0, 'skipped': 0, 'failed': 0, 'bytes': 0}
        for key in keys:
            try:
                self._move_key(key, counters)
            except Exception as error:  # one bad object must not stop the job
                _logger.exception('Storage migration failed on %s', key)
                self._fail(key, str(error) or error.__class__.__name__, counters)
        self.write({
            'cursor_key': keys[-1],
            'done_keys': self.done_keys + counters['done'],
            'skipped_keys': self.skipped_keys + counters['skipped'],
            'failed_keys': self.failed_keys + counters['failed'],
            'total_bytes': self.total_bytes + counters['bytes'],
        })
        if self.state == 'running':
            # Chain straight into the next batch instead of idling until the next
            # minute tick. Each batch is still its own transaction, so progress stays
            # visible and resumable; this only removes the waiting between them.
            self._trigger_next_batch()
        return len(keys)

    def _trigger_next_batch(self):
        cron = self.env.ref('icon_storage.cron_storage_migrate', raise_if_not_found=False)
        if cron and cron.sudo().active:
            cron.sudo()._trigger()

    def _move_key(self, key, counters):
        Attachment = self.env['ir.attachment'].sudo()
        r2 = self.env['icon.storage.r2']
        if self.direction == 'to_r2':
            data = Attachment._file_read_local(key)
            if not data:
                return self._fail(key, _('not in the local filestore'), counters)
            if self.verify and not Attachment._key_matches_content(key, data):
                return self._fail(key, _('local bytes do not match the name (sha1 mismatch)'), counters)
            if self.dry_run:
                counters['skipped'] += 1
                return True
            if r2.has_object(key, use_cache=False):
                counters['skipped'] += 1
                return True
            r2.write_object(key, data)
            if self.verify:
                head = r2.client().head_object(r2.object_key(key))
                if head['size'] != len(data):
                    return self._fail(key, _('uploaded %(got)s of %(want)s bytes',
                                             got=head['size'], want=len(data)), counters)
        else:
            if Attachment._local_exists(key):
                counters['skipped'] += 1
                return True
            try:
                data = r2.client().get_object(r2.object_key(key))
            except R2Error as error:
                return self._fail(key, _('R2 read failed: %s', error), counters)
            if self.verify and not Attachment._key_matches_content(key, data):
                return self._fail(key, _('R2 bytes do not match the name (sha1 mismatch)'), counters)
            if self.dry_run:
                counters['skipped'] += 1
                return True
            Attachment._local_write(key, data)
        counters['done'] += 1
        counters['bytes'] += len(data)
        return True

    def _fail(self, key, reason, counters):
        counters['failed'] += 1
        self.env['icon.storage.migration.line'].sudo().create({
            'migration_id': self.id, 'key': key, 'error': reason,
        })
        return False

    def _finish(self):
        self.write({
            'state': 'failed' if self.failed_keys else 'done',
            'date_done': fields.Datetime.now(),
        })
        self._append_log(_(
            'Finished: %(done)s moved, %(skipped)s already there, %(failed)s failed, %(mb)s MB.',
            done=self.done_keys, skipped=self.skipped_keys, failed=self.failed_keys,
            mb=round(self.total_bytes / 1048576.0, 1)))
        if not self.done_keys and not self.failed_keys and self.skipped_keys:
            self._append_log(_(
                'Nothing was moved: every object was already in the target of this '
                'direction. If you meant to fill the other backend, start a new job '
                'with the opposite direction.'))
        self._cron_toggle(False)

    def _append_log(self, message):
        stamp = fields.Datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        text = f'{stamp}  {message}\n{self.log or ""}'
        self.log = text[:LOG_LIMIT]


class IconStorageMigrationLine(models.Model):
    _name = 'icon.storage.migration.line'
    _description = 'Attachment Storage Migration Failure'
    _order = 'id'

    migration_id = fields.Many2one('icon.storage.migration', required=True,
                                   ondelete='cascade', index=True)
    key = fields.Char(required=True, readonly=True)
    error = fields.Char(readonly=True)
    attachment_ids = fields.Many2many('ir.attachment', compute='_compute_attachments',
                                      string='Attachments using this object')

    def _compute_attachments(self):
        for line in self:
            line.attachment_ids = self.env['ir.attachment'].sudo().search(
                ['&', ('store_fname', '=', line.key),
                 '|', ('res_field', '=', False), ('res_field', '!=', False)])
