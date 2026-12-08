"""Exercise every iCON mobile API endpoint over real HTTP and record the response shape.

Run it once per database and diff the two JSON files: identical output proves the
admin work changed neither the endpoints nor their response structures.
"""
import json
import sys

import requests

BASE = sys.argv[1].rstrip('/')
OUT = sys.argv[2]
API = BASE + '/api/v1'
CUSTOMER_PHONE = '9876500005'
STAFF_LOGIN = 'agent.rahul'
STAFF_PASSWORD = sys.argv[3]

results = {}
notes = []


def shape(value, depth=0):
    """A value's structure with the data stripped out."""
    if depth > 6:
        return '...'
    if isinstance(value, dict):
        return {k: shape(v, depth + 1) for k, v in sorted(value.items())}
    if isinstance(value, list):
        # every element of a list must have the same shape, so one sample is enough
        return [shape(value[0], depth + 1)] if value else []
    if isinstance(value, bool):
        return 'bool'
    if isinstance(value, int):
        return 'int'
    if isinstance(value, float):
        return 'float'
    if value is None:
        return 'null'
    return 'str'


def call(name, method, path, token=None, body=None, params=None, expect=200):
    url = API + path
    headers = {'Authorization': 'Bearer ' + token} if token else {}
    try:
        resp = requests.request(method, url, headers=headers, json=body, params=params, timeout=60)
    except Exception as exc:                                  # noqa: BLE001
        results[name] = {'transport_error': type(exc).__name__}
        return None
    try:
        payload = resp.json()
    except ValueError:
        results[name] = {'status': resp.status_code, 'not_json': resp.text[:200]}
        return None
    entry = {'status': resp.status_code, 'shape': shape(payload)}
    if not payload.get('ok'):
        # the error code is part of the contract; the message is prose and may be translated
        entry['error_code'] = (payload.get('error') or {}).get('code')
    if resp.status_code != expect:
        entry['unexpected_status'] = True
    results[name] = entry
    return payload


# ------------------------------------------------------------------ public
call('config', 'GET', '/config')
call('brands', 'GET', '/brands')
call('models', 'GET', '/models')
call('stores', 'GET', '/stores')
call('home', 'GET', '/home')
call('shop_home', 'GET', '/shop/home')
call('shop_banners', 'GET', '/shop/banners')
call('shop_categories', 'GET', '/shop/categories')
call('shop_products', 'GET', '/shop/products')
call('repair_issues', 'GET', '/repair/issues')
call('repair_series', 'GET', '/repair/series')
call('repair_prices', 'GET', '/repair/prices')
call('sell_questions', 'GET', '/sell/questions')
call('market_listings', 'GET', '/market/listings')
call('market_places', 'GET', '/market/places')
# /session needs a token; anonymous must be refused
call('session_anonymous', 'GET', '/session', expect=401)

models = call('models_for_fixtures', 'GET', '/models')
model_id = None
if models and models.get('ok') and models['data']:
    model_id = models['data'][0].get('id')
detail = None
if model_id:
    detail = call('model_detail', 'GET', '/models/%s' % model_id)
    call('repair_prices', 'GET', '/repair/prices', params={'model_id': model_id})
    call('sell_questions_for_model', 'GET', '/sell/questions', params={'model_id': model_id})
    call('model_detail_missing', 'GET', '/models/999999', expect=404)
else:
    notes.append('no device model in the database, the model endpoints were not exercised')

# a quote needs a variant and one answer per single-choice question
variant_id = None
if detail and detail.get('ok'):
    variants = detail['data'].get('variants') or []
    if variants:
        variant_id = variants[0].get('id')
option_ids = []
questions = call('sell_questions_again', 'GET', '/sell/questions',
                 params={'model_id': model_id} if model_id else None)
if questions and questions.get('ok'):
    for q in questions['data']:
        if q.get('type') == 'single' and q.get('options'):
            option_ids.append(q['options'][0]['id'])
if variant_id:
    call('sell_quote', 'POST', '/sell/quote',
         body={'variant_id': variant_id, 'option_ids': option_ids})
    call('sell_quote_unknown_variant', 'POST', '/sell/quote',
         body={'variant_id': 999999, 'option_ids': []}, expect=404)
else:
    notes.append('no priced device variant, /sell/quote was not exercised')

listings = call('market_listings_for_fixtures', 'GET', '/market/listings')
listing_id = None
if listings and listings.get('ok'):
    items = (listings['data'] or {}).get('items') or []
    if items:
        listing_id = items[0].get('id')
