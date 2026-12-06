# iCON Store administration panel — implementation

Audience: developers working on this repository.

Odoo is the only administration panel for the iCON Store. There is no separate
admin application, and none was added: no Flutter admin screens, no React or
Next.js console. Everything described here lives in one new Odoo addon,
`addons/icon_mobile/icon_admin`, and in the data it adds to the database.

## 1. What the addon is, and what it deliberately is not

`icon_admin` adds **no business models and no business tables**. Every screen
reads records the existing iCON modules already own. Its only Python model is
`icon.admin.dashboard`, an `AbstractModel` with no table at all, which exists to
hold one read-only aggregation method.

That constraint is the heart of the design. The alternative — new models that
mirror sell requests or repairs for reporting — would have duplicated the
business rules and drifted from them within a release.

```
icon_admin/
  __manifest__.py
  models/
    icon_admin_dashboard.py    AbstractModel: get_dashboard_data()
    ir_ui_menu.py              per-user application hiding
    res_partner.py             customer history, as computed counts
    res_users.py               privilege-escalation guard + landing page
  security/
    icon_admin_security.xml    the role, the record rules
    ir.model.access.csv        six access rows
  views/                       12 files: extensions, actions, menus
  static/src/
    scss/                      design tokens + scoped styling
    sidebar/                   OWL sidebar component
    dashboard/                 OWL dashboard client action
  static/tests/tours/          browser tests
  tests/                       46 automated tests
```

## 2. Dependencies

`icon_base`, `icon_buyback`, `icon_repair`, `icon_refurb`, `icon_mobile_api` —
the existing iCON modules whose data the panel presents — plus
`sale_management`, `purchase` and `stock`, because the online store, payouts and
device inventory screens are views over those standard models.

Nothing was uninstalled, and no standard module was modified.

## 3. Navigation

`views/icon_admin_menus.xml` **reparents existing menu items**; it does not
recreate them. `icon_buyback.menu_icon_buyback_order`,
`icon_repair.menu_icon_repair_booking`, `icon_refurb.menu_icon_refurb_products`,
`icon_mobile_api.menu_icon_marketplace_listing` and the rest keep their XML IDs,
their actions and any bookmark pointing at them. They move into the new groups
and get new sequences.

The tree under **iCON Store** is: Dashboard, Buyback, Repairs, Online Store,
Marketplace, Inventory, Catalog, Customers, Staff, App Management, Reports,
Configuration. `docs/ADMIN_USER_GUIDE.md` lists every leaf.

Two older folders (`icon_base.menu_icon_operations` and the equivalents for the
mobile app and the store home) are now empty. Odoo's `_visible_menu_ids` only
makes a menu visible when it or a descendant has an action the user may read, so
an empty folder never reaches the browser. The records are left in place rather
than deleted, because they belong to `icon_base` and deleting another module's
data from this one would break on update. See `docs/KNOWN_ISSUES.md`.

### The sidebar

`static/src/sidebar/icon_sidebar.js` registers `IconAdminSidebar` in the
`main_components` registry, so it mounts once beside the action container and
survives every action change.

It renders **only** inside the iCON workspace:

```js
const app = this.menuService.getCurrentApp();
state.visible = Boolean(app && app.xmlid === "icon_base.menu_icon_root");
```

That single condition is the whole guarantee that Sales, Settings and every
other application are untouched, and a browser test asserts it.

* The tree comes from `menuService.getMenuAsTree(id)`, so permission-based
  visibility is Odoo's own: a menu the user may not see is not in the tree.
* Navigation goes through `menuService.selectMenu(id)`, which means native
  actions, breadcrumbs and browser history all keep working. Nothing is routed
  by hand.
* The collapsed state and the set of open groups are kept in `localStorage`.
* The active entry is found by listening to `ACTION_MANAGER:UI-UPDATED` and
  comparing `actionService.currentController.action.id`, not by parsing the URL.
* The body gets `o_icon_admin_active` (and `o_icon_admin_collapsed`), which is
  what every style rule is scoped to.

`aria-expanded` and `aria-current` are written out as strings. OWL turns a
boolean `t-att-` value into an HTML boolean attribute, so `aria-expanded="true"`
would have been rendered as `aria-expanded=""`, which assistive technology does
not announce as expanded. A browser test now asserts the string values.

### Styling

