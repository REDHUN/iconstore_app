/**
 * What a home-page section looks like, and whether it will appear at all.
 *
 * Pure functions over a plain object of section settings, with no Odoo record
 * and no component behind them. That is deliberate: the same rules are needed
 * in two places that hold their data in different shapes --
 *
 *   * the section form, where values come from a live `record.data` (luxon
 *     dates, many2one as a record), and
 *   * the studio, where they come from `web_search_read` (ISO strings,
 *     many2one as `[id, name]`).
 *
 * Keeping the logic here, tolerant of both shapes, is what stops the in-form
 * preview and the studio preview from slowly drifting into two different
 * opinions about what the app does.
 */
import { _t } from "@web/core/l10n/translation";

/** Section types grouped by how they are drawn. */
export const FAMILIES = {
    announcement_strip: "strip",
    search_bar: "search",
    banner_carousel: "banner",
    promotional_strip: "banner",
    large_promo_banner: "banner",
    product_carousel: "cards",
    compact_product_carousel: "cards",
    recommended_products: "cards",
    countdown_sale: "cards",
    video_carousel: "cards",
    product_grid: "grid",
    ranked_product_list: "ranked",
    editorial_featured_collection: "editorial",
    mixed_category_grid: "grid",
    budget_grid: "grid",
    brand_grid: "grid",
    condition_grid: "grid",
    featured_product: "featured",
    trust_benefits: "trust",
    trust_indicators: "trust",
    quality_checks: "checks",
    service_links: "services",
    spacer_divider: "spacer",
};

/**
 * The families a `display_style` turns a type into. These are the styles in
 * `home_constants.DISPLAY_STYLES`, which refuses to save any other.
 */
export const STYLE_FAMILIES = {
    banner_carousel: { hero_card: "hero" },
    brand_grid: { rail: "logos" },
    budget_grid: { steps: "steps" },
    mixed_category_grid: { feature: "feature" },
};

/**
 * Types the app drops entirely when their Items list is empty.
 *
 * Only the types the serializer fills from `item_ids` and nothing else are
 * here. `banner_carousel`, `mixed_category_grid` and `brand_grid` are
 * deliberately absent: each has another source (banners, categories, brands)
 * and warning about empty Items for them is simply wrong -- see
 * `ALTERNATIVE_SOURCE` below.
 */
export const NEEDS_ITEMS = [
    "budget_grid",
    "video_carousel",
    "trust_benefits",
    "trust_indicators",
    "quality_checks",
    "service_links",
];

/**
 * Types that take their content from somewhere other than Items, and the
 * field they take it from.
 *
 * These mirror `home_serializer.resolve_snapshot`: a banner carousel is built
 * from `banner_ids` *or* Items, and the two grids fall back further still --
 * with nothing chosen at all they show every published category or brand, so
 * they are never skipped and must never be reported as such.
 */
export const ALTERNATIVE_SOURCE = {
    banner_carousel: "banner_ids",
    mixed_category_grid: "category_ids",
    brand_grid: "brand_ids",
};

/** Of those, the ones that fall back to "everything published" when unset. */
const FALLS_BACK_TO_EVERYTHING = ["mixed_category_grid", "brand_grid"];

/** Types that draw a picture with a headline over it, and need one or the other. */
export const BANNER_LIKE = ["promotional_strip", "large_promo_banner"];

/**
 * Types the app drops entirely when no products resolve.
 *
 * `recommended_products` is not one of them: it never reads the collection or
 * the product list, it picks best sellers itself (`_resolve_recommended_products`).
 * Asking for a collection there sent people off to build one that is then
 * ignored, which is worse than saying nothing.
 */
export const NEEDS_PRODUCTS = [
    "product_carousel",
    "compact_product_carousel",
    "product_grid",
    "ranked_product_list",
];

const FALLBACK_BG = "#FFFFFF";
const FALLBACK_FG = "#111C36";

