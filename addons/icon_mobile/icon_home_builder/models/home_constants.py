"""Shared constants, schemas and validation helpers for the home page builder."""
import json
import re
from urllib.parse import urlparse

from odoo import _
from odoo.exceptions import ValidationError

HEX_COLOR_RE = re.compile(r'^#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$')

SECTION_TYPES = [
    ('announcement_strip', 'Announcement Strip'),
    ('search_bar', 'Search Bar'),
    ('banner_carousel', 'Banner Carousel'),
    ('product_carousel', 'Product Carousel'),
    ('compact_product_carousel', 'Compact Product Carousel'),
    ('product_grid', 'Product Grid'),
    ('ranked_product_list', 'Ranked Product List'),
    ('mixed_category_grid', 'Mixed Category Grid'),
    ('promotional_strip', 'Promotional Strip'),
    ('large_promo_banner', 'Large Promotional Banner'),
    ('budget_grid', 'Shop by Budget Grid'),
    ('featured_product', 'Featured Product Offer'),
    ('editorial_featured_collection', 'Editorial Featured Collection'),
    ('brand_grid', 'Shop by Brand Grid'),
    ('condition_grid', 'Shop by Condition Grid'),
    ('video_carousel', 'Video Product Carousel'),
    ('countdown_sale', 'Countdown Flash Sale'),
    ('recommended_products', 'Recommended Products'),
    ('trust_benefits', 'Trust & Service Benefits'),
    ('trust_indicators', 'Trust Indicators Row'),
    ('quality_checks', 'Quality Checks'),
    ('service_links', 'Service Links'),
    ('spacer_divider', 'Spacer & Divider'),
]

#: Other ways the app can draw a kind of section, chosen with ``display_style``
#: in the section's Advanced JSON Config. Without the key a section is drawn as
#: it always was, and an app too old to know a style ignores it and does the
#: same.
DISPLAY_STYLES = {
    'banner_carousel': ('hero_card',),
    'brand_grid': ('rail',),
    'budget_grid': ('steps',),
    'mixed_category_grid': ('feature',),
}

#: How many checks fit: one is not a choice, and more than six tabs cannot be
#: read, or tapped, across a phone.
QUALITY_CHECKS_MIN, QUALITY_CHECKS_MAX = 2, 6

CARD_STYLES = [
    ('standard', 'Standard'),
    ('compact', 'Compact'),
    ('discount', 'Discount'),
    ('premium', 'Premium'),
    ('horizontal', 'Horizontal'),
    ('featured', 'Featured'),
    ('video', 'Video'),
]

ACTION_TYPES = [
    ('none', 'None'),
    ('products', 'All Store Phones'),
    ('collection', 'Product Collection'),
    ('category', 'Store Category'),
    ('brand', 'Device Brand'),
    ('product', 'Product Details'),
    ('price_range', 'Price Filtered Listing'),
    ('condition', 'Condition / Phone Type Listing'),
    ('search', 'Search'),
    ('screen', 'Existing App Screen'),
    ('url', 'Approved External URL'),
]

APP_SCREENS = [
    ('store', 'iCON Store Home'),
    ('market', 'Peer Marketplace'),
    ('repair', 'Repair Booking'),
    ('sell', 'Sell Phone'),
    ('cart', 'Shopping Cart'),
    ('orders', 'My Orders'),
    ('notifications', 'Notifications'),
    ('account', 'Account'),
]

#: Which ``phone_type`` values each Store home tab is allowed to show.
#:
#: The app's Store header carries two tabs — Brand New and iCON Renewed — and
#: each loads a layout of its own. Without this, a collection that carries no
#: condition rule of its own resolves the same phones on both, so the Renewed
#: tab shows sealed stock and the Brand New tab shows refurbished stock. The
#: scope is applied when the layout is resolved, so it holds whatever an admin
#: puts in the sections.
#:
#: The two tabs are the whole of the Store, and the catalogue holds exactly
#: two conditions, so between them nothing is unreachable.
LAYOUT_PHONE_TYPES = {
    'store_home': ('new',),
    'store_home_renewed': ('refurbished',),
}


def phone_types_for_layout(layout_key):
    """The phone types a layout may show, or None when it is not scoped."""
    return LAYOUT_PHONE_TYPES.get((layout_key or '').strip())


VALID_SECTION_TYPE_KEYS = {k for k, _ in SECTION_TYPES}
VALID_CARD_STYLE_KEYS = {k for k, _ in CARD_STYLES}
VALID_ACTION_TYPE_KEYS = {k for k, _ in ACTION_TYPES}
VALID_APP_SCREEN_KEYS = {k for k, _ in APP_SCREENS}


def validate_hex_color(value, label='Color'):
    if not value:
        return
    if not HEX_COLOR_RE.match(str(value).strip()):
        raise ValidationError(_('%s must be a valid hex color (e.g. #FFFFFF or #0D3225).', label))


def validate_external_url(url):
    if not url:
        return
    parsed = urlparse(str(url).strip())
    if parsed.scheme not in ('http', 'https') or not parsed.netloc:
        raise ValidationError(_('External URL must start with http:// or https:// and include a valid host.'))


def parse_json_config(raw_text, label='Section config'):
    if not raw_text or not str(raw_text).strip():
        return {}
    try:
        data = json.loads(raw_text)
    except ValueError as exc:
        raise ValidationError(_('%s must be valid JSON: %s', label, exc))
    if not isinstance(data, dict):
        raise ValidationError(_('%s must be a JSON object.', label))
    return data


def validate_display_style(section_type, config, label='Section'):
    """Refuse a ``display_style`` this kind of section cannot be drawn in.

    The app falls back to the ordinary look for a style it does not know, so a
    typing mistake would publish without complaint and simply not work.
    """
    if 'display_style' not in config:
        return
    style = config['display_style']
    allowed = DISPLAY_STYLES.get(section_type, ())
    if style in allowed:
        return
    if not allowed:
        raise ValidationError(_(
            '%(section)s: this kind of section has no display styles. Remove "display_style" from its config.',
            section=label))
    raise ValidationError(_(
        '%(section)s: "%(style)s" is not a display style for this kind of section. Use one of: %(allowed)s, '
        'or remove "display_style" for the ordinary look.',
        section=label, style=style, allowed=', '.join(allowed)))


def validate_points(config, label='Section'):
    """Check the shape of ``points``: pairs of numbers from 0 to 1.

    Each is a place on the picture, as a share of its width and height, so it
    lands on the same spot whatever size the phone draws the picture at.
    """
    points = config.get('points', [])
    valid = isinstance(points, list) and all(
        isinstance(point, list) and len(point) == 2 and all(
            isinstance(share, (int, float)) and not isinstance(share, bool) and 0 <= share <= 1
            for share in point)
        for point in points)
    if not valid:
        raise ValidationError(_(
            '%s: "points" must be a list of [across, down] pairs, each a number from 0 to 1, '
            'e.g. [[0.22, 0.14], [0.65, 0.54]].', label))
