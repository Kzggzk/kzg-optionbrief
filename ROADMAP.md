# OptionBrief (KZG Option House · 期权简报) — 10-Iteration Roadmap (`v1.00` → `v1.10`)

> **Mission**: Faithfully recreate and elevate every analytical lens of `https://optionbrief.com/` into a zero-compromise native iOS + iPadOS SwiftUI financial monograph with offline-first 576-session analytics, optional live Massive.com Options Chain & Greeks integration, institutional PNG/PDF Daily Sheet exports, and strict Material-Only RSI discipline.

---

## Release & Iteration Blueprint

### `v1.00` — Visual Constitution, Core Analytics Engine & 6-Lens Monograph Foundation
- **Visual System**: Complete `DESIGN.md`, dual-theme `OptionBriefTheme.swift` (Warm Ivory Light `#F6F3EC` × Obsidian Velvet Dark `#0C0F15`), full bilingual ZH/EN localization (`OptionBriefLocalization.swift`), pure UIKit `HapticsManager.swift`, and interactive clickable HTML Live Preview (`OptionBrief_Live_Preview.html`).
- **Offline Baseline & Analytics**: Deterministic 576-session dataset (`2024-05-17` → `2026-12-18`) anchored on exact `2026-12-18` telemetry (`8,575.8万` contracts, `$57.2B` premium, CP `1.55`, `3,398,851` valid rows, Index Top 3, ETF Top 10, Single-Stock Top 25, 13-slot Intraday Heatmap, 28 Flow Tape prints).
- **All 6 Lenses Live**: Overview, Daily Sheet Report, Flow Tape & Strategy Matrix, Cross-Day Trends, Intraday Heatmap & Risk Radar, and 4-Quadrant Symbol Rotation.
- **Verification Gate**: Xcode unit tests for analytics math (`0 NaN`, `0 Inf`, percentile & rotation parity) + iOS Simulator UI smoke tests across Light/Dark & ZH/EN.

### `v1.01` — Interactive Symbol Focus Sheet & Real-Time Massive.com Options Chain + Greeks
- **Symbol Deep-Dive**: Tapping any ticker across Overview, Flow, Heatmap, or Rotation opens the rich `SymbolFocusSheet` with 60D sparkline, 13-slot intraday rhythm bar, CP vs 90D average, LEAP ratio breakdown, and top active contract anatomy.
- **Live Massive.com Bridge**: Keychain-secured `MASSIVE_API_KEY` configuration (`OptionKeychainStore`), direct Massive.com Options Chain Snapshot fetch (Bid/Ask/IV/Delta/Gamma/Theta/Vega/OI/Volume), graceful fallback to deterministic offline chains, and live connection diagnostics.
- **Verification Gate**: Keychain round-trip tests, Massive JSON decoding fuzz tests, simulator screenshot visual audit of Symbol Focus Sheet.

### `v1.02` — Export Engine: Print-Ready `US Options Minute Sheet` PNG & Multi-Page PDF
- **1:1 Monograph Export**: High-DPI SwiftUI `ImageRenderer` reproducing the exact `kzg-option-house-YYYY-MM-DD.png` archival sheet (Index Top 3, 13-slot Cobalt Volume Bar Chart, Top-15 Intraday Heatmap with 6-step slate ramp, ETF Top 10, Single-Stock Top 25, LEAP footnote & KZG monogram seal).
- **Share & Print**: Instant iOS Share Sheet, Save to Photos permission-safe flow, ZH/EN selectable export language, and multi-page vector PDF export for iPad / AirPrint.
- **Verification Gate**: Export renderer pixel dimension & non-blank image verification tests in XCTest.

### `v1.03` — Strategy Payoff Lab & Black-Scholes Greeks Simulator
- **Multi-Leg Builder**: Construct Single Calls/Puts, Bull Call / Bear Put Spreads, Straddles, Strangles, Iron Condors, Calendars, and Ratio Spreads directly from any Flow Tape print or Symbol Focus Sheet.
- **Interactive P&L Curve**: Real-time Black-Scholes pricing & Greeks (`Delta`, `Gamma`, `Theta`, `Vega`), exact breakeven markers, max profit/loss callouts, interactive IV crush & days-to-expiration scrubbers with haptic zero-crossing detents.
- **Verification Gate**: Black-Scholes put-call parity, boundary expiration, and extreme IV numerical stability unit tests.

### `v1.04` — 576-Session Calendar Drawer & Cross-Day Regime Comparator
- **Trading Calendar Picker**: Custom monograph month grid highlighting landed trading sessions vs. US market holidays/weekends, one-tap jump to historical extreme days (top volume, extreme CP, panic flush, opex peaks).
- **Side-by-Side Session Diff**: Compare any two trading days across Volume, Premium, Cross-Lane Hedge Split, Intraday Opening/Midday/Closing share shift, and Top-10 ticker rank movers.
- **Verification Gate**: Calendar US holiday exclusion & deterministic historical session continuity tests.