/**
 * The kinds as somebody building a page thinks of them, not as the app does.
 *
 * Twenty-odd names in one flat list have to be read through every time. Five
 * questions -- phones, pictures, ways to browse, trust, spacing -- are answered
 * at a glance, and the icon is what a row in the studio is recognised by.
 */
export const KIND_GROUPS = [
    { key: "phones", label: _t("Phones") },
    { key: "pictures", label: _t("Banners and offers") },
    { key: "browse", label: _t("Ways to browse") },
    { key: "trust", label: _t("Trust and services") },
    { key: "page", label: _t("Messages and spacing") },
];

export const KIND_LOOKS = {
    product_carousel: { group: "phones", icon: "fa-mobile" },
    compact_product_carousel: { group: "phones", icon: "fa-ellipsis-h" },
    product_grid: { group: "phones", icon: "fa-th-large" },
    ranked_product_list: { group: "phones", icon: "fa-trophy" },
    recommended_products: { group: "phones", icon: "fa-magic" },
    featured_product: { group: "phones", icon: "fa-star" },
    editorial_featured_collection: { group: "phones", icon: "fa-heart" },
    video_carousel: { group: "phones", icon: "fa-play" },
    banner_carousel: { group: "pictures", icon: "fa-picture-o" },
    large_promo_banner: { group: "pictures", icon: "fa-bullhorn" },
    promotional_strip: { group: "pictures", icon: "fa-tag" },
    countdown_sale: { group: "pictures", icon: "fa-bolt" },
    mixed_category_grid: { group: "browse", icon: "fa-th" },
    brand_grid: { group: "browse", icon: "fa-apple" },
    budget_grid: { group: "browse", icon: "fa-inr" },
    condition_grid: { group: "browse", icon: "fa-exchange" },
    trust_benefits: { group: "trust", icon: "fa-shield" },
    trust_indicators: { group: "trust", icon: "fa-check" },
    quality_checks: { group: "trust", icon: "fa-check-square-o" },
    service_links: { group: "trust", icon: "fa-wrench" },
    announcement_strip: { group: "page", icon: "fa-info" },
    search_bar: { group: "page", icon: "fa-search" },
    spacer_divider: { group: "page", icon: "fa-arrows-v" },
};

/** Never empty: a kind this file has not heard of still gets a row. */
export function kindLook(type) {
    return KIND_LOOKS[type] || { group: "page", icon: "fa-square-o" };
}

/** Which of the app's two home pages a payload fills. */
export function isRenewedPage(payload) {
    const types = payload?.phone_types || [];
    return types.length === 1 && types[0] === "refurbished";
}

/**
 * The saving the app prints on a card, or 0 for none.
 *
 * `new_price` is the list price and `price` is what the customer pays, so a
 * saving exists only when the former is the larger. Rounded as the app does.
 */
export function savingPercent(product) {
    const was = Number(product.new_price || 0);
    const now = Number(product.price || 0);
    return was > now && was ? Math.round(((was - now) / was) * 100) : 0;
}

/** Prices, in the format the app shows them. */
export function rupees(value) {
    if (value === null || value === undefined) {
        return "";
    }
    return "₹" + Number(value).toLocaleString("en-IN");
}

/** The chosen display style, or "" -- also while the JSON is half typed. */
export function displayStyle(data) {
    try {
        return JSON.parse(data.config_json || "{}")?.display_style || "";
    } catch {
        return "";
    }
}

export function family(data) {
    const styled = STYLE_FAMILIES[data.section_type]?.[displayStyle(data)];
    return styled || FAMILIES[data.section_type] || "cards";
}

/**
 * A hex colour from the data, or a fallback.
 *
 * The field is free text behind a colour picker, so it can hold "", a
 * half-typed "#F2", or an 8-digit value with alpha. Anything CSS would not
 * accept becomes the fallback, rather than an invalid style that silently
 * breaks the whole preview.
 */
