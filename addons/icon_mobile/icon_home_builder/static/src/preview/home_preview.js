/** @odoo-module **/
/**
 * One layout on a phone, full screen, reached from the layout form.
 *
 * It only looks. It had its own Publish button, which sent a page live from the
 * one screen that says nothing about what is missing from it; publishing now
 * happens where the problems are listed.
 */
import { Component, onWillStart, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardActionServiceProps } from "@web/webclient/actions/action_service";
import { _t } from "@web/core/l10n/translation";
import { IconPhone } from "./phone";
import { isRenewedPage } from "../section_preview/section_rules";

export class IconHomePreview extends Component {
    static template = "icon_home_builder.Preview";
    static components = { IconPhone };
    static props = { ...standardActionServiceProps };

    setup() {
        this.orm = useService("orm");
        this.action = useService("action");
        this.layoutId = this.props.action?.params?.layout_id || this.props.action?.context?.active_id;

        this.state = useState({ loading: true, error: null, payload: null, header: null });

        onWillStart(() => this.loadPreview());
    }

    get sectionCount() {
        return this.state.payload.sections.length;
    }

    get isRenewed() {
        return isRenewedPage(this.state.payload);
    }

    async loadPreview() {
        this.state.loading = true;
        this.state.error = null;
        try {
            if (!this.layoutId) {
                const found = await this.orm.search("icon.home.layout", [], { limit: 1 });
                this.layoutId = found[0];
            }
            if (!this.layoutId) {
                throw new Error(_t("No home page layout found."));
            }
            this.state.payload = await this.orm.call(
                "icon.home.layout",
                "get_preview_payload",
                [[this.layoutId]]
            );
            this.state.header = (await this.orm.call(
                "icon.home.layout", "get_app_header", [[this.layoutId]])).look;
        } catch (err) {
            this.state.error = err.data?.message || err.message || String(err);
        } finally {
            this.state.loading = false;
        }
    }

    openStudio() {
        this.action.doAction({
            type: "ir.actions.client",
            tag: "icon_home_builder.studio",
            name: _t("Home Page Studio"),
            params: { layout_id: this.layoutId },
        });
    }
}

registry.category("actions").add("icon_home_builder.preview", IconHomePreview);
