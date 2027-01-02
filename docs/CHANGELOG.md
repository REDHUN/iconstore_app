# Changelog

## 2027-01-01 — A message about each new Marketplace ad

### Added (Odoo)

* When a customer posts an ad, every other customer who is logged in to the app gets a notification, "New phone in the
  Marketplace". It opens the ad. The seller gets none, and somebody whose saved alert matched gets only that one.
* A scheduled job sends them (*iCON: tell customers about new ads*), so posting an ad does not get slower. Switch the job
  off to stop these messages. An ad that is sold, removed or hidden before its turn is skipped. Ads from before this
  change, ads that staff or a tool add, and ads that are edited or renewed are not announced.
* The message reaches every version of the app. An app from before the 2027-01-01 builds opens the list of notifications
  instead of the ad.

### Fixed (Odoo)

* A phone that was used by two customers could get the messages of both. It now belongs to who logged in last.

## 2027-01-01 — The small messages at the foot of the page

### Changed (customer app)

* All small messages are one white card with an icon: done, a problem, removed, a note, or news from the shop
  (`showAppMessage` in `lib/ui/components/app_feedback.dart`, sizes in `lib/theme/app_message.dart`). They follow the
  theme from Odoo. No other file makes a `SnackBar`.
* "Undo" has a line that shows how long it is still there. News waits until a message with "Undo" is gone.
* News has its title and its text on lines of their own, and an icon for what it is about.

### Fixed (customer app)

* A message with "Undo" or "View" stayed until somebody closed it. It now goes after 5 or 8 seconds. With a screen
  reader it stays until it is used or closed.
* "View" opened a second page of an order that was open already. Now the open page loads itself again, also when the
  phone showed the news. The same for a repair, a sell request and a chat (`lib/common/open_pages.dart`).
* News about a Marketplace ad led to the list of notifications, and the row there did nothing. It opens the ad. A row
  about a chat opens the chat (`lib/common/shop_news.dart`).
* "Alert saved" looked like an error.

## 2027-01-01 — E-mails to the administrator

### Added (Odoo)

* The administrator gets an e-mail for a new order (an online order once it is paid), a new sell request, a new repair, a
  request the customer cancels, an order that needs attention, and a reported Marketplace ad. Nobody else gets one.
* They go through Brevo's API (`icon_admin/models/icon_admin_email.py`). A scheduled job sends them, so a customer never
  waits for it, and tries again what failed. Nothing is sent until the key and the addresses are filled in under
  *Settings > E-mail Notifications*. Each kind can be switched off there.

## 2027-01-01 — Messages as notifications of the phone

While the app was open, a push message was only a bar at the bottom of the page. On Android it is now a notification
of the phone, as it is when the app is closed (`lib/services/phone_notifications.dart`). Both use a channel of their
own, "Orders and messages", that slides in at the top, and the iCON logo as the small mark. The bar is still there for
a customer who switched notifications off. New package: `flutter_local_notifications`. The phones need a new build.

## 2027-01-01 — Deleting an account, and the terms and privacy pages

### Added (customer app)

* Account has "Delete my account". It asks first, and says why when it has to wait, such as for an order on its way.
* "Terms" and "Privacy policy" on the login page are links. Account has them too, under "More".

### Added (Odoo)

* `POST /api/v1/me/delete`. The website's own "delete account" does the same: login, ads with their photos, chats, saved
  items and alerts go at once, and so do the phone number and the e-mail address. Finished orders, repairs and phones we
  bought stay, with the name and address. Unpaid orders are cancelled. Staff accounts are refused.
* The pages `/privacy-policy`, `/terms-of-use` and `/delete-account`. They can be edited on the website, and an upgrade
  does not change them back.

## 2027-01-01 — The new "Sell your phone" ad pages

### Changed (customer app)

* Posting an ad in the Marketplace is three short steps: photos and phone, condition, price and contact. They have the
  sky of the shop's header and a light sheet, like the Sell pages. The Back button goes one step back.
* All six places for photos are in view, and the first photo says "Cover". A tap on another photo can make it the cover.
* The sizes are buttons. "Other size" opens a field for any other size.
* The price has its commas while it is typed, as in the offer of a chat.
* An ad that is edited has "Save changes" on every step.
* The pages follow the theme from Odoo. What is sent to the server and the page after posting are as before.

### Added (customer app)

* "Leave without posting?" when something was filled in. Nothing is asked when nothing was changed.

### Fixed (customer app)

* What is missing stands under its own field, and the page goes to the first one. It was one message at the bottom.
* A search for a model waits until the typing stops, and an old answer can not replace a newer one.
* An error in the search for a model fits the sheet, also with the keyboard open.
* Deleting a comma in a price, also in the offer of a chat, takes the digit before it.

### Removed (customer app)

* `PostPhotoStrip` and `LocationField`. Nothing used them any more.

## 2026-12-29 — The new error and empty pages

### Changed (customer app)

* The pages that say "no connection", "something went wrong" and "nothing here yet" have the look of the empty cart, with
  new pictures that stand still. On a small phone the picture gets smaller, and the words and the button stay whole.
* "You are offline" is "No connection" now, because the phone may have internet when the shop does not answer. The button
  says "Try again" everywhere.
* Without phones to show because of an error, the list of phones has no sorting, and the Marketplace has no filters, number
  of phones, sorting or map switch. They come back with the phones.
* Two quick taps on "Try again" send one request. Where the error stays in view, the button says "Trying...".

### Fixed (customer app)

* The Marketplace and the chats said "Something went wrong" when there was no connection.
* An error without a status was shown as being offline.
* "Unexpected server response (502)." is not shown to customers any more, on any page. A debug build prints it.
* An error answer without any details could not be read by the app.

### Removed (customer app)

