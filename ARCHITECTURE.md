# Srisarani Stocks application architecture

The Stitch screens in [DESIGN.md](DESIGN.md) sit on the app that already ships: a Flutter client (iOS, Android, web) in clean architecture, signed in to [nexora-backend](https://github.com/palepujanakiram/nexora-backend). Widgets never call HTTP. A screen’s view model calls use cases, and use cases call repository interfaces. `lib/common/di/injector.dart` (`sl`) wires data sources to repositories to use cases.

```
view  →  view model (ChangeNotifier)  →  use case  →  repository interface
                                                      ↑
                               data source (HTTP, secure storage, preferences)
```

Domain code in `lib/common/domain/` is pure Dart: no Flutter, HTTP, or storage imports. Each screen lives in `lib/screens/<screen>/` with `view/`, `viewmodel/`, `model/`, and `usecase/`.

## Shared components

Visual tokens live in [DESIGN.md](DESIGN.md). Widgets that more than one screen uses live in `lib/common/presentation/` and take data in. They do not read `sl` or call use cases.

| Component | Location | Used by |
|---|---|---|
| `AppTheme` | `presentation/theme/app_theme.dart` | `NexoraApp`. Light and dark `ThemeData`. Seed today is the saved theme colour; the Srisarani palette (navy `#0E2A47`, accent `#335CFF`, canvas `#F5F7FA`) is the target. |
| Auth chrome | `presentation/auth/auth_widgets.dart`, `code_boxes.dart`, `login_style.dart` | Login and sign-up. `CodeBoxes` is the six-digit OTP control (48px, radius 12). |
| `InfoBanner` | `presentation/widgets/info_banner.dart` | Sync and form errors. |
| `AccountBadges` | `presentation/widgets/account_badges.dart` | Paper / live and session state on a broker account. |
| `ExecutionResultCard` | `presentation/widgets/execution_result_card.dart` | Order result after a recommendation is acted on. |

New shared widgets, added only when a second screen needs them, follow the same folder:

| Widget | Spec in DESIGN.md | Notes |
|---|---|---|
| `PrimaryButton`, `SecondaryButton`, `IconButton` | Buttons | 52px tall, radius 14, accent focus ring. Disabled primary uses the muted fill. |
| `AppTextField`, `PhoneField`, `SearchField` | Input fields | Label, 52px control, helper caption. Phone field shows the `+91` prefix. |
| `RecommendationCard` | Cards | Instrument, exchange chip, Buy/Sell/Hold badge, price, entry, target, potential, timestamp. |
| `StatusBadge`, `FilterChip` | Badges and chips | Buy / Sell / Hold tints. Selected chip is navy on white. |
| `BrokerAccountCard` | Broker account card | Masked client id, margin, Sync funds, Manage. |
| `DisclosureRow` | List row | Leading icon, label, value, `chevron_right`. |
| `RiskNote` | Voice | “Illustrative sample data. Investments are subject to market risks. Not investment advice.” |
| `AppBottomNav` / `AppNavRail` | Navigation | Recommendations, Brokers, Profile. Bottom bar on a narrow width, left rail from tablet width up. |

Screen-only widgets stay under that screen’s `view/widgets/`.

## Navigation

`NexoraApp` (`lib/app.dart`) owns the only `MaterialApp`. There is no route table. The signed-in shell and the auth flow are two trees, chosen by `activeSession`.

```
activeSession == null
  LoginView
    → OtpView            (code already requested)
    → SignUpView         (number is not registered)
        → OtpView        (sign-up code requested)
else
  HomeView               IndexedStack, one view model per tab
    Recommendations      FeedView
    Brokers              AccountsView
      → AccountEditView  pushed
      → broker login     in-app browser, then back
    Profile              SettingsView
      → ActivityView     pushed
      → SignalView       pushed, when acting on a pasted signal
```

`HomeView` keeps every tab alive in an `IndexedStack`, so a tab’s form survives a switch. `dataGeneration` is the stack’s key: when sign-in swaps repositories, the stack rebuilds and each tab creates its view model again.

The Stitch canvas has three signed-in roots. They map onto the screens that already exist:

| Stitch root | Screen | What stays one level down |
|---|---|---|
| Recommendations | `screens/feed` | A recommendation opens `screens/signal` to parse and place the order. The feed itself stays read-only. |
| Brokers | `screens/accounts` | Add or edit is `screens/account_edit`, pushed. Zerodha and Upstox login stays an in-app browser. Groww stays “approve the key, then generate a session”. |
| Profile | `screens/settings` | Sign out, server, theme, order defaults. Activity (`screens/activity`) is a disclosure row, not a fourth tab. |

`HomeTab` (`screens/home/model/home_tab.dart`) is the enum those three destinations come from. Adding a tab means a new enum value and a page in `HomeView`, not a new navigator.

Auth is a stack on `LoginView`, pushed with `Navigator`, and popped back to the phone step with “Change” or “Back”. A successful verify does not pop. `SignInUseCase` or `SignUpUseCase` stores the session, `activeSession` updates, and `NexoraApp` replaces the tree with `HomeView`.

Stitch draws OTP before the profile form. The server does not. `POST /auth/signup/request` requires the name, email, and the three confirmations, and only then texts the code. The app therefore uses this order:

1. **Welcome.** `POST /auth/otp/request` with the mobile number.
2. **Known number.** OTP, then `POST /auth/otp/verify`.
3. **`not_registered`.** Sign-up profile (`SignUpDetails`: full name, email, terms, risk, data use). `POST /auth/signup/request`, then OTP, then `POST /auth/signup/verify`.

`already_registered` on verify sends the user back to sign-in. The code is not consumed. Web and tablet auth screens are the same stack in a split pane (brand rail plus form). They are not separate routes.

## API integration

The app talks to two kinds of backend. Only the data layer knows the URLs.

**nexora-backend** is the only host the UI session uses. `ServerRepositoryImpl` holds the session and builds `NexoraServerApi` with the access token. The access token lasts 15 minutes. A 401 renews it with `POST /auth/refresh` and the refresh token. If the refresh fails, the session ends and `activeSession` becomes null.

| Concern | Call | Repository |
|---|---|---|
| Request sign-in code | `POST /auth/otp/request` | `ServerRepository` |
| Verify sign-in code | `POST /auth/otp/verify` | `ServerRepository` |
| Request sign-up code | `POST /auth/signup/request` | `ServerRepository` |
| Verify sign-up code | `POST /auth/signup/verify` | `ServerRepository` |
| Refresh and logout | `POST /auth/refresh`, `POST /auth/logout` | `ServerRepository` |
| Recommendations feed | `GET /signals/feed` | `EpsSignalsRepository` |
| Parse a signal | `POST /signals/parse` | `SignalExecutionRepository` |
| Place orders | `POST /orders` | `SignalExecutionRepository` |
| Broker accounts | `GET/POST/DELETE /broker-accounts` | `AccountRepository` |
| Broker login | `GET …/relink`, `POST …/link` | `BrokerRepository` |
| Activity | `GET /orders` | `ActivityRepository` |
| Egress IP | `GET /server/ip` | `ServerRepository` |

The feed’s vendor key stays on the server (`EPS_API_KEY`). The app never sends it.

**Broker APIs** (Zerodha Kite Connect, Upstox, Groww) are called by the server while signed in, from the server’s static IP. `ServerBrokerRepository` and `ServerSignalExecutionRepository` are the app’s view of that. Device-local `BrokerRepositoryImpl` exists only while `activeSession` is null, and the signed-out tree never reaches it. New accounts default to paper mode. Tests use `package:http/testing.dart` `MockClient` and never call a broker or the network.

`injector.dart` swaps the five data repositories when the session changes (`Account`, `Activity`, `Broker`, `SignalExecution`, `EpsSignals`) and bumps `dataGeneration`. Use cases registered as factories read `sl` at call time, so they see the repositories for the current session.

## Authentication

Two logins are independent.

**App login** is the mobile number plus a 6-digit SMS code, through MSG91 on the server. The device stores only the server session (access token, refresh token, phone, base URL) in `flutter_secure_storage`. It is never written to shared preferences or logs. Client ids set the session length: iOS and Android 30 days, web 7 days. The default host is `https://nexora-backend-jp.fly.dev`, overridable with `NEXORA_SERVER_URL`.

`LoginViewModel` and `SignUpViewModel` own the steps. Their state (`LoginState`, `SignUpState`) is immutable: `sent` (the code was requested), `resendIn`, `busy`, `error`. Resend waits out `resendIn`. Five wrong attempts invalidate a code. “Change” clears `sent` and returns to the phone or profile step.

`GetSignInNoticeUseCase` surfaces `ServerRepository.endedReason` when the server, not the user, ended the session.

**Broker login** happens per account, after app login, on the Brokers screen. Zerodha and Upstox open the broker’s page. The broker redirects to the server (`/broker-callback/zerodha` or `/broker-callback/upstox`), and the app polls until the account is linked. Groww uses an approved API key and a generated session or TOTP. The app does not collect or store a broker password, PIN, or OTP. Broker secrets and access tokens live on the server, encrypted. The UI shows a masked key.

Sign out (`SignOutUseCase`) calls `POST /auth/logout`, deletes the local session, and `switchDataSource(null)` returns the app to `LoginView`. Broker accounts on the server are left in place.

## State management

| State | Owner | How the UI reads it |
|---|---|---|
| Theme and order defaults | `SettingsRepository` stream | `WatchSettingsUseCase` in `NexoraApp` and `SettingsViewModel` |
| App session | `activeSession` `ValueNotifier` | `NexoraApp` chooses Login or Home |
| Which repositories are live | `dataGeneration` `ValueNotifier` | `HomeView` rebuilds the tab stack |
| Accounts | `AccountRepository` stream | `WatchAccountsUseCase` in the accounts view model |
| Activity | `ActivityRepository` | `WatchActivityUseCase` |
| Feed | `FeedViewModel` after `LoadSignalsFeedUseCase` | `FeedState` on the view model |
| One screen’s form | That screen’s `ChangeNotifier` | `ChangeNotifierProvider` created by the view, disposed with it |

View models are not in `get_it`. The view constructs one with the use cases it pulls from `sl`. A view model exposes a small immutable state object and methods that set `busy`, call one use case, then `notifyListeners()` with the result or the error message. It does not import Flutter widgets, HTTP, or storage.

`HomeViewModel` holds the selected `HomeTab` and the last sync error. Switching to Brokers or Activity calls `SyncFromServerUseCase`, which refreshes accounts and activity. `AppLifecycleListener.onResume` does the same, so a second device’s orders show up on return.

Rules that stay in the domain, not the widgets: `SignalParser` and `TradePricing` decide what a signal means and which limit price is used. `account_rules` decides paper versus live. The signal screen asks for confirmation before any live order. Paper mode stays the default for a new account.
