/**
 * Home Page Studio: the whole home page in one screen.
 *
 * Two columns, each scrolling by itself inside a screen that never scrolls:
 *
 *   left     the sections in the order customers meet them; drag to reorder,
 *            click to select, toggle the eye to hide, add and remove
 *   right    the settings of the selected section
 *
 * The phone is not one of them. It lives behind the eye in the header, in a
 * dialog -- see `preview_dialog.js` for why.
 *
 * The right pane is the module's own section form, embedded through the `View`
 * component rather than rebuilt. That is the important decision here: every
 * field, its help text, its conditional visibility and its validation already
 * exist on that form, and a hand-built settings panel would be a second copy
 * of all of it, wrong the first time somebody adds a field. Embedding also
 * means Save and Discard behave exactly as they do anywhere else in Odoo.
 *
 * The centre pane draws the resolved payload -- the very data the app is
 * served, with real images, product names and prices -- through the same
 * template the full-screen preview uses. It shows only what a customer would
 * see: a section that is switched off, or that the app would skip, is absent
 * here too, and the left pane explains why.
 */
import { Component, onWillStart, useState } from "@odoo/owl";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardActionServiceProps } from "@web/webclient/actions/action_service";
import { _t } from "@web/core/l10n/translation";
import { View } from "@web/views/view";
import { ConfirmationDialog } from "@web/core/confirmation_dialog/confirmation_dialog";
import { IconStudioPreviewDialog } from "./preview_dialog";
import * as rules from "../section_preview/section_rules";
import { STUDIO_FIELD_NAMES } from "../section_preview/section_rules";

export class IconHomeStudio extends Component {
    static template = "icon_home_builder.Studio";
    static components = { View };
    static props = { ...standardActionServiceProps };

    setup() {
        this.orm = useService("orm");
        this.action = useService("action");
        this.dialog = useService("dialog");
        this.notification = useService("notification");

        this.state = useState({
            loading: true,
            error: null,
            /** Every layout, for the picker. */
            layouts: [],
            layoutId: this.props.action?.params?.layout_id
                || this.props.action?.context?.active_id
                || null,
            layout: null,
            /** Plain dicts, in display order. */
            sections: [],
            /**
             * The resolved payload: the very data the app would be served,
             * with real images, product names and prices. Only active
             * sections are in it, because that is all the app ever gets.
             */
            payload: null,
            previewError: null,
            previewSectionId: null,
            selectedId: null,
            /** The section being dragged, while a drag is in flight. */
            draggingId: null,
            busy: false,
            /** Section types available when adding. */
            sectionTypes: [],
            adding: false,
            pane: "page",
            query: "",
            /** Which rows the list shows: all, live, hidden or issues. */
            filter: "all",
            /** The row whose "..." menu is open, if any. */
            menuId: null,
            /** Filter for the "Add a section" menu, which lists 17 types. */
            addQuery: "",
        });

        onWillStart(async () => {
            await this.loadTypes();
            await this.load();
        });
    }

    // ------------------------------------------------------------------
    // loading
    // ------------------------------------------------------------------
    async loadTypes() {
        const fields = await this.orm.call("icon.home.section", "fields_get",
            [["section_type"], ["selection"]]);
        this.state.sectionTypes = (fields.section_type?.selection || [])
            .map(([value, label]) => ({ value, label }));
    }

    async load({ keepSelection = true } = {}) {
        this.state.loading = true;
        this.state.error = null;
        try {
            this.state.layouts = await this.orm.searchRead(
                "icon.home.layout", [], ["name", "state", "has_unpublished_changes"], { order: "name" });
            if (!this.state.layoutId && this.state.layouts.length) {
                this.state.layoutId = this.state.layouts[0].id;
            }
            if (!this.state.layoutId) {
                this.state.sections = [];
                this.state.layout = null;
                return;
            }
            const [layout] = await this.orm.read("icon.home.layout", [this.state.layoutId],
                ["name", "state", "version", "has_unpublished_changes", "published_date",
                 "active_version_id"]);
            this.state.layout = layout;
            // active_test off: a hidden section must still be listed, or there
            // is no way to turn it back on.
            this.state.sections = await this.orm.searchRead(
                "icon.home.section",
                [["layout_id", "=", this.state.layoutId]],
                STUDIO_FIELD_NAMES,
                { order: "sequence, id", context: { active_test: false } }
            );
            // The same call the full-screen preview makes, so the studio and
            // that screen can never show different things.
            await this.loadPreview();
            const stillThere = this.state.sections.some((s) => s.id === this.state.selectedId);
            if (!keepSelection || !stillThere) {
                this.state.selectedId = this.state.sections.length ? this.state.sections[0].id : null;
            }
        } catch (error) {
            this.state.error = error?.data?.message || error?.message || _t("The studio could not be loaded.");
        } finally {
            this.state.loading = false;
        }
    }

