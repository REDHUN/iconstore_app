# iCON Mobile Store Developer Guide

Source review dated 4 December 2026 · Odoo 19 Community and Flutter

## 1. What this project does

The current workspace implements a store-operated phone business. A customer sells a used phone to iCON, buys refurbished stock from iCON, or books a repair with iCON. Store staff manage inspections and jobs through Odoo or the staff area of the same Flutter application. There is also an Odoo website with corresponding customer flows.

The original marketplace brief described independent individuals and shops publishing listings, buyers contacting those sellers, and orders across multiple sellers. Those workflows are a separate body of work. The catalog, authentication, stock and orders in this workspace are useful foundations, but the existing **Sell Phone** flow is a buyback request to the store, and an Odoo **Store** record is a service location.

This guide covers the files in the current workspace. The older release archives may contain different code. Feature descriptions below come from the source and demo scripts. During review, neither local Odoo port responded and Docker Desktop’s Linux engine was unavailable. The install walkthrough and end-to-end flows were therefore not executed. All 62 Python files in the selected add-on tree parsed successfully. Dart 3.12.2 was available, but local Flutter analysis and tests remain unverified. Existing dependency metadata did not resolve Flutter and its packages during direct analysis. Run flutter pub get before analyzing on your machine. Use the smoke tests in section 8 to verify your own installation.

## 2. Odoo for a Flutter developer

| Odoo term | What it means here |
|---|---|
| Database | PostgreSQL holds users, products, stock, settings, and transactions. Each Odoo database has its own installed modules and configuration. Keep a separate development database. |
| Add-on or module | A Python package with a __manifest__.py that declares dependencies and the XML/CSV files to load. Installing it in one database creates the relevant models, menus and configuration there. |
| Model and record | A model is a server-side data definition with fields and business methods. A record is one stored instance. The ORM handles relationships and database reads and writes. |
| Controller | A route handler, similar to a server-side endpoint in other stacks. The mobile controllers translate JSON into operations on Odoo models and serialize the results back to Flutter. |
| XML view and QWeb | Odoo admin list/form views define what staff see. QWeb templates render the public website and portal. Changing a Flutter screen does not change either of these. |
| Access rights and record rules | Groups and model access determine which actions a user can perform. Record rules scope access to rows. Controller code that uses sudo bypasses normal ORM checks and must enforce permissions explicitly. |
| Partner versus user | A res.partner is a contact or business identity. A res.users record is the login account. Sales orders and bookings link to the contact. |
| Product template versus variant | product.template is the merchandising record. product.product identifies a concrete variant such as a storage, colour and grade combination. Checkout uses the variant ID. |
| Device model versus sellable product | icon.device.model and icon.device.variant describe the phone catalog used by sell and repair. An Odoo product is used on an order and in stock. A catalog phone can exist without available shop inventory. |
| Lot or serial | stock.lot represents the identity of a physical device when using serial tracking. The project uses the IMEI for this purpose and stores QC and battery data on it. |
| Quotation versus sale order | Odoo uses sale.order for both. A quotation becomes a confirmed sales order through a state transition. COD checkout confirms immediately. Online checkout creates an order requiring payment. |
| Filestore | Odoo stores attachment files alongside the database. Back up both together when keeping images or attachments. |

The main request path is **Flutter screen → Api.instance → /api/v1 → Python controller → Odoo ORM and business actions → PostgreSQL**. Odoo staff screens and the website use the same database. A staff action in Odoo can therefore show up in Flutter the next time the customer refreshes the relevant record.

## 3. Where to read and edit the code

The paths are relative to the workspace root.

