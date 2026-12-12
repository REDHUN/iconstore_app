/**
 * iCON Store administration sidebar.
 *
 * A collapsible sidebar for the iCON workspace, built on the menu service, so
 * it is a different presentation of the same menu tree the navbar shows -- not
 * a second navigation with its own idea of what exists.
 *
 * What that buys:
 *  - Permission-based visibility for free. load_menus already filtered the tree
 *    by the user's groups, by whether each action's model is readable, and by
 *    the per-user blacklist in models/ir_ui_menu.py. The sidebar renders what it
 *    is given and can never show a user a menu they may not open.
 *  - Native navigation. Selecting an entry calls menuService.selectMenu, the
 *    same call the navbar makes, so the action opens through the action service
 *    with breadcrumbs, the URL and browser back/forward all behaving normally.
 *  - No DOM manipulation and no patched Odoo component: the sidebar is appended
 *    to the WebClient template by an inheriting QWeb view, and it only ever
 *    reads from services.
 *
 * It shows itself only while the current application is the iCON Store, and
 * while it is open it puts a class on <body> so the workspace styling applies
 * to that app alone.
 */
import { Component, onWillDestroy, onWillUnmount, useState } from "@odoo/owl";
import { browser } from "@web/core/browser/browser";
import { Dropdown } from "@web/core/dropdown/dropdown";
import { DropdownItem } from "@web/core/dropdown/dropdown_item";
import { registry } from "@web/core/registry";
import { user } from "@web/core/user";
import { useBus, useService } from "@web/core/utils/hooks";

const ICON_APP_XMLID = "icon_base.menu_icon_root";
const COLLAPSED_KEY = "icon_admin.sidebar_collapsed";
const OPEN_GROUPS_KEY = "icon_admin.sidebar_open_groups";
const SECTION_KEY = "icon_admin.sidebar_section";
const BODY_CLASS = "o_icon_admin_active";
const COLLAPSED_CLASS = "o_icon_admin_collapsed";

/**
 * The three halves -- thirds -- of the business.
 *
 * iCON is really three operations sharing one database: the shop that sells
 * phones (and buys them back, and holds the stock), the classifieds where
 * customers sell to each other, and the repair counter. Someone working the
 * repair counter has no use for Returns or Ad Moderation, and the twelve-group
 * menu made them scroll past both all day.
 *
 * The split is a lens over the one menu tree, not a second navigation: the
 * sidebar still renders exactly what load_menus returned, it just shows one
 * section of it at a time. Nothing here can reveal a menu the user may not
 * open, and nothing here needs a menu record to move.
 */
const SECTIONS = [
    { id: "store", label: "Store", icon: "fa-shopping-bag" },
    { id: "marketplace", label: "Marketplace", icon: "fa-bullhorn" },
    { id: "repair", label: "Repair", icon: "fa-wrench" },
];
const SECTION_IDS = SECTIONS.map((section) => section.id);
const DEFAULT_SECTION = "store";

/**
 * Which sections a top-level group belongs to, by menu xmlid.
 *
 * Anything unlisted belongs to all three, which is the safe default: a group
 * added by a later module is never silently hidden from everybody. But the
 * default is used sparingly. A section that still lists every folder has not
 * narrowed anything, so only three groups are left unlisted -- the Dashboard,
 * Reports and Configuration -- and every other one names its sections here.
 *
 * Marketplace is the narrowest of the three on purpose. It is a classifieds
 * board where customers sell to each other: the stock, the device catalogue,
 * the staff rota and the app's shopfront content are all things the shop and
 * the repair counter own, and moderating ads needs none of them.
 */
