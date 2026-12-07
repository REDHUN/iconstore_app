"""The migration job: it moves every object once, verifies it, and survives interruption."""
import hashlib
from unittest.mock import patch

from odoo.exceptions import UserError
from odoo.tests.common import TransactionCase, tagged

from .common import R2BackendCase


@tagged('post_install', '-at_install')
class TestStorageMigration(TransactionCase, R2BackendCase):

    def setUp(self):
        super().setUp()
        self.setup_r2(backend='file')  # start where a real deployment starts
        self.attachments = self.env['ir.attachment'].create([{
            'name': 'photo-%s.bin' % index,
            'type': 'binary',
            'raw': b'content-%s' % str(index).encode(),
            'mimetype': 'image/png',
        } for index in range(5)])
        self.keys = set(self.attachments.mapped('store_fname'))

    def _job(self, **values):
        return self.env['icon.storage.migration'].create({'direction': 'to_r2', **values})

    # ------------------------------------------------------------------
    # moving into R2
    # ------------------------------------------------------------------
    def test_a_run_uploads_every_object_once(self):
        job = self._job()
        job.action_start()
        job.action_run_batch()
        self.assertTrue(self.keys.issubset(set(self.fake.objects)))
        self.assertGreaterEqual(job.done_keys, len(self.keys))
        self.assertEqual(job.failed_keys, 0)

    def test_the_job_walks_distinct_names_so_shared_content_is_copied_once(self):
        self.env['ir.attachment'].create({
            'name': 'duplicate.bin', 'type': 'binary', 'raw': b'content-0',
        })
        job = self._job()
        job.action_start()
        job.action_run_batch()
        puts = [call for call in self.fake.calls if call[0] == 'put']
        self.assertEqual(len(puts), len(set(puts)), 'no object should be uploaded twice')

    def test_a_second_run_skips_what_is_already_there(self):
        job = self._job()
        job.action_start()
        job.action_run_batch()
        moved = job.done_keys
        rerun = self._job()
        rerun.action_start()
        rerun.action_run_batch()
        self.assertEqual(rerun.done_keys, 0)
        self.assertGreaterEqual(rerun.skipped_keys, moved)

    def test_batching_is_resumable_from_the_cursor(self):
        job = self._job(batch_size=2)
        job.action_start()
        job.action_run_batch()
        first_cursor = job.cursor_key
        self.assertTrue(first_cursor)
        handled_after_one_batch = job.done_keys + job.skipped_keys
        self.assertLessEqual(handled_after_one_batch, 2)
        job.action_pause()
        job.action_start()
        job.action_run_batch()
        self.assertGreater(job.cursor_key, first_cursor, 'the cursor must move forward only')

    def test_running_to_the_end_finishes_the_job_and_stops_its_cron(self):
        job = self._job(batch_size=100)
        job.action_start()
        cron = self.env.ref('icon_storage.cron_storage_migrate')
        self.assertTrue(cron.active, 'starting a job must switch the worker on')
        for _attempt in range(5):
            if job.state != 'running':
                break
            job.action_run_batch()
        self.assertEqual(job.state, 'done')
        self.assertFalse(cron.active, 'a finished job must not leave a cron running')
        self.assertTrue(job.date_done)

    def test_dry_run_writes_nothing(self):
        job = self._job(dry_run=True, batch_size=100)
        job.action_start()
        job.action_run_batch()
        self.assertFalse([call for call in self.fake.calls if call[0] == 'put'])
        self.assertTrue(job.skipped_keys)

    # ------------------------------------------------------------------
    # verification and failures
    # ------------------------------------------------------------------
    def test_corrupted_local_bytes_are_refused_not_uploaded(self):
        job = self._job(batch_size=100)
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b'not-the-right-bytes'):
            job.action_run_batch()
        self.assertEqual(job.done_keys, 0)
        self.assertEqual(job.failed_keys, len(self.keys))
        self.assertFalse(self.fake.objects, 'nothing unverified may reach the bucket')
        self.assertIn('sha1 mismatch', job.line_ids[0].error)

    def test_a_missing_local_file_is_reported_per_object(self):
        job = self._job(batch_size=100)
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            job.action_run_batch()
        self.assertEqual(job.failed_keys, len(self.keys))
        self.assertIn('not in the local filestore', job.line_ids[0].error)

    def test_a_short_upload_is_caught_by_verification(self):
        job = self._job(batch_size=100)
        job.action_start()
        original = type(self.fake).head_object
        with patch.object(type(self.fake), 'head_object',
                          lambda _self, key: {'size': 1, 'etag': 'x', 'mimetype': ''}):
            job.action_run_batch()
        self.assertEqual(job.failed_keys, len(self.keys))
        self.assertIn('bytes', job.line_ids[0].error)
        self.assertTrue(original)

    def test_failures_can_be_retried_from_the_first_of_them(self):
        job = self._job(batch_size=100)
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            job.action_run_batch()
        self.assertTrue(job.failed_keys)
        job.action_retry_failed()
        self.assertEqual(job.failed_keys, 0)
        self.assertFalse(job.line_ids)
        job.action_run_batch()
        self.assertTrue(self.keys.issubset(set(self.fake.objects)))

    def test_one_bad_object_does_not_stop_the_batch(self):
        job = self._job(batch_size=100)
        job.action_start()
        bad = sorted(self.keys)[0]
        real_put = self.fake.put_object

        def put(key, data, content_type=None):
            if key.endswith(bad):
                raise RuntimeError('bucket said no')
            return real_put(key, data, content_type=content_type)

        with patch.object(self.fake, 'put_object', put):
            job.action_run_batch()
        self.assertEqual(job.failed_keys, 1)
        self.assertEqual(job.done_keys, len(self.keys) - 1)

    # ------------------------------------------------------------------
    # moving back out
    # ------------------------------------------------------------------
    def test_migrating_back_restores_the_local_filestore(self):
        out = self._job(batch_size=100)
        out.action_start()
        out.action_run_batch()
        # Pretend the local copies were reclaimed after the move.
        Attachment = self.env['ir.attachment']
        import os
        for key in self.keys:
            path = Attachment._full_path(key)
            if os.path.exists(path):
                os.unlink(path)
        back = self.env['icon.storage.migration'].create(
            {'direction': 'to_filestore', 'batch_size': 100})
        back.action_start()
        back.action_run_batch()
        self.assertEqual(back.failed_keys, 0)
        for key in self.keys:
            self.assertTrue(Attachment._local_exists(key))
        self.assertEqual(self.attachments[0].raw, b'content-0')

    def test_bytes_that_do_not_match_their_name_are_refused_on_the_way_back(self):
        back = self.env['icon.storage.migration'].create(
            {'direction': 'to_filestore', 'batch_size': 100})
        back.action_start()
        r2 = self.env['icon.storage.r2']
        for key in self.keys:
            self.fake.objects[r2.object_key(key)] = b'tampered'
        import os
        for key in self.keys:
            path = self.env['ir.attachment']._full_path(key)
            if os.path.exists(path):
                os.unlink(path)
        back.action_run_batch()
        self.assertEqual(back.done_keys, 0)
        self.assertEqual(back.failed_keys, len(self.keys))

    # ------------------------------------------------------------------
    # controls
    # ------------------------------------------------------------------
    def test_a_job_cannot_start_without_credentials(self):
        params = self.env['ir.config_parameter'].sudo()
        params.set_param('icon_storage.r2_bucket', '')
        with self.assertRaises(UserError):
            self._job().action_start()

    def test_switching_the_backend_is_refused_while_failures_remain(self):
        job = self._job(batch_size=100)
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            job.action_run_batch()
            job.action_run_batch()
        with self.assertRaises(UserError):
            job.action_switch_backend()

    def test_a_completed_job_can_switch_the_backend(self):
        job = self._job(batch_size=100)
        job.action_start()
        for _attempt in range(5):
            if job.state != 'running':
                break
            job.action_run_batch()
        job.action_switch_backend()
        self.assertEqual(self.env['icon.storage.r2'].backend(), 'r2')

    def test_reclaiming_disk_is_never_done_for_you(self):
        job = self._job(batch_size=100)
        job.action_start()
        for _attempt in range(5):
            if job.state != 'running':
                break
            job.action_run_batch()
        with self.assertRaises(UserError):
            job.action_reclaim_local()

    def test_progress_is_reported_against_the_total(self):
        job = self._job(batch_size=100)
        job.action_start()
        self.assertTrue(job.total_keys)
        job.action_run_batch()
        self.assertGreater(job.progress, 0)
