"""The attachment storage branch: writes, reads, fall-through, delivery and cleanup.

Every test makes its own bytes. The filestore is a real directory and does not roll
back with the transaction, so two tests sharing content would share a
content-addressed filename and the second would see the first one's file on disk.
"""
import hashlib
from datetime import timedelta
from unittest.mock import patch

from odoo import fields
from odoo.tests.common import TransactionCase, tagged

from .common import R2BackendCase


@tagged('post_install', '-at_install')
class TestStorageBackend(TransactionCase, R2BackendCase):

    def setUp(self):
        super().setUp()
        # The cleanup tests below read _cron_collect()'s database-wide return
        # value, and a database that has already stored attachments carries
        # queued entries of its own -- old enough to be past the grace period,
        # so they are collected alongside this test's and shift the count.
        # Clearing them is scoped to the test: this table rolls back with the
        # transaction, unlike the filestore.
        self.env['icon.storage.gc.entry'].sudo().search([]).unlink()

    def _bytes(self, tag='a'):
        return ('icon-storage/%s/%s' % (self._testMethodName, tag)).encode()

    @staticmethod
    def _key(content):
        digest = hashlib.sha1(content, usedforsecurity=False).hexdigest()
        return digest[:2] + '/' + digest

    def _attachment(self, content=None, name='probe.bin', mimetype='application/octet-stream'):
        return self.env['ir.attachment'].create({
            'name': name,
            'type': 'binary',
            'raw': content if content is not None else self._bytes(),
            'mimetype': mimetype,
        })

    # ------------------------------------------------------------------
    # writing
    # ------------------------------------------------------------------
    def test_write_puts_the_object_in_the_bucket_under_the_filestore_name(self):
        fake = self.setup_r2()
        content = self._bytes()
        attachment = self._attachment(content)
        self.assertEqual(attachment.store_fname, self._key(content),
                         'the content-addressed name must not change between backends')
        self.assertEqual(fake.objects[self._key(content)], content)

    def test_prefix_is_applied_to_the_bucket_key_only(self):
        fake = self.setup_r2(prefix='prod/')
        content = self._bytes()
        attachment = self._attachment(content)
        self.assertEqual(attachment.store_fname, self._key(content),
                         'the prefix never enters store_fname')
        self.assertIn('prod/' + self._key(content), fake.objects)

    def test_identical_content_is_stored_once(self):
        fake = self.setup_r2()
        content = self._bytes()
        first = self._attachment(content)
        second = self._attachment(content, name='again.bin')
        self.assertEqual(first.store_fname, second.store_fname)
        self.assertEqual([call for call in fake.calls if call[0] == 'put'],
                         [('put', self._key(content))])

    def test_a_failing_bucket_never_loses_the_bytes(self):
        """An upload that cannot reach R2 falls back to disk rather than dropping data."""
        from odoo.addons.icon_storage.models.r2_client import R2Error
        fake = self.setup_r2()
        content = self._bytes()
        with patch.object(type(fake), 'put_object',
                          side_effect=R2Error('network', 'connection reset')):
            attachment = self._attachment(content)
        self.assertEqual(attachment.raw, content)
        self.assertTrue(self.env['ir.attachment']._local_exists(attachment.store_fname))

    # ------------------------------------------------------------------
    # reading
    # ------------------------------------------------------------------
    def test_read_comes_back_from_the_bucket(self):
        self.setup_r2()
        content = self._bytes()
        attachment = self._attachment(content)
        attachment.invalidate_recordset(['raw', 'datas'])
        self.assertEqual(attachment.raw, content)

    def test_read_falls_through_to_local_after_switching_to_r2(self):
        """An image written before the cutover keeps serving with nothing in the bucket."""
        self.setup_r2(backend='file')
        content = self._bytes()
        attachment = self._attachment(content)
        self.assertFalse(self.fake.objects, 'nothing should have been uploaded yet')
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'r2')
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, content)

    def test_read_falls_through_to_r2_after_rolling_back_to_local(self):
        """And a rollback keeps serving what was written while R2 was selected."""
        self.setup_r2()
        content = self._bytes()
        attachment = self._attachment(content)
        self.assertFalse(self.env['ir.attachment']._local_exists(attachment.store_fname),
                         'R2 is the store, not a cache: nothing should be on local disk')
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'file')
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, content, 'read fallback must cover a rollback')
        self.assertFalse(self.env['ir.attachment']._local_exists(attachment.store_fname),
                         'a plain read must not quietly repopulate the filestore')

    def test_local_cache_writes_a_copy_when_asked(self):
        self.setup_r2(local_cache='1')
        content = self._bytes()
        attachment = self._attachment(content)
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, content)
        self.assertTrue(self.env['ir.attachment']._local_exists(attachment.store_fname))

    # ------------------------------------------------------------------
    # delivery
    # ------------------------------------------------------------------
    def test_signed_delivery_builds_a_redirect_stream_with_a_usable_size(self):
        self.setup_r2(delivery='signed', redirect_images_only='0')
        attachment = self._attachment()
        stream = attachment._r2_redirect_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.type, 'url')
        self.assertIn('X-Amz-Signature', stream.url)
        self.assertEqual(stream.etag, attachment.checksum)
        self.assertTrue(stream.size, 'ir.binary swaps in a placeholder when size reads as 0')

    def test_redirect_is_not_cached_across_backend_switches(self):
        self.setup_r2(delivery='signed', signed_ttl='3600', redirect_images_only='0')
        attachment = self._attachment()
        stream = attachment._r2_redirect_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.max_age, 0,
                         'a cached redirect would survive a switch back to the filestore')

    def test_public_delivery_points_at_the_custom_domain(self):
        self.setup_r2(delivery='public', public_base_url='https://images.example.com',
                      prefix='prod/', redirect_images_only='0')
        content = self._bytes()
        attachment = self._attachment(content)
        stream = attachment._r2_redirect_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.url, 'https://images.example.com/prod/%s' % self._key(content))

    def test_non_images_are_streamed_not_redirected_by_default(self):
        self.setup_r2(delivery='signed')
        pdf = self._attachment(self._bytes('pdf'), name='bill.pdf', mimetype='application/pdf')
        self.assertIsNone(pdf._r2_redirect_stream(self.env['icon.storage.r2']),
                          'a redirect cannot carry Content-Disposition')
        image = self._attachment(self._bytes('png'), name='a.png', mimetype='image/png')
        self.assertIsNotNone(image._r2_redirect_stream(self.env['icon.storage.r2']))

    def test_proxy_delivery_streams_the_bytes(self):
        self.setup_r2(delivery='proxy')
        content = self._bytes()
        attachment = self._attachment(content)
        self.assertIsNone(attachment._r2_redirect_stream(self.env['icon.storage.r2']))
        stream = attachment._r2_proxy_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.type, 'data')
        self.assertEqual(stream.data, content)
        self.assertEqual(stream.size, len(content))

    def test_an_object_missing_from_the_bucket_is_not_redirected_to(self):
        self.setup_r2(delivery='public', public_base_url='https://images.example.com',
                      redirect_images_only='0')
        attachment = self._attachment()
        self.fake.objects.clear()
        self.env['icon.storage.r2'].forget_client()
        self.assertIsNone(attachment._r2_redirect_stream(self.env['icon.storage.r2']),
                          'redirecting to a 404 would be worse than serving it ourselves')

    # ------------------------------------------------------------------
    # deletion and cleanup
    # ------------------------------------------------------------------
    def test_delete_queues_the_object_instead_of_removing_it(self):
        self.setup_r2()
        content = self._bytes()
        key = self._key(content)
        self._attachment(content).unlink()
        self.assertIn(key, self.fake.objects, 'shared content must survive one attachment')
        self.assertTrue(self.env['icon.storage.gc.entry'].search([('key', '=', key)]))

    def test_cleanup_respects_the_grace_period(self):
        self.setup_r2()
        content = self._bytes()
        self._attachment(content).unlink()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 0)
        self.assertIn(self._key(content), self.fake.objects)

    def test_cleanup_removes_an_object_nothing_references(self):
        self.setup_r2()
        content = self._bytes()
        self._attachment(content).unlink()
        self._backdate_gc_entries()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 1)
        self.assertNotIn(self._key(content), self.fake.objects)

    def test_cleanup_keeps_an_object_another_attachment_adopted(self):
        self.setup_r2()
        content = self._bytes()
        first = self._attachment(content)
        keeper = self._attachment(content, name='keeper.bin')
        first.unlink()
        self._backdate_gc_entries()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 0)
        self.assertIn(self._key(content), self.fake.objects)
        self.assertEqual(keeper.raw, content)

    def _backdate_gc_entries(self):
        """Age this test's queued entries past the grace period.

        setUp cleared the entries this database already held, so every row left
        belongs to the test that is running.
        """
        self.env.cr.execute(
            "UPDATE icon_storage_gc_entry SET create_date = %s",
            [fields.Datetime.now() - timedelta(hours=48)])
        self.env['icon.storage.gc.entry'].invalidate_model()

    # ------------------------------------------------------------------
    # settings
    # ------------------------------------------------------------------
    def test_r2_cannot_be_selected_before_it_is_configured(self):
        from odoo.exceptions import UserError
        params = self.env['ir.config_parameter'].sudo()
        for key in ('bucket', 'access_key_id', 'secret_access_key', 'account_id'):
            params.set_param('icon_storage.r2_%s' % key, '')
        config = self.env['icon.storage.config'].create({'backend': 'r2'})
        with self.assertRaises(UserError):
            config.action_save()

    def test_saving_does_not_blank_a_secret_that_was_not_retyped(self):
        self.setup_r2()
        config = self.env['icon.storage.config'].create(
            self.env['icon.storage.config'].default_get(['backend', 'r2_secret_access_key']))
        self.assertEqual(config.r2_secret_access_key, '********')
        config.action_save()
        self.assertEqual(self.env['icon.storage.r2'].setting('secret_access_key'), 'secret')

    def test_the_environment_can_fix_the_backend(self):
        """A container must be able to come up on R2 with nobody opening the page."""
        self.setup_r2(backend='file')
        r2 = self.env['icon.storage.r2']
        self.assertEqual(r2.backend(), 'file')
        with patch.dict('os.environ', {'STORAGE_BACKEND': 'r2'}):
            self.assertEqual(r2.backend(), 'r2')
            self.assertEqual(r2.backend_source(), 'env')
            config = self.env['icon.storage.config'].create(
                self.env['icon.storage.config'].default_get(['backend', 'backend_locked']))
            self.assertTrue(config.backend_locked, 'the page must not offer to change it')
            config.backend = 'file'
            config.action_save()
            self.assertEqual(r2.backend(), 'r2', 'saving must not fight the environment')
        self.assertEqual(r2.backend(), 'file')

    def test_an_unknown_environment_backend_is_ignored(self):
        self.setup_r2(backend='r2')
        with patch.dict('os.environ', {'STORAGE_BACKEND': 'dropbox'}):
            self.assertEqual(self.env['icon.storage.r2'].backend(), 'r2')
            self.assertEqual(self.env['icon.storage.r2'].backend_source(), 'db')

    def test_environment_values_win_over_the_database(self):
        self.setup_r2()
        with patch.dict('os.environ', {'R2_BUCKET': 'from-env'}):
            self.assertEqual(self.env['icon.storage.r2'].setting('bucket'), 'from-env')
            self.assertEqual(self.env['icon.storage.r2'].setting_source('bucket'), 'env')
        self.assertEqual(self.env['icon.storage.r2'].setting('bucket'), 'icon-test')