const GROUP_SECTIONS = {
    "icon_admin.menu_icon_admin_store": ["store"],
    "icon_admin.menu_icon_admin_buyback": ["store"],
    "icon_admin.menu_icon_admin_inventory": ["store"],
    "icon_admin.menu_icon_admin_marketplace": ["marketplace"],
    "icon_admin.menu_icon_admin_repair": ["repair"],
    // Banners, home categories and push campaigns are the shop's shopfront.
    "icon_admin.menu_icon_admin_app": ["store"],
    // The device records describe what is sold and what is repaired; an ad is
    // written by the customer who posted it.
    "icon_base.menu_icon_catalog": ["store", "repair"],
    // The customer list is the shop's and the counter's ledger of who they
    // have traded with. Marketplace reaches people through the ads and the
    // reports instead.
    "icon_admin.menu_icon_admin_customers": ["store", "repair"],
    // Pickup agents and technicians are field roles; the marketplace has none.
    "icon_admin.menu_icon_admin_people": ["store", "repair"],
};

/**
 * Child entries that belong to fewer sections than their group does.
 *
 * This is where most of the narrowing happens, because the groups that serve
 * all three sections rarely serve them with the same entries: Reports is
 * wanted everywhere but a Repair Report in the Store section is noise, Staff
 * is wanted everywhere but Pickup Agents are a buyback matter and Technicians
 * a repair one, and the Catalog's price lists each belong to one trade.
 *
 * An unlisted child simply follows its group, so nothing new disappears by
 * accident.
 */
const CHILD_SECTIONS = {
    // ---- Reports
    "icon_admin.menu_icon_admin_report_sales": ["store"],
    "icon_admin.menu_icon_admin_report_buyback": ["store"],
    "icon_admin.menu_icon_admin_report_inventory": ["store"],
    "icon_admin.menu_icon_admin_report_store": ["store"],
    "icon_admin.menu_icon_admin_report_agent": ["store"],
    "icon_admin.menu_icon_admin_report_marketplace": ["marketplace"],
    "icon_admin.menu_icon_admin_report_repair": ["repair"],
    "icon_admin.menu_icon_admin_report_technician": ["repair"],
    // ---- Staff: the roles belong to the trade they work in.
    "icon_admin.menu_icon_admin_pickup_agent": ["store"],
    "icon_admin.menu_icon_admin_technician": ["repair"],
    // ---- Catalog: the device records are shared, the price lists are not.
    // Variants carry the maximum buyback price, which is a trade-in matter.
    "icon_base.menu_icon_device_variant": ["store"],
    "icon_repair.menu_icon_repair_price": ["repair"],
    // ---- Configuration: the questionnaires each belong to one workflow.
    "icon_buyback.menu_icon_buyback_question": ["store"],
    "icon_refurb.menu_icon_refurb_check": ["store"],
    "icon_repair.menu_icon_repair_issue": ["repair"],
    "icon_mobile_api.menu_icon_store_content": ["store"],
    "icon_mobile_api.menu_icon_mobile": ["store"],
};

/** The sections an entry belongs to; everything unlisted belongs to all. */
function sectionsOf(xmlid, table) {
    const sections = table[xmlid];
    return sections && sections.length ? sections : SECTION_IDS;
}

/**
 * The group that is pinned to the foot of the sidebar.
 *
 * Configuration is the one group nobody navigates *through* -- it is visited
 * on purpose, rarely, and it should not sit in the middle of the work. Every
 * administration tool puts it at the bottom, so this one does too.
 */
const FOOTER_XMLID = "icon_base.menu_icon_config";

/** Icons per top-level group, by menu xmlid. Anything unlisted falls back. */
const GROUP_ICONS = {
    "icon_admin.menu_icon_admin_dashboard": "fa-th-large",
    "icon_admin.menu_icon_admin_buyback": "fa-mobile",
    "icon_admin.menu_icon_admin_repair": "fa-wrench",
    "icon_admin.menu_icon_admin_store": "fa-shopping-bag",
    "icon_admin.menu_icon_admin_marketplace": "fa-bullhorn",
    "icon_admin.menu_icon_admin_inventory": "fa-cubes",
    "icon_base.menu_icon_catalog": "fa-book",
    "icon_admin.menu_icon_admin_customers": "fa-users",
    "icon_admin.menu_icon_admin_people": "fa-id-badge",
    "icon_admin.menu_icon_admin_app": "fa-mobile-phone",
    "icon_admin.menu_icon_admin_reports": "fa-bar-chart",
    "icon_base.menu_icon_config": "fa-cog",
};

