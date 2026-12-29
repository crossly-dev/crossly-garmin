<p align="center">
  <a href="https://crossly.net"><img src="https://crossly.net/logo.png" alt="Crossly" height="64"></a>
</p>
<h1 align="center">Crossly for Garmin</h1>
<p align="center">Connect IQ watch app for Crossly: revenue, orders to ship and unread messages on your Garmin watch, for resellers.</p>
<p align="center">
  <a href="https://crossly.net"><img src="https://raw.githubusercontent.com/crossly-dev/.github/main/badges/official-integration.svg" alt="Official Crossly integration" height="28"></a><br>
  <a href="https://github.com/crossly-dev/crossly-garmin/actions/workflows/ci.yml"><img src="https://github.com/crossly-dev/crossly-garmin/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/crossly-dev/crossly-garmin/releases"><img src="https://img.shields.io/github/v/release/crossly-dev/crossly-garmin" alt="Release"></a>
  <a href="https://developer.garmin.com/connect-iq/"><img src="https://img.shields.io/badge/Connect%20IQ-SDK%209.3-007cc3" alt="Connect IQ SDK"></a>
  <a href="https://github.com/crossly-dev/crossly-garmin/blob/main/LICENSE"><img src="https://img.shields.io/github/license/crossly-dev/crossly-garmin" alt="License"></a>
</p>
<p align="center">
  <a href="https://crossly.net/docs">Docs</a> ·
  <a href="https://crossly.net/docs/api-quickstart">Guide</a> ·
  <a href="https://crossly.net/register">Free account</a> ·
  <a href="https://github.com/crossly-dev">All Crossly repos</a>
</p>

> **Status: not in the Connect IQ Store yet.** The app compiles for every supported watch and its unit tests pass in
> the Connect IQ simulator on every push, but it has not run on a real watch. See [TESTING.md](TESTING.md) for what
> is and is not covered, and [STORE.md](STORE.md) for what is left before a store release.

## What it shows

A small read-only companion to Crossly on your phone. It never changes anything in your account.

| Screen | What it shows | Api call |
| --- | --- | --- |
| Glance | Revenue, orders to ship and unread messages in the watch's glance list, without opening the app | none (the last loaded numbers) |
| Today | Revenue for the last 30 days, orders to ship, unread messages | `GET /v1/analytics/summary?days=30`, `GET /v1/orders/counts`, `GET /v1/inbox/counts` |
| Orders | The most recent orders waiting to ship: title or SKU, price, marketplace, buyer | `GET /v1/orders?status=…&limit=5`, once per to-ship status |
| Order detail | Item, price, marketplace, buyer, ship to, quantity, order number, status, sold, ship by | none (it reads the loaded list) |
| Not connected | How to connect the watch | none |

"To ship" means the statuses `needs_fulfillment`, `label_purchased` and `late_shipment`.

Controls:

- **Today**: Select, a tap or a swipe up opens the orders. A swipe down (or the Up button) refreshes. So does Menu.
- **Orders**: pick an order to see its details. The last row is **Refresh**.
- **Back** goes back one screen.

The numbers on the glance are refreshed in the background about every 30 minutes while the watch is connected to
your phone, and every time you open the app.

## Supported watches

73 watches: every Garmin watch that runs Connect IQ 5 or newer, has glances for apps and gives an app at least
512 KB of memory.

| Family | Models |
| --- | --- |
| fēnix, epix, Enduro | fēnix 7 and 7 Pro (all sizes), fēnix 8 and 8 Pro, fēnix 9 and 9 Pro, fēnix E, epix (Gen 2) and epix Pro, Enduro 3, Enduro 4 |
| Forerunner | 70, 165, 170, 255, 265, 570, 955, 965, 970 (with their S and Music versions) |
| Venu, vívoactive | Venu 2, 2S, 2 Plus, Venu 3, 3S, Venu 4, Venu Sq 2, Venu X1, vívoactive 5, vívoactive 6 |
| Instinct | Instinct 3 AMOLED, Instinct Crossover AMOLED |
| MARQ, D2, Descent, Approach | MARQ (Gen 2), MARQ 3, D2 Air X10, D2 Mach 1, D2 Mach 2, Descent G2, Descent Mk3, Approach S50, S70, S72 |

The exact list is [`devices.json`](devices.json), and CI checks it against Garmin's device files on every push.

Why not older or smaller watches: a Crossly order row is about 3 KB of JSON with about 95 fields, and a watch must
hold a whole response in memory to read it. Watches like the Instinct 2, Instinct 3 Solar, fēnix 6 and Forerunner 55
give an app only 96 to 128 KB, which is not enough to do that safely. The older watches with enough memory
(fēnix 6 Pro, Forerunner 945, Venu, vívoactive 4) run Connect IQ 3, where a watch app cannot have a glance.
[`docs/DESIGN.md`](docs/DESIGN.md) has the numbers.

## Connect your watch

You need a Crossly account, the watch paired with the Garmin Connect app on your phone, and the Connect IQ Store
app on the same phone.

1. On the web, open **Crossly → Settings → API & developers → Personal Access Tokens** and create a token.
2. Give it these four read scopes and nothing else:

   | Scope | Used for |
   | --- | --- |
   | `analytics:read` | revenue |
   | `orders:read` | the orders to ship: the count and the list |
   | `inbox:read` | unread messages |
   | `listings:read` | item titles (the same four scopes as the Crossly Wear OS and Apple Watch apps) |

