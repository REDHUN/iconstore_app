# iCON Store administration — user guide

Audience: the people who run the iCON Store day to day. No technical knowledge
is assumed.

## Signing in

Open Odoo in a browser and sign in with the account the system administrator
gave you. You land on the **iCON Store dashboard**.

If you ever end up somewhere else, click **iCON Store** in the top bar.

## The screen

* **Left:** the iCON Store navigation. Click a heading to open its list of
  screens. The double arrow at the top of it shrinks the navigation to icons
  only, which gives the content more room; click it again to bring the words
  back. Your choice is remembered.
* **Middle:** whatever you opened. This is ordinary Odoo, so search, filters,
  **Group By**, the pager, **Export** and the message history at the bottom of a
  record all work exactly as they do elsewhere.
* **Top:** the breadcrumb trail. The browser's back button works too.

On a tablet the navigation is hidden until you tap the ☰ button under the top
bar.

## The dashboard

The dashboard reads live figures from the database every time you open it.

**The date buttons** — All time, Today, Yesterday, Last 7 days, This month, Last
month, Custom — change the period for everything that has a date. Stock levels
and other "right now" figures ignore the period, because a snapshot has no date
range. If you have more than one store, a **Store** selector appears next to the
dates.

**Money** shows four totals. The wording under each one tells you exactly what
it counts, and it is worth reading once:

* **Store revenue** counts confirmed customer orders only, without tax. A
  quotation nobody has confirmed is not revenue.
* **Buyback expense** is what was actually paid out to sellers. A price you
  quoted is not an expense until you pay it.
* **Awaiting payout** is money you owe: devices you have collected and not yet
  paid for. It is listed separately because it is not an expense yet.

**Needs attention** is the part that asks you to do something — pickups with no
agent, repairs with no technician, reported ads, and so on. Rows only appear
when there is something in them, so an empty list genuinely means nothing is
waiting. Click a row to open exactly those records.

**The count cards** below are the same idea per area. Click any card to open the
matching list, already filtered to what the card counted.

**Trends** draws activity over time and the breakdown by status and brand.

Two things to know about the figures: they respect your access rights, so two
people may legitimately see different totals, and nothing on the dashboard is
hardcoded — if a number looks wrong, the records behind it are wrong, and
clicking through will show you which.

## What is where

**Buyback** — the phones customers sell to you.
* *Sell Requests* — every request, at every stage. The status column spells the
  stage out in full.
* *Pickup Management* — requests scheduled for collection.
* *Device Inspections* — devices collected and being checked.
* *Purchases & Payments* — what is owed and what has been paid.

**Repairs**
* *Repair Bookings*, *Repair Jobs* (in progress), *Repair History* (finished),
  *Repair Price List*.

**Online Store**
* *Refurbished Phones* — the handsets you sell in the app.
* *Customer Orders* — orders placed through the app and the webshop. Open an
  order and press the dark button for the next step. First *Packed*. Then
  *Shipped* if a courier takes the phone (fill in the courier and the tracking
  number), or straight *Out for Delivery* if your own staff bring it. At the
  end *Delivered*. The customer gets a message in the app each time.
  *One Step Back* undoes a wrong press. If you cancel an order that was paid, a
  yellow line reminds you to refund it; press *Handled* when that is done.
* *Returns*.

**Marketplace** — customer-to-customer ads.
* *Marketplace Ads* — every ad.
* *Ad Moderation* — the ads that need a decision.
* *Reports & Complaints* — ads customers have reported.
* *Marketplace Chats* — buyer and seller conversations. Ordinary staff only see
  a conversation once it has been reported or closed; private conversations stay
  private. Store managers can see all of them for moderation.

**Inventory**
* *Device Units (IMEI)* — individual handsets. The IMEI stays unique; the system
  will refuse a duplicate.
* *Available Stock*, *Stock Movements*, *Warehouses*.

**Catalog**
* *Device Models*, *Variants & Buyback Prices*, *Brands*, *Buyback Prices*.

**Customers** — *Customer List*. Open a customer and the buttons at the top
right of the form show their sell requests, repairs and marketplace ads.

**Staff**
* *Staff Members* — create and edit staff accounts and their iCON roles.
* *Pickup Agents*, *Technicians*.

**App Management** — what the mobile app shows.
* *Store Banners*, *Store Categories*, *App Sessions* (sign-ins, which you can
  revoke), *App Notifications*.

**Reports** — Sales, Buyback, Repair, Inventory, Marketplace, Customer, Store,
and performance per pickup agent and per technician. Each one is a normal Odoo
report: drag fields around, switch between table and chart, and export.

**Configuration** — *Stores*, *Condition Questions*, *Repair Issues*, *Quality
Check Points*, *Store Home*, *Mobile App*.

## What you cannot do, and who to ask

You can run the business. You cannot install or remove apps, change Odoo's
technical settings, edit security groups or touch the database. That is
deliberate: those actions can break the customer app, and they belong to the
system administrator. Ask them if you need one.

You can create staff accounts and give them iCON roles. You cannot make anyone
a technical administrator, including yourself — Odoo will refuse and tell you to
ask the system administrator.

## If something looks wrong

* A figure you do not believe: click it. The card opens the records it counted.
* An empty screen: check the filters in the search box first. A grey facet means
  a filter is still applied.
* An error message you cannot get past: note what you clicked and tell the
  system administrator. Nothing you can reach from this panel can damage the
  database.