| Path | Responsibility |
|---|---|
| addons/icon_mobile/ | Use this as the custom add-ons path. It directly contains the module folders. A nested icon_mobile folder also contains duplicate module source. Use one copy consistently. |
| addons/icon_mobile/icon_base/ | Brands, models, RAM/storage variants, stores, shared views and staff groups. |
| addons/icon_mobile/icon_buyback/ | Buyback questions and answers, pricing, bookings, inspection, purchase order and payout actions, website and portal. |
| addons/icon_mobile/icon_repair/ | Repair issues, model-specific prices, bookings, technician workflow, service sale and standard Odoo repair order links. |
| addons/icon_mobile/icon_refurb/ | Refurbished product metadata, grade/storage/colour, warranty, serials and quality checks. Uses standard website sale and stock modules. |
| addons/icon_mobile/icon_website/ | Home page, navigation and store locator. |
| addons/icon_mobile/icon_store/ | All-in-one installer for the website and store modules plus Indian localisation and the Razorpay provider. |
| addons/icon_mobile/icon_mobile_api/ | Separate add-on. Installs the API, OTP and session models, customer/staff routes, notifications and provider hooks. Install it explicitly. |
| addons/icon_mobile/tools/ | Catalog import, optional sample stock, demo activity and image credits. |
| mobile/icon_app/icon_app/icon_customer/ | Flutter package root. Run Flutter commands here. |
| lib/main.dart, lib/state/auth_state.dart | App shell and switching between customer and staff experiences. AuthState restores and checks persisted sessions. |
| lib/core/api.dart, lib/core/config.dart | JSON HTTP client, environment defaults, base URL override, headers and API error handling. |
| lib/state/cart_state.dart | In-memory cart, quantity and displayed totals. |
| lib/screens/ and lib/widgets/ | Customer and staff feature screens and reusable UI components. |

Flutter uses Provider and ChangeNotifier, package:http, shared_preferences, intl and url_launcher. Follow a screen's Api.instance calls to find its route in icon_mobile_api/controllers/customer.py or staff.py. Shared API response wrappers and serializers live in controllers/base.py. A feature that changes data generally belongs in an Odoo model method so the admin and mobile entry points can reuse the business behavior.

## 4. Implemented features and how they work

| Feature | What happens |
|---|---|
| Login and account | A phone OTP request returns a development code in test mode. Verification resolves a staff identity or creates/loads a customer, then issues a bearer token. Staff also have an Odoo username/password login path. Flutter uses the returned role to choose the interface. Customers can update their profile. |
| Catalog and stores | Browse phone brands and published models, open specifications and device variants, and find published iCON stores. The backend supplies the available records. |
| Sell your phone | Choose a phone and RAM/storage variant, answer condition questions, request a quote and book pickup or store drop-off. A signed-in customer can track their request and cancel where allowed. |
| Buyback operations | Staff can view jobs, assign pickups, inspect condition, revise the quote, confirm the purchase workflow and record payout. The model can create a purchase order and use the IMEI on a serial-tracked receipt. Test the receipt in Inventory before assuming stock is available for sale. Recording UPI, bank or cash payout represents an operational status. |
| Repair booking | Choose the model and configured issue/part-quality price, select doorstep, pickup/drop or in-store service, and book a date and slot. Customers can track status. Staff can assign work and progress the booking. |
| Repair operations | Odoo can create a service quotation and link a standard repair order for spare parts. Staff can progress work through confirmation, in-progress, ready and done stages where allowed. The booking also supports warranty tracking. |
| Refurbished shop | Browse published refurbished products, select a variant and add it to the local cart. Checkout submits variant IDs and quantities. Odoo checks available inventory and creates a standard sale order. The customer can view orders from their account. |
| Store home merchandising | iCON Store > Configuration > Store Home holds two content models. Store Banners are the hero cards at the top of the app's store tab. Each has a banner type: Text & button draws badge, headline, subtitle and button label over the background colours with the image beside them; Image only shows the uploaded artwork edge to edge (about 1200x510 px) and the app draws no text over it. Both types also carry a visible-from/until window and a tap action (all phones, a store category, a brand, one product, or a web link). Store Categories are the image tiles under the banner: name, subtitle, image, tile colour, and the filter that selects their phones (brands, product tags, price range). The app reads both from GET /shop/home; /shop/products accepts category_id for the same filter. |
| Refurbished inventory | Catalog attributes describe grade, storage and colour. Individual serial records can hold IMEI, grade, battery health and QC checks. Review the physical device and grade in Odoo before publishing or fulfilling it. |
| Checkout | COD confirms the order in Odoo. Online payment goes through an external Odoo payment page and needs a configured provider. Confirming an order and validating the inventory delivery are separate steps. |
| Notifications | The app reads an in-app notification list and can mark entries read. Backend hooks can create notices for workflow updates. The backend contains FCM delivery and device registration hooks. The Flutter package has no Firebase Messaging dependency in this snapshot. |
| Website and portal | The site includes home, sell-phone, repair, refurbished and store pages. The customer portal exposes sell request and repair tracking. |

