# Known issues and missing features

Audience: developers and whoever plans the next iteration.

Each item below is something the target design asked for that the current system
cannot honestly deliver, or a rough edge found while building. Nothing was
faked to fill a gap: no empty screens, no placeholder workflows, no models
invented so a menu would look complete.

## Missing features

### 1. Marketplace ads have no pending-approval state

`icon.marketplace.listing` has no "pending approval" or "awaiting moderation"
state. An ad is published when the customer posts it. **Ad Moderation** therefore
shows the ads that need attention for the reasons that do exist — reported,
flagged, closed — and the dashboard has no "pending approvals" figure, because
there is nothing to count.

To add real pre-publication moderation: a state field on the listing, a mobile
API change so a new ad starts unpublished, and a decision about what happens to
the ads already live. That is a product change, not a reporting change.

### 2. No Business Settings screen

The target navigation included a Business Settings entry. There is no model
behind it: the iCON modules keep their configuration in `icon.store`,
`icon.buyback.question`, `icon.repair.issue` and `icon.refurb.check`, all of
which have their own entries under **Configuration**. A "Business Settings"
screen would have been either a duplicate of those or an empty page, so it was
left out.

### 3. No separate Pickup Agent, Technician, Moderator or Accountant roles

The existing modules do not distinguish them. Pickup agents and technicians are
both `icon_base.group_icon_user`, told apart by the `agent_id` /
`technician_id` field on the record rather than by a group. Moderation is a
Store Manager activity, and there is no accounting role in the iCON modules at
all.

Creating four groups with no access rules behind them would have looked like
security without being any. Doing it properly means designing record rules per
role (an agent sees their own pickups, a technician their own jobs) and checking
them against the staff app endpoints, which reach these records with the staff
user's own rights.

### 4. Customer History is smart buttons, not a screen

The target design listed Customer History as a navigation entry. It is
implemented as three buttons on the customer form — sell requests, repairs,
marketplace ads — each opening the existing filtered list. A separate screen
would have needed a record to list and there is no "history" record; the
customer *is* the record.

## Rough edges

### 5. Empty menu folders left in `icon_base`

`icon_base.menu_icon_operations`, and the equivalent folders for the mobile app
and the store home, are empty now that their children have been reparented.
They never reach the browser — Odoo's `_visible_menu_ids` only makes a menu
visible if it or a descendant has an action the user can read — so there is no
user-visible effect.

They were left in place deliberately: deleting another module's data records
from `icon_admin` breaks when `icon_base` is next updated, since its XML would
recreate them. The clean fix is to remove them from `icon_base`'s own data file
in a future change to that module.

### 6. Stale `__pycache__` in `icon_mobile_api/tests`

`addons/icon_mobile/icon_mobile_api/tests/__pycache__` contains compiled files
for test modules whose `.py` sources no longer exist. They are inert — Python
ignores a `.pyc` with no source under a normal import — but they are confusing
when looking for the module's tests, of which there are now none.

`__pycache__/` is already in `.gitignore`, so this is only a local directory,
not something in the repository. Worth deleting on the machine; not removed as
part of this change because it is unrelated to the administration panel.

### 7. The mobile API has no automated test suite

`icon_mobile_api` ships no Python tests. The regression evidence in
`docs/TEST_REPORT.md` comes from a comparison harness written for this change,
which lives in a scratch directory rather than in the repository.

Promoting it to `icon_mobile_api/tests/test_api_contract.py` as an `HttpCase`
would turn a one-off comparison into a permanent guarantee, and would catch a
response-shape change in CI rather than by hand. That is the single highest-value
follow-up in this list.

### 8. Browser tests need `websocket-client`

Odoo skips `HttpCase` browser tests when `websocket-client` is not importable,
and it is **not** installed in this machine's bundled Odoo Python. The skip is
silent enough to be mistaken for a pass: the suite reports success while the
tours never ran.

It was installed into a scratch directory and injected with `PYTHONPATH` for the
test runs. For anything repeatable, install it into the environment that runs the
tests and assert the tours ran, not just that the suite was green.

### 9. `dbfilter` makes it easy to point tests at the live database

`.local-native/odoo.conf` sets `dbfilter = ^icon_native_dev$`. A test run started
with `-d icon_admin_test` still serves HTTP from the live database unless
`--db-filter` is overridden, which is exactly the mistake recorded in section 6
of `docs/TEST_REPORT.md`.

Always pass `--db-filter="^<test database>$"` when running browser tests. A
separate `odoo.test.conf` with no `dbfilter` and a different `http_port` would
remove the trap altogether.

### 12. The live database has no Business Administrator user yet

The role is installed, but the only account holding it is the system
administrator, by implication. Until the shop's own administrator account exists,
nobody is actually using the restricted role, so none of its boundaries are being
exercised in practice.

Create it in **Settings → Users** as the system administrator: a new user with
the *Business Administrator* role under the iCON privilege and no Settings
access. The new account's first login opens the dashboard automatically.

## Not a defect, but worth knowing

### 10. Two people can see different dashboard totals

The dashboard does not use `sudo()`, so figures obey the caller's record rules.
That is deliberate and the dashboard says so in its own footnote. It does mean a
total is not a single global truth; it is what that user may see.

### 11. Ordinary staff lost access to unreported marketplace chats

A new record rule restricts `icon_base.group_icon_user` to conversations that
were reported or closed. This is a privacy improvement and a **restriction** of
previous behaviour, which is worth announcing to the team before deployment.
`docs/DATABASE_MIGRATION.md` names the two rules to delete if the old behaviour
is needed.
