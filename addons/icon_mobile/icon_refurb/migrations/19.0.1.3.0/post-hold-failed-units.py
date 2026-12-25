"""Units that failed their quality check before the hold existed are still on the shelf."""
from odoo import SUPERUSER_ID, api


def migrate(cr, version):
    env = api.Environment(cr, SUPERUSER_ID, {})
    env['stock.lot'].search([('qc_state', '=', 'failed')])._icon_hold_failed_units()
