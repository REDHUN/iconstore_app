/**
 * Home Page Studio: the whole home page in one screen.
 *
 * Three columns, each scrolling by itself inside a screen that never scrolls:
 *
 *   left     the sections in the order customers meet them; drag to reorder,
 *            click to select, toggle the eye to hide, add and remove
 *   middle   the settings of the selected section
 *   right    the page on a phone, following the settings as they are changed
 *
 * The phone was once a column, and then lived behind a button because it
 * squeezed the other two. It is back because a preview you have to open tells
 * you about the last change, not this one. It has its own switch for anybody
 * who would rather have the room, and in a window too narrow for three columns
 * the same button opens it as a dialog.
 *
 * The middle column is the module's own section form, embedded through the
 * `View` component rather than rebuilt. That is the important decision here:
 * every field, its help text, its conditional visibility and its validation
 * already exist on that form, and a hand-built settings panel would be a second
 * copy of all of it, wrong the first time somebody adds a field.
 *
 * The phone draws the resolved payload -- the very data the app is served, with
 * real images, product names and prices. It shows only what a customer would
 * see: a section that is switched off, or that the app would skip, is absent
 * there too, and the list explains why.
 *
 * Edits are saved when you move on, not lost. Choosing another row used to
 * throw away whatever had been typed without a word, because it replaces the
 * form underneath; now every way out of a section goes through `saveEdits`.
 */
import { Component, onWillStart, useEffect, useRef, useState, useSubEnv } from "@odoo/owl";
import { browser } from "@web/core/browser/browser";
import { registry } from "@web/core/registry";
import { useService } from "@web/core/utils/hooks";
import { standardActionServiceProps } from "@web/webclient/actions/action_service";
import { _t } from "@web/core/l10n/translation";
import { View } from "@web/views/view";
import { ConfirmationDialog } from "@web/core/confirmation_dialog/confirmation_dialog";
import { useSetupAction } from "@web/search/action_hook";
import { IconPhone } from "../preview/phone";
import { IconStudioPreviewDialog } from "./preview_dialog";
import { IconAddSectionDialog, IconPublishDialog } from "./studio_dialogs";
import * as rules from "../section_preview/section_rules";
import { STUDIO_FIELD_NAMES } from "../section_preview/section_rules";

/** Below this width there is no room for the phone's column. Also in the SCSS. */
const PHONE_COLUMN_FROM = 1040;
/** Remembers, in this browser only, whether the phone column is wanted. */
const PHONE_KEY = "icon_home_builder.studio.phone";
/** Words that reach the phone while they are being typed. */
const LIVE_WORDS = ["name", "title", "subtitle", "view_all_label"];

export class IconHomeStudio extends Component {
    static template = "icon_home_builder.Studio";
    static components = { View, IconPhone };
    static props = { ...standardActionServiceProps };

