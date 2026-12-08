"""The admin page: which backend stores attachments, and the R2 credentials.

A transient model, the way Odoo's own settings work: ``default_get`` loads the live
configuration, the buttons act on what is on screen, and saving writes
``ir.config_parameter``. Nothing is duplicated -- the parameters stay the single
source of truth, so a value set by Docker or odoo.conf keeps winning and is shown
here read-only instead of being silently overwritten.

Restricted to the system administrator. The iCON business administrator role is kept
out of Settings by design (see ``icon_admin``), and storage credentials are not a
business-operations control.
"""
import logging
import time
import uuid

from odoo import _, api, fields, models
from odoo.exceptions import UserError

from .icon_storage_r2 import SETTINGS, SECRET_SETTINGS, STORAGE_PARAM
from .r2_client import R2Client, R2Error

_logger = logging.getLogger(__name__)

SECRET_PLACEHOLDER = '********'


class IconStorageConfig(models.TransientModel):
    _name = 'icon.storage.config'
    _description = 'Attachment Storage Settings'

    backend = fields.Selection(
        [('file', 'Local filestore'), ('r2', 'Cloudflare R2')],
        string='Attachment storage', required=True, default='file',
        help='Where newly written attachments go. Reads always fall back to the other '
             'backend, so switching never breaks images that have not moved yet.')

    r2_account_id = fields.Char('Account ID')
    r2_bucket = fields.Char('Bucket')
    r2_access_key_id = fields.Char('Access key ID')
    # Masking belongs to the view in Odoo 19; ``password=True`` on the field only
    # earns a warning at every registry load.
    r2_secret_access_key = fields.Char('Secret access key')
    r2_endpoint = fields.Char('S3 endpoint', help='Leave empty to derive it from the account id.')
    r2_region = fields.Char('Region', default='auto')
    r2_prefix = fields.Char('Key prefix', help='For example "prod/". Keeps environments apart in one bucket.')
    r2_public_base_url = fields.Char('Public base URL', help='Custom domain or r2.dev address, for public delivery.')

    r2_delivery = fields.Selection(
        [('signed', 'Signed redirect (private bucket)'),
         ('public', 'Public redirect (custom domain)'),
         ('proxy', 'Stream through Odoo')],
        string='Delivery', default='signed', required=True,
        help='Signed: Odoo answers a short-lived redirect, the bucket stays private and '
             'access control keeps working. Public: a permanent redirect, fastest and fully '
             'publicly accessible, but anyone holding a URL keeps access. Proxy: Odoo fetches and '
             'serves the bytes, exactly like the local filestore.')
    r2_signed_ttl = fields.Integer('Signature lifetime (s)', default=3600)
    r2_redirect_images_only = fields.Boolean(
        'Redirect images only', default=True,
        help='Redirect image traffic, stream everything else (asset bundles, PDFs, downloads) '
             'through Odoo so their headers and filenames survive.')
    r2_read_fallback = fields.Boolean(
        'Read from R2 while on local storage', default=True,
        help='Lets a half-finished migration, or a rollback, keep serving every image.')
    r2_local_cache = fields.Boolean(
        'Cache R2 reads on local disk',
        help='Writes a local copy of anything fetched from R2. Faster repeat reads, '
             'at the cost of the disk space you moved to R2 to save.')
    r2_timeout = fields.Integer('Timeout (s)', default=20)

    backend_locked = fields.Boolean(readonly=True)
    env_locked = fields.Char(readonly=True, string='Fixed by the environment')
    is_configured = fields.Boolean(readonly=True)
    attachment_count = fields.Integer(readonly=True, string='Attachments')
    object_count = fields.Integer(readonly=True, string='Distinct objects')
    total_mb = fields.Float(readonly=True, string='Stored (MB)')
    pending_gc_count = fields.Integer(readonly=True, string='Objects awaiting cleanup')
    migration_summary = fields.Char(readonly=True, string='Last migration')

    # ------------------------------------------------------------------
    # load
    # ------------------------------------------------------------------
    @api.model
    def default_get(self, fields_list):
        values = super().default_get(fields_list)
        r2 = self.env['icon.storage.r2']
        values['backend'] = r2.backend() if r2.backend() in ('file', 'r2') else 'file'
        for name in SETTINGS:
            field = 'r2_%s' % name
            if field not in self._fields:
                continue
            raw = r2.setting(name)
            field_type = self._fields[field].type
            if field_type == 'boolean':
                values[field] = r2.flag(name)
            elif field_type == 'integer':
                values[field] = int(raw) if (raw or '').isdigit() else 0
            elif name in SECRET_SETTINGS:
                values[field] = SECRET_PLACEHOLDER if raw else ''
            else:
                values[field] = raw
        locked = [SETTINGS[name][1] for name in SETTINGS if r2.setting_source(name) != 'db']
        values['env_locked'] = ', '.join(sorted(locked)) or _('none')
        values['is_configured'] = r2.is_configured()
        values['backend_locked'] = r2.backend_source() != 'db'
        if values['backend_locked']:
            locked.append('STORAGE_BACKEND')
            values['env_locked'] = ', '.join(sorted(locked))
        values.update(self._status_values())
        return values

    @api.model
    def _status_values(self):
        self.env.cr.execute(
            "SELECT COUNT(*), COUNT(DISTINCT store_fname), COALESCE(SUM(file_size), 0) "
            "FROM ir_attachment WHERE store_fname IS NOT NULL AND type = 'binary'")
        count, objects, size = self.env.cr.fetchone()
        last = self.env['icon.storage.migration'].search([], limit=1, order='id desc')
        summary = _('none yet')
        if last:
            summary = _(
                '%(name)s - %(state)s, %(done)s moved, %(failed)s failed',
                name=last.name, state=dict(last._fields['state'].selection)[last.state],
                done=last.done_keys, failed=last.failed_keys)
        return {
            'attachment_count': count or 0,
            'object_count': objects or 0,
            'total_mb': round((size or 0) / 1048576.0, 1),
            'pending_gc_count': self.env['icon.storage.gc.entry'].search_count([]),
            'migration_summary': summary,
        }

    # ------------------------------------------------------------------
    # buttons
    # ------------------------------------------------------------------
    def _client_from_form(self):
        self.ensure_one()
        secret = self.r2_secret_access_key
        if not secret or secret == SECRET_PLACEHOLDER:
            secret = self.env['icon.storage.r2'].setting('secret_access_key')
        endpoint = (self.r2_endpoint or '').strip().rstrip('/')
        if not endpoint and self.r2_account_id:
            endpoint = 'https://%s.r2.cloudflarestorage.com' % self.r2_account_id.strip()
        return R2Client(
            bucket=self.r2_bucket or '', access_key=self.r2_access_key_id or '',
            secret_key=secret or '', endpoint=endpoint, region=self.r2_region or 'auto',
            timeout=max(5, self.r2_timeout or 20))

    def action_test_connection(self):
        """Round-trip a probe object with the values on screen, saved or not."""
        self.ensure_one()
        try:
            client = self._client_from_form()
        except R2Error as error:
            return self._notify(False, str(error))
        prefix = (self.r2_prefix or '').strip('/')
        key = '%s_probe/%s' % (prefix + '/' if prefix else '', uuid.uuid4().hex)
        payload = b'icon-storage-probe'
        started = time.time()
        try:
            client.put_object(key, payload, content_type='application/octet-stream')
            echoed = client.get_object(key)
            client.delete_object(key)
        except R2Error as error:
            return self._notify(False, _('%(kind)s: %(message)s', kind=error.kind, message=str(error)))
        if echoed != payload:
            return self._notify(False, _('The bucket returned different bytes than were written.'))
        return self._notify(True, _(
            'Bucket "%(bucket)s" answered in %(ms)s ms. Upload, download and delete all worked.',
            bucket=self.r2_bucket, ms=int((time.time() - started) * 1000)))

    def action_save(self):
        self.ensure_one()
        r2 = self.env['icon.storage.r2']
        params = self.env['ir.config_parameter'].sudo()
        for name, (key, _env_var, _default) in SETTINGS.items():
            field = 'r2_%s' % name
            if field not in self._fields or r2.setting_source(name) != 'db':
                continue  # fixed by the environment: the page shows it, we do not fight it
            value = self[field]
            if name in SECRET_SETTINGS:
                if not value or value == SECRET_PLACEHOLDER:
                    continue  # the secret was not retyped; leave the stored one alone
                params.set_param(key, value)
                continue
            if self._fields[field].type == 'boolean':
                params.set_param(key, '1' if value else '0')
            else:
                params.set_param(key, str(value or ''))
        r2.forget_client()
        if self.backend == 'r2' and not r2.is_configured():
            raise UserError(_('Cloudflare R2 cannot be selected yet: the bucket, keys or '
                              'account id are missing. Test the connection first.'))
        if r2.backend_source() == 'db':
            params.set_param(STORAGE_PARAM, self.backend)
        r2.forget_client()
        _logger.info('Attachment storage set to %s by %s', self.backend, self.env.user.login)
        return {
            'type': 'ir.actions.act_window',
            'res_model': 'icon.storage.config',
            'view_mode': 'form',
            'target': 'current',
            'context': self.env.context,
        }

    def action_open_migrations(self):
        return {
            'type': 'ir.actions.act_window',
            'name': _('Storage migrations'),
            'res_model': 'icon.storage.migration',
            'view_mode': 'list,form',
            'target': 'current',
        }

    def action_new_migration(self):
        """Open a new job. The direction defaults to filling R2, which is what
        "migrate" means on every run except a deliberate rollback -- including, and
        especially, right after selecting R2 as the backend."""
        self.ensure_one()
        return {
            'type': 'ir.actions.act_window',
            'name': _('New storage migration'),
            'res_model': 'icon.storage.migration',
            'view_mode': 'form',
            'target': 'current',
            'context': {'default_direction': 'to_r2'},
        }

    def _notify(self, ok, message):
        return {
            'type': 'ir.actions.client',
            'tag': 'display_notification',
            'params': {
                'title': _('Cloudflare R2') if ok else _('Cloudflare R2 is not reachable'),
                'message': message,
                'type': 'success' if ok else 'danger',
                'sticky': not ok,
            },
        }
