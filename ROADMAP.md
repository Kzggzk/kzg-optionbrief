# OptionBrief (KZG Option House · 期权简报) — 10-Iteration Roadmap (`v1.00` → `v1.10`)

> **Mission**: Faithfully recreate and elevate every analytical lens of `https://optionbrief.com/` into a zero-compromise native iOS + iPadOS SwiftUI financial monograph with offline-first 576-session analytics, optional live Massive.com Options Chain & Greeks integration, institutional PNG/PDF Daily Sheet exports, and strict Material-Only RSI discipline.

---

## Release & Iteration Blueprint

### `v1.00` — Visual Constitution, Core Analytics Engine & Complete 6-Lens Foundation (**Delivered — CI Audited**)
- **Visual System**: Complete `DESIGN.md`, dual-theme `OptionBriefTheme.swift` (Warm Ivory Light `#F6F3EC` × Obsidian Velvet Dark `#0C0F15`), full bilingual ZH/EN localization (`OptionBriefLocalization.swift`), pure UIKit `HapticsManager.swift`, and interactive clickable HTML Live Preview (`OptionBrief_Live_Preview.html`).
- **Offline Baseline & Analytics**: Deterministic 576-session dataset (`2024-05-17` → `2026-12-18`) anchored on exact `2026-12-18` telemetry (`8,575.8万` contracts, `$57.2B` premium, CP `1.55`, `3,398,851` valid rows, Index Top 3, ETF Top 10, Single-Stock Top 25, 13-slot Intraday Heatmap, 28 Flow Tape prints).
- **Complete Launch Surface**: All 6 Lenses (Overview, Daily Sheet Report, Options Flow Tape, Cross-Day Trends, Intraday Heatmap & Risk Radar, 4-Quadrant Rotation), Symbol Focus Sheet, Option Chain + Black-Scholes Greeks, Multi-Leg Strategy Payoff Lab, PNG/PDF Export Studio, Trading Calendar, Custom Watchlist Desks/Alerts/Notes, Massive.com Keychain BYOK Bridge, WidgetKit snapshots, and iPad Pro 13" Dual-Pane Workstation.
- **Verification Gate**: `macos-15` Xcode 26.3 CI Run `50723748117` (`860d4d7`) — **0 compiler warnings**, **95/95 unit tests PASS**, **15 real iPhone 16 Pro Simulator screenshots audited**, identifying 9 exact pixel/accessibility fixes fed directly into `v1.01`.

### `v1.01` — Pixel-Audit Polish, Session Compare & Precision Charting (**Delivered — Wave A**)
- **Visual & Accessibility Remediation (9/9 `v1.00` CI Defects Resolved)**:
  - Light Ivory status bar contrast fix (masthead mounted cleanly below safe area), zero-truncation EN masthead fitting, and year-prefixed ZH 576-session timeline labels.
  - Zero-truncation Intraday O/M/C 3-row cards, width-aware 13-slot timeline anchors (zero mid-digit wraps), crisp `+ 盈亏图 / + Payoff` Option Chain CTA, and `+22pt` Export PNG legend breathing room.
  - Hardened `TradingCalendarSheet` in `NavigationStack` + `.accessibilityElement(children: .contain)` fixing iOS 26 `calendar_close_btn` discoverability.
- **Analytical Upgrades**:
  - Overview KPI Session Comparison toggle (`vs Prior Session` / `vs 20D Avg`).
  - Cumulative Intraday `%` dual-curve mode (`OptionAnalyticsEngine.cumulativeIntradayProfile`) plotting Today vs 20D Avg pace spread.
  - Cross-Day 3-Lens Chart Switcher (`Vol & Prem + 20D MA`, `CP Drift`, `Stock Share`).
- **Verification Gate**: Finite-guarded cumulative intraday unit tests, `calendar_close_btn` XCUITest verification, and fresh iPhone 16 Pro + iPad Pro 13" screenshot visual audit.

### `v1.02` — Options Flow Intelligence Engine & Smart Preset Bar (**Delivered — Wave A**)
- **Flow Intelligence Strip**: Powered by `OptionAnalyticsEngine.flowIntelligenceSummary(entries:)` recalculating live Filtered Notional, Net Bull-Bear `$` Delta, Sweep Share `%`, and Average Ticket Size on every filter toggle.
- **1-Tap Smart Preset Pills**: Instant toggles for Institutional Blocks (`$5M+`), Aggressive Sweeps, 0DTE Scalps, and LEAP Flow with live counts.
- **Compact Layout Hardening**: Zero right-edge clipping across the 15-tag Strategy Structure Matrix and the Daily Report 4-pill lane selector (`全部 38`, `指数 3`, `ETF 10`, `个股 25`), plus horizontal scroll fade affordances.
- **Verification Gate**: Flow intelligence notional/count/NaN unit tests + Light/Dark Flow Simulator screenshots.

### `v1.03` — Rotation Velocity Trails, Lane Centroids, 2× Zoom & Symbol Lens 2.0 (**Delivered — Wave A**)
- **4-Quadrant Velocity Trails & Centroids**: Deterministic 3-session velocity trails (`OptionAnalyticsEngine.rotationVelocityTrails`) for top-12 highest-velocity tickers, volume-weighted Index / ETF / Single-Stock diamond centroids (`OptionAnalyticsEngine.laneCentroids`), and a `1× / 2×` core-cluster scatter zoom toggle.
- **Symbol Lens 2.0**: Lane Peer Relative Rank card (`OptionAnalyticsEngine.peerRelativeRank`) displaying `#Rank / LaneCount` + 4 horizontal percentile bars (`Volume`, `CP Tilt`, `LEAP Tilt`, `Lot Size`), plus a 20-Session Rolling Moving Average dashed gold overlay and live scrub delta on the 60D Volume Sparkline.
- **Release & Test Hardening**: Bumped `MARKETING_VERSION: "1.03"` (`CURRENT_PROJECT_VERSION: "4"`), populated bilingual `v1.03 → v1.00` changelog, expanded unit suite to **123 tests**, and added `06b_rotation_scatter_trails` UI capture.
- **Verification Gate**: Full 123-test unit suite + 5/5 iPhone 16 Pro & 5/5 iPad Pro 13" UI test runs with zero warnings and visual inspection of velocity trails, calendar sheet, symbol lens 2.0, and export PNG.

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