export function color(data, field, fallback) {
    const value = String(data[field] || "").trim();
    return /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(value) ? value : fallback;
}

export function background(data) {
    const start = color(data, "bg_color", FALLBACK_BG);
    const end = color(data, "bg_color_end", "");
    // A second colour is optional; with one colour there is no gradient.
    return end && end !== start ? `linear-gradient(135deg, ${start}, ${end})` : start;
}

/** The inline style that makes a sketch obey the colour and spacing fields. */
export function sectionStyle(data) {
    const horizontal = Number(data.padding_horizontal || 0);
    return [
        `background: ${background(data)}`,
        `color: ${color(data, "text_color", FALLBACK_FG)}`,
        `border-radius: ${Number(data.border_radius || 0)}px`,
        `margin: ${Number(data.padding_top || 0)}px ${horizontal}px ${Number(data.padding_bottom || 0)}px`,
    ].join("; ");
}

/** Grid columns, clamped to what the field itself allows. */
export function columns(data) {
    // 6 because that is the model's own ceiling (`_check_section_validity`).
    // Clamping to 4 here drew a four-across grid for a section the app renders
    // five or six across, which is the one thing this preview must not do.
    return Math.min(Math.max(Number(data.column_count || 2), 1), 6);
}

/** Placeholder tiles to draw. Never more than fits a small screen. */
export function tiles(data) {
    const limit = Number(data.product_limit || 0) || 6;
    const max = family(data) === "grid" ? columns(data) * 2 : 4;
    return Array.from({ length: Math.min(limit, max) });
}

/**
 * CSS aspect-ratio from the section's own setting.
 *
 * `aspect_ratio` is a float field holding width divided by height: 2 is a wide
 * banner, 1 a square tile, 1.45 a tall one. This only understood "16:9" text,
 * which that field can never hold, so every sketch was drawn 16/9 and the
 * setting had no visible effect at all. Text with a colon is still accepted,
 * because the field's help talked about it for a long time and a pasted value
 * should not silently mean something else.
 */
export function aspectRatio(data) {
    const raw = data.aspect_ratio;
    if (typeof raw === "number" && Number.isFinite(raw) && raw > 0) {
        return `${raw} / 1`;
    }
    const text = String(raw ?? "").trim();
    const match = /^\s*(\d+(?:\.\d+)?)\s*[:/]\s*(\d+(?:\.\d+)?)\s*$/.exec(text);
    if (match && Number(match[2])) {
        return `${match[1]} / ${match[2]}`;
    }
    const num = Number(text);
    return Number.isFinite(num) && num > 0 ? `${num} / 1` : "16 / 9";
}

export function headerVisible(data) {
    return Boolean(data.show_header && String(data.title || "").trim());
}

/** Kinds whose link opens the full list of phones when nothing else is set. */
const OPENS_ALL_PHONES = [
    "product_carousel",
    "compact_product_carousel",
    "product_grid",
    "ranked_product_list",
    "editorial_featured_collection",
    "recommended_products",
];

/**
 * Whether tapping the section goes anywhere.
 *
 * This mirrors `icon.home.section._effective_action`: left on None, a section
 * with a collection opens that collection and a row of phones opens them all.
 * Reading `action_type` alone told people their link was hidden while
 * customers were tapping it.
 */
export function hasAction(data) {
    return Boolean(
        (data.action_type && data.action_type !== "none") ||
            isSet(data.collection_id) ||
            OPENS_ALL_PHONES.includes(data.section_type)
    );
}

/**
 * The app only draws "See all" when the link also has somewhere to go --
 * `showViewAll && action.type != 'none'` in ProductCarouselSection. Showing it
 * here when it will not be there would be a lie worth avoiding.
 */
export function viewAllVisible(data) {
    return Boolean(data.show_view_all && hasAction(data) && headerVisible(data));
}

export function viewAllLabel(data) {
    return data.view_all_label || _t("View all");
}