/**
 * An icon for a child entry, found from its name.
 *
 * Children come from the menu tree, which carries no icon of its own, and a
 * column of identical dots is worth less than no icons at all. Matching on the
 * words the menus actually use keeps this list short and means a new menu
 * named "Repair bookings" is iconed correctly without anybody touching it.
 * Anything unrecognised inherits its group's icon, which is never wrong.
 */
const CHILD_ICON_WORDS = [
    [/dashboard|overview/i, "fa-bar-chart"],
    [/home ?page|layout|studio/i, "fa-home"],
    [/banner|media|image/i, "fa-picture-o"],
    [/collection/i, "fa-th-large"],
    [/campaign|promo/i, "fa-bullhorn"],
    [/notification|push/i, "fa-bell-o"],
    [/order|sale/i, "fa-shopping-bag"],
    [/buyback|sell/i, "fa-inr"],
    [/repair/i, "fa-wrench"],
    [/marketplace|listing/i, "fa-tag"],
    [/report|analytic/i, "fa-bar-chart"],
    [/customer|user|staff|people/i, "fa-user-o"],
    [/stock|inventory|warehouse/i, "fa-cubes"],
    [/brand|catalog|product|device|model/i, "fa-mobile"],
    [/setting|config/i, "fa-cog"],
];

function childIcon(name, fallback) {
    for (const [pattern, icon] of CHILD_ICON_WORDS) {
        if (pattern.test(name || "")) {
            return icon;
        }
    }
    return fallback;
}

export class IconAdminSidebar extends Component {
    static template = "icon_admin.Sidebar";
    static components = { Dropdown, DropdownItem };
    static props = {};

    setup() {
        this.menuService = useService("menu");
        this.actionService = useService("action");

        this.state = useState({
            /** Is the iCON workspace the current application? */
            visible: false,
            /** Narrow mode: icons only. */
            collapsed: this.readCollapsed(),
            /** Which of the three sections of the business is on show. */
            section: this.readSection(),
            /** On small screens the sidebar overlays and starts hidden. */
            overlayOpen: false,
            /** xmlids of the expanded groups. */
            openGroups: this.readOpenGroups(),
            /** Free-text filter over the menu names. */
            query: "",
            /** Menu id of the entry matching the action on screen. */
            activeMenuId: null,
            /** The tree, as the menu service gives it. */
            groups: [],
        });

        this.refresh();

        // The current application changed: recompute visibility and the tree.
        useBus(this.env.bus, "MENUS:APP-CHANGED", () => this.refresh());
        // An action finished opening: move the highlight to whatever is on screen.
        useBus(this.env.bus, "ACTION_MANAGER:UI-UPDATED", () => this.syncActive());

        onWillUnmount(() => this.setBodyClasses(false));
        onWillDestroy(() => this.setBodyClasses(false));
    }

    // ------------------------------------------------------------------
    // persisted preferences
    // ------------------------------------------------------------------
    readCollapsed() {
        return browser.localStorage.getItem(COLLAPSED_KEY) === "1";
    }

    readSection() {
        const stored = browser.localStorage.getItem(SECTION_KEY);
        return SECTION_IDS.includes(stored) ? stored : DEFAULT_SECTION;
    }

    readOpenGroups() {
        try {
            const raw = browser.localStorage.getItem(OPEN_GROUPS_KEY);
            return raw ? JSON.parse(raw) : [];
        } catch {
            // A corrupt preference must never stop the navigation from rendering.
            return [];
        }
    }

    persist() {
        try {
            browser.localStorage.setItem(COLLAPSED_KEY, this.state.collapsed ? "1" : "0");
            browser.localStorage.setItem(SECTION_KEY, this.state.section);
            browser.localStorage.setItem(OPEN_GROUPS_KEY, JSON.stringify(this.state.openGroups));
        } catch {
            // Private browsing or a full quota: the sidebar still works, it
            // just forgets the preference.
        }
    }

