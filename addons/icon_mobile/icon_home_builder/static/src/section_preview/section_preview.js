/**
 * Live phone preview of one home-page section, on the section form itself.
 *
 * The form asks for twenty-odd settings -- corner rounding, image shape, card
 * style, two background colours -- and none of them mean anything until you see
 * the result.
 *
 * It is a `view_widgets` component because such a component is handed the
 * form's live record, whose `data` is reactive: choosing a colour re-renders
 * this immediately, against unsaved values, with nothing written anywhere.
 *
 * Inside the studio it draws nothing, because the studio has the whole page on
 * a phone beside the form. There it does the other half of the job: it hands
 * the studio every change as it is made, so that phone follows the form too.
 */
import { Component, useEffect, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { useBus, useService } from "@web/core/utils/hooks";
import { IconAppSection } from "../preview/app_section";
import { IconSectionSketch } from "./section_sketch";
import * as rules from "./section_rules";
import { PREVIEW_FIELDS } from "./section_rules";

/**
 * One section in a small phone: the real thing when the server can resolve it,
 * a sketch when it cannot.
 *
 * It used to be always the sketch, grey boxes standing in for the shop's own
 * phones and pictures. The sketch stays for the cases that need it: a section
 * nobody has saved yet, and one with nothing in it.
 */
export class IconSectionPhone extends Component {
    static template = "icon_home_builder.SectionPhone";
    static components = { IconAppSection, IconSectionSketch };
    static props = {
        /** The section's settings: a live `record.data`, or a plain read. */
        data: { type: Object },
        /** The saved section, if it has been saved. */
        resId: { type: [Number, Boolean, { value: null }], optional: true },
        /** Changes when there is something new to fetch. */
        version: { optional: true },
    };

    setup() {
        this.orm = useService("orm");
        this.state = useState({ resolved: null });
        useEffect(
            () => {
                this.load();
            },
            () => [this.props.resId, this.props.version]
        );
    }

    async load() {
        const id = this.props.resId;
        if (!id) {
            this.state.resolved = null;
            return;
        }
        try {
            const resolved = await this.orm.silent.call(
                "icon.home.section", "get_preview_section", [[id]]);
            if (id === this.props.resId) {
                this.state.resolved = resolved || null;
            }
        } catch {
            // The sketch says as much as can be said, and the form still works.
            this.state.resolved = null;
        }
    }

    /** The real section wearing the form's present values, or null. */
    get drawn() {
        const { resolved } = this.state;
        if (!resolved || resolved.type !== this.props.data.section_type) {
            return null;
        }
        return rules.withDraft(resolved, this.props.data);
    }
}

export class IconSectionPreview extends Component {
    static template = "icon_home_builder.SectionPreview";
    static components = { IconSectionPhone };
    static props = { "*": true };

    /**
     * The caption. On the form it is needed: a phone beside a form has to say
     * what it is. In the dialog the title bar says it, so that turns it off.
     */
    showHead = true;

    setup() {
        const studio = this.env.iconStudio;
        this.inStudio = Boolean(studio);
        if (studio) {
            useEffect(
                () => {
                    studio.report(this.props.record, rules.plainData(this.data));
                },
                () => [this.draftKey]
            );
            // Words still being typed are not in the record yet. Without this
            // the studio would call a half-typed heading saved.
            useBus(this.props.record.model.bus, "FIELD_IS_DIRTY", (ev) =>
                studio.typing(Boolean(ev.detail)));
        }
    }

    /** Everything the studio follows, as one string that changes when it does. */
    get draftKey() {
        const { record } = this.props;
        return JSON.stringify([record.resId, record.dirty, rules.plainData(record.data)]);
    }

    get data() {
        return this.props.record.data;
    }
    get resId() {
        return this.props.record.resId;
    }
    /** A save settles the record, and that is when the server knows more. */
    get version() {
        return this.props.record.dirty ? undefined : JSON.stringify(rules.plainData(this.data));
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