/** A many2one is set, whichever shape it arrived in. */
function isSet(value) {
    if (!value) {
        return false;
    }
    // [] and [false] both mean "empty" in the search_read shape.
    return Array.isArray(value) ? Boolean(value.length && value[0]) : true;
}

/** How many rows an x2many holds, whichever shape it arrived in. */
export function countOf(value) {
    if (!value) {
        return 0;
    }
    if (Array.isArray(value)) {
        return value.length;
    }
    return value.count ?? (value.records || []).length;
}

/** A timestamp in milliseconds from a luxon DateTime or an ISO string. */
export function timestamp(value) {
    if (!value) {
        return null;
    }
    if (typeof value === "object" && typeof value.ts === "number") {
        return value.ts;
    }
    // The server sends "YYYY-MM-DD HH:MM:SS" in UTC; Date needs the T and Z.
    const parsed = Date.parse(String(value).replace(" ", "T") + "Z");
    return Number.isNaN(parsed) ? null : parsed;
}

/**
 * Every reason the whole section would be absent from the app.
 *
 * These mirror HomeSectionRenderer and the widgets it calls, one for one:
 * each `SizedBox.shrink()` on empty content has its condition here, as does
 * each `continue` in `home_serializer.resolve_snapshot`. This is the part of
 * the preview that earns its place -- a section silently missing from the app
 * is otherwise very hard to explain.
 *
 * Kept apart from the cosmetic hints in `problems()` because the two are not
 * the same claim: this one says the customer sees nothing at all, and only
 * this one can be checked against the server. `test_07_preview_rules_match_
 * the_app` does exactly that, for every section type.
 */
export function skipped(data) {
    const type = data.section_type;
    const found = [];
    const items = countOf(data.item_ids);
    const hasProducts = isSet(data.collection_id) || countOf(data.product_tmpl_ids) > 0;
    const hasFeatured = isSet(data.featured_product_id) || hasProducts;
    const hasTitle = Boolean(String(data.title || "").trim());

    if (!data.active) {
        found.push(_t("It is switched off. Turn on “Visible to customers” to show it."));
    }
    // announcement_strip.dart: shrinks when there is no text to print.
    if (type === "announcement_strip" && !hasTitle && !items) {
        found.push(_t("An announcement strip with no text is skipped. Fill in Heading."));
    }
    if (NEEDS_ITEMS.includes(type) && !items) {
        found.push(
            _t("This kind of section is skipped when it is empty. Add rows under “Items in this section”.")
        );
    }
    // A type with a second source is only empty when both are empty, and the
    // two grids are never empty at all, because they fall back to everything
    // published. Reporting them as skipped sends people hunting for a fault
    // that is not there.
    const alternative = ALTERNATIVE_SOURCE[type];
    if (alternative && !items && !countOf(data[alternative]) && !FALLS_BACK_TO_EVERYTHING.includes(type)) {
        found.push(
            _t("Nothing is chosen to show here yet, so the app skips this section. Pick banners, or add rows under “Items in this section”.")
        );
    }
    if (NEEDS_PRODUCTS.includes(type) && !hasProducts) {
        found.push(
            _t("No products are chosen, so the app shows nothing here. Pick a collection or list some products.")
        );
    }
    if (type === "editorial_featured_collection" && !hasFeatured) {
        found.push(
            _t("No featured products are chosen, so the app skips this section. Pick a Main Featured Product or a collection.")
        );
    }
    // promotional_strip.dart / large_promo_banner.dart: a picture or a
    // headline, or there is nothing to draw. The serializer drops them first.
    if (BANNER_LIKE.includes(type) && !items && !hasTitle && !data.has_image) {
        found.push(
            _t("This banner has no picture and no heading, so the app skips it. Add an image, or fill in Heading.")
        );
    }
    // featured_product_card.dart: needs a product to feature.
    if (type === "featured_product" && !items && !hasProducts) {
        found.push(_t("No phone is chosen to feature, so the app skips this section."));
    }
    if (type === "countdown_sale" && !isSet(data.campaign_id) && !isSet(data.collection_id)) {
        found.push(_t("A flash sale needs a campaign or a collection to count down to."));
    }
    return found;
}

