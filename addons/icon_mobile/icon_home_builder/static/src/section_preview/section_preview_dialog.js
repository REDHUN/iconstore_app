/**
 * One section's preview, on demand, in a dialog.
 *
 * The form already carries a live preview pinned to the top right, which is
 * the right place for it while you are typing: change a colour, watch the
 * phone. But it is 300px of a form that is already long, it is only on the
 * form, and in a narrow window it drops to full width and pushes every field
 * down the page.
 *
 * A button is the other half of that. It puts the same phone on a list row,
 * where there is no form to pin anything to, and it gives the phone a frame
 * with room around it rather than a column squeezed against the fields.
 *
 * Both halves draw with `IconSectionSketch` and judge with `section_rules`,
 * so there is one opinion about what the app does, not three.
 *
 * The dialog is handed `record.data` itself, not a copy of it. That object is
 * reactive, so a dialog opened over a half-typed form shows the half-typed
 * values -- which is the point -- and nothing is read from the database or
 * written to it.
 */
import { Component } from "@odoo/owl";
import { Dialog } from "@web/core/dialog/dialog";
import { useService } from "@web/core/utils/hooks";
import { registry } from "@web/core/registry";
import { _t } from "@web/core/l10n/translation";
import { IconSectionSketch } from "./section_sketch";
import * as rules from "./section_rules";
import { PREVIEW_FIELDS, CONTENT_FIELDS } from "./section_rules";

export class IconSectionPreviewDialog extends Component {
    static template = "icon_home_builder.SectionPreviewDialog";
    static components = { Dialog, IconSectionSketch };
    static props = {
        /** The section's settings: a live `record.data`, or a plain read. */
        data: { type: Object },
        /** Injected by the dialog service. */
        close: { type: Function },
    };

    /** The caption belongs to the dialog's own header here. */
    showHead = false;

    get title() {
        const name = this.data.name;
        return name ? _t("Preview: %s", name) : _t("Preview");
    }
    get data() {
        return this.props.data;
    }
    get problems() {
        return rules.problems(this.data);
    }
    get schedule() {
        return rules.schedule(this.data);
    }
    get personalNote() {
        return rules.personalNote(this.data);
    }
}

/**
 * The button that opens it.
 *
 * A `view_widgets` component, so the one implementation serves the form header
 * and a list column: both are handed the same `record`, and `fieldDependencies`
 * is what guarantees the settings the preview reads are loaded in either --
 * a list asks the server only for its own columns, and a sketch drawn from
 * fields that were never read is a sketch of nothing.
 */
export class IconSectionPreviewButton extends Component {
    static template = "icon_home_builder.SectionPreviewButton";
    static props = { "*": true };

    setup() {
        this.dialog = useService("dialog");
    }

    get label() {
        return this.props.label || _t("Preview");
    }

    open() {
        this.dialog.add(IconSectionPreviewDialog, { data: this.props.record.data });
    }
}

registry.category("view_widgets").add("icon_section_preview_button", {
    component: IconSectionPreviewButton,
    // The content relations are dependencies here and not on the in-form
    // panel, and the difference is not an oversight. The form has them on
    // screen already; a list asks the server only for its own columns, and
    // `problems()` counts these to decide whether the app would skip the
    // section. Unread, they count as zero, and every banner and product
    // section on the list would open its preview claiming to be empty.
    fieldDependencies: [...PREVIEW_FIELDS, ...CONTENT_FIELDS],
    // <widget name="icon_section_preview_button" options="{'string': 'Preview'}"/>
    //
    // The wording goes in `options` and not in a `string` attribute because
    // the list view is validated against `list_view.rng`, which allows a
    // widget exactly three attributes: name, options and width. A `string`
    // there does not merely get ignored -- it fails the whole view.
    //
    // It has to be said somewhere on each row, too: the list renderer draws a
    // column header only for fields, so a widget column's heading is blank.
    extractProps: ({ options }) => ({ label: options.string }),
});
