"""Generates iCON's original vector illustration library.

Every illustration in `assets/illustrations/` is drawn here from primitives, so
the set stays consistent: one palette, one stroke weight, one character build.
Run it from the Flutter project root after editing:

    python tool/generate_illustrations.py

Illustrations are authored as *separate layers* (a scene keeps its character,
its props and its backdrop in different files) because Flutter animates them
independently: see `lib/shared/widgets/animated_illustration.dart`.
"""

import io
import os

NL = chr(10)
ROOT = os.path.join("assets", "illustrations")

# ── Palette ──────────────────────────────────────────────────────────────────
# These mirror `lib/core/design.dart`. The illustrations sit on the app's own
# screens, so a near-miss here reads as two brands rather than as one. Keep the
# two in step: change a value, run this script, commit the regenerated SVGs.
DARK = "#0D3225"      # IconPalette.primary
GREEN = "#2E6B52"     # mid green, garments
LIME = "#C8F531"      # IconPalette.accent
CREAM = "#F2FBD6"     # IconPalette.accentSoft — soft accent surface
WHITE = "#FFFFFF"     # IconPalette.background
SKIN = "#EBC9A6"
SKIN_2 = "#C99669"
# Was a warm orange. Folded into the green system so nothing in the app, the
# artwork included, is orange any more. The file name is kept because the
# widgets reference it; only the colour changed.
ORANGE = GREEN
INK = "#111111"       # IconPalette.textPrimary
MIST = "#EAEAEA"      # IconPalette.border
SLATE = "#9CA3AF"     # IconPalette.textDisabled


def svg(body, w=320, h=320):
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" '
        'width="%d" height="%d" fill="none">%s%s%s</svg>%s'
        % (w, h, w, h, NL, body.strip(), NL, NL)
    )


def write(path, markup):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    io.open(full, "w", encoding="utf-8", newline=NL).write(markup)
    return full


def limb(d, color=GREEN, width=17):
    return ('<path d="%s" stroke="%s" stroke-width="%d" stroke-linecap="round" '
            'stroke-linejoin="round"/>' % (d, color, width))