    setup() {
        this.orm = useService("orm");
        this.action = useService("action");
        this.dialog = useService("dialog");
        this.notification = useService("notification");
        this.root = useRef("root");

        // What the embedded form is given, made once. The form loads itself
        // again when any of these is a new object, and drops unsaved edits.
        //
        // Its Save and Discard live in its control panel and nowhere else. The
        // studio brings its own, in words and not as two small icons, so the
        // panel has nothing left to do here.
        this.formDisplay = { controlPanel: false };
        // Tells the form it is embedded, so it can leave out what the studio
        // already provides: the layout picker, the position number, the copy
        // button. The same form opened on its own still shows all of them.
        this.formContext = { icon_studio: true };
        this.onFormSaved = () => this.load();

        /** The section being edited: the embedded form's own record. */
        this.record = null;
        // How the form underneath reaches this screen. See IconSectionPreview.
        useSubEnv({
            iconStudio: {
                report: (record, data) => this.onDraft(record, data),
                typing: (flag) => (this.state.typing = flag),
            },
        });
        // Leaving by the menu or the browser's Back is a way out as well.
        useSetupAction({ beforeLeave: () => this.saveEdits({ reload: false }) });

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
            /** The app header on this page: `{ line, look, page, also_on }`. Not part of the draft. */
            header: null,
            previewError: null,
            previewSectionId: null,
            selectedId: null,
            /** The section being dragged, while a drag is in flight. */
            draggingId: null,
            busy: false,
            /** Section types available when adding. */
            sectionTypes: [],
            /** What the form says now: `{ id, data }`, saved or not. */
            draft: null,
            /** The form holds changes nobody has saved. */
            dirty: false,
            /** Words are being typed that the form has not taken in yet. */
            typing: false,
            /** Counts up to put a fresh form in place of one that is stale. */
            formVersion: 0,
            phoneOpen: browser.localStorage.getItem(PHONE_KEY) !== "off",
            pane: "page",
            query: "",
            /** Which rows the list shows: all, live, hidden or issues. */
            filter: "all",
            /** The row whose "..." menu is open, if any. */
            menuId: null,
        });

        // The phone can choose a section too, and its row may be far down.
        useEffect(
            () => {
                this.root.el?.querySelector(".o_studio_row_active")
                    ?.scrollIntoView({ block: "nearest" });
            },
            () => [this.state.selectedId]
        );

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
        const details = {};
        for (const row of await this.orm.searchRead("icon.home.section.type", [],
            ["code", "description", "default_values"])) {
            details[row.code] = row;
        }
        this.state.sectionTypes = (fields.section_type?.selection || []).map(([value, label]) => {
            let defaults = {};
            try {
                defaults = JSON.parse(details[value]?.default_values || "{}");
            } catch {
                // Somebody's half-finished JSON. The kind can still be added.
            }
            return { value, label, description: details[value]?.description || "", defaults };
        });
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
            await Promise.all([this.loadPreview(), this.loadHeader()]);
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
    /**
     * The sections, with the one being edited as the form has it.
     *
     * Everything drawn reads these, so a row's name, its warning and the phone
     * agree with the form beside them before anything is saved.
     */
    get rows() {
        const { draft, sections } = this.state;
        if (!draft) {
            return sections;
        }
        return sections.map((section) => section.id === draft.id
            ? { ...section, ...draft.data, sequence: section.sequence } : section);
    }

    get visibleRows() {
        const query = this.state.query.trim().toLowerCase();
        return this.rows.filter((section) => {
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
     * "To fix" is the one that earns its place: with some twenty rows, the one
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
        const sections = this.rows;
        return [
            { key: "all", label: _t("All"), count: sections.length },
            { key: "live", label: _t("On"), count: sections.filter((s) => s.active).length },
            { key: "hidden", label: _t("Hidden"), count: sections.filter((s) => !s.active).length },
            {
                key: "issues",
                label: _t("To fix"),
                count: sections.filter((s) => s.active && this.isSkipped(s)).length,
            },
        ];
    }

    setFilter(key) {
        this.state.filter = key;
    }

    /**
     * How many sections a customer actually gets, out of how many exist.
     *
     * The gap between the two numbers is the question this screen is asked
     * most often -- "I added it, where is it?" -- so the header answers it
     * before anybody has to go looking row by row.
     */
    get liveCount() {
        return this.rows.filter((section) => section.active).length;
    }

    /** The one-line summary in the header: what is switched on, out of all. */
    get tally() {
        return _t("%(live)s of %(total)s sections on", {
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
        return this.rows.find((s) => s.id === this.state.selectedId) || null;
    }

    /** Nothing is waiting, and customers have what is on this screen. */
    get upToDate() {
        return Boolean(this.state.layout?.active_version_id) && !this.hasDraftChanges && !this.unsaved;
    }

    async select(section) {
        this.state.menuId = null;
        if (section.id !== this.state.selectedId) {
            // Two quick clicks: only the last one counts.
            this.wanted = section.id;
            if (!(await this.saveEdits()) || this.wanted !== section.id) {
                return;
            }
            this.state.selectedId = section.id;
            this.freshForm();
        }
        this.state.pane = "settings";
    }

    // ------------------------------------------------------------------
    // the section being edited
    // ------------------------------------------------------------------
    /** The form changed, or has just opened. */
    onDraft(record, data) {
        if (!record.resId || record.resId !== this.state.selectedId) {
            return;
        }
        this.record = record;
        this.state.draft = { id: record.resId, data };
        this.state.dirty = record.dirty;
    }

    /** Words reach the phone while they are typed, not when the field is left. */
    onFormInput(ev) {
        const field = ev.target.closest(".o_field_widget[name]");
        const name = field?.getAttribute("name");
        if (this.state.draft && LIVE_WORDS.includes(name) && !field.closest(".o_field_x2many")) {
            this.state.draft.data[name] = ev.target.value;
        }
    }

    get unsaved() {
        return this.state.dirty || this.state.typing;
    }

    /**
     * Save what the form holds, if anything, and say whether it is safe to go on.
     *
     * False means the section cannot be saved as it stands. Odoo has already
     * marked the field and said so; the caller then stays where it is, because
     * moving on would throw the edit away.
     */
    async saveEdits({ reload = true } = {}) {
        const record = this.record;
        if (!record) {
            return true;
        }
        try {
            if (!(await record.isDirty())) {
                return true;
            }
            if (!(await record.save())) {
                this.state.pane = "settings";
                return false;
            }
        } catch (error) {
            this.state.pane = "settings";
            this.notification.add(error?.data?.message || _t("This section could not be saved."),
                { type: "danger" });
            return false;
        }
        this.state.typing = false;
        if (reload) {
            await this.load();
        }
        return true;
    }

    async discardEdits() {
        await this.record?.discard();
        this.state.typing = false;
        this.freshForm();
    }

    /** Put a newly read form on screen; whatever the old one held is gone. */
    freshForm() {
        this.record = null;
        this.state.draft = null;
        this.state.dirty = false;
        this.state.typing = false;
        this.state.formVersion += 1;
    }

    get formKey() {
        return `${this.state.selectedId}-${this.state.formVersion}`;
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
        const active = !section.active;
        if (this.state.busy || !(await this.saveEdits({ reload: false }))) {
            return;
        }
        this.state.busy = true;
        try {
            await this.orm.write("icon.home.section", [section.id], { active });
            await this.load();
            if (section.id === this.state.selectedId) {
                this.freshForm();
            }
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

    /** Choose from the gallery, then `addSection`. */
    openAdd() {
        this.dialog.add(IconAddSectionDialog, {
            kinds: this.state.sectionTypes,
            onPick: (type) => this.addSection(type),
        });
    }

    async addSection(type) {
        if (this.state.busy || !this.state.layoutId || !(await this.saveEdits({ reload: false }))) {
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
            this.freshForm();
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
        if (this.state.busy || !(await this.saveEdits({ reload: false }))) {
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
                    const current = section.id === this.state.selectedId;
                    // Its own unsaved words go with it; another section's do not.
                    if (!current && !(await this.saveEdits({ reload: false }))) {
                        return;
                    }
                    await this.orm.unlink("icon.home.section", [section.id]);
                    if (current) {
                        this.record = null;
                    }
                    await this.load({ keepSelection: !current });
                    if (current) {
                        this.freshForm();
                    }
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
    // Copy and delete used to be two more icons on every row. At twenty
    // rows that is forty buttons competing with the names, for two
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
                    this.record = null;
                    await this.orm.call("icon.home.layout.version", "action_restore", [[versionId]]);
                    this.notification.add(_t("The draft is back to the published version."),
                        { type: "success" });
                    await this.load({ keepSelection: false });
                    this.freshForm();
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

    async onLayoutChange(ev) {
        const wanted = Number(ev.target.value) || null;
        if (!(await this.saveEdits({ reload: false }))) {
            // The browser has already moved the picker; put it back.
            ev.target.value = String(this.state.layoutId);
            return;
        }
        this.state.pane = "page";
        this.state.query = "";
        this.state.filter = "all";
        this.state.layoutId = wanted;
        this.state.selectedId = null;
        this.freshForm();
        await this.load({ keepSelection: false });
    }

    /** Ask, showing what customers will get and what they will not. */
    async publish() {
        if (this.state.busy || !(await this.saveEdits()) || !this.canPublish) {
            return;
        }
        const missing = this.rows
            .filter((row) => this.isSkipped(row))
            .map((row) => ({
                id: row.id,
                name: this.sectionLabel(row),
                reason: this.skippedReasons(row)[0],
            }));
        const later = this.rows.filter((row) => row.active && rules.schedule(row)).length;
        this.dialog.add(IconPublishDialog, {
            layoutName: this.state.layout.name,
            showing: Math.max(0, this.liveCount - missing.length - later),
            missing,
            onConfirm: () => this.publishNow(),
            onOpen: (id) => this.selectById(id),
        });
    }

    async publishNow() {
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

    async loadHeader() {
        try {
            this.state.header = await this.orm.call(
                "icon.home.layout", "get_app_header", [[this.state.layoutId]]);
        } catch {
            // It is not what the studio is for: the page can be built without it.
            this.state.header = null;
        }
    }

    /** The headers of the open page only: the other page has its own. */
    openHeaders() {
        const { page } = this.state.header;
        this.action.doAction(`icon_home_builder.action_icon_home_header${page ? `_${page}` : ""}`);
    }

    /** The phone beside the form where it fits, and in a dialog where it does not. */
    togglePhone() {
        if (this.root.el.clientWidth < PHONE_COLUMN_FROM) {
            return this.openPreview();
        }
        this.state.phoneOpen = !this.state.phoneOpen;
        browser.localStorage.setItem(PHONE_KEY, this.state.phoneOpen ? "on" : "off");
    }

    async openPreview() {
        if (this.state.loading || this.state.busy || !(await this.saveEdits())) return;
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
            renewed: this.isRenewed,
            notes: this.phoneNotes,
            header: this.state.header?.look || null,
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
        const sections = this.state.payload?.sections || [];
        const { draft } = this.state;
        if (!draft) {
            return sections;
        }
        return sections
            .filter((section) => section.id !== draft.id || draft.data.active)
            .map((section) => section.id === draft.id
                ? rules.withDraft(section, draft.data) : section);
    }

    get isRenewed() {
        return rules.isRenewedPage(this.state.payload);
    }

    /** The phone shows a scheduled section, and has to say it is not on yet. */
    get phoneNotes() {
        const notes = {};
        for (const row of this.rows) {
            if (row.active && rules.schedule(row)) {
                notes[row.id] = _t("Not showing today");
            }
        }
        return notes;
    }

    /** Why the section being edited cannot be found on the phone, or "". */
    get phoneGap() {
        const row = this.selected;
        if (!row || !this.state.payload || this.liveSections.some((s) => s.id === row.id)) {
            return "";
        }
        return row.active
            ? _t("“%s” is not on the phone yet. It shows once it has content and is saved.",
                this.sectionLabel(row))
            : _t("“%s” is hidden, so it is not on the phone.", this.sectionLabel(row));
    }

    /** Select from the phone, where only the payload's id is to hand. */
    async selectById(id) {
        const row = this.state.sections.find((s) => s.id === id);
        if (row) {
            await this.select(row);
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
     * Rows the app would skip entirely, so the list can mark them.
     *
     * "In the payload" is not the same claim as "a customer sees it". The
     * serializer keeps an empty budget grid, an empty benefits strip and an
     * announcement with no words -- it has to, because `search_bar` is filled
     * by the phone and would otherwise have to be dropped too -- and the app
     * then draws nothing for them. Treating the
     * payload as proof left this list silently calling those rows healthy while
     * the section form, reading the same rules, warned about them: one screen,
     * two answers.
     */
    isSkipped(section) {
        return this.skippedReasons(section).length > 0;
    }

    /**
     * The server left it out, for a reason the rules here cannot see.
     *
     * Not asked while the section is being edited: the payload is older than
     * the form then, and a collection chosen a moment ago would be reported
     * as missing content.
     */
    isMissing(section) {
        const editing = this.unsaved && section.id === this.state.selectedId;
        return Boolean(!editing && this.state.payload && !this.resolved(section));
    }

    /** In words that say where to look: usually it is an empty collection. */
    missingReason(section) {
        const collection = section.collection_id;
        if (Array.isArray(collection) && collection[1]) {
            return _t("“%s” has no phones to show on this page. Add phones to it, or choose another collection.",
                collection[1]);
        }
        return _t("Nothing chosen here can be shown yet. Check that it is published and on sale.");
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
        if (this.isMissing(section)) {
            return [this.missingReason(section)];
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
        if (this.isMissing(section)) {
            return [this.missingReason(section)];
        }
        return [];
    }

    /**
     * A plain note about how this kind of section behaves, or "".
     *
     * Not a fault, so it must not look like one: a type that fills itself
     * (recommended) otherwise leaves people searching the form for the
     * setting that chooses the products.
     */
    noteFor(section) {
        return rules.personalNote(section);
    }

    /**
     * The icon and colour group a row is recognised by.
     *
     * It was two letters taken from the kind's name. "BC" stood for a banner
     * carousel and "BG" for both budgets and brands, so the tile had to be read
     * and then looked up, which is the opposite of what a tile is for.
     */
    lookOf(section) {
        return rules.kindLook(section.section_type);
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
        if (section.section_type === "recommended_products") {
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
     * Why customers would not see this row, or "".
     *
     * Said on the row itself. The word "Fix" used to stand there, with the
     * reason in a tooltip that nobody knew to wait for.
     */
    rowProblem(section) {
        return this.skippedReasons(section)[0] || "";
    }

    isScheduled(section) {
        return Boolean(section.active && rules.schedule(section));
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
