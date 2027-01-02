# iCON mobile app (Flutter): one app for customers and staff

Project: `icon_customer/` · Android package `in.iconstore.icon_customer` · talks to Odoo through the
`icon_mobile_api` module (`/api/v1/...`).

## One app, two workspaces

Everyone logs in with **mobile number + OTP**. The server decides the role:

| Who logs in | What they see |
|---|---|
| A number that belongs to an Odoo user with **iCON App Staff** ticked | **Staff workspace**: my / unassigned jobs, pickups (call, navigate, IMEI, inspection with live re-pricing, buy device, mark paid), repair jobs (assign, IMEI, notes, Confirm → Start → Ready → Deliver) |
| Any other number | **Customer app**: sell phone, buy refurbished (cart & checkout), repair booking, orders / requests tracking, notifications, stores |

Backup for staff without a mobile number: *Log in with password* link on the login screen (Odoo login/password).

### Make someone staff (in Odoo)
Settings → Users → open the user (an internal user) → **iCON App** tab → tick **iCON App Staff** and enter their
**Mobile Number**. Untick it to remove access; their app switches back on the next start.

## Run in Android Studio

1. Open `icon_customer` in Android Studio.
2. Start Odoo with the iCON modules (test server: port 8099).
3. Choose a device in the toolbar and press **Run**:
   * **Android emulator** connects to `http://10.0.2.2:8099` automatically.
   * **Linux desktop** connects to `http://localhost:8099`.
   * **Real phone** (same Wi-Fi): Account → Server → `http://<PC-LAN-IP>:8099` (find it with `hostname -I`).

Command line:
```
cd icon_customer
flutter run
flutter run --dart-define=API_URL=http://192.168.1.10:8099
flutter build apk --release --dart-define=API_URL=https://erp.iconstore.in
```

## Test accounts (icon_preview database)
* **Customer**: **9876500001** (Anjali Nair, has demo orders, sell requests, repairs and notifications), or any other 10 digit number for a fresh account. While `icon_mobile_api.otp_test_mode = 1`, the OTP is shown on screen.
* **Staff**: mobile **9123456789** (Rahul, pickup agent), or password login `agent.rahul` / `agent123`.

## Before publishing (Play Store / App Store)
1. **HTTPS** for Odoo; remove `android:usesCleartextTraffic="true"` from `AndroidManifest.xml`.
2. **Google login** (Android): in the Firebase project `iconstore-118cc`, switch on Google under Authentication >
   Sign-in method, add the SHA-1 and SHA-256 of every key the app is signed with (each developer's debug key, the
   release key, and the Play App Signing key) under Project settings, and put the new `google-services.json` in
   `android/app/`. Then set the System Parameter `icon_mobile_api.firebase_project_id = iconstore-118cc`: that
   switches Google login on and codes by SMS off.
   **SMS OTP**, if you want it as well: build with `--dart-define=SMS_LOGIN=true`, set
   `icon_mobile_api.sms_login = 1`, and System Parameters `icon_mobile_api.sms_provider = msg91`, `icon_mobile_api.msg91_auth_key`,
   `icon_mobile_api.msg91_template_id` (DLT approved), then `icon_mobile_api.otp_test_mode = 0`.
3. **Push notifications**: the app is ready. The server needs the service account JSON of the Firebase project in the
   System Parameter `icon_mobile_api.fcm_service_account_json`; without it nothing is sent, and only the list in the
   app is filled.
4. **Razorpay** payment provider configured in Odoo (the app's "Pay now" opens Odoo's payment page).
5. **Signing** keystore in `android/app/build.gradle.kts`, then `flutter build appbundle --release`.
6. iOS: add the iOS platform (`flutter create --platforms ios .`) and build on a Mac with Xcode.
