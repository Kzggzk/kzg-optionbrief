# OptionBrief (KZG Option House · 期权简报) — 10-Iteration Roadmap (`v1.00` → `v1.10`)

> **Mission**: Faithfully recreate and elevate every analytical lens of `https://optionbrief.com/` into a zero-compromise native iOS + iPadOS SwiftUI financial monograph with offline-first 576-session analytics, optional live Massive.com Options Chain & Greeks integration, institutional PNG/PDF/Share-Card exports, and strict Material-Only RSI discipline.

---

## Release & Iteration Blueprint

### `v1.00` — Visual Constitution, Core Analytics Engine & Complete 6-Lens Foundation (**Delivered — CI Audited**)
- **Visual System**: Complete `DESIGN.md`, dual-theme `OptionBriefTheme.swift` (Warm Ivory Light `#F6F3EC` × Obsidian Velvet Dark `#0C0F15`), full bilingual ZH/EN localization (`OptionBriefLocalization.swift`), pure UIKit `HapticsManager.swift`, and interactive clickable HTML Live Preview (`OptionBrief_Live_Preview.html`).
- **Offline Baseline & Analytics**: Deterministic 576-session dataset (`2024-05-17` → `2026-12-18`) anchored on exact `2026-12-18` telemetry (`8,575.8万` contracts, `$57.2B` premium, CP `1.55`, `3,398,851` valid rows, Index Top 3, ETF Top 10, Single-Stock Top 25, 13-slot Intraday Heatmap, 28 Flow Tape prints).
- **Complete Launch Surface**: All 6 Lenses (Overview, Daily Sheet Report, Options Flow Tape, Cross-Day Trends, Intraday Heatmap & Risk Radar, 4-Quadrant Rotation), Symbol Focus Sheet, Option Chain + Black-Scholes Greeks, Multi-Leg Strategy Payoff Lab, PNG/PDF Export Studio, Trading Calendar, Custom Watchlist Desks/Alerts/Notes, Massive.com Keychain BYOK Bridge, WidgetKit snapshots, and iPad Pro 13" Dual-Pane Workstation.
- **Verification Gate**: `macos-15` Xcode 26.3 CI Run `50723748117` (`860d4d7`) — **0 compiler warnings**, **95/95 unit tests PASS**, **15 real iPhone 16 Pro Simulator screenshots audited**, identifying 9 exact pixel/accessibility fixes fed directly into `v1.01`.

### `v1.01` — Pixel-Audit Polish, Session Compare & Precision Charting (**Delivered — CI Audited**)
- **Visual & Accessibility Remediation (9/9 `v1.00` CI Defects Resolved)**:
  - Light Ivory status bar contrast fix (masthead mounted cleanly below safe area), zero-truncation EN masthead fitting, and year-prefixed ZH 576-session timeline labels.
  - Zero-truncation Intraday O/M/C 3-row cards, width-aware 13-slot timeline anchors (zero mid-digit wraps), crisp `+ 盈亏图 / + Payoff` Option Chain CTA, and `+22pt` Export PNG legend breathing room.
  - Hardened `TradingCalendarSheet` in `NavigationStack` + `.accessibilityElement(children: .contain)` fixing iOS 26 `calendar_close_btn` discoverability.
- **Analytical Upgrades**:
  - Overview KPI Session Comparison toggle (`vs Prior Session` / `vs 20D Avg`).
  - Cumulative Intraday `%` dual-curve mode (`OptionAnalyticsEngine.cumulativeIntradayProfile`) plotting Today vs 20D Avg pace spread.
  - Cross-Day 3-Lens Chart Switcher (`Vol & Prem + 20D MA`, `CP Drift`, `Stock Share`).
- **Verification Gate**: CI Run `50727742763` (`a1616b4`) — **0 warnings**, **123/123 unit tests PASS**, **5/5 iPhone + 5/5 iPad Pro UI PASS**.

### `v1.02` — Options Flow Intelligence Engine & Smart Preset Bar (**Delivered — CI Audited**)
- **Flow Intelligence Strip**: Powered by `OptionAnalyticsEngine.flowIntelligenceSummary(entries:)` recalculating live Filtered Notional, Net Bull-Bear `$` Delta, Sweep Share `%`, and Average Ticket Size on every filter toggle.
- **1-Tap Smart Preset Pills**: Instant toggles for Institutional Blocks (`$5M+`), Aggressive Sweeps, 0DTE Scalps, and LEAP Flow with live counts.
- **Compact Layout Hardening**: Zero right-edge clipping across the 15-tag Strategy Structure Matrix and the Daily Report 4-pill lane selector (`全部 38`, `指数 3`, `ETF 10`, `个股 25`), plus horizontal scroll fade affordances.
- **Verification Gate**: CI Run `50727742763` (`a1616b4`) — Flow intelligence unit coverage + Light/Dark iPhone & iPad Pro screenshots verified.

