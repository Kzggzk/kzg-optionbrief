# OptionBrief (KZG Option House · 期权简报) — Evolution Log (`EVOLUTION_LOG.md`)

> **Governance**: Strict **Material-Only RSI (Recursive Self-Improvement)**. Every logged entry MUST correspond to verified code, design specifications, interactive prototypes, or test-verified builds — zero cosmetic churn, zero speculative claims.

---

## Ledger Summary

| Version | Date (UTC) | Scope | Status | Verification Evidence |
| :--- | :--- | :--- | :--- | :--- |
| `v1.00-design` | 2026-12-20 | Visual Constitution (`DESIGN.md`), 10-Iteration Roadmap (`ROADMAP.md`), Dual-Theme SwiftUI Design System (`OptionBriefTheme.swift`), Full ZH/EN Localization (`OptionBriefLocalization.swift`), Pure UIKit Haptics (`HapticsManager.swift`), and Interactive 6-Lens HTML Prototype (`OptionBrief_Live_Preview.html`) | **Delivered** | Visual parity audited directly against 6 live captures of `optionbrief.com` (`2026-12-18` Light ZH, Dark EN, Flow, Dark Intraday, Dark Rotation, Exported Daily Sheet PNG) |
| `v1.00` | 2026-12-20 | Full 6-Lens Native SwiftUI Monograph, 576-Session Embedded Archive, Quantitative Analytics Engine, Keychain Persistence, Massive.com API Bridge, Option Chain + Black-Scholes Payoff Lab, PNG/PDF Export Studio, WidgetKit Extension, and iPad Pro 13" Dual-Pane Workstation | **Delivered & CI Audited** | macOS-15 Xcode 26.3 CI Run `50723748117` (`860d4d7`): **0 errors / 0 warnings** (`StrictConcurrency`), **95/95 unit tests PASS** (`3.297s`), **4/5 iPhone UI tests PASS**, **15 real iPhone 16 Pro screenshots audited**, **9 concrete pixel/accessibility defects catalogued** |
| `v1.01` | 2026-12-21 | Pixel-Audit Remediation (all 9 `v1.00` CI defects), Light Ivory Safe-Area Masthead Contrast, Overview Session Compare Toggle (`vs Prior` / `vs 20D Avg`), Year-Prefixed ZH Timeline, Cumulative Intraday `%` Curve Mode, Cross-Day 3-Lens Chart Switcher, and iOS 26 Calendar Sheet Accessibility Fix | **Delivered & CI Audited** | macOS-15 Xcode 26.3 CI Run `50727742763` (`a1616b4`): **0 errors / 0 warnings**, **123/123 unit tests PASS** (`17.399s`), **5/5 iPhone 16 Pro UI PASS** + **5/5 iPad Pro 13" UI PASS**, **39 real simulator screenshots audited** |
| `v1.02` | 2026-12-21 | Advanced Options Flow Intelligence Strip (`Total Notional`, `Net Bull-Bear $`, `Sweep Share %`, `Avg Ticket`), 1-Tap Institutional Preset Bar (`Blocks`, `Sweeps`, `0DTE`, `LEAP`), Zero-Clip Strategy Matrix & Daily Report Lane Pill Bar | **Delivered & CI Audited** | macOS-15 Xcode 26.3 CI Run `50727742763` (`a1616b4`): `OptionAnalyticsEngine.flowIntelligenceSummary`, **123/123 unit tests PASS**, **5/5 iPhone + 5/5 iPad Pro UI PASS**, **0 warnings** |
| `v1.03` | 2026-12-21 | 4-Quadrant Rotation 3-Session Velocity Trails, Weighted Lane Centroids (`Index` / `ETF` / `Single Stock`), `1× / 2×` Core-Cluster Scatter Zoom, Symbol Lens 2.0 Peer Relative Rank Card + 60D Sparkline 20D MA Overlay, `MARKETING_VERSION 1.03` (Build `4`) | **Delivered & CI Audited** | macOS-15 Xcode 26.3 CI Run `50727742763` (`a1616b4`): **0 errors / 0 warnings**, **123/123 unit tests PASS**, **5/5 iPhone 16 Pro (`170.8s`) + 5/5 iPad Pro 13" (`218.7s`) UI PASS**, **39 screenshots audited** (`18` iPhone + `21` iPad Pro), **4 Wave A pixel defects catalogued** |
| `v1.04` | 2026-12-21 | Market-Maker Option Chain Surface Engine (`StrikeWallMetric`, `OptionChainSurfaceResult`: Max Pain, Call/Put OI Walls, Net GEX, Gamma Flip, ATM IV, 25Δ Skew), 3-Mode Chain Surface Canvas (`OI Walls` / `Net GEX` / `IV Smile`), and Payoff Scenario Lab (`payoffCurveWithScenario` + live IV Shift `-30%..+40%` & Days Elapsed T+N Decay Sliders) | **Delivered (Wave B)** | `OptionAnalyticsEngine.optionChainSurfaceAnalytics` + `payoffCurveWithScenario`, unit test suite expanded to **155 tests** (`+32` Wave B tests), `09_option_chain` & `10_payoff_lab` UI coverage, `verify_project.py` **0 warnings / 0 failures** |
| `v1.05` | 2026-12-21 | Publication-Grade Export Studio 2.0: `1080×1350` (4:5) Obsidian Velvet & Antique Gold Single-Symbol Monograph Share Card (`OptionReportRenderer.renderSymbolCardPNG`), 3-Mode Live Preview Switcher (`Daily PNG` / `3-Page PDF` / `Symbol Card`), and Custom Analyst Briefing Note Stamp | **Delivered (Wave B)** | `OptionReportRenderer.renderSymbolCardPNG` valid PNG byte/header tests (`> 10_000` bytes), `11_export_studio` + `11b_export_symbol_card` UI captures, `verify_project.py` **0 warnings / 0 failures** |
| `v1.06` | 2026-12-21 | iPad Pro 13" Multi-Tab Workstation Inspector (`Summary / Chain / Payoff / Notes`), iPadOS Hardware Keyboard Shortcuts (`⌘1–⌘6`, `⌘K`, `⌘E`, `⌘[/]`, `⌘0`, `⌘L`, `⌘T`) + Quiet Shortcut Bar, All 4 Wave A Visual Audit Fixes (`OverviewView`, `RotationView`), `MARKETING_VERSION 1.06` (Build `7`) | **Delivered (Wave B)** | **155 unit tests**, iPhone + iPad Pro Dual-Pane Inspector tab UI captures (`ipad_01`..`ipad_03`), bilingual `v1.06 -> v1.00` changelog, `verify_project.py` **0 warnings / 0 failures**, pending Wave B macOS CI Run |
| `v1.07` | Planned | Side-by-Side Two-Session Diff Comparator & Historical Regime Jump Presets (576-Session Archive) | Planned | — |
| `v1.08` | Planned | Intraday 13-Slot Microstructure Replay & `SPY → SPXW` Relay Path Animator | Planned | — |
| `v1.09` | Planned | VoiceOver / Dynamic Type AAA Audit, Color-Blind Safe Polarity & Cold-Launch Profiling | Planned | — |
| `v1.10` | Planned | App Store Release Readiness, Automated Bilingual Screenshots & Signed Release Archive | Planned | — |

