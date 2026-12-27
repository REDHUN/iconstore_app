/**
 * The home page in the colours of a theme, on the theme's own form.
 *
 * It follows the form as a colour is chosen, before anything is saved, and
 * draws the real page: a theme is only right or wrong on the shop's own
 * products and pictures. The header is left out, because it has colours of its
 * own and would hide the ones that are chosen here.
 */
import { Component, onWillStart, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardWidgetProps } from "@web/views/widgets/standard_widget_props";
import { IconPhone } from "../preview/phone";
import { OWN_THEME, appColors } from "./theme_colors";

export class IconThemePreview extends Component {
    static template = "icon_home_builder.ThemePreview";
    static components = { IconPhone };
    static props = { ...standardWidgetProps };

    setup() {
        this.orm = useService("orm");
        this.state = useState({ sections: [] });
        onWillStart(() => this.load());
    }

    async load() {
        try {
            const [id] = await this.orm.search(
                "icon.home.layout", [["layout_key", "=", "store_home"]], { limit: 1 });
            if (id) {
                this.state.sections = (await this.orm.silent.call(
                    "icon.home.layout", "get_preview_payload", [[id]])).sections;
            }
        } catch {
            // The top of the app and its button can be drawn without the page.
        }
    }

    get colors() {
        const { data } = this.props.record;
        return appColors(Object.fromEntries(Object.keys(OWN_THEME).map((field) => [field, data[field]])));
    }
}

registry.category("view_widgets").add("icon_theme_preview", { component: IconThemePreview });
