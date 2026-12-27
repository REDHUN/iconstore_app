/**
 * One of the four colours of the app's theme.
 *
 * The box and the code beside it, because a shop often has its colour as a code
 * from whoever drew its logo; and one press back to the app's own.
 */
import { Component } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { standardFieldProps } from "@web/views/fields/standard_field_props";
import { COLOR } from "../preview/phone";
import { OWN_THEME } from "./theme_colors";

export class IconThemeColorField extends Component {
    static template = "icon_home_builder.ThemeColorField";
    static props = { ...standardFieldProps };

    get own() {
        return OWN_THEME[this.props.name];
    }

    get value() {
        return this.props.record.data[this.props.name] || "";
    }

    get shown() {
        return COLOR.test(this.value) ? this.value : this.own;
    }

    choose(value) {
        this.props.record.update({ [this.props.name]: value.toUpperCase() });
    }

    /** "1a3263" and " #1A3263 " are what people paste. Anything else is put back. */
    type(ev) {
        const code = `#${ev.target.value.trim().replace(/^#/, "")}`;
        if (COLOR.test(code)) {
            this.choose(code);
        }
        ev.target.value = this.value;
    }
}

registry.category("fields").add("icon_theme_color", {
    component: IconThemeColorField,
    supportedTypes: ["char"],
});