/**
 * Everything worth telling the user: the reasons it would not appear at all,
 * then the smaller things that would quietly not show.
 */
export function problems(data) {
    const found = skipped(data);
    if (data.show_view_all && !hasAction(data) && headerVisible(data)) {
        found.push(
            _t("“See all” stays hidden until you set where tapping it goes, under “When tapped”.")
        );
    }
    if (data.show_header && !String(data.title || "").trim() && data.section_type !== "spacer_divider") {
        found.push(_t("“Show a heading” is on but Heading is empty, so no heading is drawn."));
    }
    return found;
}

/** Dates that put the section outside its own visible window. */
export function schedule(data) {
    const now = Date.now();
    const start = timestamp(data.date_start);
    const end = timestamp(data.date_end);
    if (end && end < now) {
        return _t("This section has already finished and no longer appears.");
    }
    if (start && start > now) {
        return _t("This section has not started yet. It appears from the date you set.");
    }
    return "";
}

/**
 * Recommended products are chosen on the phone, so whether the section appears
 * cannot be known from the builder at all. Saying so is better than drawing a
 * confident preview of something that may never show.
 */
export function personalNote(data) {
    if (data.section_type === "recommended_products") {
        return _t("The app chooses these phones itself, from what sells best. There is nothing to pick here — the heading and the styling below are what you control.");
    }
    return "";
}

/**
 * The fields every rule above may read, with their types.
 *
 * The types are needed because a form's `fieldDependencies` must declare them:
 * the record builds its parser per field type, and an entry without one is not
 * loaded correctly. The same list, names only, is what the studio asks the ORM
 * for, so the two can never fall out of step.
 */
export const PREVIEW_FIELDS = [
    { name: "name", type: "char" },
    { name: "section_type", type: "selection" },
    { name: "active", type: "boolean" },
    { name: "sequence", type: "integer" },
    { name: "title", type: "char" },
    { name: "subtitle", type: "char" },
    { name: "show_header", type: "boolean" },
    { name: "show_view_all", type: "boolean" },
    { name: "view_all_label", type: "char" },
    { name: "bg_color", type: "char" },
    { name: "bg_color_end", type: "char" },
    { name: "text_color", type: "char" },
    { name: "border_radius", type: "integer" },
    { name: "padding_top", type: "integer" },
    { name: "padding_bottom", type: "integer" },
    { name: "padding_horizontal", type: "integer" },
    { name: "column_count", type: "integer" },
    { name: "product_limit", type: "integer" },
    { name: "card_style", type: "selection" },
    // float, not char: the record builds its parser from this, and a float
    // read as text arrives as something the rules cannot do arithmetic on.
    { name: "aspect_ratio", type: "float" },
    { name: "divider_height", type: "integer" },
    { name: "show_divider_line", type: "boolean" },
    { name: "action_type", type: "selection" },
    { name: "collection_id", type: "many2one" },
    { name: "featured_product_id", type: "many2one" },
    { name: "campaign_id", type: "many2one" },
    { name: "date_start", type: "datetime" },
    { name: "date_end", type: "datetime" },
    // Cheaper than the image itself, which the rules only need a yes/no from.
    { name: "has_image", type: "boolean" },
    { name: "card_width", type: "float" },
    { name: "show_ranking", type: "boolean" },
    { name: "show_discount", type: "boolean" },
    { name: "editorial_label", type: "char" },
    // Holds `display_style`, which decides what the sketch looks like.
    { name: "config_json", type: "text" },
];

/** Just the names, for an ORM read. */
export const PREVIEW_FIELD_NAMES = PREVIEW_FIELDS.map((field) => field.name);