    // ------------------------------------------------------------------
    // selection
    // ------------------------------------------------------------------
    get visibleRows() {
        const query = this.state.query.trim().toLowerCase();
        return this.state.sections.filter((section) => {
            if (!this.matchesFilter(section)) {
                return false;
            }
            return [this.sectionLabel(section), this.typeLabel(section)].some((label) =>
                label.toLowerCase().includes(query));
        });
    }

    /**
     * The four questions this list is asked, as a filter each.
     *
     * "Issues" is the one that earns its place: with seventeen rows, the one
     * section that will not draw is invisible in the scroll, and it is always
     * the row somebody is looking for.
     */
    matchesFilter(section) {
        switch (this.state.filter) {
            case "live":
                return Boolean(section.active);
            case "hidden":
                return !section.active;
            case "issues":
                return Boolean(section.active) && this.isSkipped(section);
            default:
                return true;
        }
    }

    /** The counts on the filter chips, worked out once per render. */
    get filterChips() {
        const sections = this.state.sections;
        return [
            { key: "all", label: _t("All"), count: sections.length },
            { key: "live", label: _t("Live"), count: sections.filter((s) => s.active).length },
            { key: "hidden", label: _t("Hidden"), count: sections.filter((s) => !s.active).length },
            {
                key: "issues",
                label: _t("Issues"),
                count: sections.filter((s) => s.active && this.isSkipped(s)).length,
            },
        ];
    }

    setFilter(key) {
        this.state.filter = key;
    }

    /** Section types matching what has been typed in the Add menu. */
    get addChoices() {
        const query = this.state.addQuery.trim().toLowerCase();
        if (!query) {
            return this.state.sectionTypes;
        }
        return this.state.sectionTypes.filter((type) =>
            `${type.label} ${type.value}`.toLowerCase().includes(query));
    }

    /**
     * How many sections a customer actually gets, out of how many exist.
     *
     * The gap between the two numbers is the question this screen is asked
     * most often -- "I added it, where is it?" -- so the header answers it
     * before anybody has to go looking row by row.
     */
    get liveCount() {
        return this.state.sections.filter((section) => section.active).length;
    }

    /** The one-line summary in the header: what is switched on, out of all. */
    get tally() {
        return _t("%(live)s of %(total)s sections live", {
            live: this.liveCount,
            total: this.state.sections.length,
        });
    }

    /** How many edits are waiting to be published, as far as we can tell. */
    get hasDraftChanges() {
        return Boolean(this.state.layout?.has_unpublished_changes);
    }

    /** Discard is only offered when there is a published version to go back to. */
    get canDiscard() {
        return this.hasDraftChanges && Boolean(this.state.layout?.active_version_id);
    }

    get canPublish() {
        return Boolean(this.state.layout && !this.state.loading && !this.state.busy &&
            !this.state.error && (!this.state.layout.active_version_id || this.hasDraftChanges));
    }

    get selected() {
        return this.state.sections.find((s) => s.id === this.state.selectedId) || null;
    }

    select(section) {
        this.state.selectedId = section.id;
        this.state.menuId = null;
        this.state.pane = "settings";
    }

