{
    'name': 'iCON Store - Attachment Storage',
    'version': '19.0.1.0.0',
    'summary': 'Choose where attachments live: local filestore or Cloudflare R2, with a resumable migration between them',
    'description': """
Attachment storage for the iCON Store
=====================================
Odoo keeps every image the apps serve -- marketplace photos, catalog and brand images,
banners, avatars -- as an ``ir.attachment`` on the local filestore. That couples the
images to one machine's disk: a database dump does not carry them, and a second server
cannot see them.

This addon adds **Cloudflare R2** as a second, selectable backend.

* **A backend selector** in Settings (system administrator only): local filestore or
  Cloudflare R2, with a *Test connection* button that round-trips a real object.
  The switch is the supported ``ir_attachment.location`` parameter, so it takes effect
  immediately with no restart.
* **The same object name in both places.** An attachment's ``store_fname`` stays the
  content-addressed ``<ab>/<sha1>`` name, and R2 stores it under that name behind an
  optional prefix. Selecting a backend is a one-parameter flip, never a data rewrite.
* **Reads fall through** to the other backend, so the selector is never destructive in
  either direction and images keep serving while a migration is halfway done.
* **Delivery you choose.** A signed redirect (private bucket, access control intact),
  a public redirect through a custom domain, or streaming through Odoo. Redirects use
  Odoo's own URL stream, so no application or API URL changes: ``/web/image/...`` and
  ``/api/v1/market/images/...`` answer a 302 and Cloudflare serves the bytes.
* **A resumable migration** in either direction: one batch per cron run, a cursor over
  distinct object names, self-verifying (the name is the sha1 of the content), and it
  never deletes the source copy.
* **Garbage collection** for objects no attachment references any more, with the same
  grace period and shared-content safeguards as Odoo's own filestore collector.

Credentials can come from the environment (``R2_BUCKET`` and friends), from odoo.conf,
or from the settings page, in that order of precedence -- so a container keeps its keys
out of the database while an admin with no shell can still configure the bucket.
""",
    'author': 'iCON',
    'category': 'iCON Store',
    'license': 'LGPL-3',
    'depends': ['base'],
    'external_dependencies': {'python': ['requests']},
    'data': [
        'security/ir.model.access.csv',
        'data/icon_storage_data.xml',
        'views/icon_storage_views.xml',
        'views/icon_storage_menus.xml',
    ],
    'uninstall_hook': 'uninstall_hook',
    'installable': True,
    'application': False,
}