/**
 * What the studio must read.
 *
 * The x2many fields are the ones `problems()` counts to decide whether the app
 * would skip a section. The form already has them on screen, so they are not
 * form dependencies -- but a plain ORM read does not return a field it was not
 * asked for, and `countOf(undefined)` is 0, which would report every banner and
 * product section as empty. They must be asked for explicitly.
 */
export const CONTENT_FIELDS = [
    { name: "item_ids", type: "one2many" },
    { name: "product_tmpl_ids", type: "many2many" },
    { name: "banner_ids", type: "many2many" },
    { name: "category_ids", type: "many2many" },
    { name: "brand_ids", type: "many2many" },
];

export const STUDIO_FIELD_NAMES = [
    ...PREVIEW_FIELD_NAMES,
    "item_ids",
    "product_tmpl_ids",
    // The alternative content sources. Without these a banner carousel built
    // from banners reads as empty here and is wrongly flagged as skipped.
    "banner_ids",
    "category_ids",
    "brand_ids",
];

// ----------------------------------------------------------------------
// The section as it stands in the form, before anybody saves it
// ----------------------------------------------------------------------

/**
 * A form's live `record.data` in the shape an ORM read has.
 *
 * The studio keeps its rows from a read. Handing it the same shape means the
 * row, the warnings and the phone all follow the form while it is being
 * edited, through the very same rules, instead of saying what was true when
 * the page was opened.
 */
export function plainData(data) {
    const plain = {};
    for (const { name, type } of PREVIEW_FIELDS) {
        const value = data[name];
        if (type === "many2one") {
            plain[name] = value && !Array.isArray(value)
                ? [value.id, value.display_name || ""] : value || false;
        } else if (type === "datetime") {
            plain[name] = value && value.toUTC
                ? value.toUTC().toFormat("yyyy-MM-dd HH:mm:ss") : value || false;
        } else {
            plain[name] = value ?? false;
        }
    }
    for (const { name } of CONTENT_FIELDS) {
        if (name in data) {
            // Only how many there are: that is all any rule asks.
            plain[name] = Array.from({ length: countOf(data[name]) }, (_, index) => index + 1);
        }
    }
    return plain;
}

/**
 * A section of the resolved payload, wearing what the form says right now.
 *
 * Only what the browser can know is laid over it: words, colours, columns and
 * switches. The phones, banners and pictures stay as the server resolved them,
 * because choosing those is the server's work and guessing at it here would
 * show a page nobody will ever get. They catch up when the section is saved.
 */
export function withDraft(section, data) {
    if (!section || !data || section.type !== data.section_type) {
        return section;
    }
    let extra = {};
    try {
        extra = JSON.parse(data.config_json || "{}") || {};
    } catch {
        // Half typed. The last saved settings stand until it parses.
    }
    const pick = (value, fallback = null) => value || fallback;
    const goes = section.action?.type && section.action.type !== "none" ? section.action.type : "products";
    return {
        ...section,
        name: pick(data.name, section.name),
        title: pick(data.title),
        subtitle: pick(data.subtitle),
        action: { ...section.action, type: hasAction(data) ? goes : "none" },
        config: {
            ...section.config,
            show_header: Boolean(data.show_header),
            show_view_all: Boolean(data.show_view_all),
            view_all_label: pick(data.view_all_label, "View all"),
            columns: data.column_count,
            card_width: pick(data.card_width),
            show_ranking: data.show_ranking !== false,
            show_discount: data.show_discount !== false,
            editorial_label: pick(data.editorial_label),
            bg_color: pick(data.bg_color),
            bg_color_end: pick(data.bg_color_end),
            text_color: pick(data.text_color),
            aspect_ratio: data.aspect_ratio,
            divider_height: data.divider_height,
            show_divider_line: Boolean(data.show_divider_line),
            ...extra,
        },
    };
}
