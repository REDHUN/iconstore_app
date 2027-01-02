# Going to production

The code is tested. What is left is yours to decide or to sign up for: keys, a GSTIN, a domain.
This list is complete; `ops/check_production.py` checks every point on it and changes nothing.

## 1. Start from a new database

The development database keeps its books on the US chart of accounts, so every Indian customer is
treated as "Foreign Trade" and charged 0% tax. Odoo cannot change the chart once there are journal
entries, so production needs a new database.

```powershell
Copy-Item .env.example .env      # then fill in the passwords, ODOO_DOMAIN and ODOO_DB_NAME
$c = 'docker compose -f docker-compose.yml -f docker-compose.prod.yml'
iex "$c build"
iex "$c run --rm odoo -d icon_production -i icon_store,icon_mobile_api,icon_admin,icon_home_builder,icon_storage --without-demo=1 --stop-after-init"
iex "$c up -d"
```

Use the same name in `ODOO_DB_NAME`. Change the password of `admin` right after the first login.

## 2. GST

```powershell
cmd /c "docker compose exec -T -e ICON_GSTIN=<your GSTIN> odoo odoo shell -c /etc/odoo/odoo.conf -d icon_production --no-http < ops\setup_india_gst.py"
```

This loads the Indian chart of accounts, charges 18% GST and treats shop prices as including it.
No price changes: a phone at 10,000 stays 10,000, of which 1,525.42 is GST.

Entering or saving the GSTIN again later makes Odoo choose 5% as the default tax for new products. Set it back
to 18% under Accounting > Configuration > Settings > Taxes. Phones that are already in the shop keep theirs.

**Ask your accountant first**: second-hand phones can fall under the GST margin scheme, which the
script does not set up. An exchange also needs their advice: the trade-in credit is a line on the
customer's invoice and no vendor bill is made for it.

## 3. Keys and accounts

| What | Where |
| --- | --- |
| Razorpay live keys | Payment Providers > Razorpay, then enable it |
| Razorpay webhook | Razorpay dashboard: `https://<domain>/payment/razorpay/webhook`, event `payment.captured`; copy the secret to the provider |
| SMS (MSG91) | System parameters `icon_mobile_api.sms_provider` = `msg91`, `msg91_auth_key`, `msg91_template_id` |
| E-mails to the administrator (Brevo) | Settings > E-mail Notifications > Notification settings, see below |
| Outgoing mail | Settings > Technical > Outgoing Mail Servers, and an e-mail address on the company. Customers get e-mails from Odoo once there is one |
| Public address | System parameters `web.base.url` = `https://<domain>` and `web.base.url.freeze` = `True` |
| Shop administrator | A user with the *Business Administrator* role |

### E-mails to the administrator

They tell the administrator, and nobody else, about new orders, sell requests, repairs, requests a customer cancels,
orders that need attention and reported ads. They use Brevo's API and no Odoo mail server, so customers get nothing.

1. In Brevo, add the From address under *Senders* and confirm it. Brevo replaces an address of a free provider such as
   Gmail by one of its own; an address of your own domain stays as it is.
2. In Brevo, create a key under *SMTP & API*, on the tab *API keys*. It starts with `xkeysib-`.
3. In Odoo, fill in *Settings > E-mail Notifications > Notification settings*, press *Send a test e-mail*, then *Save*.

*Sent e-mails* in the same menu shows what went out and why something did not. An e-mail that fails is tried again every
10 minutes for 3 days. If Brevo says the key is not accepted from this server, look at *Security > Authorized IPs* there.
The privacy policy has to name Brevo: the e-mails hold the name, phone number and address of the customer.

### The pages for Google Play

The shop has the pages `/privacy-policy`, `/terms-of-use` and `/delete-account`. Before the app goes to Google Play:

* Fill in the name, e-mail address and phone number of the company in *Settings > Companies*. The pages show them.
* Read the three pages and have them checked. They are a draft, and they do not replace legal advice. Change them on the
  website with *Edit*, but keep their addresses.
* In the Play Console, give `https://<your shop>/privacy-policy` as the privacy policy, and
  `https://<your shop>/delete-account` as the page to delete an account under *Data safety*.

## 4. Check

```powershell
cmd /c "docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d icon_production --no-http < ops\check_production.py"
```

Then make one real purchase for a small amount, refund it, and restore a backup on another machine.

## Login codes during development

`ICON_OTP_TEST_MODE=1` in the environment **and** `icon_mobile_api.otp_test_mode` = `1` in the
database show the code in the app. `Start-IconNative.ps1` sets the first. Never set it on a server
that others can reach: with it, anyone can log in as anyone.