* The green pictures of these pages, and the kinds `cart`, `noLocation` and `outOfStock`, which no page used.

## 2026-12-27 — The new list of phones

### Changed (customer app)

* The page that lists the phones of the shop has the sky of the shop's header and a light sheet. The Back button, the
  search and the bag stay at the top while the phones scroll. On its side, or with the keyboard open on a small phone,
  the row with the title scrolls away with them.
* The brands are white cards with their logos. The chosen one has a line round it and is in view when the page opens.
* A phone has a pale panel with the whole phone in it, its name without the brand, its condition, its colours and its
  price. The prices of two phones beside each other stand on one line. With large text there is one column.
* The number of phones is the one the server sends. It was the number of phones that were loaded, such as "20+ phones".
* "Sort by" has a Close button and rows with a round mark. The five choices are as before.
* The page follows the theme from Odoo. The home page and the search look as before.

### Added (customer app)

* "Filters", with the budgets of the shop. The button says how many phones there are before it is pressed. A budget that
  is on stands above the phones, and a tap takes it off. The brand, the search and the sorting stay.
* A page that was opened for a budget shows that budget in the same place.

### Fixed (customer app)

* The filter button opened "Sort by". It opens "Filters" now.
* The title kept the name of the brand the page was opened for, also after another brand was chosen. A page that was
  opened for a collection, a category, a budget or a condition keeps its title, as long as that budget or condition is
  on.
* The brands on this page never showed their logos, because the app read them from the wrong field.

### Removed (customer app)

* `CartButton`, `IconActionButton` and the old sheet for the sorting. Nothing used them any more.

## 2026-12-27 — The new Sell and Exchange pages

### Changed (customer app)

* Selling a phone, and giving one in exchange, has the sky of the shop's header and a light sheet on every page: the
  brand, the phone, the storage, the questions, the price, the booking and the request.
* The first page has a Back button only when there is a page to go back to.
* The price stands on a light orange card with the phone. "How we got here" is under it, open at the start, and adds up
  to the price.
* The booking has two cards for pickup and store, larger fields, and days and times that are easy to press. A store
  shows its opening hours when there are any.
* The request has its steps, the phone and the details in cards. Its number stands once, under the title.
* All of it follows the theme from Odoo. The questions, the way the price is worked out, the login before the booking
  and the exchange credit in the cart are as before.

### Fixed (customer app)

* A pickup or a repair could be booked for a time that was already over, such as "Today, 9 AM - 12 PM" in the evening.
  Such times and days are pale now and cannot be chosen, and the time is looked at again when the button is pressed.
* The page of a phone that is brought to a store spoke of a pickup and an agent. It has the words of a store now, with
  its name and address and without a pickup time.

### Removed (customer app)

* The navy header (`NavyHeader` and `PageHeader.navy`), `StepProgress`, `OptionRow` and `AppExchange`. Nothing used them
  any more.

## 2026-12-27 — The new chat page

### Changed (customer app)

* The chat between a buyer and a seller has the sky of the shop's header and a light sheet. At the top are the name and
  whether the other person is the seller or the buyer, and under it a card with the phone.
* "Make an offer" is on that card. It opens a sheet from the bottom, with the phone and the amount with its commas.
* The warning about advance payments stands over the messages in every chat, also before the first message.
* A short chat stands right above the message box. Messages in a row of one person and one time have the time once.
* The page no longer moves for somebody who reads further up, only when there is a new message.
* With the keyboard open on a small phone the card of the ad makes room first, then the quick replies, and then the
  warning scrolls with the messages.
* A screen reader says who wrote each message and when, and reads a new one from the other person by itself.
* The words that are sent, the refresh every 8 seconds, the login and the limit of 2000 letters are as before.

### Removed (customer app)

* `ChatListingStrip`. Nothing used it any more.

## 2026-12-27 — The new Seller hub and Account pages

### Changed (customer app)

* The Seller hub has the sky of the shop's header and a light sheet. "What are you selling?" is a card with the phone
  field, "Want cash today instead?" and the shortcuts stand under it, and an ad has a card with its photo and its
  buttons.
* Account has the same sky, a card with who is logged in, picture tiles for "Your activity", and "More". When it was
  opened from another page it has a Back button, which it did not have.
* The address of the server is no longer shown to customers. The row is there in a debug build, or in an app built with
  `--dart-define=SHOW_SERVER=true`. A phone where it was changed before keeps its address.
* Both pages follow the theme from Odoo. What the buttons do and what asks for the login are as before.

### Fixed (customer app)

* Closing the window with the address of the server gave an error in a debug build.

### Removed (customer app)

* `MarketProfileDashboard`, `GroupCard` and `GroupTile`. Nothing used them any more.

## 2026-12-27 — The steps of an order

### Added (Odoo)

* A store order has the steps Packed, Out for Delivery and Delivered. The next step is one button on the order, and
  "One Step Back" undoes a wrong press. The delivery has the same buttons.
* A courier's parcel has the step Shipped too, between Packed and Out for Delivery. It asks for the courier and the
  tracking number. A phone that our own staff bring skips it, and its customer does not see it.
* An order that is not paid, or whose old phone is not collected yet, cannot leave the shop.
* The customer gets a message in the app at every step, and when an order is cancelled or returned.
* Customer Orders shows the status of every order and has the filters To Pack, Packed, Shipped and
  Out for Delivery.
* The app gets more fields for an order: `stage`, `can_pay`, `refund_due`, `steps` and `shipments`. No field was changed
  or removed.

### Changed (Odoo)

* An online order that the staff confirm before it is paid stays "Pending". The customer can still pay for it in the
  app, and an invoice that is already posted is paid by that payment.
* Cancelling a paid order puts "refund it" on the order and makes a task for the staff.
* Cancelled orders stay in My orders, and an order whose phone came back says "Returned".

