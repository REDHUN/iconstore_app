/**
 * The draft preview, as a dialog.
 *
 * On a wide screen the studio has the phone in a column of its own. This is
 * the same phone at full size: what the Preview button opens when the window
 * is too narrow for that column, and what "Larger" opens when it is not.
 *
 * It takes the sections as they are when it opens. That is correct rather than
 * merely simple: it is modal, so nothing behind it can change while it is up.
 *
 * Clicking a section selects it in the studio and closes the dialog, because
 * the only reason to click a section in a preview is to go and edit it.
 */
import { Component } from "@odoo/owl";
import { Dialog } from "@web/core/dialog/dialog";
import { _t } from "@web/core/l10n/translation";
import { IconPhone } from "../preview/phone";

export class IconStudioPreviewDialog extends Component {
    static template = "icon_home_builder.PreviewDialog";
    static components = { Dialog, IconPhone };
    static props = {
        /** The resolved payload's sections: exactly what the app is served. */
        sections: { type: Array },
        /** The section outlined on arrival, if any. */
        selectedId: { type: [Number, { value: null }], optional: true },
        renewed: { type: Boolean, optional: true },
        notes: { type: Object, optional: true },
        /** The app header that is on for this page, or null. */
        header: { type: [Object, { value: null }], optional: true },
        /** Called with a section id when one is clicked. */
        onSelect: { type: Function, optional: true },
        /** Injected by the dialog service. */
        close: { type: Function },
    };

    get title() {
        return _t("Your draft on a phone");
    }

    pick(id) {
        this.props.onSelect?.(id);
        this.props.close();
    }
}
