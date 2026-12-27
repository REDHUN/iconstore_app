/**
 * What the app makes of the four colours of a theme.
 *
 * The same steps as lib/theme/app_theme_colors.dart in the customer app, and for
 * the top of the app as AppMasthead in app_masthead.dart, for the colours the
 * preview draws. Change one, change the other.
 */
import { COLOR } from "../preview/phone";

/** What the app wears without a theme: OWN_COLORS in models/icon_app_theme.py. */
export const OWN_THEME = {
    main_color: "#1A3263",
    accent_color: "#C2410C",
    page_color: "#FFFFFF",
    text_color: "#111C36",
};

const WHITE = [255, 255, 255];
const BLACK = [0, 0, 0];

const rgb = (hex) => [1, 3, 5].map((at) => parseInt(hex.slice(at, at + 2), 16));
const hex = (color) =>
    "#" + color.map((part) => Math.round(part).toString(16).padStart(2, "0")).join("").toUpperCase();
const mix = (a, b, t) => a.map((part, i) => part + (b[i] - part) * t);

function light(color) {
    const [r, g, b] = color.map((part) => {
        const x = part / 255;
        return x <= 0.03928 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4;
    });
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

function contrast(a, b) {
    const [low, high] = [light(a), light(b)].sort((x, y) => x - y);
    return (high + 0.05) / (low + 0.05);
}

/** `from` moved towards `to` by at least `least`, until it stands off `on` by `min`. */
function until(from, to, least, on, min) {
    for (let t = least; t < 1; t += 0.04) {
        const color = mix(from, to, t);
        if (contrast(color, on) >= min) {
            return color;
        }
    }
    return to;
}

/**
 * The colours the preview's stylesheet asks for, by the name it asks with.
 * Only those that are not the app's own: the stylesheet has those itself.
 */
export function appColors(theme) {
    const given = (field) => {
        const value = theme[field] || "";
        return COLOR.test(value) ? value.toUpperCase() : OWN_THEME[field];
    };
    const own = (field) => given(field) === OWN_THEME[field];
    const [main, accent, page, text] = Object.keys(OWN_THEME).map((field) => rgb(given(field)));
    const found = {};
    let block = rgb("#16284C");

    if (!own("main_color")) {
        block = until(main, BLACK, 0.22, WHITE, 7);
        const white = contrast(WHITE, main);
        Object.assign(found, {
            navy: main,
            "on-main": white >= 4.5 || white >= contrast(text, main) ? WHITE : text,
            "navy-deep": block,
            night: mix(block, BLACK, 0.38),
            "behind-tabs": mix(block, BLACK, 0.68),
            "panel-top": mix(block, WHITE, 0.1),
            "panel-mid": block,
            "panel-foot": mix(block, rgb("#070C1C"), 0.45),
            "on-navy": until(mix(WHITE, block, 0.25), WHITE, 0, block, 4.5),
        });
    }
    if (!own("main_color") || !own("page_color")) {
        const shade = until(main, BLACK, 0, WHITE, 7);
        Object.assign(found, {
            page,
            "tint-05": mix(page, shade, 0.04),
            "tint-10": mix(page, shade, 0.07),
            line: mix(page, shade, 0.11),
            "line-2": mix(page, shade, 0.17),
        });
    }
    if (!own("text_color") || !own("page_color")) {
        Object.assign(found, {
            ink: text,
            grey: until(mix(text, WHITE, 0.25), text, 0, page, 4.5),
            "grey-2": until(mix(text, WHITE, 0.35), text, 0, page, 4.5),
            "grey-3": mix(text, WHITE, 0.5),
        });
    }
    if (!own("accent_color") || !own("main_color")) {
        found.orange = accent;
        found["orange-2"] = until(accent, WHITE, 0, block, 4.5);
        if (!own("accent_color")) {
            found["orange-bg"] = mix(WHITE, accent, 0.08);
        }
    }
    return Object.fromEntries(Object.entries(found).map(([name, color]) => [name, hex(color)]));
}