### `v1.03` — Rotation Velocity Trails, Lane Centroids, 2× Zoom & Symbol Lens 2.0 (**Delivered — CI Audited**)
- **4-Quadrant Velocity Trails & Centroids**: Deterministic 3-session velocity trails (`OptionAnalyticsEngine.rotationVelocityTrails`) for top-12 highest-velocity tickers, volume-weighted Index / ETF / Single-Stock diamond centroids (`OptionAnalyticsEngine.laneCentroids`), and a `1× / 2×` core-cluster scatter zoom toggle.
- **Symbol Lens 2.0**: Lane Peer Relative Rank card (`OptionAnalyticsEngine.peerRelativeRank`) displaying `#Rank / LaneCount` + 4 horizontal percentile bars (`Volume`, `CP Tilt`, `LEAP Tilt`, `Lot Size`), plus a 20-Session Rolling Moving Average dashed gold overlay and live scrub delta on the 60D Volume Sparkline.
- **Verification Gate**: `macos-15` Xcode 26.3 CI Run `50727742763` (`a1616b4`, Build #4) — **0 errors / 0 warnings**, **123/123 unit tests PASS (`17.399s`)**, **5/5 iPhone 16 Pro (`170.8s`) + 5/5 iPad Pro 13" M4 (`218.7s`) UI PASS**, **39 real PNG screenshots audited** (`18` iPhone + `21` iPad Pro), surfacing 4 fine-grained iPad/scatter pixel items resolved in `v1.06`.

### `v1.04` — Option Chain Market-Maker Surface & Strategy Payoff Scenario Lab (**Delivered — Wave B**)
- **Market-Maker Surface Engine**: Added `StrikeWallMetric`, `OptionChainSurfaceResult`, and `OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain:spot:)` computing exact **Max Pain**, **Call / Put OI Walls**, per-strike & total **Dealer Net GEX ($M)**, interpolated **Gamma Flip**, **Put/Call OI Ratio**, **ATM IV %**, and **25Δ Volatility Skew**.
- **3-Mode Chain Surface Canvas (`OptionChainSheet`)**: Interactive pure SwiftUI `Canvas` card (`chain_surface_card`) with 4 KPI pills and 3 surface lenses — `OI Walls` (`chain_surface_oi`), diverging `Net GEX` (`chain_surface_gex`), and Call/Put `IV Smile` (`chain_surface_iv`).
- **Payoff Scenario Lab (`PayoffLabSheet`)**: Added `OptionAnalyticsEngine.payoffCurveWithScenario(legs:spot:ivShiftPct:daysElapsed:steps:rate:)` plus tactile **IV Shift (`-30%..+40%`)** and **Days Elapsed (`0D..max DTE`)** sliders bending the T+N theoretical curve and Net Greeks live while keeping expiration payoffs invariant.
- **Verification Gate**: Dedicated finite-guarded unit tests across Max Pain, OI Walls, Net GEX sign & Gamma Flip, ATM IV, 25Δ Skew, IV crush, theta decay convergence, and empty/NaN inputs, plus `09_option_chain` & `10_payoff_lab` UI captures.

### `v1.05` — Publication-Grade Export Studio 2.0 & Obsidian-Gold Symbol Share Cards (**Delivered — Wave B**)
- **1080×1350 (4:5) Single-Symbol Monograph Share Card**: Added `OptionReportRenderer.renderSymbolCardPNG(...)` rendering an Obsidian Velvet & Burnished Antique Gold KZG Share Card with hero ticker, 4-card institutional telemetry grid, Hottest Contract band, CoreGraphics vector 60D Volume + 20D MA Sparkline, 13-slot Intraday Rhythm Bar Strip, and optional custom analyst commentary note.
- **3-Mode Live Export Studio (`ExportStudioSheet`)**: Upgraded with instant preview mode tabs (`export_preview_sheet` Daily PNG / `export_preview_pdf` 3-Page Research PDF visual cards / `export_preview_card` live Symbol Card + symbol picker + `export_symbol_card_btn`) and single-line Custom Briefing Note input (`export_custom_note_field`).
- **Verification Gate**: Valid PNG header & `> 10_000` byte renderer unit tests (ZH/EN, watermarked/clean, custom notes) + `11_export_studio` 3-mode UI captures.

### `v1.06` — iPad Pro Multi-Tab Workstation Inspector, Hardware Keyboard Shortcuts & Wave A Pixel Polish (**Delivered — Wave B**)
- **iPad Pro 13" Multi-Tab Inspector (`SymbolQuickInspectorPane`)**: Upgraded right workstation pane with 4 live tabs (`inspector_tab_summary`, `inspector_tab_chain`, `inspector_tab_payoff`, `inspector_tab_notes`) for zero-modal inspection of telemetry, Chain OI/GEX/Max Pain + top-5 ATM strikes, mini Strategy Payoff Canvas, and inline Notes & Desk toggles.
- **iPadOS Hardware Keyboard Navigation**: Added `⌘1–⌘6` lens switching, `⌘K` Universal Search, `⌘E` Export Studio, `⌘[` / `⌘]` session stepping, `⌘0` latest session jump, `⌘L` ZH/EN toggle, `⌘T` theme cycle, and a quiet iPad-only bottom shortcut hint bar.
- **Wave A Visual Audit Remediation (4/4 CI R4 Defects Resolved)**:
  - Fixed iPad Rotation Extremes strip truncation by relocating `% Δ` badges to the eyebrow row (`ipad_03_rotation_dark`).
  - Fixed iPad 4-column Overview 8-KPI Ribbon clipping (`Call/Put 比` / `51.1% 量 · 43.9% 权`) and removed the redundant plain-text hero subline (`ipad_01_overview_light`).
  - Capped `1×` Rotation Scatter pills to top-10 (+ selected) and elevated Lane Centroid badges with expanded collision-repulsion margin (`iphone_06b_rotation_scatter_trails`).
- **Release & Test Hardening**: Bumped `MARKETING_VERSION: "1.06"` (`CURRENT_PROJECT_VERSION: "7"`), updated bilingual `v1.06 → v1.00` changelog, and expanded unit suite to **155 tests**.
- **Verification Gate**: Full 155-test unit suite + 5/5 iPhone 16 Pro & 5/5 iPad Pro 13" M4 UI runs with zero compiler warnings and visual audit of Wave B captures.

### `v1.07` — Side-by-Side Two-Session Diff Comparator & Historical Regime Jump Presets
- **Side-by-Side Session Diff**: Compare any two of the 576 archived trading sessions across Volume, Premium, Cross-Lane Hedge Split, Intraday Opening/Midday/Closing share shift, and Top-10 ticker rank movers.
- **Historical Regime Jump Presets**: One-tap calendar drawer jumps to historical extreme days (top volume, extreme CP, panic flush, opex peaks).
- **Verification Gate**: Deterministic session diff math & US holiday calendar continuity tests.

### `v1.08` — Intraday Microstructure Replay & Relay Path Animator
- **Session Tape Replay**: Scrub or step through the 13 half-hour buckets (`09:30` → `15:30`) to watch volume concentration, opening lead (`TSLA 37.9%`), midday hold (`VIX 42.9%`), closing lift (`ANT +14.8pt`), and the `SPY → SPXW` relay unfold chronologically.
- **Shock Inspector**: Dedicated breakdown of the Peak Shock Slot (`12:30 +62.5%`), Defensive CP trough, and Call Chase peak with deviation tape annotation.
- **Verification Gate**: Replay state machine determinism tests and Reduce Motion accessibility compliance audit.

### `v1.09` — Accessibility, Dynamic Type AAA & Performance Profiling Hardening
- **Dynamic Type & VoiceOver**: Full `AX` labels on every chart bar, heatmap cell, rotation bubble, and flow row; graceful single-column reflow at `AccessibilityExtraLarge` text sizes without clipping.
- **Color-Blind Safe Polarity**: Secondary geometric indicators (`▲` warm / `▼` cool / `◆` extreme) paired with terracotta/cobalt fills so every signal remains unambiguous under deuteranopia/protanopia.
- **Cold-Launch & Memory Budget**: Sub-250ms first-frame paint on embedded baseline, `< 90MB` peak memory during 576-session scrubbing and PNG/Card export.
- **Verification Gate**: XCUITest accessibility audit (`performAccessibilityAudit()`), memory & launch-time checks.

### `v1.10` — App Store Release Readiness, Automated Screenshot Pipeline & Public Changelog
- **In-App Changelog & Transparency Sheet**: Complete bilingual `v1.00`–`v1.10` release notes, data attribution (`Curated by 口罩哥 | KZG Option House`), Massive.com optional BYOK privacy pledge (zero telemetry, Keychain-only storage), and legal/disclaimer sheet.
- **App Store Assets**: 6.9" iPhone + 13" iPad Pro verified Simulator screenshots in both EN & ZH, Privacy Nutrition Labels (`Data Not Collected`), and TestFlight / App Store Connect release validation.
- **Verification Gate**: Full CI green run (Unit + UI + Snapshot Visual Audit + Archive Release Build with zero warnings).