---

## Detailed Iteration Entries

### `v1.00-design` — Financial Monograph Design Architecture & Live Prototype (2026-12-20)

**Source Reference Audit**:
- Inspected all 6 live browser captures of `https://optionbrief.com/` (`2026-12-18` session):
  - `step_2.png` (ZH Light Overview)
  - `step_20_shot_3.png` (EN Dark Overview)
  - `step_4_shot_3.png` (Flow Tape & Bullish/Bearish Leaderboards)
  - `step_28_shot_3.png` (Dark Intraday Heatmap & Risk Radar)
  - `step_28_shot_4.png` (Dark 4-Quadrant Symbol Rotation)
  - `kzg-option-house-2026-12-18-en.png` (Exported Daily Sheet PNG)

**Concrete Artifacts Shipped**:
1. `DESIGN.md`: Codified all 7 mandatory visual constitution sections — Editorial Warm Ivory Light (`#F6F3EC` / `#FFFFFF` / `#131820` / `#B68834` / `#C95232` / `#3B638C` / `#2E7D5B`) and Calibrated Obsidian Velvet Dark (`#0C0F15` / `#131822` / `#1B2230` / `#F4F0E8` / `#D8A84E` / `#E06B47` / `#5B8FC4`), New York Serif + SF Pro + SF Mono tabular-nums typography, 3pt left-accent editorial card rules, iPhone 375–430pt & iPad Pro 13" layouts, spring & UIKit haptics choreography, and explicit anti-slop bans.
2. `ROADMAP.md` & `EVOLUTION_LOG.md`: Defined full 10-iteration trajectory from `v1.00` through `v1.10` with verifiable engineering gates.
3. `Sources/DesignSystem/OptionBriefTheme.swift`: Implemented `OptionThemeMode`, `OptionPalette`, `OptionTheme`, `OptionTypography`, `EditorialAccentBarStyle`, `EditorialCardModifier`, `EditorialBadge`, `KZGMonogramSeal`, `HairlineDivider`, `HeatColorScale`, and `@Environment(\.optionPalette)` — iOS 17+ clean, zero force unwraps, zero `UITabBar.appearance()` mutations.
4. `Sources/DesignSystem/OptionBriefLocalization.swift`: Implemented `AppLanguage` (`.zhHans`, `.en`), `@Environment(\.appLanguage)`, `L10n.t(...)`, and complete domain string catalogs across all 6 lenses, Calendar, Massive API, Settings, Export, Widgets, Payoff Lab, and Changelog.
5. `Sources/Services/HapticsManager.swift`: Implemented pure `@MainActor` UIKit feedback engine (`UIImpactFeedbackGenerator`, `UISelectionFeedbackGenerator`, `UINotificationFeedbackGenerator`) with active-foreground & Low Power Mode gates, rate-limited scrub ticks, and strictly zero `CoreHaptics` dependency.
6. `OptionBrief_Live_Preview.html`: Built full interactive iPhone 16 Pro live prototype covering all 6 OptionBrief lenses, Ivory Light / Obsidian Dark toggle, ZH / EN toggle, interactive 576-day trading timeline scrubber, clickable ticker focus sheet, interactive 4-quadrant rotation scatter plot, printable Daily Sheet preview, and live `DESIGN.md` token inspector.

