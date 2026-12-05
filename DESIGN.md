---
name: Srisarni Stocks Design System
source: Stitch project Srisarani Stocks (projects/6898519179104954351)
asset: assets/canvas_node_node_6354612667944146419
description: Calm, trustworthy, data-dense Indian retail stock recommendations and brokerage-connection design system.
---

# Srisarni Stocks Design System

Extracted from the Stitch design system **Srisarni Stocks — Design System** and the 18 screens in that project. The project title is Srisarani Stocks. The wordmark inside the designs is Srisarni Stocks.

Srisarni Stocks is an Indian stock market recommendations and brokerage-connection application for retail investors and traders on iOS, Android, and web. The interface is corporate modern minimalism: calm, trustworthy, editorial, and data-dense.

- **Personality:** Premium fintech. Transparent and disciplined. No playful gimmicks, no heavy gradients, no glassmorphism, no third-party broker trademarks.
- **Logo lockup:** A rounded-square `brand-deep` tile with a white ascending three-bar chart mark, beside a stacked wordmark. "Srisarni" is Manrope Bold 24px at −0.5px tracking. "STOCKS" sits beneath it in Manrope Medium 11px at 2.5px tracking, in secondary grey.
- **Icons:** 24px Material Symbols Outlined, 1.75px stroke, rounded caps. Emojis are not icons.

## Colors

Light mode uses a high-contrast canvas (`#F5F7FA`), white cards (`#FFFFFF`), and deep navy (`#0E2A47`) for primary actions, headers, and key figures. Electric indigo (`#335CFF`) is the interactive accent for links, chart lines, focus rings, and selected states. `positive`, `negative`, and `warning` are reserved for market signals and order states. Every change also carries an arrow and a sign (`▲ +0.62%`, `▼ −1.14%`), so color is never the only indicator.

| Token | Light | Dark | Role |
|---|---|---|---|
| primary | `#0E2A47` | `#335CFF` | Primary actions and key figures. On-color is `#FFFFFF`. |
| brand-deep | `#071227` | `#071227` | Logo tile and dark canvas. |
| brand-mid | `#1B3F6B` | `#1B3F6B` | Primary button hover. |
| accent | `#335CFF` | `#335CFF` | Links, focus rings, chart lines. On-color is `#FFFFFF`. |
| surface | `#FFFFFF` | `#0E1B2E` | Cards and inputs. On-color `#0B1220` / `#F2F5F9`. |
| canvas | `#F5F7FA` | `#071227` | Page background. On-color `#0B1220` / `#F2F5F9`. |
| muted | `#EEF1F6` | `#16243A` | Disabled fills and quiet chips. On-color `#5B6675` / `#9AA6B8`. |
| border | `#E3E8EF` | `#1B2A41` | 1px outlines. |
| text-primary | `#0B1220` | `#F2F5F9` | Headings and prices. |
| text-secondary | `#5B6675` | `#9AA6B8` | Supporting copy. |
| text-tertiary | `#667085` | `#7C8798` | Placeholders and disabled labels. |
| positive | `#0B7D57` | `#0B7D57` | Gains and Buy. Tint `#E7F5F0`. |
| negative | `#C23D41` | `#C23D41` | Losses and Sell. Tint `#FDECEC`. |
| warning | `#A85C05` | `#A85C05` | Hold and caution. Tint `#FEF3E2`. |

Tailwind names on the screens prefix light tokens with `light-` and dark tokens with `dark-` (`bg-light-primary`, `text-light-text-secondary`). Semantic colors (`accent`, `positive`, `negative`, `warning` and their tints) are shared.

## Typography

**Manrope** (500, 600, 700) is used for headings, the wordmark, and prices. **Inter** (400, 500, 600) is used for body, labels, and captions. Prices, percentages, quantities, and timestamps use tabular lining figures (`font-variant-numeric: tabular-nums lining-nums`).

| Style | Family | Size | Weight | Line | Tracking |
|---|---|---|---|---|---|
| price-lg | Manrope | 32px | 700 | 38px | −0.5px |
| headline-lg | Manrope | 28px | 700 | 34px | −0.5px |
| price-md | Manrope | 26px | 700 | 32px | −0.25px |
| brand-wordmark | Manrope | 24px | 700 | 28px | −0.5px |
| headline-md | Manrope | 22px | 700 | 28px | −0.25px |
| price-sm | Manrope | 20px | 700 | 26px | 0 |
| headline-sm | Manrope | 18px | 600 | 24px | 0 |
| title-md | Manrope | 16px | 600 | 22px | 0 |
| label-lg | Inter | 15px | 500 | 20px | 0 |
| body-md | Inter | 14px | 400 | 20px | 0 |
| label-md | Inter | 13px | 500 | 18px | 0 |
| caption | Inter | 12px | 400 | 16px | 0 |
| caption-sm | Inter | 11px | 400 | 14px | 0 |
| brand-submark | Manrope | 11px | 500 | 14px | 2.5px |

