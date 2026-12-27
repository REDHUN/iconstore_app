/**
 * The app header on a phone, on its own form.
 *
 * It follows the form as it is typed in, before anything is saved, so a header
 * can be judged before it is switched on. Below it are the sections of the real
 * page: a header is only right or wrong next to what stands under it.
 */
import { Component, onWillStart, useEffect, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { isBinarySize } from "@web/core/utils/binary";
import { useService } from "@web/core/utils/hooks";
import { imageUrl } from "@web/core/utils/urls";
import { fileTypeMagicWordMap } from "@web/views/fields/image/image_field";
import { standardWidgetProps } from "@web/views/widgets/standard_widget_props";
import { IconPhone } from "../preview/phone";

const LAYOUT_OF_PAGE = { new: "store_home", renewed: "store_home_renewed" };

export class IconHeaderPreview extends Component {
    static template = "icon_home_builder.HeaderPreview";
    static components = { IconPhone };
    static props = { ...standardWidgetProps };

    setup() {
        this.orm = useService("orm");
        this.state = useState({ sections: [] });
        onWillStart(() => this.load(this.page));
        useEffect(
            (page) => {
                if (page !== this.loaded) {
                    this.load(page);
                }
            },
            () => [this.page]
        );
    }

    get data() {
        return this.props.record.data;
    }

    /** A header for both pages is drawn on the first one customers see. */
    get page() {
        return this.data.show_on === "renewed" ? "renewed" : "new";
    }

    async load(page) {
        this.loaded = page;
        let sections = [];
        try {
            const [id] = await this.orm.search(
                "icon.home.layout", [["layout_key", "=", LAYOUT_OF_PAGE[page]]], { limit: 1 });
            if (id) {
                sections = (await this.orm.silent.call(
                    "icon.home.layout", "get_preview_payload", [[id]])).sections;
            }
        } catch {
            // The header is what this is about, and it can be drawn without the page.
        }
        if (page === this.loaded) {
            this.state.sections = sections;
        }
    }

    get image() {
        const { image } = this.data;
        const { resId } = this.props.record;
        if (!image) {
            return null;
        }
        if (isBinarySize(image)) {
            // Saved: the form was only told how large it is.
            return imageUrl("icon.home.header", resId, "image", { unique: this.data.image_key });
        }
        return `data:image/${fileTypeMagicWordMap[image[0]] || "png"};base64,${image}`;
    }

    get look() {
        const { style, top_color, bottom_color, text_color, selected_text_color, icon_color, highlight_color,
            animation, play_animation } = this.data;
        return {
            style,
            top_color,
            bottom_color,
            text_color,
            selected_text_color,
            icon_color,
            highlight_color,
            image: this.image,
            animation: Boolean(animation && play_animation),
        };
    }
}

registry.category("view_widgets").add("icon_header_preview", {
    component: IconHeaderPreview,
    fieldDependencies: [{ name: "image_key", type: "char" }],
});