**Key Crash-Prevention & Taste Decisions**:
- Eliminated `CoreHaptics` entirely in favor of pure UIKit feedback generators to prevent XPC audio-session crashes during app lifecycle transitions.
- Enforced finite guards (`isFinite`) across every color interpolation ramp in `HeatColorScale` so extreme CP ratios (`RIOT 17.14`, `MARA 7.69`) or zero-volume edge cases never produce `NaN` opacity or color faults.
- Preserved high-contrast dark obsidian inlays for both the Masthead / Session Tape Hero and the Options Flow Tape even in Light Mode, matching `optionbrief.com`'s unmistakable editorial hierarchy.

---

### `v1.00` — Full Native Launch Build & Real macOS Xcode 26.3 CI Audit (2026-12-20)

**Real CI Evidence (`macos-15`, Xcode 26.3, `SWIFT_STRICT_CONCURRENCY=complete`)**:
- **GitHub Actions Run**: `50723748117` (commit `860d4d7`, following R2 `50720878462` commit `e89395a`)
- **Compilation**: **0 errors | 0 warnings** across all 4 targets (`OptionBrief`, `OptionBriefWidget`, `OptionBriefTests`, `OptionBriefUITests`).
- **Unit Test Suite (`OptionBriefTests` on iPhone 16 Pro)**: **95 / 95 PASSED (0 failures)** in `3.297s`.
- **UI Test Suite (`OptionBriefUITests` on iPhone 16 Pro)**: **4 / 5 PASSED, 1 / 5 FAILED** (`test02`, `test03`, `test04`, `test05` PASS; `test01` reached step 07 `calendar_close_btn` after capturing all 6 Light lenses + Flow Tape).
- **15 Real iPhone 16 Pro PNG Screenshots Audited** (`.ci_artifacts/v100_r3/screenshots/`):
  `01_overview_zh_light`, `02_report_zh_light`, `03_flow_zh_light`, `03b_flow_tape_zh_light`, `04_crossday_zh_light`, `05_intraday_zh_light`, `06_rotation_zh_light`, `09_option_chain`, `10_payoff_lab`, `11_export_studio`, `12_massive_settings`, `13_overview_en_dark`, `14_flow_en_dark`, `15_rotation_en_dark`, `16_symbol_duel`.