    // ------------------------------------------------------------------
    // tree
    // ------------------------------------------------------------------
    refresh() {
        const app = this.menuService.getCurrentApp();
        const visible = Boolean(app) && app.xmlid === ICON_APP_XMLID;
        this.state.visible = visible;
        this.state.groups = visible ? this.buildTree(app) : [];
        this.setBodyClasses(visible);
        if (visible) {
            this.syncActive();
        }
    }

    /**
     * Turn the menu service's tree into what the template draws.
     *
     * An entry with children is a group; an entry with an action is a link. A
     * menu that is both (it has an action and children) is drawn as a group
     * whose own action is the first link, because a sidebar row cannot sensibly
     * both navigate and expand.
     */
    buildTree(app) {
        const tree = this.menuService.getMenuAsTree(app.id);
        return (tree.childrenTree || []).map((menu) => {
            const children = (menu.childrenTree || []).filter((child) => child.actionID);
            return {
                id: menu.id,
                xmlid: menu.xmlid,
                name: menu.name,
                icon: GROUP_ICONS[menu.xmlid] || "fa-circle-o",
                actionID: menu.actionID,
                children: children.map((child) => ({
                    id: child.id,
                    xmlid: child.xmlid,
                    name: child.name,
                    icon: childIcon(child.name, GROUP_ICONS[menu.xmlid] || "fa-circle-o"),
                    actionID: child.actionID,
                })),
            };
        });
    }

    // ------------------------------------------------------------------
    // sections
    // ------------------------------------------------------------------
    /** The three switcher buttons, with the current one marked. */
    get sections() {
        return SECTIONS.map((section) => ({
            ...section,
            current: section.id === this.state.section,
        }));
    }

    /** The section on show. */
    get currentSection() {
        return SECTIONS.find((candidate) => candidate.id === this.state.section) || SECTIONS[0];
    }

    get sectionLabel() {
        return this.currentSection.label;
    }

    get sectionIcon() {
        return this.currentSection.icon;
    }

    /**
     * The tree narrowed to one section.
     *
     * A group whose entries all belong elsewhere is dropped rather than drawn
     * as an empty caption. A group that never had entries of its own -- a
     * single-screen group such as the Dashboard -- is kept on its own
     * classification, because there is nothing beneath it to judge it by.
     */
    sectionTree(section) {
        const result = [];
        for (const group of this.state.groups) {
            if (!sectionsOf(group.xmlid, GROUP_SECTIONS).includes(section)) {
                continue;
            }
            const children = group.children.filter((child) =>
                sectionsOf(child.xmlid, CHILD_SECTIONS).includes(section)
            );
            if (group.children.length && !children.length) {
                continue;
            }
            result.push(children.length === group.children.length ? group : { ...group, children });
        }
        return result;
    }

    get sectionGroups() {
        return this.sectionTree(this.state.section);
    }

    /**
     * Move to another section.
     *
     * Nothing navigates: the screen on display stays where it is, exactly as
     * switching tabs in a file browser does not close the open file. The
     * search box is cleared because a filter carried across a switch makes the
     * new section look empty.
     */
    selectSection(id) {
        if (this.state.section === id) {
            return;
        }
        this.state.section = id;
        this.clearSearch();
        this.persist();
    }

    /**
     * Show the section the given entry lives in.
     *
     * Called when the screen on display belongs somewhere else -- a bookmarked
     * URL, a dashboard card, a breadcrumb, or a search result picked from
     * another section. The alternative is a sidebar that highlights nothing
     * while the user is plainly looking at a repair, which reads as broken.
     */
    revealSection(group, child) {
        const candidates = child
            ? sectionsOf(child.xmlid, CHILD_SECTIONS).filter((id) =>
                  sectionsOf(group.xmlid, GROUP_SECTIONS).includes(id)
              )
            : sectionsOf(group.xmlid, GROUP_SECTIONS);
        if (candidates.includes(this.state.section) || !candidates.length) {
            return;
        }
        this.state.section = candidates[0];
        this.persist();
    }

