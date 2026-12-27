/**
 * A colour of the app header that may be left to the app.
 *
 * The ordinary colour field cannot be emptied, and shows an empty one as black.
 * Here empty is the usual choice: the box shows the app's own colour for the
 * header's style, and one press goes back to it.
 */
import { Component } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { standardFieldProps } from "@web/views/fields/standard_field_props";
import { COLOR, OWN_HEADER_COLORS } from "../preview/phone";

export class IconOwnColorField extends Component {
    static template = "icon_home_builder.OwnColorField";
    static props = {
        ...standardFieldProps,
        part: { type: String },
        /** A colour field this one is the same as until it has a colour of its own. */
        follows: { type: String, optional: true },
    };

    get chosen() {
        return this.props.record.data[this.props.name] || "";
    }

    get followed() {
        const other = this.props.follows && this.props.record.data[this.props.follows];
        return COLOR.test(other || "") ? other : "";
    }

    get shown() {
        const own = OWN_HEADER_COLORS[this.props.record.data.style] || OWN_HEADER_COLORS.light;
        return COLOR.test(this.chosen) ? this.chosen : this.followed || own[this.props.part];
    }

    choose(value) {
        this.props.record.update({ [this.props.name]: value });
    }
}

registry.category("fields").add("icon_own_color", {
    component: IconOwnColorField,
    supportedTypes: ["char"],
    extractProps: ({ options }) => ({ part: options.part, follows: options.follows }),
});
