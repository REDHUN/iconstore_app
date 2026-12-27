/**
 * The two questions the studio asks: which kind of section to add, and whether
 * to send the page to customers.
 */
import { Component, useState } from "@odoo/owl";
import { Dialog } from "@web/core/dialog/dialog";
import { useAutofocus } from "@web/core/utils/hooks";
import { IconSectionSketch } from "../section_preview/section_sketch";
import * as rules from "../section_preview/section_rules";

/**
 * Adding a section, as a gallery.
 *
 * It was a list of names. "Editorial Featured Collection" and "Mixed Category
 * Grid" mean something to whoever wrote them and nothing to somebody building
 * a page, who found out what a kind was by adding it, looking, and deleting it
 * again. Each one now shows its shape and says what it is for, in the words the
 * shop keeps under App Management > Kinds of Section.
 */
export class IconAddSectionDialog extends Component {
    static template = "icon_home_builder.AddSectionDialog";
    static components = { Dialog, IconSectionSketch };
    static props = {
        /** `{value, label, description, defaults}` for every kind on offer. */
        kinds: { type: Array },
        onPick: { type: Function },
        close: { type: Function },
    };

    setup() {
        this.state = useState({ query: "" });
        useAutofocus({ refName: "search" });
    }

    get groups() {
        const words = this.state.query.trim().toLowerCase();
        const kinds = this.props.kinds.filter((kind) =>
            `${kind.label} ${kind.description}`.toLowerCase().includes(words));
        return rules.KIND_GROUPS
            .map((group) => ({
                ...group,
                kinds: kinds.filter((kind) => rules.kindLook(kind.value).group === group.key),
            }))
            .filter((group) => group.kinds.length);
    }

    /** What the sketch draws: a section of this kind as it would start out. */
    sample(kind) {
        return {
            active: true,
            title: "",
            product_limit: 6,
            column_count: 2,
            divider_height: 24,
            ...kind.defaults,
            section_type: kind.value,
            show_header: false,
        };
    }

    pick(kind) {
        this.props.onPick(kind.value);
        this.props.close();
    }
}

/**
 * Sending the page to customers.
 *
 * Publishing is the one button here that people outside the building notice,
 * so it says what they will get -- and names whatever would be missing, which
 * was only ever a word on a row further down the list.
 */
export class IconPublishDialog extends Component {
    static template = "icon_home_builder.PublishDialog";
    static components = { Dialog };
    static props = {
        layoutName: { type: String },
        /** How many sections customers will see. */
        showing: { type: Number },
        /** `{id, name, reason}` for each section that is on but will not show. */
        missing: { type: Array },
        onConfirm: { type: Function },
        onOpen: { type: Function },
        close: { type: Function },
    };

    confirm() {
        this.props.onConfirm();
        this.props.close();
    }
    open(row) {
        this.props.onOpen(row.id);
        this.props.close();
    }
}
