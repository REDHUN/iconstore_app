"""Download freely-licensed phone photos from Wikipedia / Wikimedia Commons.

Usage:  python3 -I tools/fetch_phone_images.py <icon_mobile/tools dir> <output dir>
Writes <output dir>/<key>.<ext> and <output dir>/credits.json (file, author, license, source page).
"""
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.error
import urllib.request

UA = 'icon-catalog-loader/1.0 (phone catalog image fetch)'
API = 'https://en.wikipedia.org/w/api.php'
COMMONS = 'https://commons.wikimedia.org/w/api.php'

# Hand-picked Commons files where the Wikipedia lead image is missing or not a good product shot.
OVERRIDES = {
    'galaxy_s22': 'Back of the Samsung Galaxy S22.jpg',
    'galaxy_s23': 'Back of the Samsung Galaxy S23.jpg',
    'galaxy_s23_ultra': 'Samsung Galaxy S23 Ultra, 512 GB, Lavender 20230416 HOF00318 RAW-Export cens.png',
    'galaxy_s24_ultra': 'SAMSUNG Galaxy S24 Ultra.jpg',
    'pixel_8': 'Google Pixel 8 Rose rear.jpg',
    'pixel_8_pro': 'Google Pixel 8 Pro.jpg',
    'pixel_9_pro': 'Pixel 9 & Pixel 9 Pro Hands-On Impressions (ShoAndTech) (2160p 24fps VP9 LQ-160kbit Opus)-00.02.08.000.png',
    'xiaomi_14': 'Xiaomi 14 rear (July 10, 2026).jpg',
}
# No accurate free photo found: the website shows a placeholder until you add your own photo.
SKIP = {'redmi_note_13_pro', 'moto_edge_50_pro'}


def fetch(url, timeout=60, tries=6):
    """GET with polite retry/back-off on HTTP 429 / 5xx."""
    delay = 5
    for attempt in range(tries):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': UA})
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read()
        except urllib.error.HTTPError as exc:
            if exc.code not in (429, 500, 502, 503) or attempt == tries - 1:
                raise
            retry_after = exc.headers.get('Retry-After')
            time.sleep(int(retry_after) if retry_after and retry_after.isdigit() else delay)
            delay = min(delay * 2, 60)


def get_json(url, params):
    return json.loads(fetch(url + '?' + urllib.parse.urlencode(dict(params, format='json')), timeout=30))


def lead_image(title):
    data = get_json(API, {'action': 'query', 'titles': title, 'prop': 'pageimages', 'redirects': 1,
                          'piprop': 'thumbnail|name', 'pithumbsize': 800, 'pilicense': 'free'})
    for page in data.get('query', {}).get('pages', {}).values():
        if page.get('thumbnail'):
            return page['thumbnail']['source'], page.get('pageimage')
    return None, None


def commons_thumb(file_name):
    data = get_json(COMMONS, {'action': 'query', 'titles': f'File:{file_name}', 'prop': 'imageinfo',
                              'iiprop': 'url', 'iiurlwidth': 800})
    for page in data.get('query', {}).get('pages', {}).values():
        info = (page.get('imageinfo') or [{}])[0]
        if info.get('thumburl'):
            return info['thumburl'], file_name
    return None, None


def credits(file_name):
    data = get_json(COMMONS, {'action': 'query', 'titles': f'File:{file_name}', 'prop': 'imageinfo',
                              'iiprop': 'extmetadata|url'})
    for page in data.get('query', {}).get('pages', {}).values():
        info = (page.get('imageinfo') or [{}])[0]
        meta = info.get('extmetadata', {})
        strip = lambda s: re.sub(r'<[^>]+>', '', s or '').strip()
        return {
            'author': strip(meta.get('Artist', {}).get('value')),
            'license': strip(meta.get('LicenseShortName', {}).get('value')),
            'source': info.get('descriptionurl'),
        }
    return {}


def main(tools_dir, out_dir):
    sys.path.insert(0, tools_dir)
    from real_catalog_data import PHONES
    os.makedirs(out_dir, exist_ok=True)
    credits_path = os.path.join(out_dir, 'credits.json')
    result = {}
    if os.path.exists(credits_path):
        with open(credits_path) as fh:
            result = json.load(fh)
    for phone in PHONES:
        key, title = phone[0], phone[3]
        if key in SKIP:
            old = result.pop(key, None)
            if old and os.path.exists(os.path.join(out_dir, old['file'])):
                os.remove(os.path.join(out_dir, old['file']))
            continue
        if key in OVERRIDES and result.get(key, {}).get('commons_file') != OVERRIDES[key]:
            old = result.pop(key, None)
            if old and os.path.exists(os.path.join(out_dir, old['file'])):
                os.remove(os.path.join(out_dir, old['file']))
        if key in result and os.path.exists(os.path.join(out_dir, result[key]['file'])):
            continue
        try:
            url, file_name = commons_thumb(OVERRIDES[key]) if key in OVERRIDES else lead_image(title)
            if not url:
                print(f'NO IMAGE  {key} ({title})')
                continue
            ext = os.path.splitext(urllib.parse.urlparse(url).path)[1].lower() or '.jpg'
            if ext not in ('.jpg', '.jpeg', '.png', '.webp'):
                ext = '.png'
            path = os.path.join(out_dir, key + ext)
            content = fetch(url)
            with open(path, 'wb') as fh:
                fh.write(content)
            result[key] = dict(credits(file_name), file=os.path.basename(path), wiki=title, commons_file=file_name)
            print(f'OK        {key:22} {file_name}  [{result[key].get("license")}]')
            time.sleep(3)
        except Exception as exc:  # keep going on network hiccups
            print(f'FAILED    {key}: {exc}')
    with open(credits_path, 'w') as fh:
        json.dump(result, fh, indent=2, ensure_ascii=False)
    print(f'\n{len(result)}/{len(PHONES)} images downloaded')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