Price styles also enable `tnum` and `lnum`.

## Spacing

The scale is a 4pt grid: 4, 8, 12, 16, 20, 24, 32.

| Token | Value | Use |
|---|---|---|
| xs | 4px | Tight stacks, badge vertical padding. |
| sm | 8px | Icon gaps, small padding. |
| card-gap | 12px | Space between stacked cards and inside a card. |
| card | 16px | Card padding, chip horizontal padding. |
| screen | 20px | Mobile screen side padding. |
| section | 24px | Space between sections. Button horizontal padding. |
| xl | 32px | Large section padding on web. |

Minimum touch target is 44×44px.

**Mobile (design target 390×844; drawn frames are 390×884).** One column. Screen padding 20px, card padding 16px, card gap 12px, section gap 24px. Sticky top bar 56px. Bottom navigation 72px plus the safe area, with three items: Recommendations, Brokers, Profile.

**Web (design target 1440×900; drawn frames are 1280×1024).** Three columns: a 240px left navigation rail, a fluid center column at max-width 720px, and a 320px right utility rail. Tablet frames (768×1024, recommendations 768×1750) use the same left-rail shell as web.

## Elevation and shape

Light surfaces use a 1px `border` plus one card shadow: `0 1px 2px rgba(11,18,32,0.06), 0 6px 20px rgba(11,18,32,0.06)`. Dark mode drops the shadow and keeps the 1px border. Backdrop blur is not used. A vertical gradient from 10% accent opacity to 0% is allowed only inside price-chart area fills.

| Radius token | Value | Use |
|---|---|---|
| sm | 8px | Small containers. |
| md | 12px | OTP digit boxes. |
| control | 14px | Buttons and text inputs. |
| lg | 16px | Cards. |
| sheet | 28px | Bottom sheet top corners. |
| full | 9999px | Badges, filter chips, icon buttons. |

## Motion

| Token | Duration | Easing |
|---|---|---|
| state-change | 100ms | ease-out |
| surface-enter | 250ms | cubic-bezier(0.2, 0, 0, 1) |
| surface-exit | 150ms | cubic-bezier(0.3, 0, 1, 1) |

Delay is 0ms. Nothing loops or bounces. Honor `prefers-reduced-motion`.

## Buttons

All buttons are at least 52px tall, radius `control` (14px), horizontal padding `section` (24px), and show a 2px accent focus ring. State changes use the 100ms color transition. Primary hover shifts from `light-primary` to `light-brand-mid`.

| Variant | Fill | Label | Border | Notes |
|---|---|---|---|---|
| Primary | `light-primary` | `light-on-primary` | none | Default submit: Continue, Verify & Continue, Create Account. |
| Primary disabled | `light-muted` | `light-text-tertiary` | none | `cursor: not-allowed`. |
| Secondary | `light-surface` | `light-primary` | 1px `light-border` | Hover fill `light-muted`. Optional leading icon, gap `sm`. |
| With icon | same as primary | `light-on-primary` | none | Label plus a trailing icon, gap `sm`. Example: "Trade via Upstox" + `arrow_forward`. |
| Icon | `light-surface` | `light-primary` | 1px `light-border` | 44×44 circle. Hover fill `light-muted`. Example: `notifications`. |

## Cards

The recommendation card is `bg-light-surface`, 1px `light-border`, radius `lg`, padding `card`, `shadow-card`, and a vertical gap of `card-gap`.

Contents, top to bottom:

1. Instrument name in `title-md` (Manrope 16/600) and symbol in `caption`.
2. Exchange chip (muted) and action badge (Buy, Sell, or Hold).
3. Price in a price style with tabular figures.
4. Entry, target, and potential (`▲` / `▼` plus a signed percent).
5. Meta chips (risk, horizon) and a timestamp in `caption`.

The same surface is reused for profile identity, broker connection, market overview, and activity summary. List rows inside a card are full-width, with a leading icon, label, optional value, and `chevron_right`.

## Input fields