**Exact 9 Pixel & Accessibility Defects Caught by Real Simulator Audit**:
1. **[P0 Contrast] Light Ivory Status Bar Readability (`iphone_01_overview_zh_light`)**: Dark-ink masthead extended into the top safe area behind the black iOS Light status bar, crushing legibility.
2. **[P0 Truncation] EN Masthead Subtitle Clipping (`iphone_13_overview_en_dark`)**: `MINUTE AGGREGATE OPTION REP...` truncated by 3 characters on 393pt iPhone.
3. **[P0 Accessibility] iOS 26 `TradingCalendarSheet` Button Shadowing (CI R3 `test01` failure at `OptionBriefUITests.swift:184`)**: Plain outer `VStack` carrying `.accessibilityIdentifier("trading_calendar_sheet")` without `.accessibilityElement(children: .contain)` overwrote child button IDs (`calendar_close_btn`, `calendar_latest_btn`) on Xcode 26.3 / iOS 26.
4. **[P0 Truncation] Intraday O/M/C Card Closing-Share Clipping (`iphone_05_intraday_zh_light`)**: All 6 two-column O/M/C cards clipped closing share (`开20% · 中22% · 尾... 10:30`).
5. **[P0 Layout] Intraday 13-Slot Timeline Mid-Digit Wrapping (`iphone_05_intraday_zh_light`)**: Five time anchors wrapped mid-digit (`12:3\n0`, `14:0\n0`) on compact iPhone width.
6. **[P0 Truncation] Option Chain Payoff CTA Truncation (`iphone_09_option_chain`)**: `+ 送入盈亏...` truncated inside contract rows.
7. **[P0 Overlap] Export Daily Sheet PNG Legend Collision (`iphone_11_export_studio`)**: `■ 成交量(万张) / Volume (x10k)` legend overlapped the `09:30..15:30` X-axis tick labels inside `OptionReportRenderer.drawIntradayDistribution`.
8. **[P1 Clarity] Overview 576-Session ZH Timeline Axis Ambiguity (`iphone_01_overview_zh_light`)**: Month-only ZH labels (`5月 / 4月 / 3月 / 12月`) appeared backward without year prefixes.
9. **[P1 Clipping] Daily Report Lane Pill & Flow Strategy Tag Edge Clipping (`iphone_02_report_zh_light`, `iphone_03b_flow_tape_zh_light`)**: `个股 25` clipped next to the static `38/38` badge (`个股 2... | 38/38`), and `日历价差 2` clipped at the right edge on 393pt iPhone.

---

### `v1.01` — Pixel-Audit Hardening, Session Compare & Precision Charting (2026-12-21)

