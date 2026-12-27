/**
 * One section of the resolved payload, drawn the way the app draws it.
 *
 * The payload is what the app itself is served -- real pictures, names and
 * prices -- so this only has to dress it. It is a component, not a shared
 * template, because a template borrows its helpers from whoever calls it: the
 * same markup lived in three screens, each carrying its own copy of the price
 * and discount helpers, and the day one of them was missing the page broke.
 *
 * One rule for anybody editing the template: QWeb expressions cannot see most
 * JavaScript globals. `Boolean`, `String` and `Number` are simply undefined in
 * there, and `[a, b].filter(Boolean)` took the whole preview down on every page
 * that had a Top Selling section. Put such work in a method here instead.
 */
import { Component } from "@odoo/owl";
import * as rules from "../section_preview/section_rules";

/** The app's own icon keys, in the closest icon this back office has. */
const ICONS = {
    warranty: "fa-shield",
    tested: "fa-check-square-o",
    replacement: "fa-refresh",
    delivery: "fa-truck",
    verified_user: "fa-shield",
    local_shipping: "fa-truck",
    autorenew: "fa-refresh",
    local_offer: "fa-tag",
    bolt: "fa-bolt",
    fact_check: "fa-check-square-o",
    build: "fa-wrench",
    repair: "fa-wrench",
    sell: "fa-inr",
    currency_rupee: "fa-inr",
    storefront: "fa-shopping-bag",
    location_on: "fa-map-marker",
    camera_alt: "fa-camera",
    battery_full: "fa-battery-full",
    smartphone: "fa-mobile",
    support_agent: "fa-headphones",
    campaign: "fa-bullhorn",
};

const HEX = /^#([0-9a-f]{6}|[0-9a-f]{8})$/i;

export class IconAppSection extends Component {
    static template = "icon_home_builder.AppSection";
    static props = {
        /** A section of the resolved payload. */
        sec: { type: Object },
        /** The page opens with the new hero, which gives some kinds a new look. */
        sheet: { type: Boolean, optional: true },
    };

    get sec() {
        return this.props.sec;
    }
    get cfg() {
        return this.sec.config || {};
    }
    get items() {
        return this.sec.items || [];
    }
    get products() {
        return this.sec.products || [];
    }

    /** The heading appears on the app's own terms: switched on, and not empty. */
    get headed() {
        return Boolean(this.cfg.show_header && this.sec.title);
    }

    /** "View all" needs somewhere to go, or the app leaves it out. */
    get linked() {
        const action = this.sec.action?.type;
        return Boolean(this.cfg.show_view_all && action && action !== "none");
    }

    get isProductRail() {
        return ["product_carousel", "compact_product_carousel", "recommended_products"]
            .includes(this.sec.type);
    }

    /**
     * Best sellers as the app lists them on the new page: what can be bought
     * first, so a sold-out phone is never the large card at the top.
     */
    get ranked() {
        if (!this.props.sheet) {
            return this.products;
        }
        return [
            ...this.products.filter((product) => product.in_stock !== false),
            ...this.products.filter((product) => product.in_stock === false),
        ];
    }

    /** How wide a card is in a sideways row, within what fits a phone. */
    get cardWidth() {
        const width = Number(this.cfg.card_width || 0);
        if (width) {
            return Math.min(Math.max(width, 110), 300);
        }
        return this.sec.type === "compact_product_carousel" ? 138 : 168;
    }

    /** The saving the app prints on a card, or 0 for none. */
    off(product) {
        return rules.savingPercent(product);
    }

    price(value) {
        return rules.rupees(value);
    }

    /** The grey line under a phone's name. */
    about(product) {
        return [product.storage, product.condition_label].filter(Boolean).join(" · ");
    }

    color(value, fallback) {
        return HEX.test(String(value || "").trim()) ? value : fallback;
    }

    /** A flat colour, or a fade when a second one is set. */
    ground(source, fallback, fallbackEnd) {
        const start = this.color(source?.bg_color, fallback);
        const end = this.color(source?.bg_color_end, source?.bg_color ? start : fallbackEnd || start);
        return start === end ? start : `linear-gradient(135deg, ${start}, ${end})`;
    }

    icon(key, fallback = "fa-check-circle-o") {
        return ICONS[key] || fallback;
    }

    /**
     * Category tiles in the rows the app puts them in: the section's own
     * pattern, then the row each tile asks for, then two large and threes.
     */
    get tileRows() {
        const items = this.items;
        const pattern = Array.isArray(this.cfg.row_pattern) ? this.cfg.row_pattern : [];
        const rows = [];
        const cut = (sizes, rest) => {
            let from = 0;
            for (const size of sizes) {
                if (from < items.length) {
                    rows.push(items.slice(from, from + Number(size || 1)));
                    from += Number(size || 1);
                }
            }
            for (; from < items.length; from += rest) {
                rows.push(items.slice(from, from + rest));
            }
            return rows;
        };
        if (pattern.length) {
            return cut(pattern, Math.min(Math.max(Number(this.cfg.columns || 3), 2), 4));
        }
        if (items.some((item) => item.row_group)) {
            const groups = {};
            for (const item of items) {
                (groups[item.row_group || 1] ||= []).push(item);
            }
            return Object.keys(groups).sort((a, b) => a - b).map((key) => groups[key]);
        }
        return cut([2], 3);
    }

    /** What the flash sale's clock reads right now, or [] when there is none. */
    get clock() {
        const end = rules.timestamp(this.sec.campaign?.date_end);
        const left = Math.floor(((end || 0) - Date.now()) / 1000);
        if (left <= 0) {
            return [];
        }
        const two = (n) => String(n).padStart(2, "0");
        const days = Math.floor(left / 86400);
        const parts = [
            { figure: two(Math.floor((left % 86400) / 3600)), unit: "hours" },
            { figure: two(Math.floor((left % 3600) / 60)), unit: "min" },
            { figure: two(left % 60), unit: "sec" },
        ];
        return days ? [{ figure: String(days), unit: days === 1 ? "day" : "days" }, ...parts] : parts;
    }
}