### Buyback pricing example

The backend starts with the variant's maximum buyback price, applies the selected percentage deductions with a 90% total cap, subtracts fixed deductions, and rounds down to the nearest ₹10. A negative deduction can represent a bonus. For example, a ₹20,000 base with 15% in deductions and an additional ₹500 deduction gives ₹16,500. Staff inspection can recalculate the final amount from the inspected condition. Test prices from the seed data are illustrative.

### API quick reference

All paths below are relative to /api/v1. Use Content-Type: application/json for JSON requests and Authorization: Bearer TOKEN for protected operations. The normal envelope is {"ok":true,"data":...} or {"ok":false,"error":{"code":"...","message":"..."}}.

| Area | Routes |
|---|---|
| Public catalog | GET /config, /home, /brands, /models, /models/{id}, /stores |
| Login and session | POST /auth/google (Firebase ID token), /auth/otp/request, /auth/otp/verify, /auth/logout and GET /session |
| Profile | GET /me and PUT /me |
| Sell | GET /sell/questions, POST /sell/quote, GET/POST /sell/requests, GET /sell/requests/{id}, POST /sell/requests/{id}/cancel |
| Repair | GET /repair/issues and /repair/prices, GET/POST /repair/bookings, GET /repair/bookings/{id}, POST /repair/bookings/{id}/cancel |
| Shop | GET /shop/home (hero banners, categories, top deals, promises), GET /shop/banners, GET /shop/categories, GET /shop/products (filters: q, brand_id, category_id, min_price, max_price, sort, page) and /shop/products/{id}, GET/POST /shop/orders, GET /shop/orders/{id}, POST /shop/orders/{id}/razorpay (opens a Razorpay order for the in-app sheet), POST /shop/orders/{id}/razorpay/verify (checks the signature, then confirms the order), POST /shop/orders/{id}/razorpay/cancel |
| Notices | GET /notifications, POST /notifications/read and /devices |
| Staff | POST /staff/login, GET /staff/me and /staff/jobs, pickup detail and assign/inspection/confirm/purchase/paid subroutes, repair detail and assign/status subroutes |

The website normally uses /, /sell-phone, /repair, /buy-refurbished-phones, /shop and /stores. Customer portal links include /my/sell-requests and /my/repairs. Use /web/login for the Odoo admin login.

## 5. Start Odoo 19 on Windows

Use a fresh Odoo 19 development database. If you already have Odoo 19, continue with **Install modules in Odoo** below. An Odoo 17 database requires a migration plan if you need its data. Creating a new Odoo 19 database keeps the old database separate.

### Option A  Docker Desktop

Start Docker Desktop with the Linux engine and confirm that docker info can connect before proceeding. The following example uses the official images, a private container network, and persistent volumes. The PostgreSQL container has no published host port. These commands assume unique container names on your machine.

From the project root in PowerShell, replace the sample local database password before running the commands. Use the same value in both places. Docker may need to download the images on the first run.

~~~powershell
$addons = (Resolve-Path .\addons\icon_mobile).Path
$iconDbPassword = 'replace-with-local-development-password'
docker network create icon-dev-net
docker run -d --name icon-dev-db --network icon-dev-net -e POSTGRES_DB=postgres -e POSTGRES_USER=odoo -e "POSTGRES_PASSWORD=$iconDbPassword" -v icon-dev-db-data:/var/lib/postgresql/data postgres:16
docker run -d --name icon-dev-odoo --network icon-dev-net -p 127.0.0.1:8099:8069 -e HOST=icon-dev-db -e USER=odoo -e "PASSWORD=$iconDbPassword" -v icon-dev-odoo-data:/var/lib/odoo --mount "type=bind,source=$addons,target=/mnt/extra-addons,readonly" odoo:19.0
docker logs --tail 60 icon-dev-odoo
~~~

Open http://localhost:8099/web/database/manager. Create a database named **icon_dev**, set your Odoo administrator email and password, and select India if that is your test company. If Odoo prompts for a master password, use the value configured for your Odoo instance. The master password protects database management, the Odoo administrator logs into the application, and the PostgreSQL password connects Odoo to PostgreSQL. They serve different purposes.

