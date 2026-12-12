/**
 * One section, drawn at phone scale.
 *
 * Presentational only: it takes a plain object of settings and draws it. It
 * does not know whether those settings came from a form being typed into or
 * from a database read, which is what lets the section form and the studio
 * share one renderer instead of keeping two in step by hand.
 *
 * It promises a faithful impression of layout, colour and spacing, not a
 * pixel-exact copy of Flutter: fonts, images and real product data belong to
 * the app.
 */
import { Component } from "@odoo/owl";
import * as rules from "./section_rules";

export class IconSectionSketch extends Component {
    static template = "icon_home_builder.SectionSketch";
    static props = {
        /** Plain object of section settings. */
        data: Object,
        /** Draw the heading row. The studio turns this off for nothing. */
        slim: { type: Boolean, optional: true },
    };

    get family() {
        return rules.family(this.props.data);
    }
    get sectionStyle() {
        return rules.sectionStyle(this.props.data);
    }
    get columns() {
        return rules.columns(this.props.data);
    }
    get tiles() {
        return rules.tiles(this.props.data);
    }
    get aspectRatio() {
        return rules.aspectRatio(this.props.data);
    }
    get headerVisible() {
        return rules.headerVisible(this.props.data);
    }
    get viewAllVisible() {
        return rules.viewAllVisible(this.props.data);
    }
    get viewAllLabel() {
        return rules.viewAllLabel(this.props.data);
    }
}
