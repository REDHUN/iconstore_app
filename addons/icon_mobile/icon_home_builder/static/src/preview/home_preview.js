/** @odoo-module **/
import { Component, onWillStart, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardActionServiceProps } from "@web/webclient/actions/action_service";
import { _t } from "@web/core/l10n/translation";

export class IconHomePreview extends Component {
    static template = "icon_home_builder.Preview";
    static props = { ...standardActionServiceProps };

    setup() {
        this.orm = useService("orm");
        this.action = useService("action");
        this.notification = useService("notification");
        this.layoutId = this.props.action?.params?.layout_id || this.props.action?.context?.active_id;

        this.state = useState({
            loading: true,
            error: null,
            payload: null,
            publishing: false,
        });

        onWillStart(() => this.loadPreview());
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
        } catch (err) {
            this.state.error = err.message || String(err);
        } finally {
            this.state.loading = false;
        }
    }

    async publishLayout() {
        if (!this.layoutId || this.state.publishing) return;
        this.state.publishing = true;
        try {
            await this.orm.call("icon.home.layout", "action_publish", [[this.layoutId]]);
            this.notification.add(_t("Home page layout published successfully."), { type: "success" });
            await this.loadPreview();
        } catch (err) {
            this.notification.add(err.message || _t("Failed to publish layout."), { type: "danger" });
        } finally {
            this.state.publishing = false;
        }
    }

    openEditor() {
        if (!this.layoutId) return;
        this.action.doAction({
            type: "ir.actions.act_window",
            res_model: "icon.home.layout",
            res_id: this.layoutId,
            views: [[false, "form"]],
        });
    }

    /**
     * The saving the app prints on a card, or 0 for none.
     *
     * `new_price` is the list price and `price` is what the customer pays, so
     * a saving exists only when the former is the larger. Rounded the way the
     * app rounds it, with `IconBadge.accent('X% off')`.
     */
    discountPercent(product) {
        const was = Number(product.new_price || 0);
        const now = Number(product.price || 0);
        if (!was || was <= now) {
            return 0;
        }
        return Math.round(((was - now) / was) * 100);
    }

    formatPrice(val) {
        if (val === null || val === undefined) return "";
        return "₹" + Number(val).toLocaleString("en-IN");
    }
}

registry.category("actions").add("icon_home_builder.preview", IconHomePreview);
