"""What may be uploaded to an app header, and how it is said when it may not.

The phone draws these files with nobody there to help it. A file it cannot read
is simply left out, and the admin would never know why, so everything is settled
here, when the header is saved.
"""
import base64
import binascii
import io
import json
import math
import re

from odoo import _
from odoo.exceptions import ValidationError

# Also puts WebP back among the formats Pillow may open.
from .icon_home_media import Image

MAX_PICTURE_BYTES = 1024 * 1024
MAX_ANIMATION_BYTES = 200 * 1024
#: A small file can still unpack to a picture that fills a phone's memory.
MAX_PICTURE_SIDE = 4096
MAX_FRAME_RATE = 60
MAX_SECONDS = 12

#: GIF is in the media library and not here: the app would show its first frame.
PICTURE_FORMATS = ('PNG', 'JPEG', 'WEBP')
PICTURE_WIDTH = 1236
PICTURE_SHAPE = 4 / 3
ANIMATION_SIZE = (412, 262)

ANIMATION_KEYS = ('v', 'fr', 'ip', 'op', 'w', 'h', 'layers')
#: Kinds of Lottie layer that need a file of their own: picture, sound, video.
FILE_LAYERS = (2, 6, 9)
TEXT_LAYER = 5
WEB_ADDRESS_RE = re.compile(r'(?:https?|ftp|file):|^\s*(?:data:|//)|\bwww\.', re.IGNORECASE)

# Where the names Marketplace and Repair sit, on the 412 wide screen both files
# are drawn for. The open tab is left out: it brings a ground of its own.
SCREEN_WIDTH = 412
NAMES_LEFT, NAMES_TOP, NAMES_BOTTOM = 145, 44, 90
#: The colour of those names in the app.
NAME_COLORS = {'light': (0x0E, 0x17, 0x30), 'dark': (0xC3, 0xCC, 0xDF)}
#: What small words need to be read by everybody (WCAG AA).
MIN_CONTRAST = 4.5
#: What an icon or a line needs to be seen.
MIN_ICON_CONTRAST = 3
#: What the logo, the page names and the search field sit on: white in the light
#: style, and the app's blue panel, from its top to its foot, in the dark one.
PANEL_COLORS = {'light': ((0xFF, 0xFF, 0xFF),), 'dark': ((0x2B, 0x46, 0x83), (0x10, 0x16, 0x2E))}


def decode(value):
    """The bytes of a Binary value, or None when it is empty."""
    if not value:
        return None
    try:
        return base64.b64decode(value)
    except (binascii.Error, ValueError) as exc:
        raise ValidationError(_('The file did not arrive whole. Upload it again.')) from exc


def _megabytes(size):
    return '%.1f MB' % (size / 1024 / 1024)


# ----------------------------------------------------------------------
# the picture
# ----------------------------------------------------------------------
def _is_whole(kind, raw):
    """Whether the end of the picture is there.

    Odoo tells Pillow to put up with half a file, for old pictures that are a
    few bytes short, so an upload that broke off would be drawn half grey.
    """
    if kind == 'JPEG':
        # The end mark cannot occur inside the data that follows the last start.
        return raw.rfind(b'\xff\xd9') > raw.rfind(b'\xff\xda')
    return kind != 'PNG' or b'IEND' in raw


def check_picture(raw):
    """Refuse a picture the app could not show."""
    if len(raw) > MAX_PICTURE_BYTES:
        raise ValidationError(_(
            'The background picture is %s. The largest allowed is 1 MB. Save it as WebP or JPEG and upload it again.',
            _megabytes(len(raw))))
    if not Image:  # pragma: no cover
        return
    try:
        with Image.open(io.BytesIO(raw)) as picture:
            kind, (width, height) = (picture.format or '').upper(), picture.size
            if kind not in PICTURE_FORMATS:
                raise ValidationError(_(
                    'The background picture is a %s file. Use PNG, JPEG or WebP.', kind or _('strange')))
            if max(width, height) > MAX_PICTURE_SIDE:
                raise ValidationError(_(
                    'The background picture is %(width)s x %(height)s, which is too large for a phone. '
                    'Make it 1236 x 930.', width=width, height=height))
            # Opening reads only the start of the file.
            picture.load()
            if not _is_whole(kind, raw):
                raise ValueError('the end of the file is missing')
    except ValidationError:
        raise
    except Exception as exc:  # Pillow raises whatever its decoders do
        raise ValidationError(_(
            'The background picture cannot be opened. It may be damaged, or not a picture. '
            'Use a PNG, JPEG or WebP file.')) from exc


def picture_warnings(raw):
    """What is worth saying about a picture that is allowed."""
    if not Image:  # pragma: no cover
        return []
    with Image.open(io.BytesIO(raw)) as picture:
        width, height = picture.size
    found = []
    if abs(width / height / PICTURE_SHAPE - 1) > 0.05:
        found.append(_(
            'The picture is %(width)s x %(height)s. The app needs a 4:3 shape, such as 1236 x 930, '
            'and will cut off the rest.', width=width, height=height))
    if width < PICTURE_WIDTH:
        found.append(_(
            'The picture is only %s wide, so it may look soft on a phone. Use one that is 1236 wide.', width))
    return found


# ----------------------------------------------------------------------
# the animation
# ----------------------------------------------------------------------
def _is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def _not_json(name):
    raise ValueError('%s is not JSON' % name)


def _read_animation(raw):
    try:
        # Python reads NaN and Infinity in JSON. No phone does.
        return json.loads(raw.decode('utf-8-sig'), parse_constant=_not_json)
    except (ValueError, RecursionError) as exc:
        raise ValidationError(_(
            'The animation is not a Lottie file. Export it as Lottie JSON (.json) and upload it again.')) from exc


