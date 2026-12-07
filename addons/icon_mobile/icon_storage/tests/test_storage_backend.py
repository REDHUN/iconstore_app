"""The attachment storage branch: writes, reads, fall-through, delivery and cleanup."""
import base64
import hashlib
from datetime import timedelta
from unittest.mock import patch

from odoo import fields
from odoo.tests.common import TransactionCase, tagged

from .common import R2BackendCase

CONTENT = b'icon-storage-test-bytes'
SHA1 = hashlib.sha1(CONTENT, usedforsecurity=False).hexdigest()
KEY = SHA1[:2] + '/' + SHA1


@tagged('post_install', '-at_install')
class TestStorageBackend(TransactionCase, R2BackendCase):

    def _attachment(self, content=CONTENT, name='probe.bin', mimetype='application/octet-stream'):
        return self.env['ir.attachment'].create({
            'name': name,
            'type': 'binary',
            'raw': content,
            'mimetype': mimetype,
        })

    # ------------------------------------------------------------------
    # writing
    # ------------------------------------------------------------------
    def test_write_puts_the_object_in_the_bucket_under_the_filestore_name(self):
        fake = self.setup_r2()
        attachment = self._attachment()
        self.assertEqual(attachment.store_fname, KEY,
                         'the content-addressed name must not change between backends')
        self.assertIn(KEY, fake.objects)
        self.assertEqual(fake.objects[KEY], CONTENT)

    def test_prefix_is_applied_to_the_bucket_key_only(self):
        fake = self.setup_r2(prefix='prod/')
        attachment = self._attachment()
        self.assertEqual(attachment.store_fname, KEY, 'the prefix never enters store_fname')
        self.assertIn('prod/' + KEY, fake.objects)

    def test_identical_content_is_stored_once(self):
        fake = self.setup_r2()
        first, second = self._attachment(), self._attachment(name='again.bin')
        self.assertEqual(first.store_fname, second.store_fname)
        self.assertEqual([call for call in fake.calls if call[0] == 'put'], [('put', KEY)])

    def test_a_failing_bucket_never_loses_the_bytes(self):
        """An upload that cannot reach R2 falls back to disk rather than dropping data."""
        from odoo.addons.icon_storage.models.r2_client import R2Error
        fake = self.setup_r2()
        with patch.object(type(fake), 'put_object',
                          side_effect=R2Error('network', 'connection reset')):
            attachment = self._attachment()
        self.assertEqual(attachment.raw, CONTENT)
        self.assertTrue(self.env['ir.attachment']._local_exists(attachment.store_fname))

    # ------------------------------------------------------------------
    # reading
    # ------------------------------------------------------------------
    def test_read_comes_back_from_the_bucket(self):
        self.setup_r2()
        attachment = self._attachment()
        attachment.invalidate_recordset(['raw', 'datas'])
        self.assertEqual(attachment.raw, CONTENT)

    def test_read_falls_through_to_local_after_switching_to_r2(self):
        """An image written before the cutover keeps serving with nothing in the bucket."""
        self.setup_r2(backend='file')
        attachment = self._attachment()
        self.assertFalse(self.fake.objects, 'nothing should have been uploaded yet')
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'r2')
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, CONTENT)

    def test_read_falls_through_to_r2_after_rolling_back_to_local(self):
        """And a rollback keeps serving what was written while R2 was selected."""
        self.setup_r2()
        attachment = self._attachment()
        local = self.env['ir.attachment']._full_path(attachment.store_fname)
        self.assertFalse(self.env['ir.attachment']._local_exists(attachment.store_fname))
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'file')
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, CONTENT, 'read fallback must cover a rollback')
        self.assertFalse(local and self.env['ir.attachment']._local_exists(attachment.store_fname),
                         'a plain read must not quietly repopulate the filestore')

    def test_local_cache_writes_a_copy_when_asked(self):
        self.setup_r2(local_cache='1')
        attachment = self._attachment()
        attachment.invalidate_recordset(['raw'])
        self.assertEqual(attachment.raw, CONTENT)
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

    def test_redirect_is_cached_for_less_than_the_signature_lives(self):
        self.setup_r2(delivery='signed', signed_ttl='3600', redirect_images_only='0')
        attachment = self._attachment()
        stream = attachment._r2_redirect_stream(self.env['icon.storage.r2'])
        self.assertLess(stream.max_age, 3600,
                        'a cached redirect must not outlive its own signature')
        self.assertGreater(stream.max_age, 0, 'max_age=None would make it a 301')

    def test_public_delivery_points_at_the_custom_domain(self):
        self.setup_r2(delivery='public', public_base_url='https://images.example.com',
                      prefix='prod/', redirect_images_only='0')
        attachment = self._attachment()
        stream = attachment._r2_redirect_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.url, 'https://images.example.com/prod/%s' % KEY)

    def test_non_images_are_streamed_not_redirected_by_default(self):
        self.setup_r2(delivery='signed')
        pdf = self._attachment(name='bill.pdf', mimetype='application/pdf')
        self.assertIsNone(pdf._r2_redirect_stream(self.env['icon.storage.r2']),
                          'a redirect cannot carry Content-Disposition')
        image = self._attachment(content=b'png-bytes', name='a.png', mimetype='image/png')
        self.assertIsNotNone(image._r2_redirect_stream(self.env['icon.storage.r2']))

    def test_proxy_delivery_streams_the_bytes(self):
        self.setup_r2(delivery='proxy')
        attachment = self._attachment()
        self.assertIsNone(attachment._r2_redirect_stream(self.env['icon.storage.r2']))
        stream = attachment._r2_proxy_stream(self.env['icon.storage.r2'])
        self.assertEqual(stream.type, 'data')
        self.assertEqual(stream.data, CONTENT)
        self.assertEqual(stream.size, len(CONTENT))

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
        attachment = self._attachment()
        attachment.unlink()
        self.assertIn(KEY, self.fake.objects, 'shared content must survive one attachment')
        self.assertTrue(self.env['icon.storage.gc.entry'].search([('key', '=', KEY)]))

    def test_cleanup_respects_the_grace_period(self):
        self.setup_r2()
        self._attachment().unlink()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 0)
        self.assertIn(KEY, self.fake.objects)

    def test_cleanup_removes_an_object_nothing_references(self):
        self.setup_r2()
        self._attachment().unlink()
        self._backdate_gc_entries()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 1)
        self.assertNotIn(KEY, self.fake.objects)

    def test_cleanup_keeps_an_object_another_attachment_adopted(self):
        self.setup_r2()
        first = self._attachment()
        keeper = self._attachment(name='keeper.bin')
        first.unlink()
        self._backdate_gc_entries()
        self.assertEqual(self.env['icon.storage.gc.entry']._cron_collect(), 0)
        self.assertIn(KEY, self.fake.objects)
        self.assertEqual(keeper.raw, CONTENT)

    def _backdate_gc_entries(self):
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

    def test_environment_values_win_over_the_database(self):
        self.setup_r2()
        with patch.dict('os.environ', {'R2_BUCKET': 'from-env'}):
            self.assertEqual(self.env['icon.storage.r2'].setting('bucket'), 'from-env')
            self.assertEqual(self.env['icon.storage.r2'].setting_source('bucket'), 'env')
        self.assertEqual(self.env['icon.storage.r2'].setting('bucket'), 'icon-test')