    /**
     * Props for the embedded section form.
     *
     * Rebuilt whenever the selection changes, and keyed on the section id in
     * the template, so switching sections mounts a fresh form rather than
     * trying to move one record out from under a live controller.
     *
     * The control panel is hidden because the studio has its own header; the
     * form's own Save and Discard still appear, which is what people expect.
     */
    get formProps() {
        return {
            type: "form",
            resModel: "icon.home.section",
            resId: this.state.selectedId,
            // The control panel stays on, and this is not cosmetic: since
            // Odoo 17 the record's Save and Discard live in it, so switching
            // it off left the form with no way to commit an edit at all. The
            // stylesheet strips it back to that one indicator -- no
            // breadcrumb, no pager, no cog -- because the studio header is
            // already this screen's control panel.
            display: { controlPanel: true },
            // Tells the form it is embedded here, so it can leave out the
            // things the studio already provides: the layout picker, the
            // position number, the duplicate button. The same form opened on
            // its own still shows all of them.
            context: { icon_studio: true },
            // A save may change the heading, a colour or the visibility, all
            // of which the left and centre panes draw: reload so they agree.
            onSave: () => this.load(),
            onDiscard: () => this.load(),
        };
    }

    // ------------------------------------------------------------------
    // reordering
    //
    // Save the complete order in one transaction when the order changes.
    // ------------------------------------------------------------------
    onDragStart(section, ev) {
        this.state.draggingId = section.id;
        ev.dataTransfer.effectAllowed = "move";
        // Firefox will not start a drag without data on the transfer.
        ev.dataTransfer.setData("text/plain", String(section.id));
    }

    onDragOver(section, ev) {
        ev.preventDefault();
        const dragging = this.state.draggingId;
        if (!dragging || dragging === section.id) {
            return;
        }
        const list = this.state.sections;
        const from = list.findIndex((s) => s.id === dragging);
        const to = list.findIndex((s) => s.id === section.id);
        if (from === -1 || to === -1) {
            return;
        }
        // Reorder locally as the pointer moves, so the list follows the
        // cursor; the database is written once, on drop.
        const [moved] = list.splice(from, 1);
        list.splice(to, 0, moved);
    }

    /**
     * A drag that ends without a drop -- Escape, or released off the list.
     *
     * The rows follow the pointer as it moves, so abandoning a drag used to
     * leave the list in an order that was never saved and that the next reload
     * would quietly undo. `drop` fires before `dragend` and clears the flag, so
     * reaching here with it still set means nothing was dropped.
     */
    onDragEnd() {
        if (this.state.draggingId) {
            this.state.draggingId = null;
            this.load();
        }
    }

    async onDrop() {
        const dragging = this.state.draggingId;
        this.state.draggingId = null;
        if (!dragging || this.state.busy) {
            return;
        }
        await this.saveOrder();
    }

    async moveSection(section, offset) {
        this.closeRowMenu();
        const rows = this.state.sections;
        const from = rows.findIndex((row) => row.id === section.id);
        const to = from + offset;
        if (this.state.busy || from < 0 || to < 0 || to >= rows.length) return;
        rows.splice(to, 0, ...rows.splice(from, 1));
        await this.saveOrder();
    }

    async saveOrder() {
        const rows = this.state.sections;
        const previous = [...rows].sort((a, b) => a.sequence - b.sequence || a.id - b.id);
        if (rows.every((row, i) => row.id === previous[i].id)) return;
        this.state.busy = true;
        try {
            await this.orm.call("icon.home.layout", "reorder_sections", [
                [this.state.layoutId], previous.map((row) => row.id), rows.map((row) => row.id),
            ]);
            await this.load();
        } catch (error) {
            this.notification.add(error?.data?.message || _t("The new order could not be saved."),
                { type: "danger" });
            await this.load();
        } finally {
            this.state.busy = false;
        }
    }

    // ------------------------------------------------------------------
    // section actions
    // ------------------------------------------------------------------
    async toggleVisible(section, ev) {
        // The row underneath is a selector; the eye is not.
        ev.stopPropagation();
        if (this.state.busy) {
            return;
        }
        this.state.busy = true;
        try {
            await this.orm.write("icon.home.section", [section.id], { active: !section.active });
            await this.load();
        } catch (error) {
            this.notification.add(error?.data?.message || _t("That could not be changed."),
                { type: "danger" });
        } finally {
            this.state.busy = false;
        }
    }

