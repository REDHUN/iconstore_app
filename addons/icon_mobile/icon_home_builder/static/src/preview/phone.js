/**
 * The phone every preview of the home page is drawn in.
 *
 * There used to be two: one in the studio's dialog and an older one on the
 * full-screen preview, each with its own header, and neither looked like the
 * app any more. Now the studio column, the studio dialog and the full-screen
 * preview all mount this.
 *
 * The page inside is laid out at a real phone's 390 px and scaled to the frame,
 * so a heading that wraps here wraps on a phone, whatever size it is drawn at.
 */
import { Component, useEffect, useRef } from "@odoo/owl";
import { IconAppSection } from "./app_section";

export const COLOR = /^#[0-9a-f]{6}$/i;

/**
 * What the app draws the header in when Odoo does not say: the light style of
 * lib/theme/app_palette.dart, and the white on navy it has without a header.
 */
export const OWN_HEADER_COLORS = {
    light: { text: "#0E1730", icon: "#17294D", highlight: "#E8540F" },
    dark: { text: "#FFFFFF", icon: "#FFFFFF", highlight: "#F4631E" },
};

export class IconPhone extends Component {
    static template = "icon_home_builder.Phone";
    static components = { IconAppSection };
    static props = {
        /** The resolved payload's sections: exactly what the app is served. */
        sections: { type: Array },
        /** The section outlined, and scrolled to when it changes. */
        selectedId: { type: [Number, { value: null }], optional: true },
        /** Called with a section id when one is clicked. */
        onSelect: { type: Function, optional: true },
        /** Which of the app's two home pages this is. */
        renewed: { type: Boolean, optional: true },
        /** A few words to print over a section, by section id. */
        notes: { type: Object, optional: true },
        /**
         * The app header: its colours, style, picture, and whether an
         * animation plays. Null is the app's own look.
         */
        header: { type: [Object, { value: null }], optional: true },
        /**
         * The app's own colours that a theme has changed, by the name
         * home_preview.scss asks for them with. None is the app's own look.
         */
        colors: { type: Object, optional: true },
        /** "small" for the studio column, "form" beside a form; full size otherwise. */
        size: { type: String, optional: true },
    };

    setup() {
        this.scroller = useRef("scroller");
        useEffect(
            (id) => this.showSection(id),
            () => [this.props.selectedId]
        );
    }

    /** The page opens with the new hero card, which changes how others look. */
    get onSheet() {
        const first = this.props.sections[0];
        return first?.type === "banner_carousel" && first.config?.display_style === "hero_card";
    }

    /**
     * The header's colours, for the stylesheet to place. One that is still
     * being typed is no colour yet, and would leave nothing behind the tabs.
     *
     * The colours of the words and icons are only there when one was chosen;
     * without them the stylesheet keeps to the app's own. "-rest" is for the
     * ones that are not chosen, at the 80 per cent the app draws them in.
     */
    get headerColors() {
        const { header } = this.props;
        if (!header) {
            return "";
        }
        const color = (value, otherwise) => (COLOR.test(value || "") ? value : otherwise);
        let vars = `--header-top:${color(header.top_color, "#D3DFF4")};`
            + `--header-bottom:${color(header.bottom_color, "#F6F9FE")};`;
        for (const part of ["text", "icon", "highlight"]) {
            const chosen = color(header[`${part}_color`], null);
            if (chosen) {
                vars += `--header-${part}:${chosen};--header-${part}-rest:${chosen}CC;`;
            }
        }
        const selected = color(header.selected_text_color, null) || color(header.text_color, null);
        if (selected) {
            vars += `--header-text-selected:${selected};`;
        }
        return vars;
    }

    get themeColors() {
        return Object.entries(this.props.colors || {})
            .map(([name, color]) => `--app-${name}:${color};`)
            .join("");
    }

    noteOf(sec) {
        return this.props.notes?.[sec.id] || "";
    }

    pick(sec) {
        this.props.onSelect?.(sec.id);
    }

    /**
     * Bring a section into view, by moving the phone and nothing else.
     *
     * `scrollIntoView` moves every scrolling parent too, so choosing a row
     * would also jump the form beside it. A section already in full view is
     * left where it is: it is usually the one that was just clicked.
     */
    showSection(id) {
        const box = this.scroller.el;
        const block = id && box?.querySelector(`[data-section-id="${id}"]`);
        if (!block) {
            return;
        }
        const view = box.getBoundingClientRect();
        const rect = block.getBoundingClientRect();
        if (rect.top >= view.top && rect.bottom <= view.bottom) {
            return;
        }
        box.scrollTo({ top: box.scrollTop + rect.top - view.top - 36, behavior: "smooth" });
    }
}
