# NexoraApp

[![CI](https://github.com/palepujanakiram/nexora-app/actions/workflows/ci.yml/badge.svg)](https://github.com/palepujanakiram/nexora-app/actions/workflows/ci.yml)

Flutter app (iOS, Android, web) that turns option signals like

```
BUY SENSEX 29 OCT 73100 PUT AT 400-420 WITH SL OF 300 TGT1 540, TGT2 600
```

into orders on any number of **Zerodha (Kite Connect)**, **Upstox** and **Groww** accounts.

<p align="center">
  <img src="docs/screenshots/signal.jpg" width="200" alt="Signal screen">
  <img src="docs/screenshots/results.jpg" width="200" alt="Execution results">
  <img src="docs/screenshots/accounts.jpg" width="200" alt="Accounts screen">
  <img src="docs/screenshots/settings.jpg" width="200" alt="Settings screen">
</p>

## Features

- **Live signals feed:** read-only NIFTY/SENSEX trade signals from Nexora's EMA Pivot rule, polled once a minute, shown as a tool reading rather than advice.
- **Many accounts, three brokers:** add any number of API keys per broker and pick which accounts each signal runs on.
- **Signal parsing:** paste a signal in plain text; the app shows exactly what it understood before anything is sent.
- **Paper mode by default:** new accounts simulate orders. When logged in, paper trades still look up the real contract and lot size.
- **Live orders with a confirmation:** a LIMIT entry and, for Zerodha and Upstox, a stop loss and target managed by the broker (GTT).
- **Activity log** of every execution, with order IDs or errors.
- **Server mode:** the app works through your own [nexora-backend](https://github.com/palepujanakiram/nexora-backend), so every device shares the same accounts and orders go out from one static IP. Every order carries an idempotency key, so a retry is never placed twice.
- **Secure key storage** (Keychain on iOS, Keystore-encrypted on Android).
- **Settings:** signed-in mobile number, server IP and sign out, theme colour, entry price within the range, exit orders and target choice.

## Supported brokers

| | Zerodha (Kite Connect) | Upstox | Groww |
|---|---|---|---|
| **Daily login** | Kite login page in Safari's in-app view; the server finishes the login and the app notices | Upstox login page in Safari's in-app view; the server finishes the login and the app notices | Approve the key on Groww's API keys page → **Generate session** (or a TOTP code) |
| **Session expires** | 06:00 IST | 03:30 IST | 06:00 IST |
| **Contract lookup** | Kite instrument list (NFO/BFO) | Option-contract API (indices only) | Groww's public instrument list (NSE/BSE F&O) |
| **Entry order** | LIMIT (`/orders/regular`) | LIMIT (HFT `/v3/order/place`); with exits on, the entry is a leg of the GTT | LIMIT (`/v1/order/create`) |
| **Stop loss + target** | Two-leg GTT (OCO) | One GTT `MULTIPLE` order (entry + target + SL) | Not placed: add an OCO in the Groww app after the entry fills |
| **API plan** | Paid **Connect** plan (needs market data) | Upstox developer app (see the guide) | Trading APIs subscription |
| **Step-by-step guide** | [Zerodha guide](docs/zerodha-guide.md) | [Upstox guide](docs/upstox-guide.md) | [Groww guide](docs/groww-guide.md) |

Products map to NRML (carry forward) or MIS (intraday) on Zerodha and Groww, and to D or I on Upstox.

## How it works

The app has five tabs: **Signals**, **Signal**, **Accounts**, **Activity** and **Settings**. Screenshots are from the web build with demo accounts in paper mode.

### 0. Signals (the first tab): live NIFTY/SENSEX feed

Read-only trade signals from Nexora's EMA Pivot (EP) and Elliott Wave (EW) rules — the same engine that sends the Telegram alerts, shown as a tool reading, not investment advice. Each card shows a trade's side (BUY CE/PE), entry, stop loss (and how many times it has trailed), named targets with hit flags, its status and running points/R once it has moved. The feed polls once a minute (the API caches for 60 seconds, so anything faster gains nothing) and can be pulled to refresh.

The vendor's API key must stay server-side, so the Feed tab calls nexora-backend's `GET /signals/feed` — the same authenticated server every other screen already uses — instead of the vendor's API directly. The app sends no key of its own; the server adds it from its own `EPS_API_KEY` setting. Only the measured-profitable rows the vendor's own testing recommends are returned: both symbols, the 15m/30m/1H timeframes (never 3m/5m) and no option premium signals. Since this goes through the signed-in server, the Feed tab only has data once you're signed in — same as every other tab.

### 1. Add your broker accounts

| | |
|---|---|
| <img src="docs/screenshots/add-account.jpg" width="260" alt="Add account form"> | **Accounts → Add account.** Pick the stock broker with the radio buttons (Zerodha, Upstox or Groww); the fields change to match it (Upstox also needs the redirect URI from your Upstox app).<br><br>For each account set the **lots per signal**, the **product** (carry forward or intraday) and **Paper mode**. Paper mode is on by default: the app simulates the orders and sends nothing to the broker.<br><br>Below the form, **How to get your … API keys** lists the steps and links to the broker's developer site and docs. |
| <img src="docs/screenshots/accounts.jpg" width="260" alt="Accounts list"> | Accounts are grouped by broker, and you can add as many keys per broker as you need. Each card shows the masked key, lots, product, **PAPER** / **LIVE** and whether today's session is active.<br><br>**Use by default** decides whether the account is ticked on the Signal screen.<br><br>**Login** (daily):<ul><li>**Zerodha / Upstox:** **Log in** opens the broker's login page in Safari's in-app view (a Chrome tab on Android, a new tab on the web). The broker sends you on to the server, which finishes the login and shows **Account linked**; the app notices by itself and closes the dialog. The broker app's redirect URL must be the server's `/broker-callback/zerodha` or `/broker-callback/upstox`.</li><li>**Web, or as a fallback:** **Open in browser** / **Open login page**, sign in, then paste back the URL you land on.</li><li>**Groww:** **Open API keys page**, approve today's access, then tap **Generate session** (or enter a TOTP code first).</li><li>Any broker: paste an access token and tap **It is an access token**.</li></ul> |

### 2. Paste a signal and execute it

| | |
|---|---|
| <img src="docs/screenshots/signal.jpg" width="260" alt="Parsed signal"> | **Signal tab.** Paste the signal and tap **Parse signal**. The card shows what was understood: side, contract (`SENSEX 29 OCT 2026 73100 PE`), exchange (BFO for SENSEX/BANKEX/SENSEX50, otherwise NFO), entry range, the limit price that will be used, stop loss, targets and the exit orders. Warnings (e.g. a stop loss on the wrong side of the entry) are shown on the card.<br><br>Tick the accounts to use and tap **BUY on N account(s)**. The app asks **Run paper trade?** or, if any ticked account is live, **Place LIVE orders?** with the number of accounts that will send real orders. |
| <img src="docs/screenshots/results.jpg" width="260" alt="Execution results"> | The orders go to all selected accounts in parallel. For each account the app:<ul><li>looks up the exact option contract and lot size from the broker (when logged in),</li><li>places a LIMIT entry for `lots × lot size` at the chosen end of the entry range,</li><li>optionally places the stop loss and target on the broker's side (see [Supported brokers](#supported-brokers)).</li></ul>Results show the order IDs, or the error, per account. Paper trades show `PAPER-…` IDs. A live account must be logged in today; a paper account works logged out too (it then skips the contract lookup). |

### 3. Review activity

| | |
|---|---|
| <img src="docs/screenshots/activity.jpg" width="260" alt="Activity log"> | **Activity tab.** Every execution is kept with the time, the original signal, the contract, and the order IDs or error (the last 200, stored on the device). **Clear** empties it. |

### 4. Settings

| | |
|---|---|
| <img src="docs/screenshots/settings.jpg" width="260" alt="Settings"> | <ul><li>**Server**: the signed-in mobile number, the server's IP and **Sign out** (see [Server mode](#server-mode-one-static-ip-for-every-device)).</li><li>**Theme colour**: eleven colours, saved on the device.</li><li>**Limit price within the entry range**: low end, middle or high end (for `AT 400-420`: 400, 410 or 420).</li><li>**Exit orders**: entry only, or entry + stop loss & target (GTT). Groww always places the entry only.</li><li>**Target used for the GTT exit**: TGT1–TGT3; falls back to the last target if the signal has fewer.</li></ul> |

## Signal format

```
<BUY|SELL> <SYMBOL> <DD> <MON> [YYYY] <STRIKE> <CE|PE|CALL|PUT> <entry> [SL <price>] [TGT <price>, <price>, …]
```

| Part | Accepted forms | Examples |
|---|---|---|
| Side and symbol | `BUY` / `SELL`, then the underlying | `BUY NIFTY`, `SELL BANKNIFTY` |
| Expiry | Day and month name, optional year. Without a year, the next occurrence (today included) is used. | `29 OCT`, `30-OCT-2026`, `3RD NOV` |
| Strike and type | Number, then `CE`/`CALL` or `PE`/`PUT` | `24500 CE`, `73100 PUT` |
| Entry | A price or a range, optionally after `AT`, `@`, `ABOVE`, `NEAR`, `AROUND`, `BETWEEN`, `RANGE` or `CMP`; ranges use `-`, `TO`, `/` or `AND` | `AT 400-420`, `@ 120 TO 125`, `ABOVE 95` |
| Stop loss | `SL`, `STOP LOSS` or `STOPLOSS`, optionally followed by `OF`, `IS`, `AT`, `:` | `WITH SL OF 300`, `SL 160` |
| Targets | `TGT`, `TARGET(S)` or `TP`, numbered or as a list | `TGT1 540, TGT2 600`, `TARGET 90/70` |

Case and extra spaces don't matter. If the side, symbol, expiry, strike, type or entry can't be found, the app shows an error instead of a plan.

## How account keys are stored

API keys, secrets and access tokens are stored only through `flutter_secure_storage`, never in plain preferences:

- **iOS**: Keychain, readable only while the device is unlocked, not synced to iCloud and not restored to another device.
- **Android**: AES-GCM encrypted with a hardware-backed Android Keystore key. Auto Backup is turned off so the encrypted values are never restored onto a device that doesn't have the key.
- **Web**: encrypted with WebCrypto, but the key lives in the same browser profile. Treat web as convenience only and prefer the mobile apps for live trading accounts.

Settings and the activity log are kept in `shared_preferences`.

In server mode the broker secrets and access tokens live on the server instead, encrypted at rest. The device keeps only its server sign-in token in secure storage, and the app sees just a masked API key. See [Server mode](#server-mode-one-static-ip-for-every-device).

## Server mode: one static IP for every device

Brokers accept API orders only from the static IP registered with them. With several phones, tablets or a browser, each device would need that IP. [nexora-backend](https://github.com/palepujanakiram/nexora-backend) solves this: the app talks to your server, and the server talks to the brokers from its one static IP.

The app requires a sign-in with your mobile number: it opens on the login screen and nothing else is available until you're signed in.

1. Deploy nexora-backend (its [Fly.io guide](https://github.com/palepujanakiram/nexora-backend/blob/main/docs/deploy-fly.md) takes about 15 minutes). The Mumbai region gives it a static egress IP.
2. Set up MSG91 for the SMS codes (see the backend's Fly guide). Open the app, enter your 10-digit mobile number and tap **Send code**, then type the 6-digit code from the SMS (on iPhone it's offered above the keyboard). Your number must already have a login on the server (`POST /admin/users`); the server doesn't say whether a number has one, so an unknown number simply gets no SMS.
3. Tap **Settings → Server → Show server IP** and register that IP with Zerodha, Upstox and Groww.
4. Add your accounts and log in to the brokers as usual. Each account is stored on the server and shared by all your devices. One broker login per day covers every device.

The login screen uses `https://nexora-backend-jp.fly.dev` unless you change it under **Server**. To build the app for a different default server:

```bash
flutter build web --dart-define=NEXORA_SERVER_URL=https://your-app.fly.dev
```

Each platform's build signs in as its own client on the server, which sets how long it stays signed in: iOS `cl_Gw8NtirNcIdxf5o3` (30 days), Android `cl_WMQcVwaZ9RvD-bzp` (30 days) and web `cl_4o_-efohcNv0XMiM` (7 days). The access token lasts 15 minutes and the app renews it with the refresh token by itself. For another server, pass its client id with `--dart-define=NEXORA_CLIENT_ID=cl_…`.

Once signed in:

- **Signal**, **Accounts** and **Activity** run on the server: it places the orders and keeps them for all devices. The app reloads accounts and activity when you switch tabs or come back to the app.
- **Signals (the Feed tab):** the server proxies Nexora's EMA Pivot signals API, adding the vendor's key from its own `EPS_API_KEY` setting — the app never holds that key.
- **Orders:** the server places a LIMIT entry on each ticked account (accounts with the same lots and product go in one order) and reports each account's result: open, filled, rejected with the broker's reason, or *not confirmed yet* while it checks with the broker. It places the entry only: set the stop loss and target in the broker's app. Its risk checks (market hours, daily order cap, order value, kill switch) can refuse an order before it reaches any broker.
- **Accounts:** the server keeps the broker, name, keys and paper/live mode. Lots, product, **Use by default** and the Upstox redirect URI are kept on each device. To change an account's name or keys, delete it and add it again. Accounts at brokers this app doesn't support yet (Angel One) aren't shown.
- **Activity** lists the server's orders, one line per account. **Clear** hides the older ones on this device; the server keeps every order.
- The web build works if the server's `CORS_ORIGINS` lists its address.
- **Sign out** returns to the login screen. Nothing on the server is deleted. When a session expires (after `SESSION_DAYS`) or the session is ended on the server, the app goes back to the login screen and says so.
- **Wrong code:** you get 5 tries per code. **Resend code** works after 30 seconds, and **Change number** goes back to fix a typo.

## Getting started

Requires **Flutter 3.44** (Dart 3.12) or later; CI uses Flutter 3.44.3.

```bash
flutter pub get
flutter run                   # pick a connected device, simulator or Chrome
```

Builds:

```bash
flutter build apk             # Android (applicationId com.janakiram.nexora_app)
flutter build ios             # iOS (bundle ID com.srisarani.nexora, team WR859F2ZHY; needs Xcode and signing)
flutter build web             # web, served from build/web (add its address to the server's CORS_ORIGINS)
```

**Web on Fly.io:** every push to `main` builds the Flutter web release and deploys it to `https://nexora-web-jp.fly.dev` (after a one-time setup). See [docs/deploy-web-fly.md](docs/deploy-web-fly.md) — create the Fly app, add the `FLY_API_TOKEN` GitHub secret, and put the web origin in the backend's `CORS_ORIGINS`.

**TestFlight:** `cd ios && bundle exec fastlane beta` runs the checks, builds, signs and uploads the iOS app. One-time setup (App Store Connect app record and API key) is in [docs/testflight.md](docs/testflight.md). Pushing to `main` can also build and upload automatically via Xcode Cloud — see [docs/xcode-cloud.md](docs/xcode-cloud.md) for the one-time workflow setup in Xcode.

Every build talks to the brokers through nexora-backend, so the web build doesn't need a CORS proxy. The Cloudflare Worker in [proxy/cloudflare-worker](proxy/cloudflare-worker/README.md) is from before sign-in was required. The app no longer offers it.

## Testing with the real broker APIs

Step-by-step guides for each broker, written for non-programmers and with screenshots:

- **[Zerodha (Kite Connect) guide](docs/zerodha-guide.md)**
- **[Upstox guide](docs/upstox-guide.md)**
- **[Groww guide](docs/groww-guide.md)**

Each guide goes through the same six parts:

| Part | What you do | Sends real orders? |
|---|---|---|
| 1. Get ready | F&O enabled on your broker account, NexoraApp on your phone | No |
| 2. Create the broker's API app or key | Get an API key and secret from the broker's developer site | No |
| 3. Add the account in NexoraApp | Enter the key and secret; **Paper mode** stays on | No |
| 4. Log in (every trading day) | Zerodha/Upstox: **Login → Log in**, sign in on the broker's page (Safari's in-app view); NexoraApp picks up the login by itself. Groww: approve the key on its API keys page, then **Generate session**. | No |
| 5. Paper trade | Run a signal for a real contract: the app looks up the real contract and lot size but places nothing | No |
| 6. Live trade | Register a static IP, turn **Paper mode** off, confirm **Place LIVE orders?**, then check the order in the broker's app | **Yes** |

Key points before going live:

- **A static IP is required for API orders** under SEBI's rules (Zerodha has enforced it since 1 April 2025, Upstox since 1 April 2026, and Groww asks for one on its API keys page). Use [server mode](#server-mode-one-static-ip-for-every-device) so every device shares the server's IP, or get one from your broadband provider or a VPN with a dedicated IP. Register it on the broker's developer site.
- **Zerodha:** choose the paid **Connect** plan (₹500/month). The free Personal plan has no market data, which the app needs to find contracts.
- **Upstox:** only index options are supported for now (NIFTY, BANKNIFTY, FINNIFTY, MIDCPNIFTY, SENSEX, BANKEX).
- **Groww:** needs a Trading APIs subscription. NexoraApp places the entry only; add the stop loss and target in the Groww app after it fills.
- The live order code follows each broker's published documentation but hasn't yet been run against a real account. Start with 1 lot, and cancel or exit trades in the broker's own app; NexoraApp only places orders.

## Project structure (Clean Architecture)

```
lib/
  main.dart                 init dependencies, runApp
  app.dart                  MaterialApp; rebuilds theme from the saved theme colour
  common/                   code shared by every screen
    di/injector.dart        get_it wiring: data sources → repositories → use cases
    domain/                 pure Dart, no Flutter or HTTP
      entities/             TradeSignal, BrokerAccount, AppSettings, TradePlan, ExecutionResult, ProxyHealth, EpsFeed
      repositories/         abstract interfaces (accounts, settings, activity, broker, proxy, EPS signals)
      services/             SignalParser, TradePricing
      usecases/             shared use cases (watch accounts, watch settings)
    data/
      models/               JSON mappers for entities
      datasources/local/    secure storage (keys/tokens), shared preferences
      datasources/remote/   Zerodha (Kite Connect), Upstox and Groww APIs, shared HTTP helpers
      repositories/         repository implementations, and repositories/server/ for the signed-in nexora-backend ones (accounts, activity, broker, signal execution, EPS signals)
    presentation/           shared widgets and theme
    error/  utils/
  screens/<screen>/         feed, signal, accounts, account_edit, activity, settings, home
    view/                   widgets only; reads state from the view model
    viewmodel/              ChangeNotifier; calls use cases, exposes state
    model/                  the screen's UI state / form model
    usecase/                operations this screen performs
```

Dependencies point inward: views → view models → use cases → repository interfaces ← data layer.

Rest of the repository:

```
test/                       tests mirroring lib/ (fakes in test/fakes.dart)
tool/coverage.dart          runs the tests with the 95% coverage gate
proxy/cloudflare-worker/    CORS proxy for the web build (Cloudflare Worker + tests)
docs/                       broker guides and screenshots
.github/workflows/ci.yml    CI: analyze, Flutter and worker coverage gates, qlty upload
.qlty/qlty.toml             qlty code-quality configuration
CLAUDE.md                   project conventions, including the mandatory test coverage rule
```

## Tests and coverage

Every change needs tests, and line coverage of `lib/` must stay at or above **95%** (see [CLAUDE.md](CLAUDE.md)); the Cloudflare Worker (`proxy/cloudflare-worker`) keeps its own 95%+ coverage the same way. Run `dart run tool/coverage.dart` and `npm run coverage` (in `proxy/cloudflare-worker`) to check both.

```bash
flutter analyze                                  # must report no issues
dart run tool/coverage.dart                      # all tests + 95% gate; lists files below 95%
cd proxy/cloudflare-worker && npm run coverage   # worker tests + 95% gate
```

`tool/coverage.dart` counts every file under `lib/`, including files no test imports, so untested code can't hide. Broker APIs are tested against mocked HTTP responses; tests never call real brokers. The [CI workflow](.github/workflows/ci.yml) runs all three checks on every pull request and push to `main`, and uploads the Flutter coverage to qlty.

## Notes and limits

- **Verify with paper mode and one lot first.** The broker API calls follow the published docs but haven't been run against live accounts.
- **NexoraApp only places orders.** Cancel orders, change GTTs and exit positions in the broker's own app.
- **Upstox** contract lookup currently covers indices only (NIFTY, BANKNIFTY, FINNIFTY, MIDCPNIFTY, SENSEX, BANKEX).
- **Groww**: entry orders only (no stop loss/target), and login needs the API key approved on Groww's API keys page each day.
- The Kite GTT stop-loss leg uses a limit price 5% past the trigger so it still fills on a fast move.
- **Regulation:** SEBI's retail algo-trading framework applies to API orders (static IP whitelisting, order-rate limits, broker registration of algos). Check what your brokers require before running this live.
