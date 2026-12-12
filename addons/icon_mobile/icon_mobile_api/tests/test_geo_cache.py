from unittest.mock import patch

from datetime import timedelta

import psycopg2

from odoo import fields
from odoo.tests import TransactionCase, tagged


@tagged('post_install', '-at_install')
class TestGeoCache(TransactionCase):
    """The cache write must survive two requests racing for the same key.

    The place picker searches on every keystroke, so several requests regularly
    resolve one key at the same moment. The loser of that race used to kill the
    request with a 500, two different ways: a colliding insert against the
    (kind, key) unique index, or two updates of one row tripping Postgres'
    concurrent-update check.
    """

    KIND = 'autocomplete'
    KEY = 'in|kochi|9.50,76.33'

    def _rows(self):
        return self.env['icon.geo.cache'].search(
            [('kind', '=', self.KIND), ('key', '=', self.KEY)])

    def test_put_stores_a_fresh_key(self):
        Cache = self.env['icon.geo.cache']
        self.assertEqual(Cache._put(self.KIND, self.KEY, ['first']), ['first'])
        self.assertEqual(len(self._rows()), 1)

    def test_put_updates_a_key_it_already_holds(self):
        Cache = self.env['icon.geo.cache']
        Cache._put(self.KIND, self.KEY, ['first'])
        Cache._put(self.KIND, self.KEY, ['second'])
        rows = self._rows()
        self.assertEqual(len(rows), 1)
        self.assertEqual(self.env['icon.geo.cache']._get(self.KIND, self.KEY), ['second'])

    def test_put_survives_losing_the_race(self):
        """A stale read followed by a colliding insert must not raise."""
        Cache = self.env['icon.geo.cache']
        Cache._put(self.KIND, self.KEY, ['written by the other request'])

        # Stand in for the race: the row is already committed, but this
        # request's lookup ran before it landed and so comes back empty. The
        # insert that follows collides with the unique index.
        model = type(Cache)
        real_search = model.search
        seen = []

        def stale_first_search(self, domain, *args, **kwargs):
            seen.append(domain)
            if len(seen) == 1:
                return self.browse()
            return real_search(self, domain, *args, **kwargs)

        with patch.object(model, 'search', stale_first_search):
            result = Cache._put(self.KIND, self.KEY, ['written by this request'])

        # The caller still gets its own answer, and the key is not duplicated.
        self.assertEqual(result, ['written by this request'])
        self.assertEqual(len(self._rows()), 1, 'the unique key must not be duplicated')
        # The row keeps what the winner wrote: re-writing it would be a second
        # chance to lose the same race, and the two answers are equivalent.
        self.assertEqual(
            self.env['icon.geo.cache']._get(self.KIND, self.KEY),
            ['written by the other request'],
        )

    def test_put_survives_losing_an_update_race(self):
        """Two requests updating one cached row must not fail either of them."""
        Cache = self.env['icon.geo.cache']
        Cache._put(self.KIND, self.KEY, ['cached earlier'])

        # Stand in for the other request having updated this row first: in
        # REPEATABLE READ, this request's own UPDATE then cannot serialize.
        model = type(Cache)

        def concurrent_update(self, vals):
            raise psycopg2.errors.SerializationFailure(
                'could not serialize access due to concurrent update')

        with patch.object(model, 'write', concurrent_update):
            result = Cache._put(self.KIND, self.KEY, ['written by this request'])

        # The caller still gets its answer; only the cache write was dropped.
        self.assertEqual(result, ['written by this request'])
        self.assertEqual(len(self._rows()), 1)


@tagged('post_install', '-at_install')
class TestPlacesDenied(TransactionCase):
    """Places API (New) answering 403 must cost one round trip, not one per keystroke.

    The denial is a setup problem -- the API is not enabled on the Google Cloud
    project -- so until someone enables it every call is refused. The picker
    still works off the Geocoding API; what it must not do is re-discover the
    refusal on every search.
    """

    def setUp(self):
        super().setUp()
        self.Cache = self.env['icon.geo.cache']

    def test_not_denied_by_default(self):
        self.assertFalse(self.Cache._places_denied())

    def _memo(self):
        return self.env['icon.geo.cache'].search(
            [('kind', '=', 'service'), ('key', '=', 'places_denied')])

    def test_marking_it_denied_sticks_then_lapses(self):
        self.Cache._mark_places_denied()
        self.assertTrue(self.Cache._places_denied())

        # It must lapse on its own, so enabling the API needs no restart: age the
        # memo past its TTL and the next lookup goes back to Places.
        self._memo().fetched_at = fields.Datetime.now() - timedelta(days=1)
        self.assertFalse(self.Cache._places_denied())

    def test_clearing_the_memo_retries_at_once(self):
        """Deleting the row is the manual override, visible to every worker."""
        self.Cache._mark_places_denied()
        self._memo().unlink()
        self.assertFalse(self.Cache._places_denied())

    def test_marking_it_twice_keeps_the_first_deadline(self):
        self.Cache._mark_places_denied()
        first = self._memo().fetched_at
        self.Cache._mark_places_denied()
        self.assertEqual(
            self._memo().fetched_at, first,
            'a second refusal should not keep pushing the retry further out',
        )

    def test_autocomplete_does_not_call_places_while_denied(self):
        model = type(self.Cache)
        self.Cache._mark_places_denied()

        def no_calls(self, method, url, **kwargs):
            raise AssertionError(f'Places must not be called while denied: {method} {url}')

        with patch.object(model, '_request', no_calls),                 patch.object(model, '_geocode_suggestions',
                             lambda self, text: [{'place_id': 'geo:x', 'name': text}]):
            out = self.Cache.autocomplete('Kochi', 9.5, 76.33)

        self.assertEqual(out, [{'place_id': 'geo:x', 'name': 'Kochi'}])

    def test_a_refusal_is_remembered(self):
        """The first denial records itself, so the next search skips the call."""
        from ..models.icon_geo import GeoServiceError
        model = type(self.Cache)

        def denied(self, method, url, **kwargs):
            raise GeoServiceError('denied', 'Google Maps denied the request.')

        with patch.object(model, '_request', denied),                 patch.object(model, '_geocode_suggestions', lambda self, text: []):
            self.Cache.autocomplete('Kochi', 9.5, 76.33)

        self.assertTrue(self.Cache._places_denied())
