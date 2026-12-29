# Testing Crossly for Garmin

Five ways to test, from the fastest to the most real. The first three need no watch and no Garmin account.

| Way | What it proves | Needs |
| --- | --- | --- |
| 1. Unit tests | Parsing, formatting, status mapping, merge and sort, retry rules, settings and cache | Docker, or the SDK |
| 2. Simulator | The screens, on any watch model, with a real or a demo account | The SDK (Garmin account), or CI screenshots |
| 3. CI | 1 and 2 on every push, plus a build for every supported watch | Nothing: it runs on GitHub |
| 4. Sideload | The app on a real watch | A watch, a USB cable |
| 5. Store beta | The real install and settings flow, privately | A Garmin developer account |

> **What has been tested so far:** 1, 2 and 3. In CI the simulator has drawn the glance, Today, Orders, Order detail
> (demo data) and Not connected on four watches, checked by screenshot. Nothing has run on a real watch, no request
> has been made with a real token, and the background refresh has only been compiled. The list at the end says
> what to check by hand.

## 1. Unit tests

The pure logic lives in modules with no screen code, and is covered by 55 `Toybox.Test` tests in `tests/`:

| File | Covers |
| --- | --- |
| `TxtTests.mc` | trimming, token and API address clean-up, joining |
| `JsonTests.mc` | lenient reading of numbers, strings, booleans, objects and arrays |
| `ApiTests.mc` | every HTTP status and every `Communications` error code maps to the right failure |
| `TodayTests.mc` | revenue, to-ship count, unread count, a missing scope, a rejected token, no phone |
| `FmtTests.mc` | money, thousands, counts, marketplace names, ages, clock, ISO 8601 times |
| `OrdersTests.mc` | order rows, buyer precedence, merge without duplicates, newest first, the cap, the "too large" retry plan |
| `SettingsTests.mc` | the token and settings through the simulator's real `Application.Properties` and `Application.Storage` |

A test is a function marked `(:test)` that takes a `Test.Logger` and returns `true` to pass. Tests are compiled in
only with `monkeyc --unit-test` (`-t`), and run inside the simulator with `monkeydo ... -t`.

### With Docker (no Garmin account)

```bash
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

This is exactly what CI runs: see section 3. To run the tests on one watch only:

```bash
docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app \
  -e TEST_DEVICES="fr965" -e BUILD_DEVICES="fr965" \
  ghcr.io/matco/connectiq-tester:v2.11.0 scripts/ci.sh
```

### With the SDK installed

```bash
# once: a developer key (keep it out of git)
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt

# build with the tests, start the simulator, run them
monkeyc -f monkey.test.jungle -d fenix7 -o bin/test-fenix7.prg -y developer_key.der -t -w -l 2
connectiq                                  # starts the simulator ("simulator" on Linux)
monkeydo bin/test-fenix7.prg fenix7 -t     # all tests
monkeydo bin/test-fenix7.prg fenix7 -t fmtMoneyWithCents   # one test
```

The run ends with a table and a line like `PASSED (passed=55, failed=0, errors=0)`. `monkeydo` does not return a
useful exit code for test runs, so scripts must read that line.

In VS Code with the Monkey C extension: **Run → Run Tests** does the same.

## 2. Simulator

Install the SDK with Garmin's SDK Manager (it needs a free Garmin account to download the device files), then:

```bash
monkeyc -f monkey.jungle -d venu3 -o bin/crossly-venu3.prg -y developer_key.der -w -l 2
connectiq
monkeydo bin/crossly-venu3.prg venu3
```

Useful simulator menus (names can differ a little between SDK versions):

- **File → Edit Persistent Storage → Edit Application.Properties data**: paste a token into `token`. This is the
  simulator's version of the settings screen in the phone app, and it calls `onSettingsChanged` like the phone does.
- **Settings → Connection Type**: Bluetooth on or off. Off gives the "No phone connection" state.
- **Settings → Use Device HTTPS Requirements**: leave it on, so a plain http address fails as it does on a watch.
- **Simulation → Background Events → Temporal Event**: runs the background refresh now.
- **Settings → Glance view** (or start the app from the glance carousel): shows the glance.
- **File → View Memory**: peak memory. Watch it while the order list loads.
- **File → Save Screenshot**: for the store listing.

The simulator sends web requests straight from your computer, so with a real token it shows real data. The
simulator does **not** enforce a watch's real response size limit (see `docs/DESIGN.md`), so a list that loads here
can still be too large on a watch.

### Demo build (no account needed)

`monkey.demo.jungle` compiles sample data in place of the network (`demo/DemoOn.mc`). Use it to look at the screens
and to take store screenshots. Never ship it.

```bash
monkeyc -f monkey.demo.jungle -d venu3 -o bin/crossly-demo-venu3.prg -y developer_key.der -w -l 2
monkeydo bin/crossly-demo-venu3.prg venu3
```

### Simulating responses

There is no way to stub `Communications.makeWebRequest` inside the simulator. Three options:

1. **Unit tests**: every response handler takes the response code and the parsed body as plain arguments
   (`TodayData.apply`, `OrderData.fromResponse`, `OrdersPlan.advance`), so tests feed them fixtures, including
   `-402`, `-403`, `401` and `403`.
2. **A local mock server**: set the `apiBase` property to `http://localhost:3001/api`, turn off **Use Device HTTPS
   Requirements**, and serve fixture JSON for the five paths. Good for error bodies and odd shapes.
