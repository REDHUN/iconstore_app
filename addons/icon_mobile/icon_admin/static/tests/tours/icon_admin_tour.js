/**
 * Browser tests for the iCON administration workspace.
 *
 * These run in a real headless Chrome against a real database, so they exercise
 * the parts a Python test cannot reach: the landing page, the sidebar, the
 * dashboard's own rendering and the navigation between them. Everything is
 * asserted through what the user can actually see in the DOM.
 */
import { registry } from "@web/core/registry";

/** Fail the tour unless the condition holds. */
function assert(condition, message) {
    if (!condition) {
        throw new Error(`iCON admin UI: ${message}`);
    }
}

/**
 * A label is truncated when the text is wider than the box drawn around it.
 * Status badges and sidebar labels must never be, however long the wording.
 */
function assertNotTruncated(selector, what, { required = true } = {}) {
    const nodes = [...document.querySelectorAll(selector)];
    if (required) {
        assert(nodes.length, `expected at least one ${what} (${selector})`);
    }
    for (const node of nodes) {
        const text = (node.textContent || "").trim();
        if (!text) {
            continue;
        }
        assert(
            node.scrollWidth <= node.clientWidth + 1,
            `${what} "${text}" is cut off: ${node.scrollWidth}px of text in a ${node.clientWidth}px box`
        );
    }
}

/**
 * Every name the sidebar is currently showing -- group captions and entry
 * labels alike -- lowercased, so a section can be checked for what it holds
 * and, just as importantly, for what it does not.
 */
function sidebarNames() {
    return [
        ...document.querySelectorAll(".o_icon_sidebar_caption, .o_icon_sidebar_label"),
    ].map((node) => node.textContent.trim().toLowerCase());
}

/** Assert the sidebar lists these names, and lists none of those. */
function assertSection(section, { shows, hides }) {
    const names = sidebarNames();
    for (const name of shows) {
        assert(
            names.includes(name),
            `the ${section} section does not list "${name}" (it lists: ${names.join(", ")})`
        );
    }
    for (const name of hides) {
        assert(
            !names.includes(name),
            `the ${section} section still lists "${name}", which belongs elsewhere`
        );
    }
}

/**
 * The sidebar animates its width, so a measurement taken the instant the class
 * flips reads a half-finished value. Wait until the width stops moving.
 */
async function settledWidth(selector, timeout = 2000) {
    const started = Date.now();
    let previous = null;
    while (Date.now() - started < timeout) {
        const node = document.querySelector(selector);
        const width = node ? node.getBoundingClientRect().width : null;
        if (width !== null && width === previous) {
            return width;
        }
        previous = width;
        await new Promise((resolve) => requestAnimationFrame(() => setTimeout(resolve, 60)));
    }
    return previous;
}

