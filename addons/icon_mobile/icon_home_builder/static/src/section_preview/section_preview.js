/**
 * Live phone preview of one home-page section, on the section form itself.
 *
 * The form asks for twenty-odd settings -- corner rounding, image shape, card
 * style, two background colours -- and none of them mean anything until you see
 * the result. Until this existed, the only way to look was to publish and open
 * the app.
 *
 * It is a `view_widgets` component rather than a server-rendered image because
 * such a component is handed the form's live record, whose `data` is reactive:
 * typing a colour re-renders this immediately, against unsaved values, with no
 * round trip and nothing written to the database.
 *
 * The drawing and the rules both live elsewhere (section_sketch, section_rules)
 * so that the studio shows exactly the same thing.
 */
import { Component } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { IconSectionSketch } from "./section_sketch";
import * as rules from "./section_rules";
import { PREVIEW_FIELDS } from "./section_rules";

export class IconSectionPreview extends Component {
    static template = "icon_home_builder.SectionPreview";
    static components = { IconSectionSketch };
    static props = { "*": true };

    /**
     * The caption. On the form it is needed: a phone floating beside a form
     * has to say what it is and that nothing is being saved. In the dialog
     * the title bar says both, so the dialog turns it off.
     */
    showHead = true;

    get data() {
        return this.props.record.data;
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
 * The preview reads fields the form may not otherwise load, because they are
 * hidden for the chosen section type. Declaring them here is what guarantees
 * the record carries them.
 *
 * `item_ids` and `product_tmpl_ids` are deliberately not in PREVIEW_FIELDS:
 * they are x2many and are already on the form, and asking for them as a
 * dependency would make the form fetch two extra relations on every open.
 */
registry.category("view_widgets").add("icon_section_preview", {
    component: IconSectionPreview,
    fieldDependencies: PREVIEW_FIELDS,
});
