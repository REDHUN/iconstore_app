# Security and roles

Audience: developers and whoever reviews access control for the iCON Store.

## 1. The two administrators

| | System Administrator | iCON Business Administrator |
| --- | --- | --- |
| Group | `base.group_system` | `icon_admin.group_icon_admin` |
| Job | keeps Odoo running | runs the shop |
| Apps, module installation | yes | no |
| Settings, technical menu | yes | no |
| Security groups, access rights, record rules | yes | no |
| Database management | yes | no |
| Server actions, scheduled actions, system parameters | yes | no |
| Buyback, repairs, store, marketplace, inventory, catalog | yes | yes |
| Customers, staff accounts, app content, business reports | yes | yes |

The existing system administrator account was **not restricted in any way**. It
keeps every right it had. `base.group_system` gains
`icon_admin.group_icon_admin` through `implied_ids`, so it can also use the new
workspace; granting it to the group rather than to the `admin` user means any
future system administrator gets it too.

## 2. What the business administrator is made of

```xml
<record id="group_icon_admin" model="res.groups">
    <field name="implied_ids" eval="[
        Command.link(ref('icon_base.group_icon_manager')),
        Command.link(ref('base.group_partner_manager')),
        Command.link(ref('sales_team.group_sale_salesman_all_leads')),
        Command.link(ref('purchase.group_purchase_user')),
        Command.link(ref('stock.group_stock_user')),
        Command.link(ref('stock.group_stock_manager')),
        Command.link(ref('account.group_account_invoice')),
    ]"/>
</record>
```

Store Manager brings the whole existing iCON access model with it, unchanged.
The standard groups on top are the ones the reused Odoo models need: contacts,
sales, purchase, stock and customer invoices. **Every one is an operational
group; not one is a configuration or settings group.** In particular
`stock.group_stock_manager` is Inventory's operational administrator, which has
nothing to do with Odoo's technical administration.

Existing staff security is untouched: Staff / Technician and Store Manager keep
exactly the rights they had, and the pickup agent and technician workflows
behave as before.

## 3. Menu hiding is not security

Three independent layers do the actual work, and only the third is about menus.

### Layer 1 — access rights (`ir.model.access`)

The business administrator never receives read access to `ir.model.access`,
`ir.rule`, `res.groups`, `ir.module.module`, `ir.cron`, `ir.config_parameter`,
`ir.actions.server` or the rest of the technical models. Those are
`base.group_system` territory and stay there. Tests assert each one.

`security/ir.model.access.csv` grants exactly six rows — the dashboard, the
marketplace thread and message models, app sessions, refurbishment checks, and
`res.users` (read, write, create; **never unlink**, because an account that has
done work is archived, not deleted).

### Layer 2 — record rules (`ir.rule`)

* **Private buyer/seller conversations.** Plain staff (`group_icon_user`) could
  previously read every marketplace message. Moderation only ever needs the
  conversations that were reported or already closed, so that is all they may
  read now:
  `['|', ('is_closed', '=', True), ('listing_id.report_count', '>', 0)]`.
  A companion unrestricted rule for `group_icon_manager` keeps full moderation
  access. Group rules are OR'd across a user's groups, which is what makes that
  pair work. The mobile API is unaffected: the customer endpoints reach threads
  through `sudo()` with their own ownership checks.
* **Multi-company boundaries** on `icon.mobile.token` and `icon.device.model`.
* **Technical administrators' user records** are out of reach, below.

### Layer 3 — menus

`ir_ui_menu._load_menus_blacklist()` hides unrelated applications **for this one
role only**, per user, at load time. Nothing is hidden globally, no standard
menu record is edited, and nothing is uninstalled.

Hidden for the business administrator: Discuss, Sales, Purchase, Inventory,
Accounting, Repair, Website, Dashboards, Link Tracker, Contacts and Apps. The
business work inside them is reached through the iCON Store menus instead.

Apps is on that list for a reason worth recording: in Odoo 19
`base.menu_management` carries no group and `ir.module.module` is readable by
any employee, so only the install buttons are gated on Settings. The menu was
genuinely visible until it was blacklisted. Installing anything still requires
the system administrator regardless of menus.

## 4. Privilege escalation

