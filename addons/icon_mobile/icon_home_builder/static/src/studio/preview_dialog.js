/**
 * The draft preview, as a dialog.
 *
 * The phone used to hold the middle column of the studio permanently. It is
 * the thing people look at least often and the thing that took the most room:
 * most of a session is spent in the section list and the form beside it, and
 * the preview is opened to check a change, not to watch it. Behind a button it
 * gives both of those panes the width they were short of, and when it is open
 * it gets a frame big enough to read rather than a column squeezed between two
 * others.
 *
 * It takes a snapshot of the payload at the moment it opens. That is correct
 * rather than merely simple: it is modal, so nothing behind it can change
 * while it is up, and it is reopened after every save.
 *
 * Clicking a section selects it in the studio and closes the dialog, because
 * the only reason to click a section in a preview is to go and edit it.
 */
import { Component } from "@odoo/owl";
import { Dialog } from "@web/core/dialog/dialog";
import { _t } from "@web/core/l10n/translation";

export class IconStudioPreviewDialog extends Component {
    static template = "icon_home_builder.PreviewDialog";
    static components = { Dialog };
    static props = {
        /** The resolved payload's sections: exactly what the app is served. */
        sections: { type: Array },
        /** The section outlined on arrival, if any. */
        selectedId: { type: [Number, { value: null }], optional: true },
        /** Called with a section id when one is clicked. */
        onSelect: { type: Function, optional: true },
        /** Injected by the dialog service. */
        close: { type: Function },
    };

    get title() {
        const count = this.props.sections.length;
        return count
            ? _t("Draft preview · %s sections", count)
            : _t("Draft preview");
    }

    pick(id) {
        this.props.onSelect?.(id);
        this.props.close();
    }

    /**
     * The saving the app prints on a card, or 0 for none.
     *
     * `new_price` is the list price and `price` is what the customer pays, so
     * a saving exists only when the former is the larger.
     */
    discountPercent(product) {
        const was = Number(product.new_price || 0);
        const now = Number(product.price || 0);
        if (!was || was <= now) {
            return 0;
        }
        return Math.round(((was - now) / was) * 100);
    }

    /** Prices, in the format the app shows them. */
    formatPrice(value) {
        if (value === null || value === undefined) {
            return "";
        }
        return "₹" + Number(value).toLocaleString("en-IN");
    }
}