### Changed (customer app)

* The page of an order shows its steps, the courier, the exchange credit, and the refund of a cancelled order. A press
  on the tracking number copies it.
* "Order placed" and "Repair booked" show the number of the order or the booking, not the internal id.
* A message about an order opens the order.

## 2026-12-27 — The new cart

### Changed (customer app)

* The cart has the sky of the shop's header and a light sheet, as the Repair pages do. The top says how many items
  there are.
* A phone has a card with its photo, its name and, on a line of its own, its colour and storage. With two or more it
  also says what one costs. The name in the order is the same as before.
* With an exchange, a peach card names the old phone, and a small list shows how the total is made. Without one there is
  the exchange card of the product page.
* The empty cart shows the bag of the welcome screens.
* The page follows the theme from Odoo. The limit of 10, Undo, the login before the checkout and the exchange are as
  before.

### Removed (customer app)

* `ExchangeOfferCard` and `TotalBar`. Nothing used them any more.

## 2026-12-27 — The new page of one phone in the Marketplace

### Changed (customer app)

* A phone from the catalogue stands whole on light blue, and a seller's own photo fills the area. There are dots only
  when there is more than one photo.
* The price, the name and the place are on a white sheet. After scrolling, the price and the name are in the bar at the
  top too.
* The details are tiles, and the bill and the box have a card of their own. What the seller did not fill in has no tile.
  The brand is shown only when the model is missing.
* Call, WhatsApp and "Chat with seller" stay at the bottom. My own ad has Remove, Edit and "Mark as sold" there.
* The page follows the theme from Odoo. The calls to the server, the login and the WhatsApp message are as before.

### Removed (customer app)

* `ListingSafetyBox`. The page now uses the "Buy safely" card of the Marketplace.

## 2026-12-27 — The new Repair pages

### Changed (customer app)

* The Repair tab and the pages Select Brand, Select Model and Select Services have the sky of the shop's header and a
  light sheet. Brands show their logo, and services show their picture from Odoo. Without a picture there is an icon.
* The Repair tab shows the first eight services, and "View more" shows the rest.
* The search is always open on Select Brand and Select Model. Phones stand in the order of the series, and their names
  no longer repeat the brand.
* On Select Services a small i explains a service without adding it. A service that was chosen before and has no price
  for this phone comes first in "More repair services" and is already ticked.
* The bar at the bottom counts the services without a price too: "3 repairs, 1 to quote".

### Removed (customer app)

* `RepairHero`, `RepairSummaryBar`, `RepairStepHeader`, `RepairSelectionSummaryCard` and `UnpricedIssuesNotice`. Nothing
  opened them any more.

## 2026-12-27 — Repair prices for iPhones

### Added (Odoo)

* `tools/add_repair_prices.py` adds the prices in `repair_prices.json` to **Repairs → Repair Price List**: screen and
  battery for 39 iPhones, and back glass for 16 of them. They are what another repair company asks. A price that is
  already there stays. Without a price the app says "Quote after inspection".

## 2026-12-27 — The new login page

### Changed (customer app)

* The login page has the daytime sky, the boy from the welcome screens and a white panel. While somebody types, the panel
  moves up, so that the field and its button stay above the keyboard. Logging in works as before.
* The mobile number is shown as "98765 43210". A pasted number may have +91, a 0 or spaces. A number that is too short is
  not sent, and the page says so.
* The code has six boxes, and the phone can still fill it in. "Change number" keeps the number and empties the code.
* Staff log in on a sheet from the bottom. The panel and the sheet follow the theme from Odoo.
* The search filters and the sheet that explains Renewed had two grips at the top. They have one now.

## 2026-12-27 — Daytime pictures instead of the winter look

### Changed (customer app)

* The splash and the welcome screens have a daytime sky with clouds, and the people wear T-shirts. The "Sell your phone
  here" card in the Marketplace has the same new people. Only the picture files changed.
* The app icon has no white dots any more on the iPhone and on Android before version 8.

### Added (Odoo)

* `tools/build_app_headers.py` has a fourth header, Day sky, with a picture of a daytime sky. It is saved switched off,
  like the others.

## 2026-12-27 — The app's colours from Odoo

### Added (Odoo, `icon_home_builder` 19.0.1.12.0)

* **App Management → App Theme.** Choose four colours: main, accent, page background and text. Save as many themes as
  you like and switch one on. A phone beside the colours shows the Store page at once.
* The page says when words would be hard to read, and refuses a dark page background or a text colour nobody could read.
* `GET /api/v1/app/theme` gives the app the four colours, or `null`.

### Added (customer app)

* The app works out all its other shades from the four colours and keeps the theme for the next start, also with no
  internet. With no theme on, it looks as before.
* Every page follows the theme: Store, the product page, Marketplace and its map, Repair, Sell, the cart, checkout,
  orders, Account, login, chat, stores and location.
* With a pale main colour, such as yellow, the buttons are yellow with dark words. Dark blocks, icons and links take a
  darker shade of it, so that they can still be read.
* A theme does not change red for errors, green for savings, the dots of a phone's condition, the logo, the opening
  screens and the drawings.

## 2026-12-27 — The new Marketplace, list and map

### Changed (customer app)

* The Marketplace wears the shop's header. The tabs, the title, the search and the filters scroll away with the list,
  and a white bar with the search and the filters comes when you scroll down.
* New filter buttons: Price, Brand, Bill + Box and iCON inspected. A cross on a button removes that filter. The number
  on the filter button counts the filters that are on; the order of the list is not counted any more.
* New card: a larger photo, the condition with a coloured dot, the price first, the papers in green. It is also used in
  "Your ads" and in Saved. A catalogue picture is shown whole; a seller's photo fills the area.