### `v1.05` — Custom Watchlist Desks, Symbol Research Notes & Local Alert Rules
- **Personal Desks**: Create curated ticker desks (e.g., `AI Chips`, `Crypto Beta`, `Macro Hedges`) that filter Overview leaders, Flow Tape, Heatmap, and Rotation simultaneously.
- **Monograph Notes**: Attach dated trade theses & observations to any symbol with Markdown-clean formatting and exportable digest.
- **Alert Rules Engine**: Define local threshold rules (e.g., `RIOT CP > 10.0`, `XLE Vol vs 20D > +150%`, `Intraday Risk Radar >= 70`) evaluated automatically on every session refresh with in-app triage inbox.
- **Verification Gate**: Bounded persistence corruption-recovery tests and alert rule evaluation unit tests.

### `v1.06` — WidgetKit Suite (Home Screen Small / Medium / Large & Lock Screen)
- **Home Screen Widgets**:
  - *Small*: Active Session Volume, CP Ratio & Terracotta/Cobalt Regime Rail.
  - *Medium*: Session Tape Editorial Headline + SPY/QQQ/NVDA 3-leader strip + Premium Notional.
  - *Large*: Mini Intraday Volume Distribution bars + Top-5 Warming/Call-Chase movers.
- **Lock Screen Accessories**: Circular CP Gauge and Rectangular Volume Heat readout.
- **Zero-Crash Widget Architecture**: Single atomic JSON snapshot handoff; zero background IPC loops.
- **Verification Gate**: Widget timeline provider snapshot tests and visual layout audit across light/dark Home Screen wallpapers.

### `v1.07` — iPadOS Studio Layout, Keyboard Shortcuts & External Display Precision
- **iPad Pro 13" Multi-Column Grids**: Full `optionbrief.com` widescreen editorial parity — asymmetric Hero + 3-row Telemetry Matrix on Overview, split Flow Tape + Bullish/Bearish Leaderboards, split Heatmap + 20D Risk Radar, and widescreen 4-Quadrant Rotation Workbench.
- **Hardware Keyboard Navigation**: `⌘1`–`⌘6` instant lens switching, `[` / `]` previous/next trading day stepping, `⌘K` Quick Ticker Jump, `⌘E` Export Daily Sheet, `⌘⇧L` bilingual toggle.
- **Verification Gate**: iPad Pro 13" Simulator screenshot audit verifying zero truncation, balanced column proportions, and keyboard shortcut commands.

### `v1.08` — Intraday Microstructure Replay & Relay Path Animator
- **Session Tape Replay**: Scrub or step through the 13 half-hour buckets (`09:30` → `15:30`) to watch volume concentration, opening lead (`TSLA 37.9%`), midday hold (`VIX 42.9%`), closing lift (`ANT +14.8pt`), and the `SPY → SPXW` relay unfold chronologically.
- **Shock Inspector**: Dedicated breakdown of the Peak Shock Slot (`12:30 +62.5%`), Defensive CP trough, and Call Chase peak with deviation tape annotation.
- **Verification Gate**: Replay state machine determinism tests and Reduce Motion accessibility compliance audit.

### `v1.09` — Accessibility, Dynamic Type AAA & Performance Profiling Hardening
- **Dynamic Type & VoiceOver**: Full `AX` labels on every chart bar, heatmap cell, rotation bubble, and flow row; graceful single-column reflow at `AccessibilityExtraLarge` text sizes without clipping.
- **Color-Blind Safe Polarity**: Secondary geometric indicators (`▲` warm / `▼` cool / `◆` extreme) paired with terracotta/cobalt fills so every signal remains unambiguous under deuteranopia/protanopia.
- **Cold-Launch & Memory Budget**: Sub-250ms first-frame paint on embedded baseline, `< 90MB` peak memory during 576-session scrubbing and PNG export.
- **Verification Gate**: XCUITest accessibility audit (`performAccessibilityAudit()`), memory & launch-time checks.

### `v1.10` — App Store Release Readiness, Automated Screenshot Pipeline & Public Changelog
- **In-App Changelog & Transparency Sheet**: Complete bilingual `v1.00`–`v1.10` release notes, data attribution (`Curated by 口罩哥 | KZG Option House`), Massive.com optional BYOK privacy pledge (zero telemetry, Keychain-only storage), and legal/disclaimer sheet.
- **App Store Assets**: 6.9" iPhone + 13" iPad Pro verified Simulator screenshots in both EN & ZH, Privacy Nutrition Labels (`Data Not Collected`), and TestFlight / App Store Connect release validation.
- **Verification Gate**: Full CI green run (Unit + UI + Snapshot Visual Audit + Archive Release Build with zero warnings).
