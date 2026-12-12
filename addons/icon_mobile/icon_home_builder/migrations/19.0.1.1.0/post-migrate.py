"""Backfill which sections belong to the layout version customers are served.

Shoppers may read a published section, because the mobile app fetches its
pictures straight from ``/web/image``. That permission used to be granted to
every section of a layout that had ever been published -- drafts included -- and
is now granted per section, through ``is_live_published``.

The flag starts false, so without this an upgrade would take the pictures of
already-published sections away from everyone who is not logged in. The matching
rule, including why a name is enough to go on here, is in
``icon.home.layout._mark_live_sections``.
"""
import json
import logging

from odoo import SUPERUSER_ID, api

_logger = logging.getLogger(__name__)


def migrate(cr, version):
    env = api.Environment(cr, SUPERUSER_ID, {})
    layouts = env['icon.home.layout'].with_context(active_test=False).search(
        [('active_version_id', '!=', False)])
    marked = 0
    missing = 0
    for layout in layouts:
        try:
            snapshot = json.loads(layout.active_version_id.snapshot_json or '{}')
        except ValueError:
            _logger.warning(
                "Layout %s has an unreadable live snapshot; its sections stay "
                "unreadable to shoppers until it is published again.", layout.display_name)
            continue
        live, not_found = layout._mark_live_sections(snapshot, match_by_name=True)
        marked += len(live)
        missing += not_found

    _logger.info("iCON home builder: %s published section(s) marked live.", marked)
    if missing:
        _logger.warning(
            "iCON home builder: %s section(s) in a live snapshot no longer exist; "
            "publish those layouts again so shoppers can load their pictures.", missing)