* "Sell your phone here" stands after the fourth phone, and "Buy safely" at the end.
* The map has softer colours, pins with the phone's photo and price, and one pin for phones that are too close to each
  other. All phones of the map are in a row of cards at the bottom. Swipe a card and the map goes to its pin; tap a pin
  and its card comes.
* The map opens so that the chosen distance fits, and goes to a new place when you choose one.
* "Search this area" comes only after you move the map yourself.
* The map can not be tilted any more, because pins that stand apart would then lie on each other.

### Fixed (customer app)

* Google's name on the map was covered. It is free now, as Google asks.
* Two filters pressed quickly one after the other could show every phone twice.
* Coming back from a phone keeps your place in the list.
* With no internet the list and the map no longer say that there are 0 phones.

## 2026-12-27 — No heart on the shop's product cards

### Removed (customer app)

* The heart on the product cards of the Store tab and of the "All phones" list. It never saved anything: a marked phone
  was forgotten when the page closed. The heart in the Marketplace stays, because it fills the Saved list.
* The preview in Home Page Studio does not draw it either.

### Changed (customer app)

* On the coloured cards the phone is now in the middle of its panel. It used to sit lower, to leave room for the heart.

## 2026-12-27 — The new app logo and app icon

### Changed (customer app)

* `assets/branding/icon_logo.png` is the clean logo, three times larger as a file. It is the same size on the screen.
* The app has a new icon on Android and iPhone. On Android 8 and later the phone cuts it to its own shape, and from
  Android 13 it can be shown in one colour.
* The app is called "iCON" on the iPhone too. It was "Icon Customer". The app's id is the same.

## 2026-12-27 — A tool that adds test ads to the Marketplace

### Added

* `tools/add_test_ads.py` adds 16 made-up ads by four sellers called "Test Seller", 12 of them within 25 km of
  Alappuzha. Each says that it is a test and not for sale, has a phone number of zeros, and is not marked as inspected.
  It prints first and saves only with `--apply`. Run it with `--remove --apply` before the shop opens.

## 2026-12-27 — Lists show the phones of the tab that is open

### Fixed

* After opening iCON Renewed and going back to Brand New, "All phones", the other lists and the search went on showing
  renewed phones, and the other way round. They now follow the tab that is open.

## 2026-12-27 — What is out of stock, on the product page

### Changed

* A colour that is out of stock has a dark photo with "Out of stock" across it. Before, the photo was faded with a thin
  line through it.
* A storage, condition or other option shows its price under a thin line, with the saving and the struck MRP above it,
  or "Out of stock" in red. The chosen option says so as well.
* The saving on an option is measured against the one MRP the phone has, as the large price is. An option that costs as
  much as that MRP or more shows only its price.
* The page says "Out of stock" everywhere. An option that is out of stock can still be tapped.

## 2026-12-27 — A header for Brand New and a header for iCON Renewed

### Added

* **Change** in Home Page Studio opens the headers of the page that is open, and a new one is already set to that page.
  **App Header** in the menu lists all of them by page.
* **Separate for each page** makes two headers from one that is for both pages, with the same look, files and dates.
  They are on if it was on.
* The studio says when the header of a page is also on the other page.

### Changed

* A page's own header now goes before one for both pages. Before, the newest was shown. One with dates that is running
  still goes before one without. What the app is sent has not changed, and the app needs no update.

### Fixed

* A starter section that staff had deleted came back in the draft of the page at every update of the module. It now
  stays deleted.

## 2026-12-27 — A tool that adds sections to the iCON Renewed page

### Added

* `tools/build_renewed_page.py` adds eight sections to the draft of the iCON Renewed page: the hero, the trust row, Shop
  by Brand, the 15 checks, Shop by Budget, Under ₹45,000, Renewed iPhones and More from iCON. It prints first, saves
  only with `--apply`, never publishes, and leaves the section that is there in its place.
* Its tiles open seven new lists of refurbished phones only. The app also shows brand new phones when a tile opens a
  brand or a price range.
* The warranty and the number of checks are read from the shop. The present section promised 12 months of warranty while
  every refurbished phone had 6; its text is corrected in the draft.

## 2026-12-27 — A tool that adds refurbished phones

### Added

* `tools/add_refurbished_phones.py` adds refurbished phones from `tools/refurbished_phones/phones.json`: iPhone 12, 13,
  13 Pro, 14, 14 Pro, 15, 15 Pro, 16 and 16 Pro, Galaxy S23 and S23 Ultra, 507 variants by condition, storage and
  colour. It only prints unless `--apply` is given, and leaves alone a model that already has a refurbished phone.
* Prices follow what Cashify asked for the same phones on that day. Odoo adds one amount for the condition and one for
  the storage, so a price can differ from Cashify's by up to 500 rupees. No stock is added.
* `tools/add_specifications.py` also fills in the launch price and specifications of these phones.
* The pictures are the makers' own, as WebP with a transparent background. Permission to use them is still to be
  confirmed.
* `tools/add_test_stock.py` also covers refurbished phones: the unit gets the grade of its variant, no battery health,
  and a pending quality check, so Odoo refuses to ship it.

### Fixed

* The product page asked Cloudflare for the photo of every variant only to see whether there was one. A phone with 60
  variants took 11 seconds to open; it now takes well under one.

## 2026-12-26 — Exchange prices, and a message when there are none

### Added

* `tools/add_exchange_prices.py` adds storage sizes with a **Max Buyback Price** for 39 popular phones, from
  `tools/exchange_prices.json`. It prints first and saves only with `--apply`. A price that staff typed stays.

### Changed (customer app)

* The exchange, sell and repair pages say "Not available right now" when the shop has no brand to offer, instead of
  leaving a gap. "Try again" asks the shop again.