    /**
     * A name no section in this layout is using yet.
     *
     * The model refuses two sections with the same name and type in one
     * layout, so naming a new section after its type -- the obvious default --
     * fails the second time anybody adds that type. The failure arrived as a
     * red toast from a menu that then closed, with nothing added and no way
     * forward: the single worst moment in the screen. Numbering the copy is
     * what every other builder does, and it needs no decision from the user.
     */
    uniqueName(label) {
        const taken = new Set(this.state.sections.map((s) => (s.name || "").trim()));
        if (!taken.has(label)) {
            return label;
        }
        let n = 2;
        while (taken.has(`${label} ${n}`)) {
            n += 1;
        }
        return `${label} ${n}`;
    }

    async addSection(type) {
        this.state.adding = false;
        if (this.state.busy || !this.state.layoutId) {
            return;
        }
        this.state.busy = true;
        try {
            const label = this.state.sectionTypes.find((t) => t.value === type)?.label || type;
            const last = this.state.sections[this.state.sections.length - 1];
            const id = await this.orm.create("icon.home.section", [{
                layout_id: this.state.layoutId,
                section_type: type,
                name: this.uniqueName(label),
                // Added at the bottom: a new section appearing in the middle
                // of the page would be a surprise.
                sequence: (last?.sequence || 0) + 10,
            }]);
            await this.load({ keepSelection: false });
            this.state.query = "";
            this.state.selectedId = Array.isArray(id) ? id[0] : id;
            this.state.filter = "all";
            this.state.pane = "settings";
        } catch (error) {
            this.notification.add(error?.data?.message || _t("The section could not be added."),
                { type: "danger" });
        } finally {
            this.state.busy = false;
        }
    }

    async duplicateSection(section, ev) {
        ev.stopPropagation();
        if (this.state.busy) {
            return;
        }
        this.state.busy = true;
        try {
            await this.orm.call("icon.home.section", "action_duplicate_section", [[section.id]]);
            await this.load();
        } catch (error) {
            this.notification.add(error?.data?.message || _t("The section could not be copied."),
                { type: "danger" });
        } finally {
            this.state.busy = false;
        }
    }

    /**
     * Deleting is the only irreversible thing in this screen, so it asks --
     * and says what will be lost, not just "are you sure".
     */
    deleteSection(section, ev) {
        ev.stopPropagation();
        this.dialog.add(ConfirmationDialog, {
            title: _t("Delete this section?"),
            body: _t(
                'Delete “%s” and everything in it? This cannot be undone. To take it off the page and keep it, switch it off with the eye instead.',
                section.name || section.title || _t("this section")
            ),
            confirmLabel: _t("Delete"),
            cancelLabel: _t("Keep it"),
            confirm: async () => {
                try {
                    await this.orm.unlink("icon.home.section", [section.id]);
                    await this.load({ keepSelection: false });
                } catch (error) {
                    this.notification.add(error?.data?.message || _t("The section could not be deleted."),
                        { type: "danger" });
                }
            },
        });
    }

    // ------------------------------------------------------------------
    // the row's "..." menu
    //
    // Copy and delete used to be two more icons on every row. At seventeen
    // rows that is thirty-four buttons competing with the names, for two
    // actions used once a week; behind one menu they cost a single glyph.
    // ------------------------------------------------------------------
    toggleRowMenu(section, ev) {
        ev.stopPropagation();
        this.state.menuId = this.state.menuId === section.id ? null : section.id;
    }

    closeRowMenu() {
        this.state.menuId = null;
    }

    // ------------------------------------------------------------------
    // layout actions
    // ------------------------------------------------------------------
    /**
     * Throw the draft away and go back to what customers are seeing.
     *
     * Only offered when there is a published version to return to, because
     * without one "discard" would mean deleting the page. It asks first: it is
     * the only button here that destroys work.
     */
    discardDraft() {
        const versionId = this.state.layout?.active_version_id?.[0];
        if (!versionId || this.state.busy) {
            return;
        }
        this.dialog.add(ConfirmationDialog, {
            title: _t("Discard the unpublished changes?"),
            body: _t(
                "Every edit made since version %s was published will be lost, and the page goes back to exactly what customers see now. The restore is recorded in the version history; the edits are not.",
                this.state.layout.version
            ),
            confirmLabel: _t("Discard changes"),
            cancelLabel: _t("Keep editing"),
            confirm: async () => {
                this.state.busy = true;
                try {
                    await this.orm.call("icon.home.layout.version", "action_restore", [[versionId]]);
                    this.notification.add(_t("The draft is back to the published version."),
                        { type: "success" });
                    await this.load({ keepSelection: false });
                } catch (error) {
                    this.notification.add(
                        error?.data?.message || _t("The changes could not be discarded."),
                        { type: "danger" });
                } finally {
                    this.state.busy = false;
                }
            },
        });
    }
    async onLayoutChange(value) {
        this.state.pane = "page";
        this.state.query = "";
        this.state.filter = "all";
        this.state.layoutId = Number(value) || null;
        this.state.selectedId = null;
        await this.load({ keepSelection: false });
    }