def check_animation(raw):
    """Refuse an animation the app could not play, or should not."""
    if len(raw) > MAX_ANIMATION_BYTES:
        raise ValidationError(_(
            'The animation is %s KB. The largest allowed is 200 KB. Use fewer shapes or a shorter animation.',
            math.ceil(len(raw) / 1024)))
    data = _read_animation(raw)
    missing = [key for key in ANIMATION_KEYS if not isinstance(data, dict) or key not in data]
    if missing:
        raise ValidationError(_(
            'The animation is not a complete Lottie file. It has no: %s. Export it again as Lottie JSON.',
            ', '.join(missing)))
    numbers = [data[key] for key in ('fr', 'ip', 'op', 'w', 'h')]
    if not (all(map(_is_number, numbers)) and data['fr'] > 0 and data['op'] > data['ip']
            and data['w'] > 0 and data['h'] > 0
            and isinstance(data['layers'], list) and data['layers']):
        raise ValidationError(_(
            'The animation has no length, no size or nothing in it. Export it again as Lottie JSON.'))
    if data['fr'] > MAX_FRAME_RATE:
        raise ValidationError(_(
            'The animation has %g frames a second. The most allowed is 60; 30 is enough.', data['fr']))
    seconds = (data['op'] - data['ip']) / data['fr']
    if seconds > MAX_SECONDS:
        raise ValidationError(_(
            'The animation is %.1f seconds long. The most allowed is 12. Make it shorter; it plays again by itself.',
            seconds))
    _check_animation_parts(data)


def _check_animation_parts(data):
    pictures = _('The animation uses a picture, sound or video. Use drawn shapes only.')
    fonts = _('The animation uses a font. Turn its text into shapes, then export it again.')
    font_list = data.get('fonts')
    if data.get('chars') or (font_list.get('list') if isinstance(font_list, dict) else font_list):
        raise ValidationError(fonts)
    # A list of its own rather than a function calling itself: how deep the file
    # goes is up to whoever made it.
    waiting = [data]
    while waiting:
        part = waiting.pop()
        if isinstance(part, dict):
            if 'ks' in part or 'ind' in part:  # a layer
                if part.get('ty') in FILE_LAYERS:
                    raise ValidationError(pictures)
                if part.get('ty') == TEXT_LAYER:
                    raise ValidationError(fonts)
            # An easing curve keeps numbers under "x". Words there are a program.
            if isinstance(part.get('x'), str):
                raise ValidationError(_(
                    'The animation contains expressions, which are small programs. '
                    'Turn them into keyframes, then export it again.'))
            waiting.extend(part.values())
        elif isinstance(part, list):
            waiting.extend(part)
        elif isinstance(part, str) and WEB_ADDRESS_RE.search(part):
            raise ValidationError(_(
                'The animation contains a web address or a file inside it (“%s”). Remove it, then export it again.',
                part.strip()[:60]))
    for asset in data.get('assets') or []:
        # A group of layers used twice is an asset as well, and is fine.
        if isinstance(asset, dict) and (asset.get('p') or asset.get('u')):
            raise ValidationError(pictures)


def animation_warnings(raw):
    data = _read_animation(raw)
    size = (data['w'], data['h'])
    if size == ANIMATION_SIZE:
        return []
    return [_(
        'The animation is %(width)g x %(height)g. It should be 412 x 262, or it will not sit where you drew it.',
        width=size[0], height=size[1])]


# ----------------------------------------------------------------------
# can the names be read?
# ----------------------------------------------------------------------
def _rgb(color):
    return tuple(int(color[start:start + 2], 16) for start in (1, 3, 5))


def _light(rgb):
    parts = [part / 255 for part in rgb]
    parts = [part / 12.92 if part <= 0.03928 else ((part + 0.055) / 1.055) ** 2.4 for part in parts]
    return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]


def lightness(color):
    """0 for black, 1 for white, as the eye sees it."""
    return _light(_rgb(color))


def contrast(one, other):
    lighter, darker = sorted((_light(one), _light(other)), reverse=True)
    return (lighter + 0.05) / (darker + 0.05)


def panel_is_readable(style, color, minimum=MIN_CONTRAST):
    """Whether something in this colour shows on the panel under the tabs."""
    return all(contrast(_rgb(color), ground) >= minimum for ground in PANEL_COLORS[style])


def names_are_readable(style, top_color, raw=None, color=None, minimum=MIN_CONTRAST):
    """Whether Marketplace and Repair can be read on what is behind them.

    In the app's own colour for them, unless another one is given.
    """
    ink = _rgb(color) if color else NAME_COLORS[style]
    ground = _rgb(top_color)
    grounds = [ground]
    if raw and Image:
        with Image.open(io.BytesIO(raw)) as picture:
            width, height = picture.size
            # The app fits the picture to the width of the screen.
            scale = width / SCREEN_WIDTH
            top = min(int(NAMES_TOP * scale), height - 1)
            bottom = min(max(int(NAMES_BOTTOM * scale), top + 1), height)
            part = picture.convert('RGBA').crop((int(NAMES_LEFT * scale), top, width, bottom))
        behind = Image.new('RGBA', part.size, (*ground, 255))
        # Pieces about as large as a letter: one snowflake is not a problem,
        # a dark cloud behind a whole word is.
        pieces = Image.alpha_composite(behind, part).convert('RGB').resize((32, 6), Image.Resampling.BOX)
        grounds = [pieces.getpixel((x, y)) for x in range(32) for y in range(6)]
    found = sorted(contrast(ink, ground) for ground in grounds)
    return found[len(found) // 10] >= minimum
