# Design notes

Why the app is built the way it is, with the numbers behind each choice. Measured on 2026-12-29 against Connect IQ
SDK 9.3.0 and the Crossly OpenAPI spec (`https://crossly.net/openapi/seller.json`).

## Can a Garmin watch read Crossly's responses?

Short answer: the three Today calls, yes, on any watch. The order list, only a few rows at a time and only on
watches with enough memory. That is what decided the supported watch list and the `limit=5`.

### What Garmin allows

- A web request goes from the watch over Bluetooth to the Garmin Connect app on the phone, which makes the HTTPS
  call and sends the JSON back. The watch receives it already parsed into a dictionary. The app cannot stream or
  skip fields: the whole response must fit in memory, twice for a moment (the incoming data and the dictionary).
- Garmin documents no fixed response limit. It documents two errors: `-402 NETWORK_RESPONSE_TOO_LARGE` and
  `-403 NETWORK_RESPONSE_OUT_OF_MEMORY`
  ([Communications](https://developer.garmin.com/connect-iq/api-docs/Toybox/Communications.html)). Developers report
  failures from about 17 to 25 KB on some watches, about 32 KB on a fēnix 7 Pro and 44 KB working on an epix Pro
  ([forum thread](https://forums.garmin.com/developer/connect-iq/f/discussion/414966/understanding--402-response-limit-for-makewebrequest)).
  A request for official numbers is open with Garmin. The simulator does not reproduce the limit.
- Garmin's FAQ quotes a Bluetooth transfer speed of 400 to 800 bytes per second
  ([REST services](https://developer.garmin.com/connect-iq/connect-iq-faq/how-do-i-use-rest-services/)). Newer
  watches are faster, but small responses matter for speed as much as for memory.
- App memory per watch, from the SDK's device files (`compiler.json`, checked in CI):

  | Watches | Watch app | Glance | Background |
  | --- | --- | --- | --- |
  | Instinct 2, Descent G1 | 96 KB | 32 KB | 32 KB |
  | fēnix 6, Forerunner 245 and 55, Instinct 3 Solar, Instinct E, Venu Sq, vívoactive 3 | 128 KB | 32 KB or none | 32 KB |
  | Forerunner 255, 255S | 512 KB | 64 KB | 64 KB |
  | fēnix 7, 8 and 9, epix 2, Forerunner 165, 265, 570, 955, 965, 970, Venu 2, 3, 4, Sq 2, X1, vívoactive 5 and 6 | 768 KB | 64 KB | 64 KB |
  | fēnix 6 Pro, Forerunner 945, MARQ (first generation) | 1280 KB | 32 KB | 32 or 64 KB |

### What Crossly sends

From the spec's response schemas (no token was used: these are estimates from the schema and from the Wear OS
app's parser, not measurements of live responses):

| Call | Response | Size |
| --- | --- | --- |
| `GET /v1/analytics/summary?days=30` | 9 numbers | about 200 bytes |
| `GET /v1/orders/counts` | one number per status | about 300 bytes |
| `GET /v1/inbox/counts` | 4 small objects | about 300 bytes |
| `GET /v1/orders?status=&limit=` | `data`: rows of **94 fields** each | about 2.1 KB per row with every optional field null, **about 2.9 KB** for a typical to-ship row |
| `GET /v1/listings/:id` | 74 top level fields with description, HTML description, images and platform rows | several KB to tens of KB |

The field names alone are 1,249 characters per order row. The watch reads 15 of the 94 fields, about 520 bytes.

| `limit` | Response | The Wear OS app's 3 calls |
| --- | --- | --- |
| 15 (Wear OS) | about 44 KB | about 132 KB |
| 5 (this app) | about 15 KB | about 45 KB |
| 2 (first fallback) | about 6 KB | about 18 KB |
| 1 (last fallback) | about 3 KB | about 9 KB |

The endpoint has no field selection: its parameters are `page`, `limit`, `status`, `platform`, `channel`,
`details`, `unlinked`, `orderNumber`, `updatedSince`, `sort`, `needsFulfillmentSince`, `assignee` and
`clientReferenceId`. `status` takes one value, so three statuses need three calls.

### What the app does about it

1. **Small pages.** `limit=5` per status keeps each response near 15 KB, under the smallest failure size reported.
   The three calls run one after the other, never together.
2. **Keep little.** Each response is reduced to small `Order` objects (12 fields) at once and then released. At
   most 12 orders are kept.
3. **Shrink on failure.** On `-402` or `-403` the same status is asked again with `limit=2`, then `limit=1`. Only
   if one row does not fit does that status count as failed, and the list says "Some orders are missing". If
   nothing loads, the screen says the data is too large for this watch. (`OrdersPlan`, unit tested.)
4. **No listing calls.** The Wear OS app calls `GET /v1/listings/:id` for each title. The spec now gives each order
   row an `itemTitle`, so this app reads that and makes no listing call: a listing response is large and
   unbounded, and when `itemTitle` is null there is no linked title to fetch anyway. The fallback is the SKU, then
   the order number. `listings:read` is still asked for in the setup steps, so a later version can use it without
   asking sellers to make a new token.
5. **Only watches with room.** Supported watches give a watch app at least 512 KB, so a 15 KB response and its
   dictionary are a few percent of memory. Watches with 96 to 128 KB are left out: the compiled app is about
   140 KB on disk, and one 15 KB response plus its dictionary could take most of what remains.
6. **The glance and background never load orders.** They use the three small Today calls only (64 KB is plenty).

What is still unknown: the real `-402` threshold on each watch, and the real size of live rows. Both need a watch
and a token. The fallback steps exist because of that uncertainty.

### Proposal: a compact endpoint

Not built, and not used by this app. If Crossly adds it, the watch (and the Wear OS and Apple Watch apps) can load
everything in one small request, and the 96 to 128 KB watches can be supported.

```
GET /v1/watch/summary?orders=12
Authorization: Bearer <token>
```

Scopes: any of `analytics:read`, `orders:read`, `inbox:read`. A part whose scope is missing is `null` instead of
failing the call.

```json
{
  "currency": "USD",
  "revenue": { "days": 30, "netSalesCents": 481235 },
  "toShip": 7,
  "unread": 3,
  "orders": [
    {
      "id": "0b0f6c1e-6a7b-4a53-9a51-0d4c5f5d7e10",
      "title": "Vintage Levi's 501 jeans, 32x30",
      "sku": "LV-501-3230",
      "priceCents": 6400,
      "quantity": 1,
      "platform": "ebay",
      "status": "needs_fulfillment",
      "buyer": "Maya Torres",
      "shipTo": "Austin, TX",
      "reference": "114-5550192-7731",
      "createdAt": "2026-12-28T17:05:09Z",
      "shipByAt": "2026-12-30T22:00:00Z"
    }
  ]
}
```

- `orders`: the newest orders in `needs_fulfillment`, `label_purchased` or `late_shipment`, newest first, at most
  `orders` rows (default 12, maximum 20, `0` for none: that is what a glance or a background refresh would send).
- `title` cut to 80 characters by the server. `buyer` is the company name, else the name on the parcel, else the
  username. `shipTo` is "City, State". `priceCents` is null while details are pending.
- `currency` is the account's currency. The current calls do not name one, which is why this app has a currency
  symbol setting.
- About 280 bytes per order: 12 orders and the numbers are about 3.5 KB, in one request instead of six.

A smaller step that would also work: a `fields` parameter on `GET /v1/orders` (a comma separated list of top level
field names, with `buyerAddress` and `buyerCompany` returned whole) and a comma separated `status`. That brings a
row down to about 600 bytes and three calls down to one.

## Token in settings, or Garmin's OAuth helper?

The app reads a Personal Access Token from its settings (`Application.Properties`, edited in the Connect IQ Store
app, Garmin Connect or Garmin Express, with `onSettingsChanged` telling the running app).

Garmin also offers `Communications.makeOAuthRequest` (and `Authentication.makeOAuthRequest` from API 3.3): the
watch asks the phone to open a web page, the user signs in and approves, and the values of the redirect URL come
back to the watch ([authenticated web services](https://developer.garmin.com/connect-iq/core-topics/authenticated-web-services/)).

OAuth would be the better experience: no token to create, copy and paste, and the grant can be revoked like any
other connected app. It is not used in version 1 because it needs things on the Crossly side that this repo cannot
confirm or add:

- an OAuth authorization page for a registered "Crossly for Garmin" client, with the redirect URI Garmin requires
  (`https://localhost` for `Communications`, `connectiq://oauth` for `Authentication`);
- a public client flow (PKCE, no client secret), because a secret inside a watch app is not secret;
- token exchange and refresh endpoints the watch can call, with small JSON responses.

The seller API spec mentions seller OAuth tokens, but the authorization endpoints are not part of it. If Crossly
exposes them for a public client, moving to OAuth is a contained change: `Prefs.token()` is the only place the
token is read.

The token setting uses the `alphaNumeric` type, not `password`, so the seller can see that the paste worked. The
token is read-only by its scopes. Switching to `password` is a one word change in `resources/settings/settings.xml`.

## App type, glance and background

- **Watch app with a glance.** Since Connect IQ 4, widgets and apps are one thing: an app appears in the glance
  list when it implements `getGlanceView`
  ([app types](https://developer.garmin.com/connect-iq/connect-iq-basics/app-types/),
  [glances](https://developer.garmin.com/connect-iq/core-topics/glances/)). All supported watches are Connect IQ 5
  or newer, so there is no separate widget build.
- **The glance reads a cache.** A glance has 64 KB and is redrawn rarely. It shows the numbers the app or the
  background refresh stored last, and makes no request itself.
- **Background refresh.** A temporal event every 30 minutes (Garmin's minimum is 5) loads the three Today numbers
  and returns them with `Background.exit`, which allows about 8 KB: the result is under 100 bytes. A background
  run is stopped after 30 seconds, so the order list is never loaded there
  ([backgrounding](https://developer.garmin.com/connect-iq/core-topics/backgrounding/)).
  The refresh is registered only while a token is set and has not been rejected.
- **Time zone.** The Wear OS app sends the wearer's IANA time zone to `/v1/analytics/summary`. Connect IQ does not
  expose the zone name, so this app sends none and the api uses UTC day boundaries. Over 30 days the difference is
  at most part of one day's sales.

## Supported watches

The rule, enforced by `scripts/check_devices.py` in CI: the SDK knows the watch, a watch app gets at least 512 KB,
the glance gets 64 KB, and the device has no separate widget type (which means apps have glances). Bike computers
and handhelds are left out: Crossly on a bike computer makes little sense. That gives 73 watches, listed in
`devices.json`. Screens: round from 218 to 466 pixels, and rectangular 320x360 and 448x486.

## Open-source projects looked at

- [house-of-abbey/GarminHomeAssistant](https://github.com/house-of-abbey/GarminHomeAssistant): web requests with a
  token from settings, glance, background service, Actions with a simulator tester over a device matrix.
- [hatl/hasscontrol](https://github.com/hatl/hasscontrol): OAuth and token flows, CI that downloads the SDK and
  compiles with a generated key.
- [matco/badminton](https://github.com/matco/badminton): unit tests in CI with `matco/action-connectiq-tester`.
- [matco/connectiq-tester](https://github.com/matco/connectiq-tester): the Docker image this repo's CI uses.
- [flocsy/garmin-dev-tools](https://github.com/flocsy/garmin-dev-tools): per-device memory and API level tables.