* A condition question with two long answers, such as "Yes, valid bill available" and "No", shows them as two rows. In
  the small Yes / No switch the long one was shrunk until it could not be read.
* The label of the main button gets slightly smaller when it does not fit, instead of losing its end.

## 2026-12-26 — Larger phones on the product cards

### Changed (customer app)

* The phone is drawn larger on every product card: the home page, the flash sale, the best sellers, "More phones to look
  at", search and the product list. Cards in the product list are 50 taller to make room.
* This is for photos with a transparent background, which have clear room round the phone in the file. A photo with a
  background of its own keeps its margin, or gets a little more room.
* The heart in the product list is no longer cut off at the edge.
* The logos in **Shop by Brand** are twice as large, in the same circles.

## 2026-12-26 — New welcome screens

### Changed (customer app)

* The four welcome screens have new pictures under the pale blue sky of the splash, and the words on a white panel. The
  words themselves are the same, and so are Skip, Next, Get started and swiping.
* The people come in from the side and the small things float a little. With reduced motion nothing moves.
* On short phones and with large text the pictures get smaller. Sideways they are on the left and the panel on the right.
* The welcome screens are shown once again, not at every start. A line in `lib/core/app_prefs.dart` had them always on
  since 2026-12-08.
* The label of a navy button no longer runs over the button at the very largest text sizes.

### Removed (customer app)

* `assets/illustrations/onboarding_scenes/`, the green pictures.

## 2026-12-26 — A new splash screen

### Changed (customer app)

* The logo draws itself under a pale blue sky, with STORE under it and "Buy · Sell · Repair" at the foot. It plays once
  and rests. The splash still lasts 1.8 seconds, and a thin orange line still shows when the app takes long to start.
* The phone's own first screen has the same colour as the splash, also at night. Android 12 and newer no longer show the
  app's icon before it, so only one logo is seen.
* With reduced motion, or when the animation cannot be read, the finished logo is shown.

### Removed (customer app)

* `assets/gif/splash_screen.gif` and its folder.

## 2026-12-26 — A light product page

### Changed (customer app)

* The phone stands on light sky blue instead of navy, with dark clock and signal. Back, share, heart and bag are in
  white circles. The bar turns white with the phone's name when the page is scrolled.
* The small photos under the phone are larger, on white, with an orange ring round the one on show.
* Colours with photos are one row that slides, on taller tiles tinted with the colour. The name of the chosen one is
  beside **Colour**, and the row comes before **Storage**. Without photos the round swatches stay.
* **Storage** and the other choices show the whole price with that choice, instead of "Base price" or "+₹2,400".
* The exchange card is light peach.

### Unchanged

* Prices, stock, the bag, "Notify me" and the exchange itself. The exchange pages stay navy. Nothing changed in Odoo.

## 2026-12-26 — A colour for the selected name in the app header (`icon_home_builder` 19.0.1.10.0)

### Added

* **App Header** has **Selected text colour**: the name of the open tab, such as Store, and of the chosen page, such as
  Brand New. Left empty, it is the same as **Text colour**. `/api/v1/home` sends it as `selected_text_color`, or `null`.

## 2026-12-26 — Text and icon colours of the app header (`icon_home_builder` 19.0.1.9.0)

### Added

* **App Header** has three more colours, each optional: **Text colour** (the names), **Icon colour** (the logo, bell,
  bag and icons) and **Highlight colour** (the icon of the open tab and the line under the chosen page). Until one is
  chosen, and after **Use the app's own colour**, the app uses its own.
* The phone on the form follows them, and the yellow box warns when one would be hard to see.
* `/api/v1/home` sends `text_color`, `icon_color` and `highlight_color` inside `header`, or `null`.
* The customer app draws them. Older app versions ignore them.

## 2026-12-26 — The app draws the header chosen in Odoo

### Added (customer app)

* The top of the home page wears the colours, picture, animation and style of the header that is on in **App Header**.
  A light header has dark words and icons, and dark clock and signal. Marketplace and Repair wear the same one, without
  the animation.
* Brand New and iCON Renewed can each have their own, and fade from one to the other. A page that has never been
  published wears its header too.
* A header switched on in Odoo shows after a pull down, and by itself within about five minutes. One that is over goes
  by itself, also without internet. The picture and the animation are kept on the phone.
* A picture or an animation that is missing, broken or too large is left out, and the rest of the header is drawn.

### Unchanged

* With no header on, and with an older server, the app looks exactly as it did. The product page and the exchange pages
  stay navy.

## 2026-12-26 — The app header is chosen in Odoo (`icon_home_builder` 19.0.1.8.0)

### Added

* **App Header**, next to Home Page Studio (managers only): the top of the app can have its own colours, picture,
  Lottie animation, light or dark style, and dates, for Brand New, iCON Renewed or both. A new header is off until
  somebody presses **Use in the app**. It is not part of a page and needs no publishing.
* The form shows the header on a phone while it is being changed, refuses files the app could not show, and warns
  when names would be hard to read or two headers share the same dates.
* `/api/v1/home` sends `header` and `header_revision`, and `/api/v1/home/version` sends `header_revision`. With no
  header on they are `null` and `""`. The app draws the header from a later app version on; today's ignores it.
* Home Page Studio says which header is on, and every phone preview draws it.
* `tools/build_app_headers.py` adds three to start with, switched off: Plain light, New Year and Winter.

### Changed

* The phone previews in Odoo have the solid blue header the app has now.

## 2026-12-26 — Colours shown as photos

### Changed (customer app)

* On a product page each colour is now a small photo of the phone in that colour, four in a row, with its name under it.
  The photo is the first one attached to a variant in that colour.
* A colour without a photo keeps its coloured circle, and a phone with no colour photos looks as it did before.
* A sold-out colour is a faded photo with a line through it, and can still be tapped.

