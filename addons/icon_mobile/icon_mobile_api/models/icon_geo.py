"""Place search and geocoding for the marketplace, proxied through Odoo.

The app never holds the Google *web service* key: Places Autocomplete, Place Details and
reverse geocoding all go through these helpers, so the key stays in a system parameter that
can be IP-restricted to the server. The map tiles the app draws use a separate, app-restricted
Maps SDK key that is safe to ship.

Every answer is cached in ``icon.geo.cache``. Place coordinates do not move, so details and
geocodes are kept for months; search suggestions are kept for a week. That keeps the Google
bill proportional to distinct searches rather than to keystrokes.

Set the key with:
    icon_mobile_api.google_maps_server_key
"""
import json
import logging
from datetime import timedelta

import psycopg2

from odoo import _, api, fields, models
from odoo.exceptions import UserError

_logger = logging.getLogger(__name__)


class GeoServiceError(Exception):
    """A Google call did not work, and why — the two cases need different answers.

    ``denied``  the API is not enabled on the project, or the key does not cover it.
                Nothing the user can do; the caller may fall back to another API.
    ``network`` a timeout or a transient failure, worth retrying.
    """

    def __init__(self, kind, message):
        super().__init__(message)
        self.kind = kind

PLACES_BASE = 'https://places.googleapis.com/v1'
GEOCODE_URL = 'https://maps.googleapis.com/maps/api/geocode/json'
KEY_PARAM = 'icon_mobile_api.google_maps_server_key'
# Where the marketplace operates. Biasing to one country keeps "Kochi" from
# matching a Kochi half a world away, and cuts the suggestion list to the useful ones.
REGION_PARAM = 'icon_mobile_api.places_region'
DEFAULT_REGION = 'in'
# Cache key under which a Places API (New) refusal is remembered. A denial is a
# setup problem, not a transient one: every call is refused until someone enables
# the API on the Google Cloud project. Remembering it keeps the picker from paying
# a doomed round trip on every keystroke, and keeps the log to one line instead of
# one per request. It is held in the geo cache rather than a system parameter so
# that every worker sees the same answer -- get_param is cached per process and
# would not notice the row going away -- and so the ordinary cache TTL expires it.
PLACES_DENIED_KEY = 'places_denied'
TTL = {'autocomplete': timedelta(days=7), 'details': timedelta(days=180),
       'reverse': timedelta(days=180), 'geocode': timedelta(days=180),
       # Short, so that enabling the API takes effect on its own.
       'service': timedelta(hours=1)}
TIMEOUT = 8
# Address components Google returns, best-to-worst for "what would a seller call this place".
CITY_TYPES = ('locality', 'postal_town', 'administrative_area_level_3',
              'administrative_area_level_2', 'administrative_area_level_1')