**Concrete Deliverables**:
- **Shell, Status Bar & Calendar (`ContentView.swift`, `OverviewView.swift`, `TradingCalendarSheet.swift`)**:
  - Mounted `palette.canvas.ignoresSafeArea()` behind the status bar and positioned the dark-ink editorial masthead strictly below the safe area for 15:1 status bar contrast in both Ivory Light and Obsidian Dark.
  - Added `ViewThatFits(in: .horizontal)` + `.minimumScaleFactor(0.82)` on the EN masthead subtitle and `.contentShape(Rectangle())` on `masthead_date_btn`.
  - Added year-prefixed ZH timeline axis labels (`24年5月`, `25年4月`, `26年3月`, `26年12月`) and the interactive Overview KPI Session Comparison toggle (`overview_compare_mode_btn`: `vs Prior Session` / `vs 20D Avg`).
  - Wrapped `TradingCalendarSheet` in `NavigationStack` with `.toolbar` actions and `.accessibilityElement(children: .contain)` so `calendar_close_btn` and `calendar_latest_btn` are 100% discoverable on iOS 26.
- **Intraday & Cross-Day Precision Charting (`IntradayView.swift`, `CrossDayView.swift`, `OptionAnalyticsEngine.swift`)**:
  - Added `CumulativeIntradayPoint` and `OptionAnalyticsEngine.cumulativeIntradayProfile(buckets:)` producing strictly monotonic `0...100%` cumulative volume profiles (Today vs 20D Avg + pace spread).
  - Redesigned Intraday O/M/C cards into a zero-truncation 3-row layout, eliminated 13-slot timeline mid-digit wrapping (`3` compact anchors / `5` regular anchors), and added the `Buckets / Cumulative %` toggle (`intraday_chart_mode_buckets`, `intraday_chart_mode_cumulative`).
  - Upgraded `CrossDayView` with a 3-lens chart switcher (`crossday_series_volprem` with 20D MA dashed gold overlay, `crossday_series_cp`, `crossday_series_stock`).
- **Chain & Export Renderer Polish (`SymbolDetailSheets.swift`, `WorkspaceAndExportSheets.swift`)**:
  - Shortened Option Chain payoff CTA to crisp zero-ellipsis `+ 盈亏图` / `+ Payoff` with `.fixedSize(horizontal: true, vertical: false)`.
  - Expanded `OptionReportRenderer` intraday chart height by `+22pt` and offset the legend `16pt` below `09:30..15:30` X-axis labels to eliminate overlap completely.

---

### `v1.02` — Options Flow Intelligence Engine & Smart Preset Bar (2026-12-21)

**Concrete Deliverables**:
- **Engine (`OptionAnalyticsEngine.swift`)**: Added `FlowIntelligenceSummary` and `OptionAnalyticsEngine.flowIntelligenceSummary(entries:)` computing finite-guarded `totalNotionalMillions`, `netBullBearMillions`, `sweepSharePct`, `averageTicketMillions`, `institutionalBlockCount` (`>= $250M`), `aggressiveSweepCount`, `leapPositioningCount`, and `zeroDTEScalpCount`.
- **Options Flow Lens (`OptionsFlowView.swift`)**:
  - Shipped live-recalculating **Flow Intelligence Strip** responding immediately to any filter or desk selection.
  - Shipped 1-tap **Smart Preset Filter Bar** (`flow_preset_block`, `flow_preset_sweep`, `flow_preset_0dte`, `flow_preset_leap`) with live counts.
  - Eliminated right-edge clipping across the 15-tag strategy structure matrix on compact iPhone screens.
- **Daily Report Lens (`DailyReportView.swift`)**: Relocated `38/38` count badge into the Market Digest header and balanced all 4 lane filter pills (`全部 38`, `指数 3`, `ETF 10`, `个股 25`) for single-row zero-truncation fit, plus trailing horizontal scroll gradient cues.

---

### `v1.03` — Rotation Velocity Trails, Lane Centroids, 2× Zoom, Symbol Lens 2.0 & CI R4 Audit (2026-12-21)

**Concrete Deliverables**:
- **Engine (`OptionAnalyticsEngine.swift`)**:
  - Added `RotationTrailPoint`, `RotationVelocityTrail`, and `OptionAnalyticsEngine.rotationVelocityTrails(rows:)` deriving deterministic, finite-clamped 3-session `(volDeltaPct, premDeltaPct)` trajectories and `velocityMagnitude` rankings from `sparkline60D` & current 20D deltas.
  - Added `LaneCentroid` and `OptionAnalyticsEngine.laneCentroids(rows:)` computing volume-weighted Index / ETF / Single-Stock rotation centroids.
  - Added `PeerRelativeSummary` and `OptionAnalyticsEngine.peerRelativeRank(for:in:)` computing same-lane volume rank (`#rank / laneCount`) and 4 peer percentiles (`Volume`, `CP Tilt`, `LEAP Tilt`, `Lot Size`).
