"""The migration job: it moves every object once, verifies it, and survives interruption.

The database already holds attachments of its own (asset bundles, for one), and the
filestore does not roll back with the transaction. So the fixtures below make bytes
unique per test, and every assertion is scoped to this test's own object names rather
than to database-wide totals.
"""
import os
from unittest.mock import patch

from odoo.exceptions import UserError
from odoo.tests.common import TransactionCase, tagged
from odoo.tools import config

from .common import R2BackendCase


@tagged('post_install', '-at_install')
class TestStorageMigration(TransactionCase, R2BackendCase):

    def setUp(self):
        super().setUp()
        self.setup_r2(backend='file')  # start where a real deployment starts
        self.attachments = self.env['ir.attachment'].create([{
            'name': 'photo-%s.bin' % index,
            'type': 'binary',
            'raw': ('icon-storage/%s/%s' % (self._testMethodName, index)).encode(),
            'mimetype': 'application/octet-stream',
        } for index in range(5)])
        self.keys = set(self.attachments.mapped('store_fname'))
        self.assertEqual(len(self.keys), 5)
        self._bound_the_sweep_to_our_own_objects()

    def _bound_the_sweep_to_our_own_objects(self):
        """Keep the job's sweep inside the five fixtures above.

        A real migration walks every attachment in the database, which is what
        the model does and what a deployment needs. But the assertions here are
        about whole-job outcomes -- ``state == 'done'``, the closing log line,
        the failure list -- so on a database that already holds attachments the
        job reports those too and ends ``failed``, and every such assertion
        breaks for a reason that has nothing to do with the code under test.
        That is any restored copy, and any database whose bytes already live in
        the bucket: the local files are legitimately absent there, so the sweep
        cannot read them.

        Only the two queries that choose keys are replaced. The resumable
        cursor and the batch size still decide what each batch returns, so the
        batching and interruption tests keep measuring the real thing.
        """
        keys = sorted(self.keys)
        Migration = type(self.env['icon.storage.migration'])

        def count_keys(job):
            return len(keys)

        def next_keys(job):
            after = job.cursor_key or ''
            return [key for key in keys if key > after][:job.batch_size or len(keys)]

        self.startPatcher(patch.object(Migration, '_count_keys', count_keys))
        self.startPatcher(patch.object(Migration, '_next_keys', next_keys))

    def _job(self, **values):
        return self.env['icon.storage.migration'].create(
            {'direction': 'to_r2', 'batch_size': 500, **values})

    def _run_to_completion(self, job, limit=10):
        for _attempt in range(limit):
            if job.state != 'running':
                return
            job.action_run_batch()

    def _bucket_keys(self):
        r2 = self.env['icon.storage.r2']
        return {key for key in self.keys if r2.object_key(key) in self.fake.objects}

    def _failed_keys(self, job):
        return set(job.line_ids.mapped('key')) & self.keys

    def _drop_local_copies(self):
        """Pretend the local disk was reclaimed after a move into R2."""
        for key in self.keys:
            path = self.env['ir.attachment']._full_path(key)
            if os.path.exists(path):
                os.unlink(path)

    # ------------------------------------------------------------------
    # moving into R2
    # ------------------------------------------------------------------
    def test_a_run_uploads_every_object_once(self):
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        self.assertEqual(self._bucket_keys(), self.keys)
        self.assertFalse(self._failed_keys(job))
        self.assertEqual(job.state, 'done')

    def test_the_job_walks_distinct_names_so_shared_content_is_copied_once(self):
        duplicate = self.env['ir.attachment'].create({
            'name': 'duplicate.bin', 'type': 'binary',
            'raw': ('icon-storage/%s/0' % self._testMethodName).encode(),
        })
        self.assertIn(duplicate.store_fname, self.keys, 'the fixture must share content')
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        puts = [call for call in self.fake.calls if call[0] == 'put']
        self.assertEqual(len(puts), len(set(puts)), 'no object may be uploaded twice')

    def test_a_second_run_skips_what_is_already_there(self):
        first = self._job()
        first.action_start()
        self._run_to_completion(first)
        before = len(self.fake.calls)
        rerun = self._job()
        rerun.action_start()
        self._run_to_completion(rerun)
        self.assertFalse([call for call in self.fake.calls[before:] if call[0] == 'put'],
                         'a re-run must upload nothing')
        self.assertGreaterEqual(rerun.skipped_keys, len(self.keys))
        self.assertEqual(rerun.done_keys, 0)

    def test_a_truncated_object_already_in_r2_is_re_uploaded_not_skipped(self):
        """An interrupted upload, or a batch abandoned after its PUTs went out,
        can leave an object of the wrong length behind. Its name exists, so
        'already there' would skip it forever and the attachment would be broken."""
        job = self._job()
        job.action_start()
        key = sorted(self.keys)[0]
        r2 = self.env['icon.storage.r2']
        self.fake.objects[r2.object_key(key)] = b'tr'  # a short, wrong copy
        self._run_to_completion(job)
        self.assertEqual(job.state, 'done')
        self.assertEqual(self.fake.objects[r2.object_key(key)],
                         self.env['ir.attachment']._file_read_local(key),
                         'the short copy must have been replaced')
        self.assertGreaterEqual(job.done_keys, 1)

    def test_an_upload_r2_declines_to_size_is_not_a_failure(self):
        """A missing Content-Length proves nothing about the object; calling it a
        failure turned correctly stored files into red lines on the job."""
        job = self._job()
        job.action_start()
        real_head = type(self.fake).head_object

        def silent_head(_self, key):
            head = dict(real_head(_self, key))
            head['size'] = None  # as a compressed reply from Cloudflare arrives
            return head

        with patch.object(type(self.fake), 'head_object', silent_head):
            self._run_to_completion(job)
        self.assertEqual(job.state, 'done')
        self.assertEqual(job.failed_keys, 0, 'an unknown size must not fail the key')
        for key in self.keys:
            self.assertIn(self.env['icon.storage.r2'].object_key(key), self.fake.objects)

    def test_batching_is_resumable_from_the_cursor(self):
        job = self._job(batch_size=2)
        job.action_start()
        job.action_run_batch()
        first_cursor = job.cursor_key
        self.assertTrue(first_cursor)
        self.assertLessEqual(job.done_keys + job.skipped_keys + job.failed_keys, 2,
                             'a batch must respect its size')
        job.action_pause()
        self.assertEqual(job.state, 'paused')
        job.action_start()
        job.action_run_batch()
        self.assertGreater(job.cursor_key, first_cursor, 'the cursor moves forward only')

    def test_running_to_the_end_finishes_the_job(self):
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        self.assertEqual(job.state, 'done')
        self.assertTrue(job.date_done)

    def test_the_worker_is_always_enabled_and_no_job_ever_writes_to_it(self):
        """Odoo locks a cron row while it executes, so a cron that switches itself
        off raises and rolls back the batch that tried it. The worker is therefore
        permanently enabled and jobs only ever queue a trigger."""
        cron = self.env.ref('icon_storage.cron_storage_migrate')
        self.assertTrue(cron.active, 'the worker must ship enabled')
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        self.assertEqual(job.state, 'done')
        self.assertTrue(cron.active, 'finishing a job must not write to the cron')

    def test_a_job_can_finish_inside_its_own_cron_run(self):
        """The real failure the user hit: the last batch ran as the cron, and
        finishing threw, so the job stayed 'running' forever."""
        Migration = self.env['icon.storage.migration']
        job = self._job(batch_size=10000)
        job.action_start()
        for _tick in range(10):
            Migration._cron_run()
            if job.state != 'running':
                break
        self.assertIn(job.state, ('done', 'failed'),
                      'the job must be able to finish while running as the cron')
        self.assertIn('Finished', job.log)

    def test_a_stale_running_job_does_not_starve_a_later_one(self):
        """A job restarted past its own cursor stays 'running' with nothing to do.
        Taking only the lowest id would let it eat every tick forever."""
        Migration = self.env['icon.storage.migration']
        stale = self._job()
        stale.action_start()
        self._run_to_completion(stale)
        stale.state = 'running'          # as a restart past the cursor leaves it
        fresh = self._job()
        fresh.action_start()
        self.assertGreater(Migration._cron_run(), 0,
                           'the turn must pass on to the job that has work')
        self.assertEqual(stale.state, 'done', 'the stale job must finish, not linger')
        self.assertTrue(fresh.done_keys or fresh.skipped_keys,
                        'the later job must have been given its turn')

    def test_dry_run_writes_nothing(self):
        job = self._job(dry_run=True)
        job.action_start()
        self._run_to_completion(job)
        self.assertFalse([call for call in self.fake.calls if call[0] == 'put'])
        self.assertGreaterEqual(job.skipped_keys, len(self.keys))

    # ------------------------------------------------------------------
    # verification and failures
    # ------------------------------------------------------------------
    def test_corrupted_local_bytes_are_refused_not_uploaded(self):
        job = self._job()
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b'not-the-right-bytes'):
            job.action_run_batch()
        self.assertEqual(self._failed_keys(job), self.keys)
        self.assertEqual(job.done_keys, 0)
        self.assertFalse(self.fake.objects, 'nothing unverified may reach the bucket')
        self.assertIn('sha1 mismatch', job.line_ids[0].error)

    def test_a_missing_local_file_is_reported_per_object(self):
        job = self._job()
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            job.action_run_batch()
        self.assertEqual(self._failed_keys(job), self.keys)
        self.assertIn('not in the local filestore', job.line_ids[0].error)

    def test_a_short_upload_is_caught_by_verification(self):
        """The post-write HEAD is what notices a truncated object."""
        job = self._job()
        job.action_start()
        real_head = type(self.fake).head_object

        def head(fake_self, key):
            result = real_head(fake_self, key)  # keeps "not found" meaning not found
            return {**result, 'size': result['size'] - 1}

        with patch.object(type(self.fake), 'head_object', head):
            job.action_run_batch()
        self.assertEqual(self._failed_keys(job), self.keys)
        self.assertEqual(job.done_keys, 0)
        self.assertIn('bytes', job.line_ids[0].error)

    def test_failures_can_be_retried_from_the_first_of_them(self):
        job = self._job()
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            job.action_run_batch()
        self.assertTrue(job.failed_keys)
        job.action_retry_failed()
        self.assertEqual(job.failed_keys, 0)
        self.assertFalse(job.line_ids)
        self._run_to_completion(job)
        self.assertEqual(self._bucket_keys(), self.keys)

    def test_one_bad_object_does_not_stop_the_batch(self):
        job = self._job()
        job.action_start()
        doomed = sorted(self.keys)[0]
        real_put = self.fake.put_object

        def put(key, data, content_type=None):
            if key.endswith(doomed):
                raise RuntimeError('bucket said no')
            return real_put(key, data, content_type=content_type)

        with patch.object(self.fake, 'put_object', put):
            job.action_run_batch()
        self.assertEqual(self._failed_keys(job), {doomed})
        self.assertEqual(self._bucket_keys(), self.keys - {doomed},
                         'the other objects in the batch must still be moved')

    # ------------------------------------------------------------------
    # moving back out
    # ------------------------------------------------------------------
    def test_migrating_back_restores_the_local_filestore(self):
        out = self._job()
        out.action_start()
        self._run_to_completion(out)
        self._drop_local_copies()
        Attachment = self.env['ir.attachment']
        back = self._job(direction='to_filestore')
        back.action_start()
        self._run_to_completion(back)
        self.assertFalse(self._failed_keys(back))
        for key in self.keys:
            self.assertTrue(Attachment._local_exists(key))
        self.attachments.invalidate_recordset(['raw'])
        self.assertEqual(self.attachments[0].raw,
                         ('icon-storage/%s/0' % self._testMethodName).encode())

    def test_bytes_that_do_not_match_their_name_are_refused_on_the_way_back(self):
        r2 = self.env['icon.storage.r2']
        for key in self.keys:
            self.fake.objects[r2.object_key(key)] = b'tampered'
        self._drop_local_copies()
        back = self._job(direction='to_filestore')
        back.action_start()
        back.action_run_batch()
        self.assertEqual(self._failed_keys(back), self.keys)
        self.assertEqual(back.done_keys, 0)
        for key in self.keys:
            self.assertFalse(self.env['ir.attachment']._local_exists(key),
                             'tampered bytes must never reach the filestore')

    # ------------------------------------------------------------------
    # controls
    # ------------------------------------------------------------------
    def test_a_job_cannot_start_without_credentials(self):
        self.env['ir.config_parameter'].sudo().set_param('icon_storage.r2_bucket', '')
        with self.assertRaises(UserError):
            self._job().action_start()

    def test_switching_the_backend_is_refused_while_failures_remain(self):
        job = self._job()
        job.action_start()
        with patch.object(type(self.env['ir.attachment']), '_file_read_local',
                          lambda _self, fname, size=None: b''):
            self._run_to_completion(job)
        self.assertTrue(job.failed_keys)
        with self.assertRaises(UserError):
            job.action_switch_backend()
        self.assertEqual(self.env['icon.storage.r2'].backend(), 'file')

    def test_a_completed_job_can_switch_the_backend(self):
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        job.action_switch_backend()
        self.assertEqual(self.env['icon.storage.r2'].backend(), 'r2')

    def test_reclaiming_disk_is_never_done_for_you(self):
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        with self.assertRaises(UserError):
            job.action_reclaim_local()
        for key in self.keys:
            self.assertTrue(self.env['ir.attachment']._local_exists(key),
                            'the source copy must still be there')

    def test_a_new_job_defaults_to_filling_the_bucket(self):
        """Whichever backend is selected. Selecting R2 and then migrating is the normal
        order, and defaulting to the rollback there silently does nothing."""
        for backend in ('file', 'r2'):
            self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', backend)
            job = self.env['icon.storage.migration'].create({})
            self.assertEqual(job.direction, 'to_r2', 'backend=%s' % backend)
        config = self.env['icon.storage.config'].create({'backend': 'r2'})
        self.assertEqual(
            config.action_new_migration()['context']['default_direction'], 'to_r2')

    def test_the_form_says_what_the_job_will_do(self):
        to_r2 = self._job()
        self.assertIn('into the bucket', to_r2.plan_hint)
        back = self._job(direction='to_filestore')
        self.assertIn('rollback direction', back.plan_hint)

    def test_a_run_that_moved_nothing_explains_itself(self):
        """The symptom of a wrong direction is a run where everything is 'already
        there', which reads as a broken migration unless the job says otherwise."""
        back = self._job(direction='to_filestore')
        back.action_start()
        self._run_to_completion(back)
        self.assertEqual(back.done_keys, 0)
        self.assertTrue(back.skipped_keys)
        self.assertIn('Nothing was moved', back.log)
        self.assertIn('opposite direction', back.log)

    def test_a_batch_stops_at_its_time_budget_and_commits_what_it_moved(self):
        """The bug this guards against is not a slow migration, it is a broken one:
        Odoo reloads the whole server when a cron thread overruns
        ``limit_time_real_cron``, so a batch that runs long is rolled back and the
        cursor never moves -- the migration restarts the server forever at 0%."""
        job = self._job(batch_size=500)
        job.action_start()
        # A budget of zero expires after the first key, whatever the batch size says.
        with patch.object(type(job), '_time_budget', lambda _self: 0):
            moved = job._process_batch()
        self.assertEqual(moved, 1, 'the batch must stop at the first key')
        self.assertTrue(job.cursor_key, 'and commit the cursor it actually reached')
        self.assertEqual(job.state, 'running', 'with the rest still to do')

        # ...and the next batches carry on from there, to the same end result.
        self._run_to_completion(job, limit=20)
        self.assertEqual(job.state, 'done')
        for key in self.keys:
            self.assertIn(key, self.fake.objects, 'every object still arrives')

    def test_the_time_budget_stays_inside_the_cron_workers_limit(self):
        Migration = self.env['icon.storage.migration']
        with patch.dict(config.options, {'limit_time_real_cron': 120}):
            self.assertLessEqual(Migration._time_budget(), 60)
        with patch.dict(config.options, {'limit_time_real_cron': 10}):
            self.assertLessEqual(Migration._time_budget(), 20,
                                 'a tiny limit must not produce a long batch')
        with patch.dict(config.options, {'limit_time_real_cron': 0,
                                         'limit_time_real': 0}):
            self.assertGreater(Migration._time_budget(), 0,
                               'with no limit configured the batch still ends')

    def test_a_batch_queues_the_next_one_immediately(self):
        """Waiting a minute between batches would make a large filestore take hours,
        and makes a working migration look stalled."""
        Trigger = self.env['ir.cron.trigger']
        cron = self.env.ref('icon_storage.cron_storage_migrate')
        job = self._job(batch_size=2)
        job.action_start()
        before = Trigger.search_count([('cron_id', '=', cron.id)])
        job.action_run_batch()
        self.assertEqual(job.state, 'running', 'the fixture must leave work to do')
        self.assertGreater(Trigger.search_count([('cron_id', '=', cron.id)]), before,
                           'an unfinished job must queue its next batch')

    def test_a_finished_job_queues_nothing(self):
        job = self._job()
        job.action_start()
        self._run_to_completion(job)
        cron = self.env.ref('icon_storage.cron_storage_migrate')
        before = self.env['ir.cron.trigger'].search_count([('cron_id', '=', cron.id)])
        job.action_run_batch() if job.state == 'running' else None
        self.assertEqual(job.state, 'done')
        self.assertEqual(self.env['ir.cron.trigger'].search_count([('cron_id', '=', cron.id)]),
                         before, 'a finished job must not keep waking the worker')

    def test_progress_is_reported_against_the_total(self):
        job = self._job()
        job.action_start()
        self.assertGreaterEqual(job.total_keys, len(self.keys))
        job.action_run_batch()
        self.assertGreater(job.progress, 0)
