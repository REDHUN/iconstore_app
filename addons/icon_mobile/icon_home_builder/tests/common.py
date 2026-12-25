"""Shared setup for the home builder tests."""


class LocalAttachmentsMixin:
    """Keep attachment reads and writes on local disk for the duration of a test.

    These tests create section pictures and read product images. When the
    database points ``ir_attachment`` at the bucket -- which is how a migrated
    deployment is configured -- every one of those touches R2. Odoo blocks
    external requests inside tests, and the R2 client treats a blocked call as a
    network error and retries it for about two seconds, so a suite that reads a
    few hundred images spends most of its runtime asleep. Clearing the bucket
    name makes ``is_configured()`` false, which is the one switch that takes
    both the backend and the read-through fallback out of the picture.

    It is a config parameter, so it rolls back with the test transaction and
    leaves the database's real storage settings alone.

    New pictures go into the database rather than the filestore for the same
    reason: they roll back too. Every process testing one database shares its
    filestore, and each sweeps out files that no *committed* record names, which
    is what a picture made by another test, still running, looks like.
    """

    @classmethod
    def _keep_attachments_off_the_network(cls):
        params = cls.env['ir.config_parameter'].sudo()
        params.set_param('icon_storage.r2_bucket', '')
        params.set_param('ir_attachment.location', 'db')
        if 'icon.storage.r2' in cls.env:
            cls.env['icon.storage.r2'].forget_client()