## 2026-12-26 — A blue home header

### Changed (customer app)

* The open tab and the panel under it are a solid blue on a near-black top, as in the design. They were glass, which
  took the colour of the hero photo behind it: behind a grey or copper phone the header turned grey.
* The tab icons are lightly tinted inside, and the open tab's icon is a softer orange.
* Marketplace and Repair have the same near-black behind their tabs.

## 2026-12-26 — Launch prices and specifications

### Added

* `tools/add_specifications.py` fills in the launch price and up to 17 specifications of the 18 phones in the shop,
  from `tools/new_phones/specifications.json`, which names the page behind each launch price and specification. It
  only prints unless `--apply` is given, fills in only what is empty, and says where a figure typed by staff differs.

### Fixed (customer app)

* A camera of 10.8 megapixels is shown whole in the product page's highlights.

## 2026-12-26 — 17 brand new phones

### Added

* `tools/add_new_phones.py` adds brand new phones from `tools/new_phones/phones.json`: 17 phones released since
  2024 from Apple, Samsung, Motorola and Google, 105 variants by storage and colour, with no Condition. It only
  prints unless `--apply` is given, and leaves alone a model that already has a brand new phone.
* Prices are those on the makers' own Indian shops on that day. No stock is added.
* The pictures are the makers' own, as WebP with a transparent background. Permission to use them is still to be
  confirmed.

## 2026-12-26 — Bigger, sharper photos on the product page

`icon_mobile_api` 19.0.1.8.1.

### Added

* `large` on every photo in `gallery` of `/shop/products/<id>`: the same photo at 1024 pixels. `url` and
  `images` are as before.

### Changed (customer app)

* The product page has no moving light behind the phone, and shows the photo about 40% larger.
* Small photos under it take the place of the "2 / 3" counter. Tap one to go to it.
* Colour circles have a soft finish and an edge in their own colour. A sold-out one is slightly faded with one
  thin line, in place of the double line.

## 2026-12-26 — Adding a phone to stock by hand

`icon_refurb` 19.0.1.6.1, `icon_admin` 19.0.1.2.1.

### Fixed

* On the page behind *Quantity On Hand*, a new row is no longer saved before its IMEI is chosen. It used to
  save as soon as the user clicked outside it, and stock then locked the empty IMEI box. A row that was
  already saved without an IMEI can now be given one, and takes no quantity until it has.
* The same page has its *New* button when the phone was opened from *Store Phones*.
* *Device Units (IMEI)* no longer shows *Pending* on new phones, and its *QC Pending* filter leaves them out.
  Only refurbished phones are checked. A failed unit still says so, whatever its type.

## 2026-12-25 — Back end for the new app design

Additions only: no API field was renamed or removed, and layouts without the new settings are served as
before. `docs/DYNAMIC_HOME_BUILDER.md` describes the settings and the fields.
Versions: `icon_base` 19.0.1.1.0, `icon_mobile_api` 19.0.1.7.0, `icon_admin` 19.0.1.2.0,
`icon_home_builder` 19.0.1.6.0. Upgrade all four together.

### Added

* **Display styles** for four kinds of home section, and two new kinds: **Quality Checks** and
  **Service Links**. Both preview in the back office.
* **Card colours** on the brand form (`app_tint`, `app_glow`), sent on every product card. The upgrade
  fills in Apple, Samsung, OnePlus, OPPO, Vivo and Google, only where the field is empty.
* **Transparent photos are recognised** when a product photo is saved, so the app never puts a white
  box on navy: `image_is_cutout` on cards, `gallery` on the product page.
* **"Notify me"** on a sold-out phone: `icon.stock.alert`, three endpoints, a job every 15 minutes, and
  the list *Inventory > Customers Waiting*.
* Hero banners: *Picture fit*, and the placement *Hero Card (portrait)*, which stays off `/shop/home`.
* `tools/replace_silhouette_images.py` and `tools/build_new_home_drafts.py`. Both only print unless
  given `--apply`. The second takes `--only-hero`, for the new hero on top of the present page.
* *Check for problems* warns when a hero card section is not the first one, and about a hero picture
  that is missing or will be cropped. It also warns about a tile that opens an empty or unpublished
  collection.
* `tools/build_kind_collections.py` makes the three empty collections behind "Find Your Kind of Phone" and
  prints the phones to choose from. `build_new_home_drafts.py --only-kinds` adds that section alone, and
  `--only-budget` the new Shop by Budget in the place of the present one. A full run now switches the old sections off whenever it adds one, not only the first time.

* **More Specifications** on the phone model form: a manager adds any row, such as Weight or SIM, with names
  suggested from those in use. They are sent in the same `specs` object, after the fields, so the app shows them
  without an update, and they appear on the website's phone page. `icon_base` 19.0.1.2.0, `icon_refurb`
  19.0.1.5.0, `icon_mobile_api` 19.0.1.8.0.
* `network` on a phone model has no default any more. It used to say 5G on every phone nobody had checked.
* `tools/run_load_catalog_webp.py` loads the brands and models with their pictures as WebP.
* `sales_rank` on every phone of a Ranked Product List, counted from confirmed orders.
* **An easier Home Page Studio** (`icon_home_builder` 19.0.1.7.0). The phone stands beside the settings and
  follows what is typed; *Add a section* is a gallery with drawings; a section that customers would not see says
  why; publishing first lists those sections. The section form has the tabs *Content, Look, When tapped, Dates* and
  *Advanced*. On the page's form, the rarely used actions moved to the *Settings* tab. No API change.

### Fixed

* The website shows Indian shoppers the price with GST, as the app does (`icon_website` 19.0.1.2.0). Odoo went back
  to the price without tax whenever the company's address was edited.