def head(cx, cy, r=25, hair=DARK, skin=SKIN, cap=None):
    """A head with hair, a simple smile and an optional cap."""
    parts = ['<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % (cx, cy, r, skin)]
    if cap:
        parts.append(
            '<path d="M%d %d a%d %d 0 0 1 %d 0 z" fill="%s"/>'
            % (cx - r, cy - 2, r, r, 2 * r, cap))
        parts.append(
            '<path d="M%d %d h%d a6 6 0 0 1 0 8 h-%d z" fill="%s"/>'
            % (cx + r - 4, cy - 6, 16, 16, cap))
    else:
        parts.append(
            '<path d="M%d %d a%d %d 0 0 1 %d 0 q-%d -8 -%d -2 q-8 -6 -%d 2 z" '
            'fill="%s"/>' % (cx - r, cy, r, r, 2 * r, r // 2, r // 3, r // 2, hair))
    parts.append('<path d="M%d %d q4 5 8 0" stroke="%s" stroke-width="2.4" '
                 'stroke-linecap="round"/>' % (cx - 4, cy + 7, SKIN_2))
    parts.append('<circle cx="%d" cy="%d" r="2.1" fill="%s"/>' % (cx - 8, cy, INK))
    parts.append('<circle cx="%d" cy="%d" r="2.1" fill="%s"/>' % (cx + 8, cy, INK))
    return NL.join(parts)


def torso(cx, top, color=GREEN, w=33, h=72, neck=True):
    """A dome-shouldered torso, drawn from the centre of the shoulders down.

    [top] is the shoulder line; the head sits above it and the neck closes the
    gap so the figure never reads as a floating head.
    """
    half = w // 2
    parts = []
    if neck:
        parts.append('<rect x="%d" y="%d" width="%d" height="16" rx="7" '
                     'fill="%s"/>' % (cx - 8, top - 14, 16, SKIN_2))
    # Bottom corner radius never exceeds half the width, or the straight run
    # between the corners would go negative and emit an invalid path.
    r = min(16, half)
    parts.append(
        '<path d="M%d %d a%d %d 0 0 1 %d 0 v%d a%d %d 0 0 1 -%d %d h-%d '
        'a%d %d 0 0 1 -%d -%d z" fill="%s"/>'
        % (cx - half, top + half, half, half, w, h - half - r,
           r, r, r, r, w - 2 * r, r, r, r, r, color))
    return NL.join(parts)


def phone(x, y, scale=1.0, body=DARK, screen=LIME, rot=0):
    w, h = 36 * scale, 62 * scale
    return (
        '<g transform="translate(%.1f %.1f) rotate(%d)">'
        '<rect x="0" y="0" width="%.1f" height="%.1f" rx="%.1f" fill="%s"/>'
        '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" fill="%s"/>'
        '<rect x="%.1f" y="%.1f" width="%.1f" height="3" rx="1.5" fill="%s"/>'
        '</g>'
        % (x, y, rot, w, h, 9 * scale, body,
           3 * scale, 4.5 * scale, w - 6 * scale, h - 9 * scale, 6 * scale, screen,
           w / 2 - 5 * scale, 7 * scale, 10 * scale, body))


def spark(cx, cy, r=12, color=LIME):
    return ('<path d="M%.1f %.1f C%.1f %.1f %.1f %.1f %.1f %.1f '
            'C%.1f %.1f %.1f %.1f %.1f %.1f '
            'C%.1f %.1f %.1f %.1f %.1f %.1f '
            'C%.1f %.1f %.1f %.1f %.1f %.1f Z" fill="%s"/>'
            % (cx, cy - r, cx + r * .18, cy - r * .35, cx + r * .35, cy - r * .18, cx + r, cy,
               cx + r * .35, cy + r * .18, cx + r * .18, cy + r * .35, cx, cy + r,
               cx - r * .18, cy + r * .35, cx - r * .35, cy + r * .18, cx - r, cy,
               cx - r * .35, cy - r * .18, cx - r * .18, cy - r * .35, cx, cy - r, color))


# ── Shared props, each its own animatable layer ──────────────────────────────
def props():
    write("props/prop_phone.svg", svg(phone(14, 9, 1.6), 92, 120))
    write("props/prop_phone_small.svg", svg(phone(8, 6, 1.0), 52, 76))

    write("props/prop_spark.svg", svg(spark(24, 24, 22), 48, 48))
    write("props/prop_spark_lime.svg", svg(spark(18, 18, 16, LIME), 36, 36))
    write("props/prop_spark_orange.svg", svg(spark(16, 16, 14, ORANGE), 32, 32))

    write("props/prop_ring.svg", svg(
        '<circle cx="36" cy="36" r="30" stroke="%s" stroke-width="5" '
        'stroke-dasharray="14 12" stroke-linecap="round"/>' % MIST, 72, 72))

    write("props/prop_blob.svg", svg(
        '<path d="M156 18 C214 18 268 56 280 112 C292 168 258 226 206 252 '
        'C154 278 84 274 48 234 C12 194 8 126 36 78 C64 30 98 18 156 18 Z" '
        'fill="%s"/>' % CREAM, 300, 280))

    write("props/prop_shield.svg", svg(
        '<path d="M36 6 L64 18 V40 C64 56 52 68 36 74 C20 68 8 56 8 40 V18 Z" '
        'fill="%s"/>'
        '<path d="M24 38 l9 9 16 -18" stroke="%s" stroke-width="6" '
        'stroke-linecap="round" stroke-linejoin="round"/>' % (DARK, LIME), 72, 80))

    write("props/prop_check.svg", svg(
        '<circle cx="34" cy="34" r="30" fill="%s"/>'
        '<path d="M21 35 l9 10 19 -22" stroke="%s" stroke-width="7" '
        'stroke-linecap="round" stroke-linejoin="round"/>' % (LIME, DARK), 68, 68))

    write("props/prop_tag.svg", svg(
        '<path d="M6 30 L30 6 H62 a6 6 0 0 1 6 6 v32 L44 68 Z" fill="%s"/>'
        '<circle cx="52" cy="22" r="6" fill="%s"/>' % (ORANGE, WHITE), 74, 74))

    write("props/prop_bag.svg", svg(
        '<path d="M10 24 h52 l-6 46 a8 8 0 0 1 -8 7 H24 a8 8 0 0 1 -8 -7 Z" '
        'fill="%s"/>'
        '<path d="M26 26 v-8 a10 10 0 0 1 20 0 v8" stroke="%s" stroke-width="5" '
        'stroke-linecap="round"/>' % (DARK, LIME), 72, 84))

    write("props/prop_driver.svg", svg(
        '<rect x="26" y="4" width="12" height="34" rx="4" fill="%s"/>'
        '<rect x="28.5" y="34" width="7" height="20" rx="3" fill="%s"/>'
        '<path d="M28.5 54 h7 l-3.5 10 Z" fill="%s"/>' % (ORANGE, SLATE, SLATE),
        64, 70))

    write("props/prop_wrench.svg", svg(
        '<path d="M48 8 a16 16 0 0 0 -20 21 L8 49 a7 7 0 0 0 10 10 L38 39 '
        'a16 16 0 0 0 21 -20 L48 30 L38 20 Z" fill="%s"/>' % SLATE, 68, 68))

    write("props/prop_box.svg", svg(
        '<path d="M12 36 L64 12 L116 36 L64 60 Z" fill="%s"/>'
        '<path d="M12 36 V84 L64 108 V60 Z" fill="%s"/>'
        '<path d="M116 36 V84 L64 108 V60 Z" fill="%s"/>' % (MIST, DARK, GREEN),
        128, 120))

    write("props/prop_box_lid.svg", svg(
        '<path d="M8 28 L60 4 L112 28 L60 52 Z" fill="%s"/>'
        '<path d="M8 28 v10 L60 62 V52 Z" fill="%s"/>'
        '<path d="M112 28 v10 L60 62 V52 Z" fill="%s"/>' % (LIME, CREAM, MIST),
        120, 66))

    write("props/prop_heart.svg", svg(
        '<path d="M34 60 C8 42 4 26 14 16 C23 7 34 14 34 22 C34 14 45 7 54 16 '
        'C64 26 60 42 34 60 Z" fill="%s"/>' % ORANGE, 68, 68))

    write("props/prop_bell.svg", svg(
        '<path d="M36 10 a20 20 0 0 1 20 20 v14 l8 12 H8 l8 -12 V30 '
        'a20 20 0 0 1 20 -20 Z" fill="%s"/>'
        '<path d="M28 58 a8 8 0 0 0 16 0" stroke="%s" stroke-width="5" '
        'stroke-linecap="round"/>' % (DARK, DARK), 72, 72))

    write("props/prop_glass.svg", svg(
        '<circle cx="34" cy="34" r="24" stroke="%s" stroke-width="8" fill="%s" '
        'fill-opacity="0.35"/>'
        '<path d="M52 52 L70 70" stroke="%s" stroke-width="10" '
        'stroke-linecap="round"/>' % (DARK, LIME, DARK), 80, 80))

    write("props/prop_bubble.svg", svg(
        '<path d="M8 20 a12 12 0 0 1 12 -12 h40 a12 12 0 0 1 12 12 v20 '
        'a12 12 0 0 1 -12 12 H34 L18 64 V52 h-10 Z" fill="%s"/>' % CREAM, 80, 70))

    write("props/prop_pin.svg", svg(
        '<path d="M32 4 a24 24 0 0 1 24 24 c0 18 -24 40 -24 40 S8 46 8 28 '
        'A24 24 0 0 1 32 4 Z" fill="%s"/>'
        '<circle cx="32" cy="28" r="9" fill="%s"/>' % (DARK, LIME), 64, 72))

    write("props/prop_cloud_off.svg", svg(
        '<path d="M28 60 a20 20 0 0 1 2 -40 a26 26 0 0 1 48 8 a18 18 0 0 1 -4 32 Z" '
        'fill="%s"/>'
        '<path d="M16 14 L92 74" stroke="%s" stroke-width="8" '
        'stroke-linecap="round"/>' % (MIST, ORANGE), 104, 88))


# ── Scene backdrops ──────────────────────────────────────────────────────────
def backdrop(name, tint=CREAM):
    write("onboarding/%s" % name, svg(
        '<path d="M160 10 C226 10 286 54 298 118 C310 182 272 244 212 270 '
        'C152 296 74 290 36 246 C-2 202 -4 128 28 80 C60 32 94 10 160 10 Z" '
        'fill="%s"/>' % tint, 320, 300))


# ── Characters ───────────────────────────────────────────────────────────────
def char_welcome():
    """Screen 1: a person holding up a smartphone."""
    g = [
        limb("M140 208 L132 266", DARK, 19),
        limb("M178 208 L190 266", DARK, 19),
        limb("M122 268 h20", ORANGE, 13),
        limb("M190 268 h20", ORANGE, 13),
        torso(160, 112, GREEN, 33, 94),
        limb("M146 136 L126 178 L140 192", GREEN),   # left arm, resting
        limb("M175 134 L203 112 L199 92", GREEN),    # right arm, raised
        phone(188, 54, 1.0, DARK, LIME, 12),
        head(160, 86, 25),
    ]
    write("onboarding/char_welcome.svg", svg(NL.join(g), 320, 300))


def char_shop():
    """Screen 2: a person crouched, opening a package."""
    g = [
        limb("M136 206 L126 252 L146 254", DARK, 18),
        limb("M174 206 L188 250 L208 252", DARK, 18),
        torso(156, 116, GREEN, 33, 90),
        limb("M142 140 L116 170 L134 184", GREEN),
        limb("M171 140 L198 170 L184 184", GREEN),
        head(156, 92, 24, hair=DARK, cap=ORANGE),
    ]
    write("onboarding/char_shop.svg", svg(NL.join(g), 320, 300))


def char_sell_a():
    """Screen 3, left figure: handing a phone across."""
    g = [
        limb("M60 206 L52 262", DARK, 18),
        limb("M94 206 L104 262", DARK, 18),
        limb("M42 264 h20", ORANGE, 12),
        limb("M104 264 h20", ORANGE, 12),
        torso(78, 114, ORANGE, 32, 92),
        limb("M64 138 L44 178", ORANGE),
        limb("M93 140 L140 152", ORANGE),
        head(78, 88, 24, hair=DARK, cap=GREEN),
    ]
    write("onboarding/char_sell_a.svg", svg(NL.join(g), 320, 300))


def char_sell_b():
    """Screen 3, right figure: receiving, thumbs up."""
    g = [
        limb("M222 206 L214 262", DARK, 18),
        limb("M256 206 L266 262", DARK, 18),
        limb("M204 264 h20", DARK, 12),
        limb("M266 264 h20", DARK, 12),
        torso(240, 114, GREEN, 32, 92),
        limb("M225 140 L180 152", GREEN),
        limb("M255 138 L284 170", GREEN),
        head(240, 88, 24, hair=DARK),
    ]
    write("onboarding/char_sell_b.svg", svg(NL.join(g), 320, 300))


def char_repair():
    """Screen 4: a technician working on a device."""
    g = [
        limb("M142 210 L128 258 L150 260", DARK, 18),
        limb("M180 210 L198 256 L220 258", DARK, 18),
        torso(162, 118, GREEN, 33, 92),
        # left arm steadies the handset, right arm holds the tool
        limb("M148 142 L124 172 L150 186", GREEN),
        limb("M177 142 L208 166 L196 186", GREEN),
        head(162, 94, 24, hair=DARK, cap=LIME),
    ]
    write("onboarding/char_repair.svg", svg(NL.join(g), 320, 300))


# ── Empty states, errors, success ────────────────────────────────────────────
def scene(path, body, w=260, h=240):
    write(path, svg(body, w, h))


def small_figure(cx, base, shirt=GREEN, cap=None):
    """A compact standing figure used across the empty states."""
    return NL.join([
        limb("M%d %d L%d %d" % (cx - 9, base - 48, cx - 13, base), DARK, 15),
        limb("M%d %d L%d %d" % (cx + 9, base - 48, cx + 13, base), DARK, 15),
        limb("M%d %d h16" % (cx - 23, base + 2), ORANGE, 11),
        limb("M%d %d h16" % (cx + 7, base + 2), ORANGE, 11),
        torso(cx, base - 104, shirt, 28, 58),
        head(cx, base - 124, 20, cap=cap),
    ])


def empty_states():
    blob = ('<ellipse cx="130" cy="206" rx="96" ry="16" fill="%s"/>' % MIST)

    scene("empty_states/empty_cart.svg", NL.join([
        blob,
        small_figure(104, 200),
        '<path d="M160 118 h62 l-7 62 a9 9 0 0 1 -9 8 h-30 a9 9 0 0 1 -9 -8 Z" '
        'fill="%s"/>' % CREAM,
        '<path d="M176 120 v-9 a15 15 0 0 1 30 0 v9" stroke="%s" '
        'stroke-width="6" stroke-linecap="round"/>' % DARK,
        limb("M124 112 L158 134", GREEN, 14),
    ]))

    scene("empty_states/empty_favourites.svg", NL.join([
        blob,
        small_figure(120, 200),
        limb("M136 110 L166 86", GREEN, 14),
        '<path d="M186 108 C162 92 158 76 168 67 C177 59 187 66 187 73 '
        'C187 66 197 59 206 67 C216 76 212 92 186 108 Z" fill="%s"/>' % ORANGE,
        spark(216, 62, 10, LIME),
    ]))

    scene("empty_states/empty_search.svg", NL.join([
        blob,
        small_figure(112, 200),
        limb("M128 112 L162 118", GREEN, 14),
        '<circle cx="186" cy="110" r="26" stroke="%s" stroke-width="9" '
        'fill="%s" fill-opacity="0.4"/>' % (DARK, LIME),
        '<path d="M205 129 L224 148" stroke="%s" stroke-width="11" '
        'stroke-linecap="round"/>' % DARK,
    ]))

    scene("empty_states/empty_messages.svg", NL.join([
        blob,
        small_figure(130, 200),
        '<path d="M26 54 a10 10 0 0 1 10 -10 h44 a10 10 0 0 1 10 10 v20 '
        'a10 10 0 0 1 -10 10 H48 L36 94 V84 H36 a10 10 0 0 1 -10 -10 Z" '
        'fill="%s"/>' % CREAM,
        '<path d="M170 86 a10 10 0 0 1 10 -10 h42 a10 10 0 0 1 10 10 v18 '
        'a10 10 0 0 1 -10 10 h-30 l-12 12 v-12 a10 10 0 0 1 -10 -10 Z" '
        'fill="%s"/>' % MIST,
    ]))

    scene("empty_states/empty_orders.svg", NL.join([
        blob,
        small_figure(94, 200),
        '<path d="M150 134 L198 112 L246 134 L198 156 Z" fill="%s"/>' % MIST,
        '<path d="M150 134 V178 L198 200 V156 Z" fill="%s"/>' % DARK,
        '<path d="M246 134 V178 L198 200 V156 Z" fill="%s"/>' % GREEN,
    ]))

    scene("empty_states/empty_listings.svg", NL.join([
        blob,
        small_figure(110, 200),
        limb("M126 112 L156 120", GREEN, 14),
        phone(160, 86, 1.1, DARK, LIME, 6),
        '<path d="M196 44 L214 26 H238 a5 5 0 0 1 5 5 v24 L225 73 Z" '
        'fill="%s"/>' % ORANGE,
        '<circle cx="229" cy="40" r="5" fill="%s"/>' % WHITE,
    ]))

    scene("empty_states/empty_notifications.svg", NL.join([
        blob,
        small_figure(104, 200),
        '<path d="M190 72 a24 24 0 0 1 24 24 v17 l10 15 h-68 l10 -15 V96 '
        'a24 24 0 0 1 24 -24 Z" fill="%s"/>' % DARK,
        '<path d="M180 128 a10 10 0 0 0 20 0" stroke="%s" stroke-width="6" '
        'stroke-linecap="round"/>' % DARK,
        limb("M158 148 L172 136", MIST, 7),
        limb("M222 136 L236 148", MIST, 7),
    ]))


def error_states():
    blob = ('<ellipse cx="130" cy="206" rx="96" ry="16" fill="%s"/>' % MIST)

    scene("error/no_internet.svg", NL.join([
        blob,
        small_figure(128, 200),
        '<path d="M70 86 a24 24 0 0 1 3 -48 a31 31 0 0 1 57 10 a21 21 0 0 1 -5 38 Z" '
        'fill="%s"/>' % MIST,
        '<path d="M58 28 L150 98" stroke="%s" stroke-width="9" '
        'stroke-linecap="round"/>' % ORANGE,
    ]))

    scene("error/server_error.svg", NL.join([
        blob,
        small_figure(96, 200, shirt=LIME, cap=DARK),
        '<rect x="150" y="96" width="92" height="30" rx="10" fill="%s"/>' % DARK,
        '<rect x="150" y="134" width="92" height="30" rx="10" fill="%s"/>' % GREEN,
        '<circle cx="168" cy="111" r="5" fill="%s"/>' % LIME,
        '<circle cx="168" cy="149" r="5" fill="%s"/>' % ORANGE,
        limb("M112 112 L146 122", LIME, 14),
    ]))

    scene("error/no_location.svg", NL.join([
        blob,
        small_figure(110, 200),
        '<rect x="152" y="82" width="92" height="74" rx="12" fill="%s"/>' % CREAM,
        '<path d="M160 142 L186 104 L210 132 L228 112 L236 150 Z" fill="%s"/>' % MIST,
        '<path d="M198 60 a18 18 0 0 1 18 18 c0 13 -18 30 -18 30 s-18 -17 -18 -30 '
        'a18 18 0 0 1 18 -18 Z" fill="%s"/>' % DARK,
        '<circle cx="198" cy="78" r="7" fill="%s"/>' % LIME,
    ]))

    scene("error/no_nearby.svg", NL.join([
        blob,
        small_figure(116, 200),
        '<circle cx="190" cy="112" r="52" stroke="%s" stroke-width="5" '
        'stroke-dasharray="12 11"/>' % MIST,
        '<circle cx="190" cy="112" r="28" stroke="%s" stroke-width="5" '
        'stroke-dasharray="10 9"/>' % SLATE,
        '<circle cx="190" cy="112" r="8" fill="%s"/>' % DARK,
    ]))


def success_states():
    base = ('<ellipse cx="130" cy="208" rx="92" ry="15" fill="%s"/>' % MIST)

    scene("success/order_success.svg", NL.join([
        base,
        '<path d="M66 118 L130 88 L194 118 L130 148 Z" fill="%s"/>' % MIST,
        '<path d="M66 118 V178 L130 208 V148 Z" fill="%s"/>' % DARK,
        '<path d="M194 118 V178 L130 208 V148 Z" fill="%s"/>' % GREEN,
        '<circle cx="130" cy="62" r="30" fill="%s"/>' % LIME,
        '<path d="M117 63 l9 10 19 -22" stroke="%s" stroke-width="7" '
        'stroke-linecap="round" stroke-linejoin="round"/>' % DARK,
    ]))

    scene("success/listing_success.svg", NL.join([
        base,
        phone(104, 92, 1.5, DARK, LIME),
        '<path d="M176 76 L194 58 H218 a5 5 0 0 1 5 5 v24 L205 105 Z" '
        'fill="%s"/>' % ORANGE,
        '<circle cx="209" cy="72" r="5" fill="%s"/>' % WHITE,
        '<circle cx="72" cy="78" r="22" fill="%s"/>' % CREAM,
        '<path d="M62 79 l7 8 15 -17" stroke="%s" stroke-width="6" '
        'stroke-linecap="round" stroke-linejoin="round"/>' % DARK,
    ]))

    scene("success/repair_success.svg", NL.join([
        base,
        small_figure(104, 200, shirt=LIME, cap=DARK),
        phone(168, 104, 1.3, DARK, LIME),
        '<circle cx="206" cy="78" r="26" fill="%s"/>' % DARK,
        '<path d="M194 79 l8 9 17 -19" stroke="%s" stroke-width="6" '
        'stroke-linecap="round" stroke-linejoin="round"/>' % LIME,
    ]))


# ── Branding ─────────────────────────────────────────────────────────────────
def branding():
    mark = (
        '<rect x="4" y="4" width="88" height="88" rx="26" fill="%s"/>'
        '<rect x="30" y="24" width="36" height="52" rx="10" fill="%s"/>'
        '<rect x="36" y="31" width="24" height="34" rx="5" fill="%s"/>'
        '<circle cx="48" cy="70" r="3.4" fill="%s"/>' % (DARK, LIME, DARK, DARK)
    )
    io.open(os.path.join("assets", "branding", "icon_symbol.svg"), "w",
            encoding="utf-8", newline=NL).write(svg(mark, 96, 96))

    word = (
        '<text x="0" y="34" font-family="Inter, Manrope, Arial" font-size="40" '
        'font-weight="800" letter-spacing="-1.6" fill="%s">iCON</text>' % DARK
    )
    io.open(os.path.join("assets", "branding", "icon_wordmark.svg"), "w",
            encoding="utf-8", newline=NL).write(svg(word, 130, 48))


def main():
    props()
    for name in ("bg_welcome.svg", "bg_shop.svg", "bg_sell.svg", "bg_repair.svg"):
        backdrop(name)
    char_welcome()
    char_shop()
    char_sell_a()
    char_sell_b()
    char_repair()
    empty_states()
    error_states()
    success_states()
    branding()
    total = sum(len(files) for _, _, files in os.walk("assets"))
    print("wrote %d assets" % total)


if __name__ == "__main__":
    main()