3. Copy the token. It starts with `crossly_pat_` and is shown only once.
4. On your phone, open the **Connect IQ Store** app, go to **My Device → My Apps → Crossly → Settings**.
   (In Garmin Connect the same screen is under your device → **Activities & Apps** → **Crossly** → **Settings**.
   Garmin moves these menus now and then: look for the app's settings under your device's installed apps.)
5. Paste the token into **Crossly token** and save.
6. Open Crossly on the watch. Today loads in a few seconds.

Optional settings:

- **Currency symbol**: what is shown in front of money. The default is `$`. Change it if you sell in another
  currency (for example `£` or `EUR `).
- **API address**: leave it as it is. It exists for testing against another environment.

To disconnect, clear the token field, or revoke the token in Crossly. The watch goes back to Not connected at the
next refresh.

A token with fewer scopes still works: the number it cannot read shows `--`.

## Privacy

- The token is stored by Garmin's app settings: on your watch, and in the Garmin app on your phone where you typed
  it. This app does not copy it anywhere else and never writes it to a log.
- The token is sent only to `https://crossly.net/api` (or to the API address you set yourself), over HTTPS, as an
  `Authorization: Bearer` header. Requests travel through the Garmin Connect app on your phone, which is how every
  Connect IQ app reaches the internet.
- The watch keeps the three Today numbers on the watch so the glance can show them. It keeps the order list only
  in memory while the app is open. Nothing is sent to Crossly except the read requests above, and nothing is sent
  to anyone else.
- The app is read-only. Use a token with only the four read scopes, so that it could not change anything even if
  it leaked.

## Troubleshooting

| You see | What to do |
| --- | --- |
| **Not connected**, with paste instructions | No token is set. Follow "Connect your watch" above. |
| **Not connected**, "Crossly did not accept this token" | The token was revoked, expired or mistyped. Create a new one and paste it again. |
| **No phone connection** | The watch cannot reach the Garmin Connect app. Open Garmin Connect on your phone, check Bluetooth, keep the phone nearby. |
| **Can't reach Crossly** | The phone has no internet connection, or the request timed out. Try again. |
| A number shows `--` | The token lacks that scope: `analytics:read` for revenue, `orders:read` for orders to ship, `inbox:read` for unread. |
| **This token is not allowed to read that** | The token lacks `orders:read`. Create a token with the four read scopes. |
| **That is too much data for this watch** | The order list did not fit in the watch's memory, even one order at a time. Use Crossly on your phone, and please open an issue with your watch model. |
| **Some orders are missing** at the end of the list | One of the three status lists failed to load. Pick **Refresh**. |
| **The API address in the settings must start with https** | Reset the API address setting to `https://crossly.net/api`. |
| The glance shows old numbers | The background refresh runs about every 30 minutes, and only while the phone is connected. Open the app to refresh now. |
| The app is missing from the glance list | Add it: on the watch, scroll to the end of the glance list and choose to add a glance. |
| Prices show `$` but you sell in another currency | Change **Currency symbol** in the app settings. |

## Build it yourself

You do not need a Garmin account to build or test: CI uses the community image
[`matco/connectiq-tester`](https://github.com/matco/connectiq-tester), which holds the SDK, Garmin's device files
and the simulator.

```bash
# everything CI does: compile, unit tests in the simulator, store package (needs Docker)
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

The builds land in `bin/`. [TESTING.md](TESTING.md) has every way to test, with exact commands, and
[STORE.md](STORE.md) has the store listing and the submission checklist.

### Layout

```
manifest.xml               app id, type (watch-app), permissions, supported watches
monkey.jungle              the build as it ships         (generated)
monkey.test.jungle         the build plus tests/         (generated)
monkey.demo.jungle         demo data, for screenshots    (generated)
devices.json               the supported watches and their launcher icon sizes
source/
  CrosslyApp.mc            entry point: app, glance and background refresh
  Api.mc                   the GET client and the meaning of every response code
  TodayData.mc             the three Today numbers and their loader
  Orders.mc                order rows, merge and sort, the retry plan, the loader
  Model.mc                 the state behind the screens
  MainView.mc              Today, Not connected, loading and error states
  OrdersView.mc            Orders list and Order detail
  GlanceView.mc            the glance
  RefreshService.mc        the background refresh
  Prefs.mc  Cache.mc       app settings, and what is kept between launches
  Json.mc  Txt.mc  Fmt.mc  IsoTime.mc   pure helpers: parsing, text, money, time
  Ui.mc                    drawing helpers and the wording of failures
demo/                      sample data for the demo build
tests/                     Toybox.Test unit tests (55)
resources/                 strings (English), settings, properties, the fallback launcher icon
resources-icons/           the launcher icon at each size the watches ask for (generated)
brand/icon-512.png         the Crossly mark the icons are made from
scripts/generate.mjs       makes the icons, the jungle files and the manifest's product list
scripts/ci.sh              the build and test script CI runs
scripts/check_devices.py   checks devices.json against the SDK's device files
```

The screens are drawn in code from the screen size and the watch's own fonts, and the lists are system menus, so
there are no per-device layout files: one set of screens fits round and rectangular watches from 218 to 480 pixels.

After changing `devices.json` or the brand icon, run `node scripts/generate.mjs` (Node 18 or newer, no packages
to install) and commit the result.

## License

[MIT](LICENSE). Garmin and Connect IQ are trademarks of Garmin Ltd. or its subsidiaries.
