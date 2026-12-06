# Navigation proposal — iCON Customer

**Status: approved and shipped, except section D.** The user approved this
diff on 2026-12-06; sections A, B and C are built and verified on an Android
emulator. Section D (named routes and deep links) is **not** built -- this
document orders it after C, and it remains open as `FINDING-003`.

This file is kept as the record of what was proposed and what was decided.
What shipped is described in `MOBILE-DESIGN.md` §4.

It addressed four findings: `001` (three different bottom bars) **fixed**,
`029` (the sell flow is unreachable) **fixed**, `002` ("Profile" opens
"Account") **fixed**, and `003` (no named routes or deep links) **still
open**.

---

## 1. The problem, stated plainly

The bottom of the screen means three different things depending on which
service you are in.

```
Store        [ Home   Search   Profile ]          3 tabs
Marketplace  [ Browse Chats (+) My ads  Saved ]   5 tabs + FAB — REPLACES the above
Repair       (nothing)                            no bar at all
```

Switching service silently changes the user's navigation model. Going from
Store to Marketplace takes away Search and Profile and substitutes five
unfamiliar destinations. Going to Repair takes the bar away entirely. Dropped
onto Marketplace cold, "where am I in the app" and "how do I get back to my
account" have no answer on screen — the Trunk Test fails on Q3 and Q4.

Separately, a whole capability is built and cannot be reached.

---

## 2. Current

```
MainShell
├── bottom tabs: Home · Search · Profile
└── Home → ServiceBar (segmented): Store · Marketplace · Repair
      ├── Store        → keeps the shell bar
      ├── Marketplace  → swaps in Browse · Chats · (+) · My ads · Saved
      └── Repair       → hides the bar

Reachable by push: product list, product details, cart, checkout, login,
listing details, post listing, chat thread, location picker, orders, order
detail, repairs, repair detail, notifications, stores, profile, my listings

Unreachable (no construction site anywhere in lib/):
  SellStartScreen → sell variant → sell questions → sell quote → sell booking
  SellRequestsScreen → sell request detail
```

Two navigation layers, three bottom-bar identities, one orphaned flow.

---

## 3. Proposed

One persistent bottom bar. The segmented ServiceBar goes away — the services
become what they actually are, top-level destinations.

```
MainShell — one bottom bar, always present, never swapped:

  [ Store      Market      Repair      Sell       Account ]
    storefront  tag         wrench      rupee      person

Store      the refurbished catalogue (today's Store service)
Market     the C2C marketplace (today's Marketplace service)
Repair     the repair funnel (today's Repair service)
Sell       sell to iCON — the orphaned flow, given its front door
Account    today's Account screen, with the per-user lists gathered into it

Per-service header actions (unchanged behaviour, just relocated):
  Store    search field (already inline) · notifications · cart
  Market   search field (already inline) · chats · post-ad
  Repair   search is not meaningful here · my repairs

Moved under Account → "Your activity":
  My orders · My marketplace ads · Saved ads · Sell requests · Repairs

Removed:
  the segmented ServiceBar      (its three options become tabs 1-3)
  the Marketplace-only 5-tab bar (its five destinations are redistributed)
  the dedicated Search tab       (every service already has its own search
                                  field in the header; a global tab that
                                  searches only the Store was misleading)
```

### Why five tabs and not four

Four would mean folding Sell into Market. They are different products: Market
is person-to-person with chat and no money through iCON; Sell is a quote from
iCON with a pickup and a payout. Merging them is what buried Sell in the first
place. Five labelled tabs with no centre FAB is within Material's guidance.

---

## 4. Everything that must not change silently

| Item | Verdict |
|---|---|
| **Deep-link paths** | None exist. Nothing external can break. |
| **Route names** | None exist — navigation is imperative `Navigator.push` throughout. No named route to rename. |
| **Tab order** | **Changes.** Home/Search/Profile → Store/Market/Repair/Sell/Account. This is the main thing being approved. |
| **Tab icons** | **Change.** Four new, `person` retained for Account. |
| **The lime (+) FAB** | **Removed from the bar.** This is a learned gesture and the biggest regression risk — see mitigation below. |
| **`MainShell.goToTab` / `goToSection` / `goToLegacyTab`** | Safe. Grepped: **no callers anywhere outside `main_shell_screen.dart`.** They are dead back-compat shims for a 5-tab layout that no longer exists. |
| **`ShellTab` enum** | `{browse, search, profile}` → `{store, market, repair, sell, account}`. Internal only; persisted nothing. |
| **`initialService` / launcher handoff** | `LauncherViewModel.initialService` maps 0/1/2 onto the first three tabs. Mapping preserved, no migration needed. |
| **Form field semantics** | Untouched. |
| **Saved ads, cart, auth** | Untouched — they live in `MarketState`, `CartState`, `AuthState`, not in navigation. |

### Mitigating the FAB removal

The centre (+) is how sellers post an ad today. It does not disappear as an
action, only as a tab:

1. The **"Selling your phone? · Post ad"** banner already sits above the fold
   on Market and stays.
2. A **post-ad action in the Market header**, where the chats icon is now.
3. **My marketplace ads** (Account) keeps its "Post a listing" button.

No state migration is required: nothing about the tab bar is persisted.

---

## 5. Proposed Nav Read, after

```
Launcher ─ splash ─ onboarding (first run) ─┬─ staff → Jobs
                                            └─ customer → MainShell

MainShell  [ Store · Market · Repair · Sell · Account ]   ← one bar, always

Store    → product list → product details → cart → checkout → (login gate)
Market   → listing details → chat thread
         → post listing (header action / banner)
Repair   → brand → model → issues → booking → repair detail
Sell     → variant → questions → quote → booking          ← newly reachable
Account  → Your activity: orders · ads · saved · sell requests · repairs
         → More: notifications · find a store · server · log out
         → profile (edit)
```

Trunk Test after: every screen has a visible, constant bar naming where it sits
and a one-tap route to Account.

---

## 6. If you want less

The proposal splits cleanly, in increasing order of blast radius:

- **A — Sell only** (`029`). Add "Sell requests" to Account's "Your activity"
  and a Sell entry point. Touches two files, changes no tab. Makes a finished
  capability reachable. *Recommended even if you reject everything else.*
- **B — Rename** (`002`). Tab label "Profile" → "Account" so it matches its
  screen. One line.
- **C — Unify the bar** (`001`). The full change above.
- **D — Named routes** (`003`). Introduce a router and real deep links. An
  architectural change, best done after C so the destinations are settled.

---

## 7. How it was verified

- `flutter test` — 149 existing tests, including `ui_smoke_test.dart`'s
  "marketplace bar switches between browse, chats, my ads and saved", which
  **will need rewriting** as part of C; it encodes today's structure.
- A live pass on the emulator: every tab root, deep-entry into one detail
  screen per service, Android system back from each, and the Trunk Test on all
  five roots.
- A regression run of the rubric, with the delta recorded in
  `design-baseline.json`.