`static/src/scss/icon_admin_variables.scss` holds the tokens: the iCON orange
`#F2621C`, pure white surfaces, one subtle border colour, four status colours, a
4px spacing scale, and the sidebar widths (248px expanded, 56px collapsed).

Every rule in `icon_admin.scss` is nested inside `.o_icon_admin_active`. No
Odoo core file is touched, there is no DOM manipulation, and no other
application's styling changes.

## 4. The dashboard

`models/icon_admin_dashboard.py` is one read method,
`get_dashboard_data(date_from, date_to, store_id)`, returning money tiles, a
"needs attention" list, count cards per business area, four charts and the store
list.

* Aggregation is `_read_group(domain, groupby=[...], aggregates=[...])`
  throughout — one grouped query per block, never a loop over records. A test
  asserts the query count does not change when 25 more sell requests exist.
* Because an `AbstractModel` has no ACL to enforce, the method opens with an
  explicit group check and raises `AccessError` for anyone outside the shop
  team.
* There is no `sudo()`. Figures obey the caller's record rules, which the
  dashboard's own footnote says out loud, since two people may legitimately see
  different totals.
* Dates are converted with the user's own timezone (`_local_midnight_utc`), and
  `_period_domain` reads the field's type to decide between date and datetime
  bounds.

Every card carries a real action XML ID, a domain and the date field the period
applies to. The client loads the action and ANDs the card's domain onto it, so a
card opens the ordinary filtered Odoo view, with a search facet, a breadcrumb
and the back button all intact. Seven snapshot figures carry `date_field: false`
and so are not narrowed by the period.

### The financial definitions

These are pinned in code comments and in tests, because getting them wrong is
the difference between a report and a work of fiction.

| Figure | Definition |
| --- | --- |
| Store revenue | `sale.order` with `website_id` set and `state == 'sale'`, summed on `amount_untaxed`. A quotation is not revenue. |
| Repair revenue | `icon.repair.booking` in state `done`, over `done_date`. |
| Buyback expense | `icon.buyback.order` in state `paid`, summed on `final_price` over `paid_date`. A quoted price is never an expense. |
| Awaiting payout | state `purchased`: the device is in hand and the money is not. A liability, reported separately, not an expense. |

## 5. Views

Twelve view files, all extensions of existing views or new actions over existing
models. The only new standalone views are the refurbished-stock
`product.template` list and search (priority 99, bound to their action through
`ir.actions.act_window.view`, so no other product screen is affected).

Native search, filters, group by, pagination, breadcrumbs, list/form/kanban,
export, chatter, activities and record actions are all preserved; the extensions
add columns, widths, labels, filters and group-bys rather than replacing
anything.

Two details worth knowing:

* On sell requests, `final_price` uses `invisible="state in ('new','scheduled')"`.
  A genuine zero price stays visible; a price nobody has decided yet is simply
  blank. A blanket "show a dash when zero" would have lied about free devices.
* Reports are native pivot, graph and list views. Nothing is precomputed.

## 6. Roles

`icon_admin.group_icon_admin`, "Business Administrator". The full reasoning,
every boundary and where each is enforced, is in `docs/SECURITY_AND_ROLES.md`.
In short: it inherits Store Manager plus the operational standard groups it
needs, it never implies `base.group_system` or `base.group_erp_manager`, and
`models/res_users.py` refuses server-side any attempt to grant a technical
group — which covers the form, RPC and a hand-made request alike.

The system administrator gains this group (through
`base.group_system.implied_ids`) so it can use the workspace, and a companion
record rule gives it back unrestricted access to user records. It loses nothing.

## 7. Application hiding

`models/ir_ui_menu.py` overrides `_load_menus_blacklist`, which is Odoo's own
hook for this (`hr` uses it to hide Employees). It filters **per user at load
time**: no standard menu record is edited, and no other user's navigation
changes. The technical administrator is explicitly exempt, and nothing is
uninstalled — the modules stay installed because the panel reads their models
every day.

## 8. The landing page

`res_users._icon_apply_admin_home_action()` sets `action_id` (Odoo's supported
"Home Action") to the dashboard for non-share users who have the business
administrator group, lack `base.group_system`, and have not chosen a home action
of their own. Logging in opens the dashboard, not Discuss.

## 9. Tests

46 automated tests, all executed. See `docs/TEST_REPORT.md` for the commands,
the output and what is still untested.
