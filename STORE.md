# Connect IQ Store: listing and submission

Nothing here has been submitted. No Garmin developer account was created for this repo. This file is what the
account owner needs to publish the app.

Sources: Garmin's [submit an app](https://developer.garmin.com/connect-iq/submit-an-app/),
[publishing](https://developer.garmin.com/connect-iq/core-topics/publishing-to-the-store/),
[beta apps](https://developer.garmin.com/connect-iq/core-topics/beta-apps/),
[app review guidelines](https://developer.garmin.com/connect-iq/app-review-guidelines/) and
[brand guidelines](https://developer.garmin.com/brand-guidelines/connect-iq/). Limits that Garmin does not publish
are marked "check in the form".

## What the account owner must do

1. **Create the developer account.** Sign in at <https://apps.garmin.com/developer> with a Garmin account that
   belongs to Crossly (not a personal one: the app is tied to it), and accept the developer agreement. The account
   is free. Crossly for Garmin is free and takes no payments, so the EU trader verification for paid apps should
   not apply, but the form asks: answer it as a business.
2. **Create the developer key, once, and keep it forever.** The store ties the app to the key that signed its
   first upload. Every update must be signed with the same key. Losing it means publishing a new app.

   ```bash
   openssl genrsa -out developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
   ```

   Store both files in the company password manager. Then add the key to this repo as the Actions secret
   `GARMIN_DEVELOPER_KEY` (**Settings → Secrets and variables → Actions**), base64 encoded:

   ```bash
   base64 -w0 developer_key.der        # macOS: base64 -i developer_key.der
   ```

3. **Test on a real watch first.** Run the checklist at the end of [TESTING.md](TESTING.md), ideally as a store
   beta (TESTING.md section 5), on at least one button watch and one touch watch.
4. **Build the package.** Push a tag that matches the version in `manifest.xml`:

   ```bash
   git tag v1.0.0 && git push origin v1.0.0
   ```

   The Release workflow builds `crossly-garmin-1.0.0.iq`, signed with the secret, and attaches it to a GitHub
   release. (The `.iq` from a normal CI run is signed with a throwaway key: do not upload that one.)
5. **Upload** the `.iq` at <https://apps.garmin.com/developer/upload>, fill in the listing below and submit.
6. **Review.** Garmin says reviews are usually done within 72 hours. A rejection arrives by email with the reason.
   While it is pending, the owner account can already install the app.
7. **Updates.** Raise `version` in `manifest.xml`, add a CHANGELOG entry, tag, upload the new `.iq` under the same
   app. Keep the app `id` in `manifest.xml` unchanged forever.

## Submission checklist: every asset

| Asset | Size and format | Status |
| --- | --- | --- |
| App package | `.iq`, built by the Release workflow, signed with the developer key | Workflow ready, key missing |
| Store icon | 500 x 500 px PNG, sRGB (forum reports a 300 KB limit) | Ready: [`store/icon-500.png`](store/icon-500.png) |
| Hero / cover image | 1440 x 720 px (brand guidelines) | **To make.** Suggestion: a Venu 3 and a fēnix 7 showing Today on a dark background, the Crossly logo, "Your shop at a glance" |
| Screenshots | At least one, taken in the simulator at the watch's native size, PNG (forum reports a 150 KB limit each; count limit: check in the form) | **To make** from the demo build, see below |
| Launcher icon | In the package, drawn at each watch's size (38 to 70 px) | Ready: `resources-icons/` |
| App title | Short text (limit: check in the form) | Below |
| Description | Long text (limit: check in the form) | Below |
| What's new | Per version | Below |
| Category | Pick in the form | Suggested below |
| Languages | English | In the manifest |
| Supported devices | Read from the package | 73 watches |
| Permissions | Read from the package: Communications, Background | Explained below |
| Price | Free, no payments | |
| Privacy policy URL | Required when personal data is processed | `https://crossly.net/privacy` (check that the policy covers the watch app) |
| Support contact | Email or URL | `https://crossly.net/docs`, support email of the account owner's choice |
| Source code URL (optional) | | `https://github.com/crossly-dev/crossly-garmin` |

### Screenshots

Use the demo build, so no customer data appears:

```bash
monkeyc -f monkey.demo.jungle -d venu3 -o bin/crossly-demo-venu3.prg -y developer_key.der
connectiq && monkeydo bin/crossly-demo-venu3.prg venu3
# in the simulator: File → Save Screenshot, on Today, Orders and Order detail
```

Suggested set: Today (Venu 3), Orders (Venu 3), Order detail (Venu 3), Today (fēnix 7), Today (Venu Sq 2), the
glance. Every CI run also uploads raw simulator screenshots as an artifact (`screens-<commit>`), useful as drafts.

## Listing copy

**Title**

```
Crossly
```

**Short description / tagline**

```
Your reselling shop at a glance: revenue, orders to ship and unread messages.
```

**Description**

```
Crossly for Garmin puts your reselling business on your wrist.

Crossly is the crosslisting platform for resellers: list once, sell on eBay, Poshmark, Mercari, Etsy, Depop and more, and manage every order in one place. This app is the read-only watch companion for Crossly sellers.

WHAT YOU SEE
- Today: your revenue for the last 30 days, how many orders are waiting to ship, and your unread messages.
- Orders: the most recent orders waiting to ship, with the item, price, marketplace and buyer.
- Order detail: ship to, order number, quantity, status and the ship by time.
- A glance with your three numbers, so you do not even have to open the app.

HOW TO CONNECT
1. In Crossly on the web, open Settings, then API & developers, then Personal Access Tokens.
2. Create a token with the read scopes analytics:read, orders:read, inbox:read and listings:read.
3. Open this app's settings in the Connect IQ Store app or Garmin Connect and paste the token.
4. Open Crossly on your watch.

GOOD TO KNOW
- You need a Crossly account (free plan available at crossly.net).
- The app needs your phone: it loads data through the Garmin Connect app over Bluetooth.
- It is read-only. It never changes your listings, orders or messages.
- Your token stays in the app settings and is sent only to crossly.net.
- Prices show with a $ by default. You can change the currency symbol in the app settings.

Questions or ideas: crossly.net/docs
```

**What's new (1.0.0)**

```
First release: Today, orders to ship, order details and a glance.
```

**Category**: the closest business or productivity category the form offers (the app is not a fitness app).

**Keywords / tags** (if the form has them): reselling, ecommerce, orders, sales, eBay, Poshmark, Mercari, Etsy, shop.

## What reviewers and users will see

- **Permissions.** The store shows what the app asks for. "Communications" lets it send web requests through the
  phone. "Background" lets it refresh the glance numbers about every 30 minutes. It uses nothing else: no sensors,
  no position, no user profile, no fitness data.
- **Requires a phone connection.** Every number comes from the Crossly api through Garmin Connect on the paired
  phone. Without the phone nearby the app shows the last numbers on the glance and "No phone connection" in the app.
  The description says so, as the review guidelines ask for dependencies to be disclosed.
- **Requires an account.** The app is useless without a Crossly account and a token. The description says so in the
  first lines. Give the reviewer a way to test: put a **demo token** for a sandbox Crossly account in the review
  notes, or the app will only ever show Not connected to them.
- **Payment.** Mark the app as free with no in-app payment. A Crossly subscription is not bought through the watch.
- **Trademarks.** The listing names marketplaces (eBay, Poshmark and others) only to describe what Crossly connects
  to. Do not use their logos in the hero image or screenshots.

## Before the first submission

- [ ] Developer account created under a Crossly-owned Garmin login
- [ ] Developer key generated, backed up, added as `GARMIN_DEVELOPER_KEY`
- [ ] TESTING.md hand checklist done on a real watch (or a store beta)
- [ ] README status note updated, CHANGELOG date set
- [ ] Hero image made (1440 x 720)
- [ ] Screenshots made from the demo build
- [ ] Privacy policy covers the watch app
- [ ] Demo token for the reviewer ready
- [ ] Tag pushed, `.iq` downloaded from the GitHub release, uploaded, listing filled in, submitted