    // ------------------------------------------------------------------
    // search
    // ------------------------------------------------------------------
    /**
     * The tree as the template should draw it, narrowed by the search box.
     *
     * A group matches if its own name matches -- in which case all of its
     * entries stay, because someone who typed "repairs" wants the Repairs
     * group -- or if any of its entries match, in which case only those
     * entries are kept. An empty box means no filtering at all.
     */
    filterByQuery(groups, query) {
        const matches = (name) => (name || "").toLowerCase().includes(query);
        const result = [];
        for (const group of groups) {
            if (matches(group.name)) {
                result.push(group);
                continue;
            }
            const children = group.children.filter((child) => matches(child.name));
            if (children.length) {
                result.push({ ...group, children });
            }
        }
        return result;
    }

    /**
     * What the search box produced, and where it had to look to find it.
     *
     * The search is scoped to the section on show, because that is the list in
     * front of the user. But a scoped search that finds nothing is a dead end
     * -- somebody in Store typing "repair" would be told the menu has no such
     * thing, which is false -- so when the section yields nothing the whole
     * menu is searched instead and the template says so. Choosing one of those
     * results switches section, through revealSection.
     */
    get searchResult() {
        const query = this.state.query.trim().toLowerCase();
        if (!query) {
            return { groups: this.sectionGroups, elsewhere: false };
        }
        const here = this.filterByQuery(this.sectionGroups, query);
        if (here.length) {
            return { groups: here, elsewhere: false };
        }
        const everywhere = this.filterByQuery(this.state.groups, query);
        return { groups: everywhere, elsewhere: everywhere.length > 0 };
    }

    get visibleGroups() {
        return this.searchResult.groups;
    }

    /** True while the results on show came from the other sections. */
    get searchingElsewhere() {
        return this.searchResult.elsewhere;
    }

    /**
     * The groups drawn in the body of the sidebar, and the one drawn at its
     * foot. Splitting them here keeps the template to two plain loops.
     */
    get navGroups() {
        return this.visibleGroups.filter((group) => group.xmlid !== FOOTER_XMLID);
    }

    get footerGroup() {
        // Never while searching: a pinned row that ignores the filter reads as
        // a result that matched, and it did not.
        if (this.state.query.trim()) {
            return null;
        }
        // From the section's own tree, so the row opens a setting that belongs
        // to the trade on show rather than whatever happens to be first.
        return this.sectionGroups.find((group) => group.xmlid === FOOTER_XMLID) || null;
    }

    /** The signed-in user, for the card at the foot. */
    get userName() {
        return user.name || "";
    }

    get userInitial() {
        return (this.userName.trim()[0] || "?").toUpperCase();
    }

    /** True while the box holds something that matches nothing. */
    get noSearchResults() {
        return Boolean(this.state.query.trim()) && !this.visibleGroups.length;
    }

    onSearchInput(ev) {
        this.state.query = ev.target.value;
        // Searching with the sidebar in icon-only mode would hide the very
        // labels being searched, so typing opens it.
        if (this.state.query && this.state.collapsed) {
            this.state.collapsed = false;
            this.setBodyClasses(true);
            this.persist();
        }
    }

    clearSearch() {
        this.state.query = "";
    }

    /** Escape clears the box; it is the shortcut people already try. */
    onSearchKeydown(ev) {
        if (ev.key === "Escape") {
            ev.stopPropagation();
            this.clearSearch();
        }
    }

    /**
     * While searching, every group that survived the filter is shown open:
     * hiding a match behind a collapsed group would make the search look
     * broken. The saved open/closed preference is untouched and comes back
     * the moment the box is cleared.
     */
    isGroupExpanded(group) {
        return Boolean(this.state.query.trim()) || this.isGroupOpen(group);
    }