3. **A real token** against production: read-only, so it is safe.

## 3. CI (GitHub Actions)

`.github/workflows/ci.yml` runs on every push and pull request. It uses the community image
[`ghcr.io/matco/connectiq-tester`](https://github.com/matco/connectiq-tester) (SDK 9.3.0, Garmin's device files and
fonts, the simulator), pinned by digest, so no Garmin login and no secrets are needed.

Job **Compile, unit tests, package** (`scripts/ci.sh`):

1. Regenerates the icons, jungle files and product list and fails if the committed ones are stale.
2. Generates a throwaway developer key (`openssl genrsa` 4096, PKCS#8 DER).
3. Checks every watch in `devices.json` against the SDK's device files: it must exist, give a watch app at least
   512 KB, have a 64 KB glance, and ask for the launcher icon size we ship.
4. Compiles the app with `monkeyc -w -l 2` for `fenix7` (round 260, 64 colors), `venu3` (round 454, AMOLED),
   `venusq2` (rectangle 320x360) and `fr255s` (round 218, the smallest screen and the least app memory).
   **Compiler errors fail the build, and so does every warning** not listed in `scripts/allowed-warnings.txt`
   (which is empty).
5. Compiles the demo variant.
6. Compiles the app with the tests (`-t`) and runs them in the headless simulator (Xvfb) on `fenix7`, `venu3` and
   `venusq2`. It fails unless the result line says `PASSED` and all 55 tests ran.
7. Builds the store package (`monkeyc -e -r`): one `.iq` holding a release build for each of the 73 watches.
8. Uploads the `.prg` files, the `.iq` and the logs as artifacts, and writes a summary with the device table.

Job **Run in the simulator, screenshots** (`scripts/screens.sh`): starts the demo build and the normal build
(no token) in the simulator on four watches, clicks from the glance into the app and through Orders and Order
detail and back, saves a screenshot after each step, and fails if the app crashed. The screenshots are an artifact of every run: open them to review a layout
change.

```bash
gh run list -R crossly-dev/crossly-garmin
gh run view <id> -R crossly-dev/crossly-garmin --log-failed
gh run download <id> -R crossly-dev/crossly-garmin        # builds, logs, screenshots
```

`.github/workflows/release.yml` runs on a `v*` tag: it builds the `.iq` signed with the `GARMIN_DEVELOPER_KEY`
secret and attaches it to a GitHub release. Without the secret it prints a warning and builds nothing.

## 4. On a watch (sideload)

1. Download `crossly-<model>.prg` from a CI run (or build it for your exact model with `-d <device id>`).
2. Connect the watch by USB. It mounts as a drive (on macOS use Android File Transfer or OpenMTP).
3. Copy the file to `GARMIN/APPS/` on the watch and unplug. The app appears in the app list.

**Settings do not work for a sideloaded app**: the phone apps only show settings for store installs. To give a
sideloaded build a token, set it in the simulator (section 2), then copy the simulator's settings file to the
watch: `%TEMP%\GARMIN\APPS\SETTINGS\<name>.SET` on Windows (`$TMPDIR/GARMIN/APPS/SETTINGS/` on macOS) into
`GARMIN/APPS/SETTINGS/` on the watch, with the same base name as the `.prg`. A store beta (next section) is easier.

A crash on a watch writes `GARMIN/APPS/LOGS/CIQ_LOG.YML`. To see `System.println` output, create an empty
`GARMIN/APPS/LOGS/<name>.TXT` with the same base name as the `.prg`. The app prints nothing by design (so the token
cannot leak into a log), so add prints locally when you need them.

## 5. Beta in the Connect IQ Store

The closest thing to the real experience, visible only to the developer account that uploaded it.

1. In `manifest.xml`, replace the app `id` with a new UUID (a beta is a separate app; never reuse the production id).
2. Build the package: `monkeyc -f monkey.jungle -e -r -o bin/crossly-beta.iq -y developer_key.der -w -l 2`.
3. Upload it at <https://apps.garmin.com/developer/upload> and tick **Beta App**.
4. Install it from the store on your own watch. Settings now work in the Connect IQ Store app and Garmin Connect.
5. Upload new builds as often as needed. For the public release, switch back to the production id.

## What to check by hand before a release

Nothing below has been done yet.

- [ ] First run with no token shows Not connected, on a round and on a rectangular watch.
- [ ] Pasting the token in the phone app while the watch app is open switches to Today without a restart.
- [ ] Today shows the same three numbers as the Crossly dashboard.
- [ ] A token without `inbox:read` shows `--` for unread and still shows the other two.
- [ ] Revoking the token returns the watch to Not connected at the next refresh, and a new token recovers.
- [ ] Orders loads with real data. Note the peak memory (simulator: File → View Memory) and whether any watch
      answers `-402` or `-403`. Try an account with 5 or more orders in each to-ship status.
- [ ] Order detail shows the right buyer, ship to and ship by time in the watch's time zone.
- [ ] Bluetooth off: "No phone connection". Phone in airplane mode: "Can't reach Crossly".
- [ ] The glance shows the numbers, and updates after a background refresh (wait 30 minutes, or trigger a
      temporal event in the simulator).
- [ ] A button watch (Forerunner 255) and a touch watch (Venu 3): every screen can be reached and left.
- [ ] Battery: a day with the background refresh on shows no unusual drain.
- [ ] The launcher icon looks right on a 64 color screen (fēnix 7) and on an AMOLED screen.