Creating and editing staff accounts is part of the job, so the role can write
`res.users.group_ids` — and nothing in Odoo stops a user from granting itself a
group it does not have. Two mechanisms close that door.

### Server-side refusal

`models/res_users.py` overrides `write` and `create`:

```python
TECHNICAL_GROUP_XMLIDS = (
    'base.group_system',        # Settings: Apps, technical menu, users and groups
    'base.group_erp_manager',   # Access rights
)
```

`_icon_technical_group_ids()` returns those groups **plus every group whose
`all_implied_ids` contains one of them**, so a wrapper group that implies
`group_system` is refused as well. `_icon_added_group_ids(vals)` understands a
bare id, `(4, id)`, `(6, 0, ids)`, `'link'` and `'set'`, on both `group_ids` and
`all_group_ids`, and treats a command it does not recognise as suspicious rather
than waving it through. Removing a group is always allowed.

Because this is in `write`/`create`, it applies to the form view, direct RPC, an
XML-RPC client and a hand-made HTTP request identically.

`base.group_no_one` ("Technical Features") is deliberately **not** on that list.
In Odoo 19 it is implied by `base.group_user`, so every employee already has it
and the tools it unlocks are gated on debug mode, not on the group. Listing it
would have made every ordinary staff group look like an escalation and blocked
the role from doing its actual job. A test pins that distinction.

### Record rule

```xml
<field name="domain_force">[('all_group_ids', 'not in', [user.env.ref('base.group_system').id])]</field>
```

on write, create and unlink for `group_icon_admin`. Business administrators
cannot see, change the password of, or archive a technical administrator's
account. A rule domain is evaluated at runtime rather than at load, which is why
the group is looked up through `user.env.ref` and not `ref()`.

`rule_res_users_system_admin` is the OR-companion that gives
`base.group_system` back unrestricted access to every user record, since the
system administrator now inherits the business administrator role.

### The route through the groups themselves

`res.groups`, `ir.rule` and `ir.model.access` are unreachable (layer 1), so the
role cannot edit a group it already has in order to give that group technical
rights.

## 5. Tested, not asserted

26 security tests were executed against a restored copy of the production
database. They cover, among others:

* the role's exact composition, and that it does **not** have `group_system`;
* that it can read and write every business model it needs;
* that it cannot reach `ir.model.access`, `ir.rule`, `res.groups`,
  `ir.module.module`, `ir.cron` or `ir.config_parameter`;
* that it cannot grant `group_system` to itself or to anyone else — via
  `(4, id)`, via `(6, 0, ids)`, via `all_group_ids`, via a wrapper group that
  implies it, or at `create` time;
* that it **can** still manage ordinary staff roles;
* that the system administrator keeps technical access, gains the workspace, can
  still grant any group, and can still read other system administrators;
* that applications are hidden per user and other users' menus are untouched;
* that plain staff see only flagged marketplace chats while moderators see all;
* that the dashboard refuses callers outside the shop team.

Access was checked at the data layer, through the ORM as the restricted user,
which is the same path a direct URL, an RPC call or a hand-made request takes.
`docs/TEST_REPORT.md` has the commands and the output.

## 6. Roles that were asked for and not created

The target structure mentioned separate Pickup Agent, Technician, Moderator and
Accountant roles. The existing modules do not have them: pickup agents and
technicians are both `icon_base.group_icon_user` distinguished by the
`agent_id` / `technician_id` field on the record, moderation is a Store Manager
activity, and there is no accounting role in the iCON modules at all.

Inventing four groups with no access rules behind them would have looked like
security without being any. They are recorded in `docs/KNOWN_ISSUES.md` as
missing features instead.

## 7. `sudo()`

`icon_admin` uses `sudo()` in exactly four places, all of them in
`models/res_users.py`, and none of them on a business figure:

* resolving the ids of the technical groups for the escalation guard;
* reading those groups' names for the error message the guard raises;
* applying the home action after a group change, and after a user is created —
  writing `action_id` is bookkeeping the acting user has no reason to be able to
  do by hand.

No screen and no number in the panel is shown through `sudo()`. The customer
history counts on a contact were changed to drop it: they are read with the
caller's own rights, so the figure always agrees with what the button beside it
opens, and a user who cannot read the model sees zero instead of a count they
cannot act on. Two tests cover that.