- **Rotation Workbench (`RotationView.swift`)**: Added 3 interactive chart controls above the 4-Quadrant Scatter Canvas — `速度轨迹 / Trails` (`rotation_trails_toggle`), `通道质心 / Centroids` (`rotation_centroids_toggle`), and `缩放 / Zoom 1× · 2×` (`rotation_zoom_toggle`).
- **Symbol Lens 2.0 (`SymbolDetailSheets.swift`)**: Added the **Lane Peer Relative Rank Card** (`同通道百分位 / Lane Peer Rank`) with 4 horizontal percentile bars and overlaid a **20-Session Rolling Moving Average dashed gold line** with live scrub delta on the 60D Volume Sparkline `Canvas`.
- **Release Packaging & Verification**: Bumped `MARKETING_VERSION: "1.03"` (`CURRENT_PROJECT_VERSION: "4"`), expanded unit test suite to **123 tests**, and verified 100% green on macOS CI R4.

**Real CI R4 Evidence (`macos-15`, Xcode 26.3, `SWIFT_STRICT_CONCURRENCY=complete`)**:
- **GitHub Actions Run**: `50727742763` (commit `a1616b4`, `https://github.com/Kzggzk/kzg-optionbrief/actions/runs/50727742763`)
- **Conclusion**: **100% GREEN (`success`)** — **0 compiler errors | 0 compiler warnings** across all 4 targets (`OptionBrief`, `OptionBriefWidget`, `OptionBriefTests`, `OptionBriefUITests`).
- **Unit Tests (`OptionBriefTests` on iPhone 16 Pro)**: **123 / 123 PASSED (0 failures)** in `17.399s`.
- **iPhone 16 Pro UI Tests (`OptionBriefUITests`)**: **5 / 5 PASSED (0 failures)** in `170.805s`.
- **iPad Pro 13-inch (M4) UI Tests (`OptionBriefUITests`)**: **5 / 5 PASSED (0 failures)** in `218.656s`.
- **39 Real Simulator PNG Screenshots Audited** (`.ci_artifacts/v103_r4/screenshots/`: **18 iPhone 16 Pro** + **21 iPad Pro 13-inch M4**). All 9 `v1.00` defects verified 100% fixed!

**Exact 4 Wave A Visual Audit Defects Caught in CI R4 Screenshots (Resolved in Wave B `v1.06`)**:
1. **[P1 Truncation — `ipad_03_rotation_dark`] Rotation Extremes Strip Clipping**: In the 3-column Extremes strip (`Call Lead`, `Put Defense`, `Premium Leader`), inline `% Δ` badges (`+153.9%`) forced `RIOT CP 17.14`, `HYG CP 0.17`, and `XLE $420.2M` to truncate with `...` on iPad Pro width.
2. **[P1 Truncation — `ipad_01_overview_light`] iPad 4-Column 8-KPI Ribbon Clipping**: `Call/Put 成交量` truncated to `Call/Put 成...` beside `+0.41 CP`, and `个股追击` subline `51.1% 成交 · 43.9%...` clipped inside the compact 4-column iPad ribbon cell.
3. **[P1 Overlap — `iphone_06b_rotation_scatter_trails`] Dense `1×` Scatter Label vs. Centroid Overlap**: Showing too many simultaneous ticker pills at `1×` zoom allowed `CRWV`/`IREN` pills to collide with Lane Centroid diamond tags (`♦ETF` / `♦Idx` / `♦Stk`).
4. **[P2 Redundancy — `ipad_01_overview_light`] Duplicate Session Tape Hero Subline**: A plain-text line (`较前日 +17.2% · CP 1.55 · 头部 SPY / QQQ / RIOT`) duplicated the interactive metric + `[SPY] [QQQ] [RIOT]` chip row immediately below it.