registry.category("web_tour.tours").add("icon_admin_workspace", {
    url: "/odoo",
    steps: () => [
        // ----------------------------------------------- the landing page
        {
            content: "logging in lands on the iCON dashboard, not on Discuss",
            trigger: ".o_icon_dashboard .o_icon_dash_title:contains(iCON Store)",
        },
        {
            content: "the dashboard has read its figures from the database",
            trigger: ".o_icon_dash_body:not(.o_icon_dash_stale) .o_icon_dash_card",
            run() {
                assert(
                    !document.querySelector(".o_icon_dash_state_error"),
                    "the dashboard reported an error instead of figures"
                );
                const values = [...document.querySelectorAll(".o_icon_dash_card_value")];
                assert(values.length >= 4, `expected several count cards, found ${values.length}`);
                for (const value of values) {
                    assert(
                        /^[\d,.]+$/.test(value.textContent.trim()),
                        `a card shows "${value.textContent.trim()}" instead of a number`
                    );
                }
                assert(
                    document.querySelectorAll(".o_icon_dash_tile").length >= 1,
                    "the money tiles are missing"
                );
                assert(
                    document.querySelector(".o_icon_dash_pending") ||
                        document.querySelector(".o_icon_dash_empty"),
                    "Needs attention shows neither rows nor an empty state"
                );
                // aria-pressed must carry a readable value, not an empty
                // boolean attribute, or the selected range is not announced.
                const active = document.querySelector(".o_icon_dash_range_active");
                assert(active, "no date range is selected");
                assert(
                    active.getAttribute("aria-pressed") === "true",
                    `the selected range reports aria-pressed="${active.getAttribute("aria-pressed")}"`
                );
                const inactive = document.querySelector(
                    ".o_icon_dash_range:not(.o_icon_dash_range_active)"
                );
                assert(
                    inactive.getAttribute("aria-pressed") === "false",
                    `an unselected range reports aria-pressed="${inactive.getAttribute("aria-pressed")}"`
                );
            },
        },
        {
            content: "the main content area is white and the sidebar is in place",
            trigger: "body.o_icon_admin_active .o_icon_sidebar",
            run() {
                const content = document.querySelector(".o_action_manager");
                const background = getComputedStyle(content).backgroundColor;
                assert(
                    background === "rgb(255, 255, 255)",
                    `the content background is ${background}, not pure white`
                );
                assertNotTruncated(".o_icon_sidebar_label", "sidebar label");
            },
        },
        {
            content: "the charts drew on their canvases",
            trigger: ".o_icon_dash_canvas canvas",
            run() {
                const canvases = [...document.querySelectorAll(".o_icon_dash_canvas canvas")];
                assert(canvases.length >= 1, "no chart canvas was rendered");
                for (const canvas of canvases) {
                    assert(
                        canvas.width > 0 && canvas.height > 0,
                        "a chart canvas has no size, so Chart.js did not draw"
                    );
                }
            },
        },

        // ----------------------------------------------- sidebar navigation
        {
            content: "the groups are listed open, each caption over its entries",
            trigger: ".o_icon_sidebar_caption",
            run() {
                const captions = [...document.querySelectorAll(".o_icon_sidebar_caption")];
                assert(captions.length >= 1, "the sidebar drew no group captions");
                // Nothing has to be unfolded: every entry is reachable in one
                // click, which is the whole point of captions over drawers.
                assert(
                    document.querySelectorAll(".o_icon_sidebar_children .o_icon_sidebar_child")
                        .length >= 1,
                    "no menu entry is visible without opening a group first"
                );
                for (const caption of captions) {
                    const list = document.getElementById(caption.id)
                        ? caption.parentElement.querySelector(
                              `[aria-labelledby="${caption.id}"]`
                          )
                        : null;
                    assert(list, `the caption "${caption.textContent}" labels no list`);
                }
            },
        },

        // ----------------------------------------------- the three sections
        {
            content: "the switcher names the section on show",
            trigger: ".o_icon_sidebar_section_toggle",
            run() {
                const toggle = document.querySelector(".o_icon_sidebar_section_toggle");
                assert(
                    toggle.textContent.trim() === "Store",
                    `the switcher reads "${toggle.textContent.trim()}" instead of Store`
                );
                // Odoo's Dropdown owns this attribute; an absent one would mean
                // the component never attached to the button.
                assert(
                    toggle.getAttribute("aria-expanded") === "false",
                    `the closed switcher reports aria-expanded="${toggle.getAttribute(
                        "aria-expanded"
                    )}"`
                );
                assertNotTruncated(".o_icon_sidebar_section_current", "section name");
                // Store opens by default and lists its own trade only.
                assertSection("Store", {
                    shows: [
                        "online store",
                        "buyback",
                        "inventory",
                        "app management",
                        "pickup agents",
                        "variants & buyback prices",
                        "sales report",
                    ],
                    hides: [
                        "repairs",
                        "marketplace",
                        "technicians",
                        "repair price list",
                        "repair report",
                        "marketplace report",
                    ],
                });
            },
        },
        {
            content: "open the switcher",
            trigger: ".o_icon_sidebar_section_toggle",
            run: "click",
        },
        {
            content: "it offers all three, with the current one marked",
            trigger: ".o_icon_sidebar_section_menu .o_icon_sidebar_section_item",
            run() {
                const items = [
                    ...document.querySelectorAll(
                        ".o_icon_sidebar_section_menu .o_icon_sidebar_section_item"
                    ),
                ];
                assert(items.length === 3, `the menu offers ${items.length} sections, not three`);
                const labels = items.map((item) => item.textContent.trim());
                for (const expected of ["Store", "Marketplace", "Repair"]) {
                    assert(labels.includes(expected), `the menu is missing "${expected}"`);
                }
                const current = items.filter(
                    (item) => item.getAttribute("aria-current") === "true"
                );
                assert(
                    current.length === 1 && current[0].textContent.trim() === "Store",
                    "the menu does not mark exactly Store as the current section"
                );
            },
        },
        {
            content: "choose Repair",
            trigger: ".o_icon_sidebar_section_item:contains(Repair)",
            run: "click",
        },
        {
            content: "Repair lists the repair counter and nothing from the shop",
            trigger: ".o_icon_sidebar_section_toggle:contains(Repair)",
            run() {
                assert(
                    !document.querySelector(".o_icon_sidebar_section_menu"),
                    "the switcher menu stayed open after a section was chosen"
                );
                assertSection("Repair", {
                    shows: [
                        "repairs",
                        "technicians",
                        "repair price list",
                        "repair report",
                        "technician performance",
                    ],
                    hides: [
                        "online store",
                        "buyback",
                        "inventory",
                        "marketplace",
                        "app management",
                        "pickup agents",
                        "variants & buyback prices",
                        "sales report",
                        "marketplace report",
                    ],
                });
                // Switching section is not navigation: the screen stays put.
                assert(
                    document.querySelector(".o_icon_dashboard"),
                    "switching section navigated away from the dashboard"
                );
                // The few groups that genuinely serve all three are still here.
                const names = sidebarNames();
                for (const shared of ["dashboard", "customers", "catalog", "staff", "reports"]) {
                    assert(names.includes(shared), `the shared group "${shared}" was hidden`);
                }
            },
        },
        {
            content: "a search with no match in this section falls back to the others",
            trigger: ".o_icon_sidebar_search_input",
            run: "edit marketplace",
        },
        {
            content: "the fallback says where the results came from",
            trigger: ".o_icon_sidebar_scope",
            run() {
                assert(
                    !document.querySelector(".o_icon_sidebar_no_result"),
                    'searching Repair for "marketplace" reported the menu has no such screen'
                );
                assert(
                    sidebarNames().includes("marketplace"),
                    "the fallback search found no Marketplace group"
                );
            },
        },
        {
            content: "clear the search",
            trigger: ".o_icon_sidebar_search_clear",
            run: "click",
        },
        {
            content: "open the switcher again",
            trigger: ".o_icon_sidebar_section_toggle",
            run: "click",
        },
        {
            content: "choose Marketplace",
            trigger: ".o_icon_sidebar_section_item:contains(Marketplace)",
            run: "click",
        },
        {
            content: "Marketplace is the classifieds board and nothing else",
            trigger: ".o_icon_sidebar_section_toggle:contains(Marketplace)",
            run() {
                assertSection("Marketplace", {
                    shows: ["marketplace", "dashboard", "reports", "marketplace report"],
                    hides: [
                        // The shop's and the counter's own work.
                        "online store",
                        "buyback",
                        "inventory",
                        "repairs",
                        // And the four groups moderating ads has no use for.
                        "catalog",
                        "device models",
                        "customers",
                        "customer list",
                        "staff",
                        "staff members",
                        "app management",
                        "pickup agents",
                        "technicians",
                    ],
                });
            },
        },
        {
            content: "back to the switcher",
            trigger: ".o_icon_sidebar_section_toggle",
            run: "click",
        },
        {
            content: "choose Store again",
            trigger: ".o_icon_sidebar_section_item:contains(Store)",
            run: "click",
        },
        {
            content: "Store is on show again",
            trigger: ".o_icon_sidebar_section_toggle:contains(Store)",
        },

        {
            content: "open Sell Requests from the sidebar",
            trigger: ".o_icon_sidebar_child:contains(Sell Requests)",
            run: "click",
        },
        {
            content: "wait for the list to finish loading its records",
            trigger: ".o_list_view .o_list_table, .o_list_view .o_view_nocontent",
        },
        {
            content: "the native list view, its breadcrumb and the search panel all loaded",
            trigger: ".o_list_view .o_breadcrumb",
            run() {
                assert(
                    document.querySelector(".o_searchview"),
                    "the native search view is missing, so filters and group by are gone"
                );
                assert(
                    document.querySelector(".o_control_panel"),
                    "the native control panel is missing, so the view's buttons and pager are gone"
                );
                // An empty list shows Odoo's no-content helper instead of the
                // table; either is correct, nothing at all is not.
                assert(
                    document.querySelector(".o_list_table") ||
                        document.querySelector(".o_view_nocontent"),
                    `neither a list table nor an empty-state helper rendered (view classes: ${
                        document.querySelector(".o_list_view").className
                    })`
                );
                // Whichever way the status is rendered on this screen, the
                // label has to fit. At least one of the two must be there.
                const badges = document.querySelectorAll(".o_list_table .badge");
                const stateCells = document.querySelectorAll(".o_list_table td[name='state']");
                assert(
                    badges.length || stateCells.length,
                    "the list shows no status column at all"
                );
                assertNotTruncated(".o_list_table .badge", "status badge", { required: false });
                assertNotTruncated(".o_list_table td[name='state']", "state cell", {
                    required: false,
                });
            },
        },
        {
            content: "the sidebar marks the open screen as the current page",
            trigger: ".o_icon_sidebar_child.o_icon_sidebar_active[aria-current='page']",
        },

        // ----------------------------------------------- collapsed mode
        {
            content: "collapse the sidebar",
            trigger: ".o_icon_sidebar_collapse",
            run: "click",
        },
        {
            content: "collapsed: narrow, no labels, content shifted back",
            trigger: "body.o_icon_admin_collapsed .o_icon_sidebar.o_icon_sidebar_collapsed",
            async run() {
                assert(
                    !document.querySelector(".o_icon_sidebar_label"),
                    "labels are still rendered in collapsed mode"
                );
                const width = await settledWidth(".o_icon_sidebar");
                const expanded = 290;
                assert(
                    width > 0 && width < expanded / 2,
                    `the collapsed sidebar settled at ${width}px, which is not a narrow rail`
                );
                assert(
                    document.querySelector(".o_icon_sidebar_icon"),
                    "the group icons disappeared with the labels"
                );
                // The content must follow the rail, or there is a dead gap.
                const shift = parseFloat(
                    getComputedStyle(document.querySelector(".o_action_manager")).marginLeft
                );
                assert(
                    Math.abs(shift - width) < 2,
                    `the content is offset by ${shift}px while the sidebar is ${width}px wide`
                );
            },
        },
        {
            content: "expand it again",
            trigger: ".o_icon_sidebar_collapse",
            run: "click",
        },
        {
            content: "expanded again, and the choice survived the round trip",
            trigger: "body.o_icon_admin_active:not(.o_icon_admin_collapsed) .o_icon_sidebar_label",
        },

        // ----------------------------------------------- browser history
        {
            content: "go back to the dashboard with the browser's back button",
            trigger: ".o_list_view",
            run() {
                window.history.back();
            },
        },
        {
            content: "back landed on the dashboard, so history is not broken",
            trigger: ".o_icon_dashboard .o_icon_dash_title:contains(iCON Store)",
        },

        // ----------------------------------------------- dashboard drill-down
        {
            content: "click the first count card",
            trigger: ".o_icon_dash_card:not(.o_icon_dash_card_zero)",
            run: "click",
        },
        {
            content: "a card opens a real, filtered Odoo view",
            trigger: ".o_list_view, .o_kanban_view",
            run() {
                assert(
                    document.querySelector(".o_breadcrumb"),
                    "the drill-down has no breadcrumb"
                );
                assert(
                    document.querySelector(".o_searchview .o_facet_values") ||
                        document.querySelector(".o_searchview_facet"),
                    "the drill-down carries no search facet, so no filter was applied"
                );
            },
        },
    ],
});

/**
 * The styling and the sidebar are scoped to the iCON workspace. This tour runs
 * as the system administrator and checks that another application is left
 * exactly as Odoo ships it.
 */
registry.category("web_tour.tours").add("icon_admin_does_not_leak", {
    url: "/odoo/settings",
    steps: () => [
        {
            content: "Settings opened",
            trigger: ".o_base_settings, .app_settings_block, .o_form_view",
            run() {
                assert(
                    !document.querySelector(".o_icon_sidebar"),
                    "the iCON sidebar is rendered inside Settings"
                );
                assert(
                    !document.body.classList.contains("o_icon_admin_active"),
                    "the iCON styling class is on the body outside the iCON workspace"
                );
                const content = document.querySelector(".o_action_manager");
                assert(
                    getComputedStyle(content).marginLeft === "0px" &&
                        getComputedStyle(content).paddingLeft === "0px",
                    "Settings content is shifted as though a sidebar were there"
                );
            },
        },
    ],
});