    /** Highlight the entry whose action is the one on screen. */
    syncActive() {
        const controller = this.actionService.currentController;
        const actionId = controller && controller.action && controller.action.id;
        if (!actionId) {
            this.state.activeMenuId = null;
            return;
        }
        for (const group of this.state.groups) {
            if (group.actionID === actionId && !group.children.length) {
                this.state.activeMenuId = group.id;
                this.revealSection(group, null);
                return;
            }
            for (const child of group.children) {
                if (child.actionID === actionId) {
                    this.state.activeMenuId = child.id;
                    this.revealSection(group, child);
                    // Opening the group the active entry lives in is what
                    // someone arriving from a dashboard card or a bookmarked
                    // URL expects to see.
                    if (!this.state.openGroups.includes(group.xmlid)) {
                        this.state.openGroups = [...this.state.openGroups, group.xmlid];
                        this.persist();
                    }
                    return;
                }
            }
        }
        this.state.activeMenuId = null;
    }

    // ------------------------------------------------------------------
    // body classes
    // ------------------------------------------------------------------
    setBodyClasses(active) {
        const body = document.body;
        body.classList.toggle(BODY_CLASS, active);
        body.classList.toggle(COLLAPSED_CLASS, active && this.state.collapsed);
    }

    // ------------------------------------------------------------------
    // template helpers
    // ------------------------------------------------------------------
    isGroupOpen(group) {
        return this.state.openGroups.includes(group.xmlid);
    }

    isActive(entry) {
        return this.state.activeMenuId === entry.id;
    }

    /** True when the active entry is inside a collapsed group. */
    hasActiveChild(group) {
        return group.children.some((child) => child.id === this.state.activeMenuId);
    }

    // ------------------------------------------------------------------
    // interaction
    // ------------------------------------------------------------------
    toggleCollapsed() {
        this.state.collapsed = !this.state.collapsed;
        // Collapsing hides the group labels, so expanded groups are pointless
        // until it is opened again.
        this.persist();
        this.setBodyClasses(true);
    }

    toggleOverlay() {
        this.state.overlayOpen = !this.state.overlayOpen;
    }

    toggleGroup(group) {
        if (this.state.collapsed) {
            // In icon-only mode a click on a group opens the sidebar on that
            // group rather than expanding something nobody can read.
            this.state.collapsed = false;
            this.setBodyClasses(true);
        }
        this.state.openGroups = this.isGroupOpen(group)
            ? this.state.openGroups.filter((xmlid) => xmlid !== group.xmlid)
            : [...this.state.openGroups, group.xmlid];
        this.persist();
    }

    /**
     * Open a menu entry.
     *
     * selectMenu is the menu service's own navigation, so this behaves exactly
     * like clicking the same entry in the navbar: the action service opens it,
     * the URL is updated and browser history works.
     */
    async openEntry(entry) {
        this.state.overlayOpen = false;
        // Switch section before the action loads rather than after, so a
        // result chosen from another section does not leave the sidebar
        // showing the old one for the length of an RPC.
        for (const group of this.state.groups) {
            if (group.id === entry.id) {
                this.revealSection(group, null);
                break;
            }
            const child = group.children.find((candidate) => candidate.id === entry.id);
            if (child) {
                this.revealSection(group, child);
                break;
            }
        }
        // The search has done its job once a screen is chosen; leaving the
        // box full would leave the sidebar filtered for the next navigation.
        this.clearSearch();
        await this.menuService.selectMenu(entry.id);
    }

    /** A group row that carries its own action navigates; otherwise it expands. */
    onGroupClick(group) {
        if (group.actionID && !group.children.length) {
            return this.openEntry(group);
        }
        return this.toggleGroup(group);
    }

    /**
     * The pinned foot row is a destination, not a drawer: it opens the group's
     * own screen, or the first screen inside it. Expanding a list upwards from
     * the bottom edge of the window is the one behaviour it must not have.
     */
    onFooterClick(group) {
        const target = group.actionID ? group : group.children[0];
        if (target) {
            return this.openEntry(target);
        }
    }

    /** True when the pinned foot row leads to the screen on display. */
    isFooterActive(group) {
        return this.isActive(group) || this.hasActiveChild(group);
    }
}

// Registered as a main component so it mounts once, beside the action
// container, and survives every action change.
registry.category("main_components").add("icon_admin.Sidebar", {
    Component: IconAdminSidebar,
    props: {},
});
