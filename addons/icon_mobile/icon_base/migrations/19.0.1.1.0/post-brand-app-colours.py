"""Give the brands the shop already has their starting card colours.

The brand records are ``noupdate``, so the values in
``data/icon_device_brand_data.xml`` only reach a new database. This does the
same for an existing one, once, and only where the shop has set nothing: a
colour somebody chose, or cleared after this ran, is theirs to keep.
"""
import logging

from odoo import SUPERUSER_ID, api

_logger = logging.getLogger(__name__)

#: Brand name in lower case -> (tint, glow). Matched without regard to case,
#: because the shop's record is "OPPO" where the design says "Oppo".
STARTING_COLOURS = {
    'apple': ('#FBE8DB', 'orange'),
    'samsung': ('#E4E7F6', 'lilac'),
    'oneplus': ('#DFEDE2', 'green'),
    'oppo': ('#FBE3DC', 'coral'),
    'vivo': ('#DDF0EE', 'mint'),
    'google': ('#DDF0EE', 'mint'),
}


def migrate(cr, version):
    env = api.Environment(cr, SUPERUSER_ID, {'lang': 'en_US'})
    filled = 0
    for brand in env['icon.device.brand'].with_context(active_test=False).search([]):
        tint, glow = STARTING_COLOURS.get((brand.name or '').strip().lower(), (None, None))
        vals = {}
        if tint and not brand.app_tint:
            vals['app_tint'] = tint
        if glow and not brand.app_glow:
            vals['app_glow'] = glow
        if vals:
            brand.write(vals)
            filled += 1
    _logger.info("iCON brands: starting card colours set on %s brand(s).", filled)