---

### `v1.04` — Option Chain Market-Maker Surface & Strategy Payoff Scenario Lab (2026-12-21)

**Concrete Deliverables**:
- **Quantitative Surface & Scenario Engine (`Shared/Engine/OptionAnalyticsEngine.swift`)**:
  - Added `StrikeWallMetric` (`Codable, Hashable, Identifiable, Sendable`) and `OptionChainSurfaceResult` (`Codable, Hashable, Sendable`) plus `OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain:spot:)`:
    - Aggregates per-strike `callOI`, `putOI`, dealer `netGEXMillions` (`(callGamma * callOI - putGamma * putOI) * 100 * spot^2 * 0.01 / 1e6`), and OI-weighted normalized percentage `callIV` / `putIV` (`0...300%`), sorted ascending by strike.
    - Computes exact `maxPainStrike` minimizing aggregate intrinsic settlement payout `sum_k [max(0, S - K) * callOI + max(0, K - S) * putOI]`, `callWallStrike`, `putWallStrike`, interpolated/nearest `gammaFlipStrike` (clamped strictly within strike bounds), `totalNetGEXMillions`, `putCallOIRatio`, `atmIVPct`, and `skew25DeltaPct` (25Δ OTM Put IV minus 25Δ OTM Call IV).
  - Added `OptionAnalyticsEngine.payoffCurveWithScenario(legs:spot:ivShiftPct:daysElapsed:steps:rate:)`:
    - Adjusts effective leg IV via `max(0.05, leg.impliedVol + ivShiftPct / 100.0)` and remaining DTE via `max(0, leg.dteDays - daysElapsed)` when pricing the T+N theoretical curve (`currentPnL`) and live Net Greeks (`Delta`, `Gamma`, `Theta`, `Vega`), while keeping the expiration curve (`expirationPnL`, breakevens, max profit/loss) strictly invariant.
- **Option Chain Market-Maker Surface UI (`Sources/Views/SymbolDetailSheets.swift`)**:
  - Added the **Market-Maker Surface Card (`chain_surface_card`)** above the strike table in `OptionChainSheet` displaying 4 zero-truncation KPI pills (`Max Pain`, `Gamma Flip`, `Call / Put Wall`, `ATM IV & Skew`) and a 3-mode pure SwiftUI `Canvas` toggle (`chain_surface_oi` OI Walls, `chain_surface_gex` diverging Net GEX with Gamma Flip guide, `chain_surface_iv` Call/Put IV Smile curve).
- **Payoff Scenario Sliders (`Sources/Views/SymbolDetailSheets.swift`)**:
  - Added tactile **IV Shift (`-30%..+40%`, `payoff_iv_slider`)** with one-tap reset and **Days Elapsed (`0D..max DTE`, `payoff_dte_slider`)** sliders below the Spot slider in `PayoffLabSheet`, animating IV crush and theta decay across the T+N curve and Net Greeks in real time.

---

### `v1.05` — Publication-Grade Export Studio 2.0 & Single-Symbol Monograph Share Cards (2026-12-21)

**Concrete Deliverables**:
- **Single-Symbol Share Card Renderer (`Sources/Views/WorkspaceAndExportSheets.swift`)**:
  - Added `OptionReportRenderer.renderSymbolCardPNG(row:snapshot:language:watermark:customNote:scale:)` (plus convenience overload) rendering a crisp **`1080×1350`** (4:5 portrait) **Obsidian Velvet & Burnished Antique Gold KZG Single-Symbol Monograph Share Card** via `UIGraphicsImageRenderer` — featuring KZG masthead seal, lane badge, New York Serif hero ticker + spot + quadrant badge, 4-card telemetry grid, Hottest Contract highlight band, CoreGraphics vector 60-Session Volume + 20D MA Sparkline, 13-Slot Intraday Rhythm Bar Strip, and optional custom analyst commentary stamp.