if listing_id:
    call('listing_detail', 'GET', '/market/listings/%s' % listing_id)
else:
    notes.append('no marketplace listing, /market/listings/<id> not exercised')

# endpoints that must refuse an anonymous caller
call('me_without_token', 'GET', '/me', expect=401)
call('sell_requests_without_token', 'GET', '/sell/requests', expect=401)
call('market_threads_without_token', 'GET', '/market/threads', expect=401)
call('staff_jobs_without_token', 'GET', '/staff/jobs', expect=401)
call('bad_token', 'GET', '/me', token='not-a-real-token', expect=401)

# ------------------------------------------------------------------ customer
otp = call('otp_request', 'POST', '/auth/otp/request', body={'phone': CUSTOMER_PHONE})
customer_token = None
if otp and otp.get('ok'):
    code = otp['data'].get('dev_code')
    if code:
        verified = call('otp_verify', 'POST', '/auth/otp/verify',
                        body={'phone': CUSTOMER_PHONE, 'code': code,
                              'device_name': 'regression', 'platform': 'test'})
        if verified and verified.get('ok'):
            customer_token = verified['data'].get('token')
    else:
        notes.append('OTP test mode is off, the customer flow was not exercised')
    call('otp_verify_wrong_code', 'POST', '/auth/otp/verify',
         body={'phone': CUSTOMER_PHONE, 'code': '000000'}, expect=400)

if customer_token:
    t = customer_token
    call('me', 'GET', '/me', token=t)
    call('session', 'GET', '/session', token=t)
    call('notifications', 'GET', '/notifications', token=t)
    call('sell_requests', 'GET', '/sell/requests', token=t)
    call('repair_bookings', 'GET', '/repair/bookings', token=t)
    call('shop_orders', 'GET', '/shop/orders', token=t)
    call('market_my_listings', 'GET', '/market/my-listings', token=t)
    call('market_saved', 'GET', '/market/saved', token=t)
    call('market_threads', 'GET', '/market/threads', token=t)
    call('market_threads_unread', 'GET', '/market/threads/unread', token=t)
    call('devices_register', 'POST', '/devices', token=t,
         body={'push_token': 'regression-push-token', 'platform': 'android'})
    if listing_id:
        call('listing_save', 'POST', '/market/listings/%s/save' % listing_id, token=t,
             body={'saved': True})
    call('staff_jobs_with_customer_token', 'GET', '/staff/jobs', token=t, expect=401)
    call('auth_logout', 'POST', '/auth/logout', token=t)
    call('me_after_logout', 'GET', '/me', token=t, expect=401)
else:
    notes.append('no customer token, the logged-in customer endpoints were not exercised')

# ------------------------------------------------------------------ staff
login = call('staff_login', 'POST', '/staff/login',
             body={'login': STAFF_LOGIN, 'password': STAFF_PASSWORD,
                   'device_name': 'regression', 'platform': 'test'})
call('staff_login_wrong_password', 'POST', '/staff/login',
     body={'login': STAFF_LOGIN, 'password': 'definitely-wrong'}, expect=401)
staff_token = login['data'].get('token') if login and login.get('ok') else None
if staff_token:
    t = staff_token
    call('staff_me', 'GET', '/staff/me', token=t)
    jobs = call('staff_jobs', 'GET', '/staff/jobs', token=t)
    call('staff_jobs_unassigned', 'GET', '/staff/jobs', token=t, params={'scope': 'unassigned'})
    call('me_with_staff_token', 'GET', '/me', token=t, expect=401)
    order_id = None
    if jobs and jobs.get('ok'):
        pickups = jobs['data'].get('pickups') or []
        if pickups:
            order_id = pickups[0].get('id')
    if order_id:
        call('staff_pickup_detail', 'GET', '/staff/pickups/%s' % order_id, token=t)
    else:
        notes.append('no pickup assigned to the staff user, /staff/pickups/<id> not exercised')
    call('staff_logout', 'POST', '/auth/logout', token=t)
else:
    notes.append('staff login failed, the staff endpoints were not exercised')

with open(OUT, 'w', encoding='utf-8') as fh:
    json.dump({'results': results, 'notes': notes}, fh, indent=2, sort_keys=True)

bad = {k: v for k, v in results.items()
       if v.get('unexpected_status') or v.get('transport_error') or v.get('not_json')}
print('endpoints exercised: %s' % len(results))
print('unexpected results : %s' % len(bad))
for k, v in sorted(bad.items()):
    print('  %-34s %s' % (k, v))
for n in notes:
    print('note: %s' % n)