* `ops/setup_india_gst.py` left the default purchase tax at 5%, and did not touch the website's price display.
* The studio lost typed text that was not saved when another section was chosen.
* Moving or changing a row on the layout form before saving ended in "NewId is not JSON serializable".
* The section form warned that "See all" stays hidden on phone lists where the app does show it.
* The Media Library refused every WebP picture, although WebP is on its list of formats.
* Restoring a layout version lost the featured phone, and moved the accent colour, card size, ranking,
  discount and editorial label into *Advanced JSON Config*, where they overruled the form from then on.

## 2026-12-17 — Production audit fixes

Each fix has a regression test in `icon_admin/tests/test_production_audit.py`.
`docs/PRODUCTION_SETUP.md` lists what is left to configure.

### What works differently for the team

* **The status of a sell request or repair changes through its buttons only**, also for managers.
  Cards can no longer be dragged between columns. Only a Store Manager changes the final price, and
  only between the inspection and the purchase.
* **Exchange orders are not shipped until the trade-in is collected** with *Buy Device*. The credit
  follows the inspected price, and cancelling the trade-in takes it back.
* **Online orders are not shipped until they are paid**, and used or refurbished units not until they
  pass their quality check. A failed unit moves to *iCON QC Hold* and leaves the shop.
* **Paid orders that need a decision** are a new row on the dashboard: paid but out of stock, paid
  twice, or short after a trade-in.
* **Store Managers** now have Sales and Inventory access. Pickup agents can buy a device without
  Purchase access.
* **Paying for a device books its vendor bill and payment**, from the first cash or bank journal.
* Cancelling a repair cancels its quotation and repair order. A device already received into stock has
  to be returned before its request can be cancelled.

### Security

* A Business Administrator could grant Settings with a `(4, id, 0)` command. Every command is now
  read in full, and the groups a user ends up with are checked as well.
* Login codes are returned by the API only with both the parameter and `ICON_OTP_TEST_MODE=1`. Five
  codes an hour per number, 30 per address (`icon_mobile_api.otp_ip_hourly_limit`).
* App sessions can be ended from the back office, not edited.

### Payments

* The Razorpay webhook recognises in-app payments by their Razorpay order. A scheduled job asks
  Razorpay about unreported ones every 10 minutes.
* A signature only confirms the order it was opened for, at that amount, once captured.
* A confirmation mail that cannot be made no longer blocks the accounting of a payment.

### Platform

* Checkouts of the same phone queue instead of colliding. 50 simultaneous buyers: 23 database
  conflicts before, none after, and about 60% more orders a second on the same machine.
* `icon_mobile_api` now depends on `payment_razorpay`.
* Docker needs `ODOO_ADMIN_PASSWORD`. New: `docker-compose.prod.yml` (HTTPS, workers), a GitHub
  workflow that runs the Odoo tests, `ops/check_production.py`, `ops/setup_india_gst.py` and
  `Start-IconNative.ps1 -Upgrade`.

## 2026-12-07 — Selectable attachment storage, with Cloudflare R2

One new addon, `addons/icon_mobile/icon_storage`. Installing it changes nothing
by itself: attachments keep going to the local filestore until an administrator
selects otherwise. No Flutter code was changed, and no application or API URL
changed.

### Added

* **`icon_storage` addon** (`19.0.1.0.0`). Adds Cloudflare R2 as a second,
  selectable backend for `ir.attachment`, through Odoo's own
  `ir_attachment.location` parameter. Four models: the settings page
  (`TransientModel`), the migration job and its failure lines, and the garbage
  collection queue.
* **Backend selector** in *Settings → Attachment Storage*, system administrator
  only, with a **Test connection** button that uploads, downloads and deletes a
  real probe object. Takes effect immediately, no restart.
* **Credentials from the environment, odoo.conf or the database**, in that order
  of precedence. `STORAGE_BACKEND` and `R2_*` are wired through
  `docker-compose.yml` and documented in `.env.example`, so a container comes up
  on R2 without anyone opening a page. A value fixed by the environment is shown
  read-only on the settings page rather than silently ignored.
* **Three delivery modes.** `signed` (default): Odoo answers a 302 to a
  presigned URL, the bucket stays private and access control keeps working.
  `public`: a permanent redirect through a custom domain. `proxy`: Odoo streams
  the bytes. Redirects use Odoo's own `Stream(type='url')`, which is why no app
  or API URL had to change. Only images are redirected by default; asset
  bundles, PDFs and downloads keep their exact headers.
* **Resumable migration** in either direction: one batch per cron run, each in
  its own transaction, a cursor over distinct object names, self-verifying (the
  object name is the sha1 of its content), with per-object failure records,
  retry, and a dry run. It never deletes the source copy. CLI equivalent:
  `addons/icon_mobile/tools/run_storage_migrate.py`.
* **Garbage collection** for bucket objects no attachment references any more,
  with the 24-hour grace period and shared-content check of Odoo's own filestore
  collector.
* **`docs/STORAGE_BACKENDS.md`** — bucket setup, delivery trade-offs, the
  cutover and rollback runbooks, reclaiming local disk, and troubleshooting.

### Changed

* `ir.attachment`: the `r2` branch of `_file_write`, `_file_read`, `_file_delete`
  and `_get_storage_domain`, plus `_to_http_stream` (core builds a local-path
  stream whenever `store_fname` is set, which is wrong for a remote backend).
* An attachment's `store_fname` keeps its content-addressed `<ab>/<sha1>` shape
  in both backends, so selecting one is a parameter change and never a data
  rewrite, and reads fall through to the other backend — which is what makes the
  selector non-destructive in either direction, even mid-migration.
* An upload that cannot reach R2 falls back to the local filestore and logs an
  error, rather than losing bytes a user submitted.

## 2026-12-06 — iCON Store administration panel

