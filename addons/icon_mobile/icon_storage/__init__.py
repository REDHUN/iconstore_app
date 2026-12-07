from . import models


def uninstall_hook(env):
    """Put attachment storage back on the local filestore before this addon goes away.

    Without the R2 branch installed, an attachment whose bytes are only in the bucket
    cannot be read at all. Flipping the selector back is the half of the repair that can
    be done automatically; the other half -- running the reverse migration first -- is
    the admin's, so it is said loudly rather than attempted here.
    """
    import logging
    logger = logging.getLogger(__name__)
    params = env['ir.config_parameter'].sudo()
    if params.get_param('ir_attachment.location') == 'r2':
        params.set_param('ir_attachment.location', 'file')
        logger.warning(
            'icon_storage was uninstalled while Cloudflare R2 was the attachment store. '
            'Storage is back on the local filestore. Any object that exists only in the '
            'bucket is now unreadable: reinstall this addon and run a "Cloudflare R2 -> '
            'local filestore" migration to bring those bytes back.')