    async publish() {
        if (!this.canPublish) {
            return;
        }
        this.state.busy = true;
        try {
            await this.orm.call("icon.home.layout", "action_publish", [[this.state.layoutId]]);
            this.notification.add(_t("Published. Customers see it within a few minutes."),
                { type: "success" });
            await this.load();
        } catch (error) {
            this.notification.add(error?.data?.message || _t("The layout could not be published."),
                { type: "danger" });
        } finally {
            this.state.busy = false;
        }
    }

    /**
     * Open the draft preview.
     *
     * The payload is handed over as it stands. If it could not be resolved at
     * all the dialog would be an empty phone, which says nothing about why, so
     * that case is reported here instead of being drawn.
     */
    async loadPreview() {
        try {
            this.state.payload = await this.orm.call(
                "icon.home.layout", "get_preview_payload", [[this.state.layoutId]]);
            this.state.previewError = null;
            this.state.previewSectionId = null;
        } catch (error) {
            this.state.payload = null;
            this.state.previewError = error?.data?.message || error?.message ||
                _t("Check the draft content and your connection, then retry.");
            const id = error?.data?.context?.section_id;
            this.state.previewSectionId = this.state.sections.some((row) => row.id === id) ? id : null;
        }
    }

    async openPreview() {
        if (this.state.loading || this.state.busy) return;
        if (!this.state.payload) {
            this.state.busy = true;
            try {
                await this.loadPreview();
            } finally {
                this.state.busy = false;
            }
            if (!this.state.payload) return;
        }
        this.dialog.add(IconStudioPreviewDialog, {
            sections: this.liveSections,
            selectedId: this.state.selectedId,
            onSelect: (id) => this.selectById(id),
        });
    }

    openLayoutForm() {
        this.action.doAction({
            type: "ir.actions.act_window",
            res_model: "icon.home.layout",
            res_id: this.state.layoutId,
            views: [[false, "form"]],
        });
    }

    // ------------------------------------------------------------------
    // drawing helpers
    // ------------------------------------------------------------------
    /**
     * The sections the app would actually draw, in order.
     *
     * This is the payload and nothing else: it already excludes everything
     * switched off, and the serializer drops whatever the app would skip. The
     * phone therefore shows what a customer sees, with no stand-ins for things
     * that are not there.
     */
    get liveSections() {
        return this.state.payload?.sections || [];
    }

    /** Select from the phone, where only the payload's id is to hand. */
    selectById(id) {
        if (this.state.sections.some((s) => s.id === id)) {
            this.state.selectedId = id;
            this.state.menuId = null;
            this.state.pane = "settings";
        }
    }