For subsequent sessions use docker start icon-dev-db followed by docker start icon-dev-odoo. Use docker stop icon-dev-odoo icon-dev-db when finished. The named volumes keep the database and filestore between restarts.

### Option B  Existing Odoo 19 installation

Keep the standard Odoo add-on directories and append the full Windows path ending in addons\icon_mobile to addons_path in your Odoo configuration. Restart that Odoo instance. Use its actual port throughout this guide. Many installations use 8069, while Flutter defaults to 8099. If Odoo reports a missing Python dependency, check that requests and cryptography are available in the same Python environment used by Odoo.

### Install modules in Odoo

1. Sign in to the development database as administrator and enable developer mode in Settings.
2. Open **Apps → Update Apps List** and refresh it.
3. Install **iCON Mobile Store (All-in-one)**, technical name icon_store. It installs the website and store modules plus l10n_in and payment_razorpay.
4. Clear the default Apps filter if needed. Find and install **iCON Store - Mobile API**, technical name icon_mobile_api. The all-in-one installer does not depend on the API module.
5. Open the **iCON Store** menu. Confirm that the catalog, sell requests, repairs and refurbished inventory are available. Open the public website in another browser tab to see what customers see.
6. Verify the API from PowerShell. A working response is JSON with ok set to true. An empty list can be normal before you seed the catalog.

~~~powershell
Invoke-RestMethod http://localhost:8099/api/v1/config
Invoke-RestMethod http://localhost:8099/api/v1/home
~~~

Use a single development database for the initial test. If several Odoo databases share one server and you get redirects or HTML for API calls, check which database Odoo selects for that hostname. A dedicated instance or an appropriate dbfilter helps avoid ambiguity.

## 6. Add sample data and sign in

Use a disposable development database. Demo activities create users and transactions, and sample stock creates synthetic serials. The import scripts commit their changes.

For the Docker example, run the catalog first and demo activity second. At each shell prompt wait for the result, then exit before opening the next shell. Set ICON_SAMPLE_STOCK to 0 if you only want the catalog and pricing. The example uses 1 so you can test checkout.

~~~powershell
docker exec -it -e ICON_TOOLS_DIR=/mnt/extra-addons/tools -e ICON_SAMPLE_STOCK=1 icon-dev-odoo odoo shell -d icon_dev --db_host=icon-dev-db --db_user=odoo "--db_password=$iconDbPassword" --no-http
~~~

~~~python
exec(open('/mnt/extra-addons/tools/load_real_catalog.py', encoding='utf-8').read())
exit()
~~~

~~~powershell
docker exec -it icon-dev-odoo odoo shell -d icon_dev --db_host=icon-dev-db --db_user=odoo "--db_password=$iconDbPassword" --no-http
~~~

~~~python
exec(open('/mnt/extra-addons/tools/load_demo_activity.py', encoding='utf-8').read())
exit()
~~~

If Odoo runs outside Docker, open its shell with its normal configuration and database name. Set ICON_TOOLS_DIR to the absolute Windows path of addons\icon_mobile\tools before launching the shell, then execute both scripts from their absolute paths. The loader's default path points to a different developer's Linux installation.

On a development DB, OTP test mode is initially enabled and the SMS provider defaults to test. The code is issued per request. Use the login screen's displayed development code or the response's dev_code field. After seeding demo activity, 9876500001 is a sample customer phone and 9123456789 is a sample staff phone. Production requires a different OTP configuration. Existing databases may have different parameter values from the install defaults.

For a manual setup, publish at least one device model with a variant and a maximum buyback price, configure repair prices for that model, publish a store, and publish a refurbished product with stock for its concrete variant.

## 7. Start Flutter

The app declares Dart SDK ^3.12.2. Check that your Flutter installation bundles a compatible Dart SDK. Start an Android Studio emulator first, then run:

~~~powershell
Set-Location .\mobile\icon_app\icon_app\icon_customer
flutter --version
flutter doctor -v
flutter pub get
flutter devices
flutter run -d emulator-5554 --dart-define=API_URL=http://10.0.2.2:8099
~~~

Use the device ID shown by flutter devices. Pass the server origin to API_URL because the client appends /api/v1. The base URL you saved in the login screen or **Account → Server** takes precedence over the build default. Update that setting if switching servers, then sign in again.