| Variant | Height | Structure |
|---|---|---|
| Text / tel | 52px | Label (`label-md`) above the field, gap `xs`. Field is `light-surface`, 1px `light-border`, radius `control`. Focus: 2px accent ring and accent border. Tel prefix `+91` sits in a leading slot; the input is borderless, `body-md`, tabular figures. Helper text sits below in `caption` / `text-secondary`. |
| Search | 44px | Single row: `search` icon, gap `sm`, padding `card`, same border and focus ring. |
| OTP digit | 48px (`h-12`) | Six boxes, radius `md`, centered `headline-sm`, `inputmode=numeric`, `maxlength=1`. Filled box uses 1px `light-border`. The active box uses 2px `light-primary` and `light-primary` text. |

Placeholder color is `light-text-tertiary`. Input text is `light-text-primary`.

## Badges and chips

Badges are pills (`rounded-full`), horizontal padding `card-gap` (12px), vertical padding `xs` (4px).

| Badge | Fill | Text |
|---|---|---|
| Buy | `positive-tint` | `positive` |
| Sell | `negative-tint` | `negative` |
| Hold | `warning-tint` | `warning` |
| Status (exchange, risk) | `light-muted` | `light-text-secondary` |
| Dot | 8×8 `negative` or `positive` circle | none |

Filter chips are 36px tall, radius `full`, horizontal padding `card`.

| State | Fill | Text | Border |
|---|---|---|---|
| Selected | `light-primary` | `light-on-primary` | none |
| Rest | `light-surface` | `light-text-secondary` | 1px `light-border` |

Rest chips hover to `light-muted`. Both states use the accent focus ring.

## Icons

Family: [Material Symbols Outlined](https://fonts.google.com/icons), loaded with weight and fill axes (`wght,FILL@100..700,0..1`). Render at 24px, outline, rounded caps. The screens size the glyph with `width/height/line-height: 1em` and `vertical-align: middle`.

| Icon | Use |
|---|---|
| `trending_up` | Recommendations tab |
| `account_balance` | Brokers tab and connected-broker row |
| `person` / `person_outline` | Profile tab, edit profile |
| `notifications` | Header action and notification preferences |
| `chevron_right` | Disclosure rows |
| `arrow_back` | Auth back |
| `arrow_forward` | Primary action with a destination |
| `search` / `expand_more` | Search field and sort menu |
| `check_circle` | Brand promises and granted permissions |
| `verified` / `verified_user` | Verified phone and permission summary |
| `lock` | Password-never-stored note |
| `info` | Idea detail |
| `stars` | Research advisory mark |
| `schedule` | Coming soon |
| `keyboard_double_arrow_up` / `keyboard_double_arrow_down` | Upside and downside potential |
| `account_balance_wallet` | Margin card |
| `help` / `help_outline` | Idea help and support |
| `description` / `shield` | Terms and privacy |
| `logout` | Log out |
| `bookmark_border` | Watchlist (secondary button) |

`signal_cellular_alt`, `wifi`, and `battery_full` appear only in the mobile status-bar mock and are not product icons.

## Reusable components

| Component | Where it appears |
|---|---|
| Logo lockup | Auth rail, web header |
| Primary, secondary, and icon buttons | Auth submits, Sync funds, Manage, notifications |
| Tel, text, search, and OTP inputs | Login, sign-up, dashboard search, OTP |
| Buy / Sell / Hold badges and muted status chips | Recommendation cards |
| Filter chips | All, Options, Stocks, Futures, Intraday |
| Recommendation card | Dashboard idea list and web F&O highlights |
| Broker account card | Brokers and the dashboard margin strip |
| Disclosure row | Profile and legal links |
| Bottom nav (mobile) / left nav (tablet and web) | Recommendations, Brokers, Profile |
| Risk note | Footer on every price or trade screen |

Navigation has three roots after sign-in. Auth is a linear flow: Login → OTP → Sign-up profile → Recommendations.

## Voice

Tone is calm, factual, and non-promotional. Copy never implies guaranteed returns.

- Rupee amounts use `₹` and Indian grouping (`₹1,24,850.00`). Index levels (`NIFTY 50`, `SENSEX`) stay in points, without `₹`.
- Exchanges are `NSE` and `BSE`. Phones use `+91`. Times are `IST`. Dates are `dd Mmm yyyy` (`04 Dec 2026`).
- Percent changes include an arrow and a sign.
- Every screen that shows prices, recommendations, or trade actions includes: "Illustrative sample data. Investments are subject to market risks. Not investment advice."
