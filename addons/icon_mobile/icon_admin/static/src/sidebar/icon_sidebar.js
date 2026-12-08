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
import { registry } from "@web/core/registry";
import { useBus, useService } from "@web/core/utils/hooks";

const ICON_APP_XMLID = "icon_base.menu_icon_root";
const COLLAPSED_KEY = "icon_admin.sidebar_collapsed";
const OPEN_GROUPS_KEY = "icon_admin.sidebar_open_groups";
const BODY_CLASS = "o_icon_admin_active";
const COLLAPSED_CLASS = "o_icon_admin_collapsed";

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

export class IconAdminSidebar extends Component {
    static template = "icon_admin.Sidebar";
    static props = {};

    setup() {
        this.menuService = useService("menu");
        this.actionService = useService("action");

        this.state = useState({
            /** Is the iCON workspace the current application? */
            visible: false,
            /** Narrow mode: icons only. */
            collapsed: this.readCollapsed(),
            /** On small screens the sidebar overlays and starts hidden. */
            overlayOpen: false,
            /** xmlids of the expanded groups. */
            openGroups: this.readOpenGroups(),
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
                    actionID: child.actionID,
                })),
            };
        });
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
                return;
            }
            for (const child of group.children) {
                if (child.actionID === actionId) {
                    this.state.activeMenuId = child.id;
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
        await this.menuService.selectMenu(entry.id);
    }

    /** A group row that carries its own action navigates; otherwise it expands. */
    onGroupClick(group) {
        if (group.actionID && !group.children.length) {
            return this.openEntry(group);
        }
        return this.toggleGroup(group);
    }
}

// Registered as a main component so it mounts once, beside the action
// container, and survives every action change.
registry.category("main_components").add("icon_admin.Sidebar", {
    Component: IconAdminSidebar,
    props: {},
});
