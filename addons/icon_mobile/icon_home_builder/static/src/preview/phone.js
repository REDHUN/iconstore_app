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
        /** "small" for the studio column; full size otherwise. */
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
