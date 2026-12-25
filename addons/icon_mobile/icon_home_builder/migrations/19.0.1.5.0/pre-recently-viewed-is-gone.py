"""Browsing history is gone from the app, so its sections go with it.

``recently_viewed`` and ``compact_recently_viewed`` were drawn from the list of
phones a shopper had opened, which the app no longer keeps. Three things have
to be cleaned up for a database that already holds them:

* the sections themselves, because ``section_type`` is a stored selection and a
  row holding a value the field no longer offers cannot be read or written;
* the two kinds in the section-type catalogue, which the module cannot clear up
  on its own: the model refuses ``unlink`` outright, so the records a removed
  seed leaves behind would go on offering a kind the app can no longer draw;
  and
* the published snapshots, because a layout serves its *snapshot*, not its
  sections. Left alone, every live layout would go on sending a section the app
  has no widget for until somebody happened to republish it -- and rolling back
  to an older version would write the section straight back into the layout.

All of it is plain SQL, in a pre-migration, so it runs before the registry
loads the narrowed selection.
"""
import json
import logging

GONE = ('recently_viewed', 'compact_recently_viewed')

_logger = logging.getLogger(__name__)


def _clean_snapshots(cr):
    """Drop the retired sections out of every stored snapshot."""
    cr.execute("""
        SELECT id, snapshot_json
          FROM icon_home_layout_version
         WHERE snapshot_json LIKE %s
    """, ('%recently_viewed%',))
    cleaned = 0
    for version_id, raw in cr.fetchall():
        try:
            snapshot = json.loads(raw or '{}')
        except ValueError:
            # A snapshot we cannot read is one we must not rewrite.
            _logger.warning('icon.home.layout.version %s holds unreadable JSON; left as it is', version_id)
            continue
        sections = snapshot.get('sections')
        if not isinstance(sections, list):
            continue
        kept = [sec for sec in sections if sec.get('type') not in GONE]
        if len(kept) == len(sections):
            continue
        snapshot['sections'] = kept
        cr.execute("""
            UPDATE icon_home_layout_version
               SET snapshot_json = %s, section_count = %s
             WHERE id = %s
        """, (json.dumps(snapshot, indent=2), len(kept), version_id))
        cleaned += 1
    if cleaned:
        _logger.info('Removed recently-viewed sections from %s published snapshot(s)', cleaned)


def _drop_kinds(cr):
    """Delete the catalogue entries, which only SQL can do.

    ``icon.home.section.type`` refuses ``unlink`` by design -- a kind is
    knowledge restored from the module rather than data -- so the records the
    removed seed leaves behind have to go out from under the ORM, their
    ``ir_model_data`` rows with them.
    """
    cr.execute("DELETE FROM icon_home_section_type WHERE code IN %s RETURNING id", (GONE,))
    ids = [row[0] for row in cr.fetchall()]
    if not ids:
        return
    cr.execute("""
        DELETE FROM ir_model_data
         WHERE model = 'icon.home.section.type' AND res_id IN %s
    """, (tuple(ids),))
    _logger.info('Dropped %s retired section kind(s) from the catalogue', len(ids))


def migrate(cr, version):
    _clean_snapshots(cr)
    cr.execute("""
        DELETE FROM icon_home_section_item
         WHERE section_id IN (
               SELECT id FROM icon_home_section WHERE section_type IN %s)
    """, (GONE,))
    cr.execute("DELETE FROM icon_home_section WHERE section_type IN %s RETURNING id", (GONE,))
    section_ids = [row[0] for row in cr.fetchall()]
    _logger.info('Deleted %s recently-viewed section(s)', len(section_ids))

    # The seeded row carried an xmlid. Matched by name rather than by the ids
    # just deleted, so the pointer goes even if the section was removed by hand
    # before this ran; Odoo leaves it behind either way.
    cr.execute("""
        DELETE FROM ir_model_data
         WHERE model = 'icon.home.section'
           AND module = 'icon_home_builder'
           AND name = 'sec_recently_viewed'
    """)
    _drop_kinds(cr)
