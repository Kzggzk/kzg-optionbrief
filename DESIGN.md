# OptionBrief (KZG Option House · 期权简报) — Visual Design Constitution (`DESIGN.md`)

> **Version**: `v1.10` (WCAG AA Verified Release Constitution)  
> **Reference Source**: `https://optionbrief.com/` (Live Web Capture `2026-12-18`, Light ZH / Dark EN / Flow / Intraday / Rotation / Exported Daily Sheet PNG)  
> **Target Platforms**: iOS 17+ (iPhone 375pt–430pt), iPadOS 17+ (iPad Air / iPad Pro 13" Regular Split Grid), WidgetKit  
> **Aesthetic Archetype**: **Institutional Financial Monograph** — Bloomberg terminal precision fused with classic financial print typography, warm archival paper in Light Mode, and calibrated obsidian velvet in Dark Mode.

---

## 1. Visual Theme & Atmosphere

### Mood & Character
OptionBrief is an options-flow monograph and intraday microstructure workbench curated by **KZG Option House (口罩哥 · 期权简报)**. Unlike generic retail trading apps saturated with neon greens, pure `#000000` voids, and candy gradients, OptionBrief communicates authority through:

- **Archival Warmth vs. Tailored Obsidian**: Warm museum-ivory paper (`#F6F3EC`) in Light Mode anchored by a floating rounded-14pt obsidian editorial masthead (`#131820`) below an adaptive status bar and crisp white paper sheets (`#FFFFFF`); calibrated deep slate-obsidian velvet (`#0C0F15`) in Dark Mode with layered graphite cards (`#131822` → `#1B2230`) and warm ivory ink (`#F4F0E8`).
- **Signature 3pt Left-Edge Accent Bars**: Every analytical card communicates structural polarity through a subtle 3pt vertical left accent rail — Burnished Gold for primary focus/editorial telemetry, Terracotta for bullish call-chase/volume heat, Slate Cobalt for bearish put-defense/hedge/cooling, and Emerald exclusively for positive session-over-session growth deltas.
- **High-Contrast Dark Terminal Inlays**: Even in Light Mode, two specialized zones intentionally invert to deep obsidian ink (`#131820`): (1) the top Masthead & Session Tape Editorial Hero card, and (2) the high-density `OPTIONS FLOW TAPE` panel so champagne-gold premium notionals (`$3.7B`, `$3.0B`, `$2.1B`) pop instantaneously during rapid tape reading.

### Visual Calibration Parameters
- **Information Density**: `8 / 10` — Institutional tape density with generous hairline breathing room (`12pt–16pt` card padding, `8pt–10pt` micro-tile gutters). Never cramped, never sparse marketing fluff.
- **Layout Variance**: `6 / 10` — Structured asymmetric editorial grid: dominant serif Session Tape hero paired with disciplined tabular KPI and 576-session percentile telemetry matrices.
- **Motion Profile**: **Weighted Horology / Print Press** — Crisp spring detents (`response: 0.35, dampingFraction: 0.84`), instantaneous cross-fades on data-day scrubbing, zero bouncy overshoot, zero ambient idle animations.

---

## 2. Color Palette & Functional Roles

### 2.1 Editorial Warm Ivory (Light Mode — Default Editorial Monograph, WCAG AA Calibrated)

| Token Name | SwiftUI Property | Exact Hex | Functional Role |
| :--- | :--- | :--- | :--- |
| **Warm Archival Ivory** | `canvas` | `#F6F3EC` | Primary page canvas behind paper cards |
| **Monograph Paper** | `card` | `#FFFFFF` | Primary elevated card & sheet background |
| **Soft Parchment** | `surfaceElevated` | `#EFECE3` | Secondary tile surface, segmented rail, timeline well |
| **Sandstone Wash** | `surfaceSubtle` | `#E7E2D6` | Inactive pill fills, table header strip, timeline track |
| **Editorial Masthead Ink** | `mastheadBackground` | `#131820` | Floating rounded-14pt KZG Option House bar & Session Tape inverted hero |
| **Flow Terminal Obsidian** | `terminalSurface` | `#11161F` | High-contrast Options Flow Tape dark inlay |
| **Deep Charcoal Ink** | `inkPrimary` | `#131820` | Primary headlines, ticker symbols, tabular KPIs |
| **Graphite Secondary** | `inkSecondary` | `#4E5563` | Subtitles, metric descriptors, secondary table columns |
| **Muted Slate Ink** | `inkMuted` | `#636A78` | Micro captions, timestamps, unit suffixes, rank denominators (tuned from `#7A818F` for `>= 4.60:1` AA across all surfaces) |
| **Antique Burnished Gold** | `accentGold` | `#A97C29` | Single primary brand accent: selected lens border, timeline thumb, active row outline, export CTA (tuned from `#B68834` for `>= 3.38:1` on Ivory canvas & `4.75:1` with `accentGoldInk`) |
| **Soft Ochre Gold** | `accentGoldSoft` | `#8A631D` | High-contrast gold text & badge ink on paper surfaces (`5.41:1` on card, `4.88:1` on canvas) |
| **Gold Button Ink** | `accentGoldInk` | `#131820` | High-contrast ink atop solid gold CTAs (`4.75:1`) |
| **Terracotta Heat** | `bullishTerracotta` | `#B84526` | Bullish flow rail, call-chase CP extreme, hot volume vs 20D, upper-right warming quadrant (tuned from `#C95232` for `5.36:1` on card & `4.97:1` on blush tint) |
| **Blush Paper Tint** | `bullishTint` | `#FCF5F2` | Subtle background wash for Bullish Flow leaderboard & hot cards |
| **Slate Cobalt Hedge** | `bearishCobalt` | `#3B638C` | Bearish flow rail, put-defense CP, index/ETF hedge lane, intraday volume bars, heatmap cold-to-deep ramp |
| **Ice Slate Tint** | `bearishTint` | `#F3F6FA` | Subtle background wash for Bearish Flow leaderboard & cooling cards |
| **Botanical Emerald** | `positiveEmerald` | `#267553` | Positive session-over-session volume/delta badge (`+17.2%`; tuned from `#2E7D5B` for `5.60:1` on card & `4.73:1` in badges) |
| **Paper Hairline** | `hairline` | `#131820` @ `10%` | Standard 1px card border and table horizontal rules |
| **Strong Hairline** | `hairlineStrong` | `#131820` @ `18%` | Focused input borders, matrix pill outlines, badge strokes |

### 2.2 Calibrated Obsidian Velvet (Dark Mode — Night Trading Desk, WCAG AA Calibrated)

| Token Name | SwiftUI Property | Exact Hex | Functional Role |
| :--- | :--- | :--- | :--- |
| **Obsidian Velvet** | `canvas` | `#0C0F15` | Primary dark canvas (never `#000000`) |
| **Elevated Slate Card** | `card` | `#131822` | Primary dark card container & sheet surface |
| **Deep Graphite Surface 2** | `surfaceElevated` | `#1B2230` | Nested micro-tiles, interactive pills, active chip wells |
| **Muted Steel Well** | `surfaceSubtle` | `#232C3D` | Timeline histogram backdrop, table column headers |
| **Masthead Obsidian** | `mastheadBackground` | `#0E121A` | Floating rounded-14pt bar separated by champagne gold hairline |
| **Flow Terminal Surface** | `terminalSurface` | `#0F141D` | Options Flow Tape surface with warm champagne notional figures |
| **Warm Ivory Ink** | `inkPrimary` | `#F4F0E8` | Primary headlines, ticker symbols, tabular KPIs |
| **Cool Pewter Ink** | `inkSecondary` | `#9CA4B2` | Metric subtitles, comparative labels, axis ticks |
| **Muted Ash Ink** | `inkMuted` | `#858E9E` | Captions, denominator counts (`#7 / 576`), timestamps (tuned from `#697282` for `5.38:1` on card & `4.83:1` on surface 2) |
| **Champagne Gold** | `accentGold` | `#D8A84E` | Single primary brand accent: selected lens border, timeline thumb, flow notionals, active symbol focus (`8.15:1` on card) |
| **Burnished Brass** | `accentGoldSoft` | `#B88B3A` | Subtle gold hairlines and muted badges (`5.75:1` on card) |
| **Gold Button Ink** | `accentGoldInk` | `#0C0F15` | Dark obsidian ink on champagne gold or ivory primary buttons (`8.80:1`) |
| **Warm Terracotta** | `bullishTerracotta` | `#E3724E` | Bullish flow rail, hot intraday buckets (`+63%`), call chase, warming quadrant (tuned from `#E06B47` for `5.74:1` on card & `4.66:1` in badges) |
| **Ember Wash** | `bullishTint` | `#261816` | Subtle tinted backing for bullish flow panel & hot intraday cells |
| **Cool Cobalt** | `bearishCobalt` | `#679BD0` | Bearish flow rail, put defense (`HYG CP 0.17`), index/ETF hedge lane, cooling quadrant (tuned from `#5B8FC4` for `6.07:1` on card & `4.76:1` in badges) |
| **Abyssal Cobalt Wash** | `bearishTint` | `#141E2B` | Subtle tinted backing for bearish flow panel & defensive tiles |
| **Calibrated Jade** | `positiveEmerald` | `#3FB07E` | Positive delta readouts (`vs prev +17.2%`; `6.54:1` on card) |
| **Specular Hairline** | `hairline` | `#F4F0E8` @ `9%` | Standard 1px card border and chart gridlines |
| **Strong Hairline** | `hairlineStrong` | `#F4F0E8` @ `16%` | Active pill strokes, matrix buttons, control outlines |

### 2.3 Printable Daily Sheet Palette (PNG / PDF Export — Fixed Archival Light)
Exported `US Options Minute Sheet` PNG/PDF artifacts ALWAYS render in calibrated light monograph mode regardless of active UI dark/light mode:
- **Sheet Paper**: `#FFFFFF`, **Header Rule**: `#E6E2D8`, **Text**: `#131820` / `#555C68`
- **Intraday Distribution Bars**: `#3B638C` (Slate Cobalt)
- **Intraday Top-15 Heatmap & CP Ratio Ramp**: 6-step archival slate-blue progression from `#EDF2F7` (low) → `#D5E1EC` → `#B2C8DC` → `#84A6C5` → `#48749D` (white text `5.01:1` AA) → `#264F77` (peak intensity, white text `#FFFFFF` `8.51:1` AAA).

---

## 3. Typography Architecture

Three disciplined font families with strict functional separation and Dynamic Type scaling support:

| Role | Font Family (iOS / SwiftUI) | Weight & Size (Base) | Tracking / Rules | Usage |
| :--- | :--- | :--- | :--- | :--- |
| **Masthead Display** | New York Serif (`.serif`) | Bold, `20pt–22pt` | `+0.6pt`, uppercase | `KZG OPTION HOUSE` masthead |
| **Session Tape Hero** | New York Serif (`.serif`) | Bold, `24pt–28pt` | `-0.3pt`, line spacing `4pt` | Editorial headline (`量能扩张，个股主导，开盘成交主导。` / `volume expansion; Single Stock leads; open leads close.`) |
| **Symbol Hero / Relay** | New York Serif (`.serif`) | Bold, `22pt–26pt` | `+0.2pt` | Focused symbol sheet title (`QQQ`, `XLE`, `SPY → SPXW`) |
| **Section Heading** | New York Serif (`.serif`) | Semibold, `17pt–19pt` | `0pt` | Major lens card titles (`Symbol Minute Heatmap`, `Symbol Rotation`, `Trading Timeline`) |
| **UI Label / Card Title** | SF Pro (`.default`) | Semibold, `14pt–15pt` | `0pt` | Card titles, strategy matrix groups, lens pills, settings rows |
| **Eyebrow / Metadata** | SF Pro (`.default`) | Semibold, `11pt` | `+0.7pt`, uppercase (EN) | `SESSION TAPE`, `VOLUME HEAT`, `576-SESSION RANK`, `BULLISH FLOW` |
| **Body / Caption** | SF Pro (`.default`) | Regular, `12pt–13pt` | `0pt` | Explanations, cross-lane split summary, footnote disclosures |
| **Hero KPI Figure** | SF Mono (`.monospaced`) | Bold, `24pt–26pt` | `.monospacedDigit()` | `8,575.8万`, `$57.2B`, `1.55`, `41.0%`, Risk Score `66` |
| **Tile Metric Figure** | SF Mono (`.monospaced`) | Bold, `16pt–18pt` | `.monospacedDigit()` | `P99.0`, `+30.9%`, `CP 1.99`, `84.2%`, `32 / 6` |
| **Tape / Table Cell** | SF Mono (`.monospaced`) | Medium/Semibold, `12pt–13pt` | `.monospacedDigit()` | Flow notional (`$3.7B`), heatmap cells (`155.9`), top contract (`1218.C.140 0DTE`) |

**Mandatory Numerical Formatting Rules**:
1. Every numeric metric, percentage, volume, notional, CP ratio, percentile, countdown, and price MUST carry `.monospacedDigit()` so zero horizontal jitter occurs while scrubbing dates or switching lenses.
2. Thousands separators (`8,575.8万`, `3,398,851`, `+1,790.0%`) are mandatory; zero raw unformatted floats; zero `NaN` or `inf` strings ever reach a `Text` view.
3. Minimum readable label size is `11pt` (`12px` in HTML previews); avoid microscopic sub-10pt labels on charts or heatmaps.

---

## 4. Component Stylings

### 4.1 Masthead & `KZGMonogramSeal`
- Full-bleed dark obsidian ink header (`#131820` in Light, `#0E121A` in Dark) with a subtle bottom hairline (`accentGold` @ 25% in Dark, `hairline` in Light).
- Left: `KZGMonogramSeal` — crisp rounded square (`34pt × 34pt`, `cornerRadius: 6pt`) in warm ivory (`#F6F3EC`) with centered bold serif `KZG` in `#131820`.
- Right action rail: compact pill controls (`Latest`, Theme toggle icon, `EN`/`中文` toggle, and Gold `Export PNG` button). On narrow iPhones (`< 390pt`), primary controls remain single-line while secondary date metadata stacks cleanly underneath.

### 4.2 Signature Editorial Card (`EditorialCardModifier`)
- Background: `palette.card` (`#FFFFFF` Light / `#131822` Dark), `cornerRadius: 12pt`.
- Border: `1pt` stroke in `palette.hairline` (or `palette.accentGold` when active/focused).
- Optional **3pt Left-Edge Accent Bar**: clipped inside the leading edge of the card (`gold`, `terracotta`, `cobalt`, or `emerald`) — the unmistakable visual hallmark of `optionbrief.com`.
- Elevation: Light mode uses a whisper warm-ink shadow (`y: 2, blur: 8, opacity: 0.045`); Dark mode relies on crisp `1pt` specular hairline borders rather than drop shadows.
- Inverted Variant: `heroInkSurface` (`#131820` in Light, `#10151F` in Dark) with `heroInkText` (`#F4F0E8`) for the Session Tape Hero and Current Day Anchor tile.

### 4.3 576-Day Trading Timeline Scrubber
- Left-accent gold card containing a compact 576-session volume silhouette sparkline, warm gold progress baseline, circular gold scrubber knob (`16pt` visual thumb inside `44pt` hit area), `<` / `>` day-step buttons (`44pt × 44pt`), active ISO date pill, and `Choose date` calendar sheet trigger.

### 4.4 6-Lens Navigation Bar & Tab Architecture
- Top sticky horizontal lens rail (`Overview`, `Report`, `Flow`, `Cross-day`, `Intraday`, `Rotation`) using single-line non-truncating pills (`ScrollView(.horizontal, showsIndicators: false)`), paired with active symbol focus chip (`QQQ · focus`) that taps open the Symbol Detail Sheet.
- Native SwiftUI `TabView` (5 primary tabs on iPhone: **Overview**, **Report**, **Flow**, **Markets** [Cross-Day / Intraday / Rotation segmented], **Desk** [Watchlists, Alerts, Payoff Lab, Massive API & Settings]) — zero `UITabBar.appearance()` mutations.

### 4.5 Options Flow Tape & Strategy Distribution Matrix
- Strategy Matrix: 5 clean rows grouped by category (`Directional`, `Income`, `Spreads`, `Volatility`, `Advanced`) with bordered pill chips (`cornerRadius: 6pt`); tapping any chip filters the tape live with gold active border.
- Flow Tape Panel: Always rendered on `terminalSurface` (`#11161F` / `#0F141D`) with tabular `TIME | SYMBOL | STRATEGY | EXPIRY | PREMIUM | TYPE`. Notional premiums render in bright champagne gold (`#D8A84E`); leading 3pt stripe indicates bullish terracotta vs. bearish cobalt; selected row gets a 1pt champagne gold box outline.

### 4.6 Charts, Heatmaps & 4-Quadrant Rotation Scatter
- **Intraday 13-Slot Heatmap**: Frozen leading symbol column (`58pt` wide, bold serif/mono ticker) + horizontally scrollable 13 half-hour columns (`09:30`–`15:30`) with `44pt` row height for effortless thumb tap inspection.
- **Intraday vs 20D Avg Grid**: Adaptive 3-column (iPhone) / 7-column (iPad) tile grid showing slot time, `+XX%` bold mono delta, `CP X.XX`, and a bottom 3pt terracotta/cobalt intensity bar.
- **4-Quadrant Rotation Scatter**: Clean hairline crosshairs at `0% Volume Δ` and `0% Premium Δ`, subtle corner quadrant labels (`Volume + Premium`, `Premium leads`, `Volume first`, `Cooling`), interactive plotted symbol markers sized by notional with collision-free tap selection and focus ring.

### 4.7 Loaders, Offline Badges & Empty States
- **Zero Blocking Launch Spinners**: App opens instantaneously on the verified `2026-12-18` embedded baseline (`3,398,851` rows). Live Massive.com sync runs asynchronously in a quiet subtle masthead pill (`Baseline · 12/18` vs `Live · Massive`).
- **Empty Filter State**: Editorial monograph card with single hairline outline, serif headline (`No matching flow prints`), mono count (`0 / 28 entries`), and a single gold `Reset Filters` button.

---

## 5. Layout & Responsive Principles

### iPhone Breakpoints (`375pt` SE/Mini → `393pt` Pro → `430pt` Pro Max)
- Horizontal screen margin: `16pt` (`12pt` on `<= 375pt`).
- Minimum touch target: **`44pt × 44pt`** on all buttons, timeline steppers, filter pills, calendar day cells, and ticker rows.
- Adaptive KPI Grid: `2` columns on compact iPhone (`375–430pt`) with the full-width Obsidian Session Tape Hero card above; zero crushed 6-column horizontal squeezing.
- Horizontal scrolling with snap alignment for wide tabular datasets (Top-15 × 13-slot Heatmap, Daily Sheet Top-25 table) with subtle scroll-edge affordance.
- Single-line label integrity: use `ViewThatFits` or `.minimumScaleFactor(0.85)` + `.lineLimit(1)` only on short numeric badges; never truncate primary ticker symbols or headlines with awkward mid-word ellipses.

### iPadOS Breakpoints (`Regular` width — iPad Air 11" & iPad Pro 13")
- **Overview**: Faithful 2-column asymmetric split matching `optionbrief.com` desktop — `36%` Obsidian Session Tape Hero on the left paired with `64%` 3-row telemetry matrix on the right; 4-column KPI strip across the top.
- **Flow**: Side-by-side 2-column layout (`58%` dark Flow Tape on the left, `42%` stacked Bullish/Bearish leaderboards on the right).
- **Intraday**: Side-by-side 2-column layout (`Symbol Minute Heatmap` left, `Intraday vs 20D Avg + Risk Radar` right).
- **Rotation**: Top summary metrics strip + wide interactive 4-Quadrant Scatter Plot beside ranked Warming/Cooling leaderboards.

---

## 6. Motion & Haptics Choreography

### Spring Physics Constants
- `OptionTheme.editorialSpring`: `.spring(response: 0.35, dampingFraction: 0.84)` — lens transitions, card selection, theme toggle, sheet reveals.
- `OptionTheme.snappySpring`: `.spring(response: 0.24, dampingFraction: 0.88)` — filter pill toggles, strategy chip taps, quick sort switches.
- `OptionTheme.scrubSpring`: `.interactiveSpring(response: 0.18, dampingFraction: 0.90)` — 576-day timeline thumb tracking & chart crosshair drag.
- Respect `@Environment(\.accessibilityReduceMotion)`: degrade all spring transitions to clean `0.15s` opacity cross-fades when Reduce Motion is active.

### Pure UIKit Tactile Choreography (`HapticsManager.swift`)
> **Critical Crash Prevention Rule**: `CoreHaptics` is strictly banned to prevent iOS audio-session / XPC daemon faults on background transitions and simulator runs. All tactile feedback uses pure `@MainActor` UIKit generators gated by `isEnabled && UIApplication.shared.applicationState == .active && !ProcessInfo.processInfo.isLowPowerModeEnabled`.

| Interaction | Haptic Method | UIKit Generator | Throttle / Feel |
| :--- | :--- | :--- | :--- |
| Timeline 576-day scrub tick | `playTimelineScrubTick()` | `UISelectionFeedbackGenerator` | `>= 28ms` throttle; light watch-crown click |
| Heatmap / Chart crosshair scrub | `playChartScrubTick()` | `UISelectionFeedbackGenerator` | `>= 25ms` throttle |
| Lens switch / Strategy filter pill | `playLensSwitch()` / `playFilterToggle()` | `UIImpactFeedbackGenerator(.light)` | Intensity `0.55` |
| Ticker focus / Rotation bubble tap | `playTickerFocus()` | `UIImpactFeedbackGenerator(.medium)` | Intensity `0.68` |
| Payoff slider / baseline zero snap | `playSliderDetent()` / `playZeroDetent()` | `.light` / `.rigid` | `0.85` crisp zero-crossing detent |
| Daily Sheet PNG / PDF exported | `playExportSuccess()` | `UINotificationFeedbackGenerator(.success)` | Celebratory tactile confirmation |
| Live Massive.com refresh result | `playRefreshComplete(isLive:)` | `.success` (live) / `.warning` (fallback) | Subtle status confirmation |

---

## 7. Explicit Anti-Patterns (Strictly Banned)

1. **NO Pure `#000000` Black**: Dark mode background is strictly Obsidian Velvet (`#0C0F15`), never `#000000`.
2. **NO AI Neon Slop**: Banned — purple/cyan glowing buttons, neon outer shadows, rainbow gradient text, glassmorphism soup with illegible transparency.
3. **NO Fake-Tech Eyebrows**: Never write `SYS // 01`, `DATA // LIVE`, or `TERMINAL // 2026`. Use real institutional titles (`SESSION TAPE`, `576-SESSION RANK`, `CROSS-LANE HEDGE SPLIT`).
4. **NO Emojis in Navigation or Chrome**: Never use 🚀, 🔥, 📊, 💎 in tabs, headers, badges, or metrics. Use crisp SF Symbols (`.medium` weight) and geometric editorial hairlines.
5. **NO Unformatted / Jittery Numbers**: Never render financial figures without `.monospacedDigit()` or safe `isFinite` guards.
6. **NO Crash-Prone UIKit/SwiftUI Hacks**: Strictly banned — `import CoreHaptics`, `import Charts`, `UIScreen.main`, `UITabBar.appearance()`, `.safeAreaInset` inside nested scroll views causing layout recursion, force unwraps (`!`), `try!`, `as!`, or `Dictionary(uniqueKeysWithValues:)` on untrusted arrays.
7. **NO Generic Marketing Copy**: Never include filler phrases like "Seamless", "Elevate", "Unleash", or "Scroll to explore". Every string must carry quantitative or operational meaning.

---

## 8. Red-Team WCAG AA Contrast & `v1.10` Release Verification

All 66 foreground/surface token pairs across `OptionPalette.ivoryLight` and `OptionPalette.obsidianDark` in `Sources/DesignSystem/OptionBriefTheme.swift` are programmatically audited on every run of `scripts/verify_project.py` using the W3C WCAG 2.1 relative-luminance formula (`L = 0.2126 R + 0.7152 G + 0.0722 B`, `CR = (L1 + 0.05) / (L2 + 0.05)`).

### 8.1 Verified WCAG AA Contrast Ratio Table (`v1.09` Calibration → `v1.10` Release)

| Foreground Token | Surface Token | Ivory Light Hex Pair | Ivory Light Ratio | Obsidian Dark Hex Pair | Obsidian Dark Ratio | Gate |
| :--- | :--- | :--- | :---: | :--- | :---: | :---: |
| `inkPrimary` | `card` | `#131820` / `#FFFFFF` | **17.81 : 1** | `#F4F0E8` / `#131822` | **15.64 : 1** | AAA |
| `inkPrimary` | `canvas` | `#131820` / `#F6F3EC` | **16.07 : 1** | `#F4F0E8` / `#0C0F15` | **16.88 : 1** | AAA |
| `inkPrimary` | `surfaceElevated` | `#131820` / `#EFECE3` | **15.08 : 1** | `#F4F0E8` / `#1B2230` | **14.02 : 1** | AAA |
| `inkSecondary` | `card` | `#4E5563` / `#FFFFFF` | **7.49 : 1** | `#9CA4B2` / `#131822` | **7.08 : 1** | AAA |
| `inkSecondary` | `canvas` | `#4E5563` / `#F6F3EC` | **6.76 : 1** | `#9CA4B2` / `#0C0F15` | **7.64 : 1** | AA+ |
| `inkSecondary` | `surfaceElevated` | `#4E5563` / `#EFECE3` | **6.34 : 1** | `#9CA4B2` / `#1B2230` | **6.35 : 1** | AA+ |
| `inkMuted` *(tuned)* | `card` | `#636A78` / `#FFFFFF` | **5.44 : 1** | `#858E9E` / `#131822` | **5.38 : 1** | AA |
| `inkMuted` *(tuned)* | `canvas` | `#636A78` / `#F6F3EC` | **4.91 : 1** | `#858E9E` / `#0C0F15` | **5.81 : 1** | AA |
| `inkMuted` *(tuned)* | `surfaceElevated` | `#636A78` / `#EFECE3` | **4.60 : 1** | `#858E9E` / `#1B2230` | **4.83 : 1** | AA |
| `accentGoldSoft` *(tuned)* | `card` | `#8A631D` / `#FFFFFF` | **5.41 : 1** | `#B88B3A` / `#131822` | **5.75 : 1** | AA |
| `accentGoldSoft` *(tuned)* | `canvas` | `#8A631D` / `#F6F3EC` | **4.88 : 1** | `#B88B3A` / `#0C0F15` | **6.20 : 1** | AA |
| `accentGoldInk` | `accentGold` *(tuned)* | `#131820` / `#A97C29` | **4.75 : 1** | `#0C0F15` / `#D8A84E` | **8.80 : 1** | AA / AAA |
| `accentGold` *(tuned)* | `card` (large/UI) | `#A97C29` / `#FFFFFF` | **3.75 : 1** | `#D8A84E` / `#131822` | **8.15 : 1** | UI / AAA |
| `accentGold` *(tuned)* | `canvas` (large/UI) | `#A97C29` / `#F6F3EC` | **3.38 : 1** | `#D8A84E` / `#0C0F15` | **8.80 : 1** | UI / AAA |
| `accentGold` *(tuned)* | `mastheadBackground` | `#A97C29` / `#131820` | **4.75 : 1** | `#D8A84E` / `#0E121A` | **8.60 : 1** | AA / AAA |
| `accentGold` *(tuned)* | `terminalSurface` | `#A97C29` / `#11161F` | **4.84 : 1** | `#D8A84E` / `#0F141D` | **8.46 : 1** | AA / AAA |
| `mastheadForeground` | `mastheadBackground` | `#F4F0E8` / `#131820` | **15.67 : 1** | `#F4F0E8` / `#0E121A` | **16.49 : 1** | AAA |
| `mastheadMuted` *(tuned)* | `mastheadBackground` | `#9CA4B2` / `#131820` | **7.10 : 1** | `#949DAE` / `#0E121A` | **6.87 : 1** | AA+ |
| `terminalInk` | `terminalSurface` | `#F4F0E8` / `#11161F` | **15.95 : 1** | `#F4F0E8` / `#0F141D` | **16.23 : 1** | AAA |
| `terminalMuted` | `terminalSurface` | `#8E97A8` / `#11161F` | **6.17 : 1** | `#8E97A8` / `#0F141D` | **6.28 : 1** | AA+ |
| `bullishTerracotta` *(tuned)* | `card` / `bullishTint` | `#B84526` / `#FFFFFF` (`#FCF5F2`) | **5.36 : 1** (`4.97 : 1`) | `#E3724E` / `#131822` (`#261816`) | **5.74 : 1** (`5.54 : 1`) | AA |
| `bearishCobalt` *(tuned)* | `card` / `bearishTint` | `#3B638C` / `#FFFFFF` (`#F3F6FA`) | **6.27 : 1** (`5.78 : 1`) | `#679BD0` / `#131822` (`#141E2B`) | **6.07 : 1** (`5.74 : 1`) | AA |
| `positiveEmerald` *(tuned)* | `card` | `#267553` / `#FFFFFF` | **5.60 : 1** | `#3FB07E` / `#131822` | **6.54 : 1** | AA |
| `negativeCrimson` | `card` | `#B83B32` / `#FFFFFF` | **5.66 : 1** | `#DF5C52` / `#131822` | **4.90 : 1** | AA |

> **Calibration Notes (`v1.09`)**:
> - `inkMuted` deepened in Light (`#7A818F` → `#636A78`, lifting `card` ratio `3.91:1 → 5.44:1` & `surfaceElevated` `3.31:1 → 4.60:1`) and lifted in Dark (`#697282` → `#858E9E`, lifting `card` ratio `3.66:1 → 5.38:1` & `surfaceElevated` `3.28:1 → 4.83:1`).
> - `accentGold` (`#B68834` → `#A97C29`) & `accentGoldSoft` (`#9A7128` → `#8A631D`) calibrated in Ivory Light so gold accents clear `3.38:1` on Ivory canvas (`>= 3.0:1`), gold text clears `5.41:1` on paper (`>= 4.5:1`), and `accentGoldInk` on gold buttons clears `4.75:1`.
> - `bullishTerracotta` (`#C95232` → `#B84526` Light, `#E06B47` → `#E3724E` Dark), `bearishCobalt` (`#5B8FC4` → `#679BD0` Dark), `positiveEmerald` (`#2E7D5B` → `#267553` Light), and `EditorialBadge` dark tint alpha (`0.16`) calibrated so every tinted badge also clears `>= 4.59:1` AA.
> - Printable `HeatColorScale.sheetRampHex` step 4 deepened (`#527DA6` → `#48749D`) so `#FFFFFF` text clears `5.01:1` AA across all 6 heatmap tiers.

### 8.2 Red-Team Static, Security & Release Hardening Checklist (`scripts/verify_project.py`)

| Gate | Scope | Automated Enforcement Status |
| :--- | :--- | :---: |
| Deprecated / Crash-Prone APIs | Zero `UIScreen.main`, `CoreHaptics`, `import Charts`, `UITabBar.appearance()`, `.safeAreaInset`, `NavigationView`, `Dictionary(uniqueKeysWithValues:)`, force unwraps (`!`/`try!`/`as!`) | **PASS (0 hits)** |
| Unfinished Markers | Zero `TODO:` / `FIXME:` / comment stubs across `Sources/`, `Shared/`, `Widget/` | **PASS (0 hits)** |
| Widget Target Isolation | `OptionBriefWidget` zero references to `Sources/`-only types & forbidden imports | **PASS (0 violations)** |
| App Store Icon Compliance | `AppIcon-1024.png` exact `1024×1024`, 8-bit opaque RGB (`color_type=2`), zero `tRNS` alpha | **PASS** |
| Backend Proxy Hygiene | `BackendProxy/optionbrief_proxy.py` `py_compile` PASS, zero hardcoded tokens, env-sourced `MASSIVE_API_KEY` | **PASS** |
| Versioning & Privacy | Clean semantic `MARKETING_VERSION` (`1.10`), positive integer `CURRENT_PROJECT_VERSION` (`11`), `PrivacyInfo.xcprivacy` strictly `CA92.1` | **PASS** |
| WCAG AA Contrast Gate | 66 pairs across `ivoryLight` & `obsidianDark`, minimum body/semantic ratio `4.60:1 >= 4.50:1` | **PASS** |
