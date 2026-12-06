# Marketplace location setup

Written for: whoever deploys iCON and holds the Google Cloud account.

The marketplace feed is filtered by distance from where the buyer is, and sellers pick the
spot for an ad on a map. That needs **two Google keys**, because they are used in two
different places and must be restricted in two different ways. Until they are set, the app
still runs: the feed falls back to "All India" and the picker shows a clear message instead
of a map.

## 1. Enable the APIs

In the Google Cloud console, on one project, enable:

| API | Used by | For |
| --- | --- | --- |
| **Maps SDK for Android** | the app | drawing the map in the location picker |
| **Places API (New)** | Odoo | the search suggestions and the place you tap |
| **Geocoding API** | Odoo | naming a dropped pin or a GPS fix |

`Places API (New)` is the current one. The legacy `Places API` is not available on new
projects and the server code does not call it.

### If Places API (New) is not enabled

The picker still works. When Google refuses the Places call, Odoo falls back to the
Geocoding API for place search, so typing a **complete** name ("Alappuzha", "Kochi") finds
the place, while a prefix ("Alapp") finds nothing. Enabling Places API (New) turns the
prefix suggestions on with no code change — the fallback simply stops being used.

## 2. The app key — Maps SDK for Android

Restrict it to **Android apps**, with package name `in.iconstore.icon_customer` and your
signing certificate's SHA-1. This key is embedded in the APK, which is expected and safe
once it is restricted, because it only works when called from your signed app.

Put it in `android/local.properties`, which is gitignored:

```properties
maps.apiKey=AIza...
```

For CI, set the `MAPS_API_KEY` environment variable instead. `android/app/build.gradle.kts`
reads the file first and falls back to the variable. With neither, the build still succeeds
and only the map canvas stays grey.

## 3. The server key — Places and Geocoding

Restrict it by **IP address** to the Odoo server. It must never ship in the app; the app
calls Odoo, and Odoo calls Google.

In Odoo: **Settings → Technical → System Parameters**

| Key | Value |
| --- | --- |
| `icon_mobile_api.google_maps_server_key` | your server key |
| `icon_mobile_api.places_region` | `in` (the country place search is biased to) |

Both are already set on the development database.

## 4. Backfill ads posted before the picker

Ads created when the form still asked for a typed city have a city name but no
coordinates, so they cannot appear in a radius search. Two things handle this:

* A nightly cron, **iCON: geocode marketplace ads missing a location**, gives them
  coordinates. Each distinct city costs one Geocoding call the first time and nothing
  afterwards — `icon.geo.cache` keeps the answer for six months.
* Until it has run, those ads still reach buyers searching their own city, through a city
  name fallback in the feed.

To run it immediately, trigger the cron from **Settings → Technical → Scheduled Actions**.
Ads still waiting show under **Marketplace Ads → Filters → Missing a location**.

## What it costs

Place suggestions are the only part that could run up a bill, because a search box can fire
a request per keystroke. Two things keep that down:

* the app waits 350 ms after typing stops before asking;
* Odoo caches each distinct query for a week, and each resolved place for six months.

So the bill tracks *distinct searches*, not keystrokes or screen opens.

## Permissions

`ACCESS_COARSE_LOCATION` and `ACCESS_FINE_LOCATION` are declared in the Android manifest.
The app asks for them once at launch. Declining is a supported path: the feed opens on
All India and the user can pick an area by hand.

There is no iOS project in this repository yet. When one is added it needs the Maps SDK key
in `AppDelegate.swift` and `NSLocationWhenInUseUsageDescription` in `Info.plist`.