| Where you are testing | Server URL or setup |
|---|---|
| Windows browser or PowerShell | http://localhost:8099 |
| Android Studio emulator | http://10.0.2.2:8099 for the host loopback address |
| Physical Android device via USB | With adb available and USB debugging enabled, run adb reverse tcp:8099 tcp:8099 and set the app server to http://127.0.0.1:8099. Keep the USB session available during the test. |
| Physical Android device via Wi-Fi | Use a deliberately LAN-accessible development Odoo endpoint and configure the app with http://PC-LAN-IP:8099. The Docker example binds only to host loopback, so use USB or adjust the local Docker port binding and firewall for your private network first. |
| Existing Odoo server | Use its actual port or HTTPS origin. |

The checkout page and image URLs must also be reachable from the device. If the product list loads but images or payment links point to the wrong host, check the URL returned in JSON, Odoo's web.base.url, and any reverse proxy configuration. Debug local HTTP is supported by this Android manifest. Public deployment requires HTTPS and a review of the release network configuration.

## 8. Smoke test the system

| Workflow | Steps and expected result |
|---|---|
| API health | Request /api/v1/config and /api/v1/home. Expect a JSON success envelope. See Odoo logs if either returns HTML or an error. |
| Customer sign-in | Request OTP with the seeded customer or a test phone, enter the emitted development code and open Account. Restart the app and check session restoration. |
| Buyback | Select a priced model/variant, answer conditions, note the quoted amount, then book a pickup. Open the request in Odoo and compare customer, slot and quote. Sign in as staff and try inspection. Check that the customer can see the updated status. |
| Repair | Select a model with configured prices, choose an issue and booking mode, and submit a booking. Verify the technician assignment and state updates in Odoo and Flutter. |
| Shop and inventory | Select a published variant with stock and place a COD order. In Odoo Sales, check that it is confirmed and has the expected line, amount and customer. Open Delivery in Inventory and check the serial and quantity before validating a test delivery. Avoid consuming production inventory. |
| Notifications | Change a demo workflow state, open notifications in the customer app and mark an entry read. Verify the expected behavior after refresh. |
| Access boundaries | Using two test customers, check that each sees only its own requests and bookings. Test staff access with a technician account and a manager account. |
| Deliberate errors | Check out a variant with insufficient availability, enter an invalid OTP, and try cancelling a progressed booking. Confirm the UI shows an actionable error and the underlying record remains consistent. |

## 9. Troubleshooting

| Symptom | What to check |
|---|---|
| Docker cannot connect to the Linux engine | Start Docker Desktop, wait for its engine to become ready, and rerun docker info. Use docker logs for database readiness and Odoo startup errors. |
| Odoo UI works and /api/v1/config returns 404 | Confirm icon_mobile_api is installed in the database the HTTP request uses. Restart Odoo after changing the add-ons path. Update the Apps list and clear the Apps filter. |
| Flutter cannot reach the server | Test API health from the host first and match the host port. Use the emulator alias or USB reverse on a device. Check the saved app server setting and inspect the device network. |
| Flutter reports an unexpected server response | Inspect the raw HTTP response. An HTML login page, database chooser or reverse proxy error will fail JSON decoding. Confirm that the base URL omits /api/v1. |
| OTP is missing | In a test database, inspect icon_mobile_api.otp_test_mode and icon_mobile_api.sms_provider. The test provider does not send an actual text message. If testing with SMS later, validate the provider credentials and templates. |
| No phone models or repair choices | Inspect catalog publication, variant pricing and model-specific repair prices. Confirm the loader ran against the same database the app uses. |
| Product listed but checkout says out of stock | Look up the exact product.product variant in Odoo, then check on-hand stock and serial availability in the warehouse. Stock belongs to the stock variant, even if the catalog template is visible. |
| API breaks after editing Python or XML | Restart Odoo for Python changes. Upgrade the affected modules for manifest, field, XML, security or data changes. Use a test database and back up any data you need before upgrading. |
| Provider-based checkout does not complete | Use COD for local workflow checks. Live online checkout depends on provider configuration, reachable callback URLs and payment-state verification. |
| Flutter SDK resolution fails | Compare flutter --version with the Dart constraint in pubspec.yaml and verify the SDK on PATH. Run flutter analyze and flutter test from the Flutter package root. |