Odoo becomes a dedicated iCON Store business management workspace. One new
addon, `addons/icon_mobile/icon_admin`. No separate admin application was built,
and the Flutter customer and staff apps were not changed.

### Added

* **`icon_admin` addon** (`19.0.1.0.0`). Adds no business models and no business
  tables: its only model is an `AbstractModel` holding one read-only aggregation
  method. Every screen reads records the existing iCON modules already own.
* **iCON Business Administrator role** (`icon_admin.group_icon_admin`). Runs the
  business; cannot reach Apps, Settings, the developer tools, the security groups
  or database management. The system administrator keeps every right it had and
  additionally gains the workspace.
* **Server-side privilege-escalation guard** on `res.users.write` and `create`.
  A business administrator cannot grant `base.group_system` or
  `base.group_erp_manager`, or a group that implies one, to itself or to anyone
  else — through the form, direct RPC, or a hand-made request.
* **Dashboard** as the landing page, computed from the live database with
  grouped ORM aggregation: money tiles, a "needs attention" list, count cards per
  business area, four charts, and date and store filters. Every figure links
  through to the matching filtered Odoo view. No hardcoded or fabricated values.
* **Sidebar navigation** for the iCON workspace: expandable groups, nested
  submenus, icons, active highlighting, a collapsed rail, a tablet overlay, and
  permission-based visibility taken from Odoo's own menu tree. Native actions,
  breadcrumbs and browser history keep working.
* **Improved administration screens** for sell requests, repairs, refurbished
  stock, device units, the marketplace, the catalog and the app content: full
  status labels with no truncation, sensible column widths, date and currency
  formatting, and more filters and group-bys.
* **Nine business reports** as native pivot, graph and list views: sales,
  buyback, repair, inventory, marketplace, customer, store, and performance per
  pickup agent and per technician.
* **Customer history** on the contact form as three smart buttons — sell
  requests, repairs, marketplace ads — each opening the existing filtered list.
* **48 automated tests**, including two tours that run in real headless Chrome.
* **Documentation**: implementation, user guide, security and roles, backup,
  restore, database migration, test report, known issues.
* **Operations tooling** (added earlier the same day): `ops/Backup-IconProject.ps1`,
  `ops/Verify-IconBackup.ps1`, `ops/Restore-IconProject.ps1`.

### Changed

* **Existing iCON menu items were reparented**, not recreated. Every XML ID,
  action and bookmark still resolves; only `parent_id` and `sequence` changed.
* **Unrelated applications are hidden for the business administrator only**,
  through Odoo's supported `_load_menus_blacklist` hook, which filters per user
  at load time. No standard menu record was edited, no module was uninstalled,
  and no other user's navigation changed.
* **`base.group_system` now implies `icon_admin.group_icon_admin`**, so the
  system administrator can use the new workspace. It loses nothing: a companion
  record rule restores its unrestricted access to user records.
* **The landing page** for business administrators is the dashboard, set through
  `res.users.action_id` ("Home Action"). A user who has chosen their own home
  action keeps it, and the system administrator's is untouched.
* **`aria-expanded` and `aria-pressed` now carry the strings `"true"` and
  `"false"`.** OWL renders a boolean `t-att-` value as an HTML boolean
  attribute, which assistive technology does not announce as a state. Found by a
  browser test.
* **The customer app shows both ways of switching service at once.** Asked for
  directly. The one-bar layout now also carries the segmented service switcher
  above Store, Market and Repair — inside Store's collapsing header and as a
  fixed bar above the other two, exactly where the classic layout puts it.
  Both controls drive the same state, so they cannot disagree; Sell and Account
  get no switcher because they are not services. The classic layout and the
  Account setting that chooses between layouts are untouched. 165 Flutter tests
  pass, including a new one pinning this behaviour.
* **The customer history counts no longer use `sudo()`.** They are computed with
  the caller's own rights, so the figure agrees with what the button beside it
  opens, and a user who cannot read the model sees zero rather than a count they
  cannot act on.

### Restricted

* **Ordinary staff can now read only the marketplace conversations that were
  reported or closed**, instead of all of them. Store managers and business
  administrators keep full moderation access, and the mobile API is unaffected.
  This is the one behaviour change that takes access away; announce it to the
  team before deploying. `docs/DATABASE_MIGRATION.md` names the two rules to
  delete to restore the old behaviour.
* Multi-company record rules added on `icon.mobile.token` and
  `icon.device.model`.

### Unchanged

* **The mobile REST API.** 56 endpoint calls were compared between a database
  with `icon_admin` installed and the same data without it: identical status
  codes, identical response structures, zero differences. Customer OTP login and
  staff password login both still work.
* **The Flutter staff app and every customer feature.** No screen, API call or
  workflow changed. The one Flutter edit is the navigation change listed under
  *Changed* below; nothing else in `mobile/` was touched.
* **Existing staff security.** Staff / Technician and Store Manager keep exactly
  the rights they had.
* **Odoo core.** No core file was modified, and there is no DOM manipulation.

### Deployed

* `icon_admin` was installed on the live database `icon_native_dev` on
  2026-12-06, after a fresh backup that verified 18/18. Business data counts are
  identical before and after, the system administrator kept every right, and a
  full customer login over the mobile API works end to end. `docs/TEST_REPORT.md`
  section 7 has the evidence.
* Relabelled the customer-history count fields to clear four duplicate-label
  warnings the install surfaced. No user-visible change: the form buttons set
  their own labels.

### Still open

* The live database has no dedicated Business Administrator **user** yet. The
  role exists and the only account holding it is the system administrator, which
  holds it by implication. Creating the shop's administrator account — with a
  password only they know — is the remaining step.
* See `docs/KNOWN_ISSUES.md` for the features the current data model cannot
  support, which were documented rather than faked.