    /**
     * The resolved payload for one section, or null.
     *
     * Hidden sections are never in the payload, and neither is a section the
     * app would skip, so a missing entry is exactly the case where the sketch
     * should stand in.
     */
    resolved(section) {
        const sections = this.state.payload?.sections || [];
        return sections.find((s) => s.id === section.id) || null;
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

    /** Prices, in the format the app shows them. */
    formatPrice(value) {
        if (value === null || value === undefined) {
            return "";
        }
        return "₹" + Number(value).toLocaleString("en-IN");
    }

    /**
     * Rows the app would skip entirely, so the list can mark them.
     *
     * "In the payload" is not the same claim as "a customer sees it". The
     * serializer keeps an empty budget grid, an empty benefits strip and an
     * announcement with no words -- it has to, because `recently_viewed` and
     * `search_bar` are filled by the phone and would otherwise have to be
     * dropped too -- and the app then draws nothing for them. Treating the
     * payload as proof left this list silently calling those rows healthy while
     * the section form, reading the same rules, warned about them: one screen,
     * two answers.
     */
    isSkipped(section) {
        return this.skippedReasons(section).length > 0;
    }

    /** Only the reasons a customer would see nothing at all. */
    skippedReasons(section) {
        if (!section.active || rules.schedule(section)) {
            return [];
        }
        const reasons = rules.skipped(section);
        if (reasons.length) {
            return reasons;
        }
        if (this.state.payload && !this.resolved(section)) {
            return [_t("Missing from the draft preview. Check the content selected for this section.")];
        }
        return [];
    }

    /** Those, and then the smaller things that would quietly not show. */
    problemsFor(section) {
        if (!section.active) {
            return [_t("Hidden from customers. Use the eye button to show this section.")];
        }
        const when = rules.schedule(section);
        if (when) {
            return [when];
        }
        const hints = rules.problems(section);
        if (hints.length) {
            return hints;
        }
        if (this.state.payload && !this.resolved(section)) {
            return [_t("Missing from the draft preview. Check the content selected for this section.")];
        }
        return [];
    }

    /**
     * A plain note about how this kind of section behaves, or "".
     *
     * Not a fault, so it must not look like one: the two types that fill
     * themselves (recently viewed, recommended) otherwise leave people
     * searching the form for the setting that chooses the products.
     */
    noteFor(section) {
        return rules.personalNote(section);
    }

    /**
     * Two letters standing for the kind of section, for the tile on each row.
     *
     * Taken from the type's own key rather than a hand-written table, so a new
     * section type gets a tile on the day it is added and nobody has to
     * remember this file exists.
     */
    typeInitials(section) {
        const words = String(section.section_type || "?").split("_").filter(Boolean);
        if (words.length >= 2) {
            return (words[0][0] + words[1][0]).toUpperCase();
        }
        return (words[0] || "?").slice(0, 2).toUpperCase();
    }

    /**
     * A colour for that tile, fixed per type.
     *
     * Fixed, not random: the point of the tile is that the same kind of
     * section looks the same everywhere in the list, so a page of carousels
     * reads as a page of carousels at a glance.
     */
    typeTint(section) {
        const key = String(section.section_type || "");
        let hash = 0;
        for (let i = 0; i < key.length; i++) {
            hash = (hash * 31 + key.charCodeAt(i)) % 360;
        }
        return `background-color: hsl(${hash}, 52%, 93%); color: hsl(${hash}, 44%, 32%);`;
    }

    /**
     * How many things this section is going to draw.
     *
     * Each type fills itself from a different field, so the count is the
     * largest of them: a banner carousel counts banners, a brand grid counts
     * brands, and a section that holds nothing says nothing rather than "0".
     */
    itemCount(section) {
        const lists = ["item_ids", "banner_ids", "category_ids", "brand_ids", "product_tmpl_ids"];
        return Math.max(0, ...lists.map((field) => (section[field] || []).length));
    }

    /** The quiet second line of a row: what it is, and how much is in it. */
    metaFor(section) {
        const type = this.typeLabel(section);
        if (["recently_viewed", "recommended_products"].includes(section.section_type)) {
            return _t("%s · per customer", type);
        }
        const count = this.itemCount(section);
        if (section.collection_id) {
            const name = Array.isArray(section.collection_id)
                ? section.collection_id[1] : section.collection_id;
            return `${type} · ${name}`;
        }
        return count ? _t("%(type)s · %(count)s items", { type, count }) : type;
    }

    /**
     * The small word on a row that is not simply on: scheduled, or needs a fix.
     *
     * Only one, and only when it is true: a row covered in labels is a row
     * nobody reads.
     */
    rowTag(section) {
        if (!section.active) {
            return null;
        }
        if (rules.schedule(section)) {
            return { kind: "scheduled", label: _t("Scheduled") };
        }
        if (this.isSkipped(section)) {
            return { kind: "fix", label: _t("Fix") };
        }
        return null;
    }

    typeLabel(section) {
        return this.state.sectionTypes.find((t) => t.value === section.section_type)?.label
            || section.section_type;
    }

    sectionLabel(section) {
        return section.name || section.title || this.typeLabel(section);
    }
}

registry.category("actions").add("icon_home_builder.studio", IconHomeStudio);