When extending an existing module on a source-based Odoo install, an example upgrade is ./odoo-bin -c odoo19.conf -d icon_dev -u icon_mobile_api --stop-after-init, then restart the normal server. Use the executable and configuration appropriate to your installation. An upgrade targets modules already installed. It does not replace the initial install of a new module.

## 10. Issues and missing features

### Findings in the current code

| Priority | Finding | Impact and next step |
|---|---|---|
| High before public access | OTP test mode defaults on, Android allows cleartext, and bearer tokens are stored using shared_preferences. | Keep the current configuration for local testing. Before public deployment, disable OTP test mode, configure the real login provider, use HTTPS and store session secrets in platform-secure storage. |
| High before taking real orders | Checkout checks on-hand quantities line by line and then creates an order. The route has no visible idempotency key or explicit aggregate/reservation step. | Verify repeated taps, retries, concurrent buyers and serial stock reservation. An online quotation and a confirmed COD sale can affect inventory at different points. |
| Medium | Checkout saves the entered address to the customer contact. | Confirm whether delivery addresses must be separate or immutable per order, and review address editing and history before real orders. |
| Medium | Local cart is an in-memory Provider collection. | Cart contents can be lost when the process restarts. Add persistence or a backend cart if that becomes a requirement. |
| Medium | The add-on source is duplicated and the main README still places the mobile app in a future phase. | Use one add-ons path and this guide's actual API install step. Clean up duplicate source in a dedicated change to avoid edits landing in the inactive copy. |
| Medium | The Flutter test folder contains a currency formatting test. | Add targeted coverage for OTP, checkout, stock availability and access rules as those areas are made production-ready. |
| Open verification | Serial QC, buying a device, and putting it back on sale span several Odoo records. | Verify whether operational staff need to manually convert received used stock into a published refurbished variant and how they transfer the IMEI history across that process. |

### Original marketplace brief and deferred integrations

| Capability | Status in this workspace |
|---|---|
| Independent seller registration, shop onboarding and seller-owned listings | No complete flow identified. Current catalog and stock are store-managed. |
| Classified browse, user ads, buyer-to-seller chat and listing moderation | No complete flow identified. Store locator and staff contact actions serve a different workflow. |
| Multi-seller ecommerce | Current checkout creates a standard single-store sale order. Seller-specific inventory, order splitting, seller fulfilment and settlement would need design and implementation. |
| Live online payments | The app pays through Razorpay's native sheet; the server opens the Razorpay order and verifies the signature before confirming the sale order. Keys come from the Razorpay payment provider, or from the icon_mobile_api.razorpay_key_id / _key_secret system parameters. Until keys are set, online payment reports itself as unavailable and COD still works. Test keys only until the account is live. |
| Courier integration | No live courier workflow was verified. Store pickup/delivery booking describes an internal service mode. |
| Live SMS and outgoing email | Deferred. Development OTP works via the test response. MSG91 and Odoo booking email hooks exist and need provider configuration and testing when enabled. |
| Firebase push | Deferred. Backend sender exists. Flutter still needs device-side Firebase configuration, token registration and foreground/background notification handling. |
| Cloudflare R2 | Deferred. The app reads Odoo-generated image URLs. An R2 upload and delivery pipeline was not identified in the workspace. |
| iOS and web release | Android is the primary target shown in source and app configuration. iOS and web platform folders are absent in this snapshot. |
| Deployment and operations | The checked workspace includes add-ons and the Flutter app. Documented local startup is separate from deployment work such as release signing, backups, provider configuration and monitoring. |

If the product goal is the current iCON store, run the buyback, repair and COD smoke tests first, then validate order and stock behavior before real transactions. If the product goal is the original marketplace, start with seller ownership and access rules. Those decisions determine how listings, chat, inventory and orders should relate to each other.

## References

- [Odoo 19 developer tutorials](https://www.odoo.com/documentation/19.0/developer/tutorials.html)
- [Odoo 19 command-line reference](https://www.odoo.com/documentation/19.0/developer/reference/cli.html)
- [Official Odoo Docker image](https://hub.docker.com/_/odoo)
- [Android Emulator networking](https://developer.android.com/studio/run/emulator-networking-address)