class IconGeoCache(models.Model):
    _name = 'icon.geo.cache'
    _description = 'Geocoding Cache'
    _order = 'id desc'

    kind = fields.Selection([('autocomplete', 'Search suggestions'), ('details', 'Place details'),
                             ('reverse', 'Reverse geocode'), ('geocode', 'Geocode'),
                             ('service', 'Service status')], required=True, index=True)
    key = fields.Char(required=True, index=True)
    payload = fields.Text(required=True)
    fetched_at = fields.Datetime(required=True, default=fields.Datetime.now)

    _kind_key_uniq = models.Constraint('UNIQUE(kind, key)', 'This lookup is already cached.')

    # ------------------------------------------------------------------
    @api.model
    def _api_key(self):
        return (self.env['ir.config_parameter'].sudo().get_param(KEY_PARAM) or '').strip()

    @api.model
    def _region(self):
        return (self.env['ir.config_parameter'].sudo().get_param(REGION_PARAM) or DEFAULT_REGION).strip().lower()

    @api.model
    def _places_denied(self):
        """Is Places API (New) known to be refusing us right now?"""
        return self._get('service', PLACES_DENIED_KEY) is not None

    @api.model
    def _mark_places_denied(self):
        """Remember the refusal, so the fallback is taken directly from here on."""
        if self._places_denied():
            return
        _logger.warning(
            'Places API (New) is refusing this project, so place search falls back to the '
            'Geocoding API. Enable "Places API (New)" on the Google Cloud project that owns '
            '%s to restore full suggestions. Retrying in %s.', KEY_PARAM, TTL['service'])
        self._put('service', PLACES_DENIED_KEY, True)

    @api.model
    def _get(self, kind, key):
        row = self.sudo().search([('kind', '=', kind), ('key', '=', key)], limit=1)
        if not row:
            return None
        if fields.Datetime.now() - row.fetched_at > TTL[kind]:
            row.unlink()
            return None
        try:
            return json.loads(row.payload)
        except ValueError:
            row.unlink()
            return None

    @api.model
    def _put(self, kind, key, value):
        """Cache an answer, tolerating another request caching the same key.

        The place picker searches on every keystroke, so several requests
        routinely resolve one key at the same moment. Two of them racing to
        store it used to fail the user's request two different ways: the second
        insert hit the ``(kind, key)`` unique index, and two updates of one row
        hit Postgres' concurrent-update check. The cache only saves a call to
        Google -- if another request got there first, its answer is as good as
        this one's -- so a write that loses the race is dropped, not raised.

        The write goes inside a savepoint because either failure would
        otherwise poison the whole request's transaction.
        """
        vals = {'payload': json.dumps(value), 'fetched_at': fields.Datetime.now()}
        try:
            with self.env.cr.savepoint():
                existing = self.sudo().search(
                    [('kind', '=', kind), ('key', '=', key)], limit=1)
                if existing:
                    existing.write(vals)
                else:
                    self.sudo().create({'kind': kind, 'key': key, **vals})
        except (psycopg2.IntegrityError, psycopg2.errors.SerializationFailure):
            _logger.debug('geo cache: another request stored %s/%s first', kind, key)
        return value

    @api.model
    def _request(self, method, url, **kwargs):
        import requests
        key = self._api_key()
        if not key:
            raise GeoServiceError('denied', 'No Google Maps key is configured.')
        headers = kwargs.pop('headers', {})
        headers['X-Goog-Api-Key'] = key
        try:
            resp = requests.request(method, url, headers=headers, timeout=TIMEOUT, **kwargs)
        except Exception as exc:
            _logger.warning('Google Maps request failed (%s %s): %s', method, url, exc)
            raise GeoServiceError('network', 'Could not reach Google Maps.') from exc
        # 401/403 means the API is off or the key does not cover it. Saying "try again"
        # there would be a lie, and it hides a setup problem behind a transient-looking one.
        if resp.status_code in (401, 403):
            _logger.error('Google Maps denied %s %s: %s', method, url, resp.text[:300])
            raise GeoServiceError('denied', 'Google Maps denied the request.')
        try:
            resp.raise_for_status()
            data = resp.json()
        except Exception as exc:
            _logger.warning('Google Maps error (%s %s): %s', method, url, exc)
            raise GeoServiceError('network', 'Google Maps returned an unusable answer.') from exc
        # The Geocoding API answers 200 with a status field, so a denial hides in the body.
        if data.get('status') in ('REQUEST_DENIED', 'OVER_QUERY_LIMIT'):
            _logger.error('Google Maps denied %s: %s', url, data.get('error_message'))
            raise GeoServiceError('denied', data.get('error_message') or 'Google Maps denied the request.')
        return data

    @staticmethod
    def _unavailable(exc):
        """The message a user should see for a failed lookup."""
        if exc.kind == 'denied':
            return UserError(_('Place search is not set up yet. Ask iCON to enable it, '
                               'or type the area name and pick it from the map.'))
        return UserError(_('Could not reach the place search service. Please try again.'))

    # ------------------------------------------------------------------
    # public helpers
    # ------------------------------------------------------------------
    @api.model
    def autocomplete(self, text, lat=None, lng=None):
        """Place suggestions for what the user has typed so far."""
        text = ' '.join((text or '').split())
        if len(text) < 2:
            return []
        near = f'{round(lat, 2)},{round(lng, 2)}' if lat is not None and lng is not None else ''
        cache_key = f'{self._region()}|{text.lower()}|{near}'
        hit = self._get('autocomplete', cache_key)
        if hit is not None:
            return hit
        # Known-denied: skip straight to the fallback rather than spend a round
        # trip finding out again.
        if self._places_denied():
            return self._put('autocomplete', cache_key, self._geocode_suggestions(text))
        body = {'input': text, 'includedRegionCodes': [self._region()]}
        if lat is not None and lng is not None:
            # Bias, not restrict: a seller in Kochi searching "Delhi" should still find Delhi.
            body['locationBias'] = {'circle': {'center': {'latitude': lat, 'longitude': lng},
                                               'radius': 50000.0}}
        try:
            data = self._request('POST', f'{PLACES_BASE}/places:autocomplete', json=body, headers={
                'Content-Type': 'application/json',
                'X-Goog-FieldMask': 'suggestions.placePrediction.placeId,'
                                    'suggestions.placePrediction.text,'
                                    'suggestions.placePrediction.structuredFormat',
            })
        except GeoServiceError as exc:
            if exc.kind != 'denied':
                raise self._unavailable(exc) from exc
            # Places API (New) is not enabled on this project. The Geocoding API can still
            # resolve a place name, so the picker keeps working: the user types a little
            # more of the name and gets fewer, less fuzzy matches. Enabling Places (New)
            # upgrades this silently.
            self._mark_places_denied()
            return self._put('autocomplete', cache_key, self._geocode_suggestions(text))
        out = []
        for suggestion in (data.get('suggestions') or [])[:8]:
            prediction = suggestion.get('placePrediction') or {}
            structured = prediction.get('structuredFormat') or {}
            if not prediction.get('placeId'):
                continue
            out.append({
                'place_id': prediction['placeId'],
                'name': (structured.get('mainText') or {}).get('text')
                        or (prediction.get('text') or {}).get('text') or '',
                'detail': (structured.get('secondaryText') or {}).get('text') or '',
            })
        return self._put('autocomplete', cache_key, out)

    @api.model
    def _geocode_suggestions(self, text):
        """Stand-in for autocomplete, built on the Geocoding API.

        Results carry a ``geo:`` place id rather than a Google one, so ``details``
        knows to answer them from this cache instead of calling Places.
        """
        try:
            data = self._request('GET', GEOCODE_URL, params={
                'address': text, 'region': self._region(), 'key': self._api_key(),
            })
        except GeoServiceError:
            return []
        out = []
        for result in (data.get('results') or [])[:8]:
            location = (result.get('geometry') or {}).get('location') or {}
            if 'lat' not in location:
                continue
            components = result.get('address_components') or []
            name = self._city_from(components, 'long_name', 'types') \
                or (result.get('formatted_address') or '').split(',')[0]
            place = {
                'place_id': f"geo:{result.get('place_id') or name}",
                'name': name,
                'detail': result.get('formatted_address') or '',
                'lat': location['lat'], 'lng': location['lng'],
                'label': result.get('formatted_address') or name,
                'city': self._city_from(components, 'long_name', 'types'),
            }
            # Cache it under its own id so tapping the suggestion needs no further call.
            self._put('details', place['place_id'], {k: place[k] for k in
                                                     ('place_id', 'name', 'label', 'lat', 'lng', 'city')})
            out.append({'place_id': place['place_id'], 'name': place['name'], 'detail': place['detail']})
        return out

    @api.model
    def details(self, place_id):
        """Coordinates and a display label for a place the user picked from the suggestions."""
        place_id = (place_id or '').strip()
        if not place_id:
            return None
        hit = self._get('details', place_id)
        if hit is not None:
            return hit
        if place_id.startswith('geo:'):
            # Came from the Geocoding fallback and its cache entry has expired; the
            # suggestion list has to be rebuilt rather than resolved.
            return None
        if self._places_denied():
            return self._geocode_place_id(place_id)
        try:
            data = self._request('GET', f'{PLACES_BASE}/places/{place_id}', headers={
                'X-Goog-FieldMask': 'id,displayName,formattedAddress,location,addressComponents',
            })
        except GeoServiceError as exc:
            if exc.kind != 'denied':
                raise self._unavailable(exc) from exc
            self._mark_places_denied()
            return self._geocode_place_id(place_id)
        location = data.get('location') or {}
        if 'latitude' not in location:
            return None
        place = {
            'place_id': data.get('id') or place_id,
            'name': (data.get('displayName') or {}).get('text') or '',
            'label': data.get('formattedAddress') or '',
            'lat': location['latitude'],
            'lng': location['longitude'],
            'city': self._city_from(data.get('addressComponents') or [], 'longText', 'types'),
        }
        return self._put('details', place_id, place)

    @api.model
    def _geocode_place_id(self, place_id):
        """Stand-in for details when Places API (New) is not enabled, using Geocoding API."""
        try:
            data = self._request('GET', GEOCODE_URL, params={
                'place_id': place_id, 'region': self._region(), 'key': self._api_key(),
            })
        except GeoServiceError as exc:
            raise self._unavailable(exc) from exc
        results = data.get('results') or []
        if not results:
            return None
        best = results[0]
        location = (best.get('geometry') or {}).get('location') or {}
        if 'lat' not in location:
            return None
        components = best.get('address_components') or []
        city = self._city_from(components, 'long_name', 'types')
        place = {
            'place_id': best.get('place_id') or place_id,
            'name': city or (best.get('formatted_address') or '').split(',')[0],
            'label': best.get('formatted_address') or '',
            'lat': location['lat'],
            'lng': location['lng'],
            'city': city,
        }
        return self._put('details', place_id, place)

    @api.model
    def reverse(self, lat, lng):
        """A place label for a pin the user dropped, or for their GPS fix."""
        cache_key = f'{round(float(lat), 4)},{round(float(lng), 4)}'
        hit = self._get('reverse', cache_key)
        if hit is not None:
            return hit
        try:
            data = self._request('GET', GEOCODE_URL, params={
                'latlng': f'{lat},{lng}', 'region': self._region(), 'key': self._api_key(),
            })
        except GeoServiceError as exc:
            raise self._unavailable(exc) from exc
        results = data.get('results') or []
        if not results:
            return self._put('reverse', cache_key, None)
        best = results[0]
        city = self._city_from(best.get('address_components') or [], 'long_name', 'types')
        place = {
            'place_id': best.get('place_id') or '',
            'name': city or (best.get('formatted_address') or '').split(',')[0],
            'label': best.get('formatted_address') or '',
            'lat': float(lat), 'lng': float(lng), 'city': city,
        }
        return self._put('reverse', cache_key, place)

    @api.model
    def geocode(self, text):
        """Coordinates for a plain place name — used to backfill ads posted before the picker."""
        text = ' '.join((text or '').split())
        if not text:
            return None
        cache_key = f'{self._region()}|{text.lower()}'
        hit = self._get('geocode', cache_key)
        if hit is not None:
            return hit
        try:
            data = self._request('GET', GEOCODE_URL, params={
                'address': text, 'region': self._region(), 'key': self._api_key(),
            })
        except GeoServiceError as exc:
            raise self._unavailable(exc) from exc
        results = data.get('results') or []
        if not results:
            return self._put('geocode', cache_key, None)
        best = results[0]
        location = (best.get('geometry') or {}).get('location') or {}
        if 'lat' not in location:
            return self._put('geocode', cache_key, None)
        place = {
            'place_id': best.get('place_id') or '',
            'name': text,
            'label': best.get('formatted_address') or text,
            'lat': location['lat'], 'lng': location['lng'],
            'city': self._city_from(best.get('address_components') or [], 'long_name', 'types'),
        }
        return self._put('geocode', cache_key, place)

    @staticmethod
    def _city_from(components, name_key, types_key):
        """The most city-like name in a Google address, falling back down the hierarchy."""
        for wanted in CITY_TYPES:
            for component in components:
                if wanted in (component.get(types_key) or []):
                    return component.get(name_key) or ''
        return ''

    @api.autovacuum
    def _gc_geo_cache(self):
        now = fields.Datetime.now()
        for kind, ttl in TTL.items():
            self.sudo().search([('kind', '=', kind), ('fetched_at', '<', now - ttl)]).unlink()