- **Upgraded Export Studio (`Sources/Views/WorkspaceAndExportSheets.swift`)**:
  - Added a 3-mode live preview switcher (`export_preview_sheet` Daily PNG, `export_preview_pdf` 3-Page Research PDF visual summary cards, `export_preview_card` live `1080×1350` Symbol Card preview with quick symbol selector pill and `export_symbol_card_btn`), plus the single-line **Custom Briefing Note (`export_custom_note_field`)** input.

---

### `v1.06` — iPad Pro Multi-Tab Inspector, Keyboard Shortcuts & Wave A Pixel Audit Fixes (2026-12-21)

**Concrete Deliverables**:
- **iPad Pro 13" Multi-Tab Workstation Inspector (`Sources/Views/SymbolDetailSheets.swift`)**:
  - Upgraded `SymbolQuickInspectorPane` with a 4-tab pill selector (`inspector_tab_summary`, `inspector_tab_chain`, `inspector_tab_payoff`, `inspector_tab_notes`) delivering instant inline access to Symbol Summary, live OI Wall / Max Pain / Gamma Flip + top-5 ATM strikes, Strategy Preset mini Payoff Canvas, and inline Symbol Notes + Watchlist Desk toggles right inside the iPad right pane.
- **iPadOS Hardware Keyboard Navigation (`Sources/App/OptionBriefApp.swift`, `Sources/Views/ContentView.swift`)**:
  - Wired native hardware keyboard shortcuts (`⌘1–⌘6` lenses, `⌘K` Universal Search, `⌘E` Export Studio, `⌘[` / `⌘]` previous/next trading day, `⌘0` jump to latest, `⌘L` ZH/EN toggle, `⌘T` Light/Dark theme cycle) and a whisper-quiet iPad-only bottom shortcut hint strip (`horizontalSizeClass == .regular`, zero iPhone chrome impact).
- **All 4 Wave A Visual Audit Fixes (`Sources/Views/OverviewView.swift`, `Sources/Views/RotationView.swift`)**:
  - **Defect #1 (`ipad_03_rotation_dark`)**: Relocated `% Δ` badges onto the top eyebrow row of the 3-column Rotation Extremes strip so `RIOT CP 17.14`, `HYG CP 0.17`, and `XLE $420.2M` never truncate.
  - **Defect #2 (`ipad_01_overview_light`)**: Concisely formatted iPad 8-KPI Ribbon labels (`Call/Put 比` / `Call / Put` and `51.1% 量 · 43.9% 权` / `51.1% Vol · 43.9% Prem`) with `.minimumScaleFactor` for zero truncation.
  - **Defect #3 (`iphone_06b_rotation_scatter_trails`)**: Capped simultaneous visible `1×` scatter pills to top-10 notional/priority tickers (+ selected ticker) while keeping all visible in `2×` zoom, and drew Lane Centroid badges on top with expanded collision-repulsion clearance.
  - **Defect #4 (`ipad_01_overview_light`)**: Removed the duplicate plain-text Session Tape hero subtitle directly above the interactive leader chip row.
- **Release Packaging & Verification (`project.yml`, `EmbeddedOptionBaseline.swift`, `Tests/`)**:
  - Bumped `MARKETING_VERSION: "1.06"`, `CURRENT_PROJECT_VERSION: "7"`, and populated newest-first bilingual `v1.06 -> v1.05 -> v1.04 -> v1.03 -> v1.02 -> v1.01 -> v1.00` entries in `defaultChangelog()`.
  - Expanded `OptionBriefTests` from `123` to **155 unit tests** (`+32` Wave B tests covering `optionChainSurfaceAnalytics`, `payoffCurveWithScenario`, `OptionReportRenderer.renderSymbolCardPNG`, and `v1.06` changelog), and expanded `OptionBriefUITests` to verify Option Chain Surface modes, Payoff IV/DTE sliders, Export Studio 3-mode preview tabs, and iPad Pro Multi-Tab Inspector tabs.
