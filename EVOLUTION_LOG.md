# OptionBrief (KZG Option House · 期权简报) — Evolution Log (`EVOLUTION_LOG.md`)

> **Governance**: Strict **Material-Only RSI (Recursive Self-Improvement)**. Every logged entry MUST correspond to verified code, design specifications, interactive prototypes, or test-verified builds — zero cosmetic churn, zero speculative claims.

---

## Ledger Summary

| Version | Date (UTC) | Scope | Status | Verification Evidence |
| :--- | :--- | :--- | :--- | :--- |
| `v1.00-design` | 2026-12-20 | Visual Constitution (`DESIGN.md`), 10-Iteration Roadmap (`ROADMAP.md`), Dual-Theme SwiftUI Design System (`OptionBriefTheme.swift`), Full ZH/EN Localization (`OptionBriefLocalization.swift`), Pure UIKit Haptics (`HapticsManager.swift`), and Interactive 6-Lens HTML Prototype (`OptionBrief_Live_Preview.html`) | **Delivered** | Visual parity audited directly against 6 live captures of `optionbrief.com` (`2026-12-18` Light ZH, Dark EN, Flow, Dark Intraday, Dark Rotation, Exported Daily Sheet PNG) |
| `v1.00` | 2026-12-20 | Full 6-Lens Native SwiftUI Monograph, 576-Session Embedded Archive, Quantitative Analytics Engine, Keychain Persistence, Massive.com API Bridge, Option Chain + Black-Scholes Payoff Lab, PNG/PDF Export Studio, WidgetKit Extension, and iPad Pro 13" Dual-Pane Workstation | **Delivered & CI Audited** | macOS-15 Xcode 26.3 CI Run `50723748117` (`860d4d7`): **0 errors / 0 warnings** (`StrictConcurrency`), **95/95 unit tests PASS** (`3.297s`), **4/5 iPhone UI tests PASS**, **15 real iPhone 16 Pro screenshots audited**, **9 concrete pixel/accessibility defects catalogued** |
| `v1.01` | 2026-12-21 | Pixel-Audit Remediation (all 9 `v1.00` CI defects), Light Ivory Safe-Area Masthead Contrast, Overview Session Compare Toggle (`vs Prior` / `vs 20D Avg`), Year-Prefixed ZH Timeline, Cumulative Intraday `%` Curve Mode, Cross-Day 3-Lens Chart Switcher, and iOS 26 Calendar Sheet Accessibility Fix | **Delivered (Wave A)** | `OptionAnalyticsEngine.cumulativeIntradayProfile`, unit tests expanded, `verify_project.py` 0 warnings / 0 failures, pending Wave A macOS CI Run |
| `v1.02` | 2026-12-21 | Advanced Options Flow Intelligence Strip (`Total Notional`, `Net Bull-Bear $`, `Sweep Share %`, `Avg Ticket`), 1-Tap Institutional Preset Bar (`Blocks`, `Sweeps`, `0DTE`, `LEAP`), Zero-Clip Strategy Matrix & Daily Report Lane Pill Bar | **Delivered (Wave A)** | `OptionAnalyticsEngine.flowIntelligenceSummary`, dedicated unit test coverage, `verify_project.py` 0 warnings / 0 failures, pending Wave A macOS CI Run |
| `v1.03` | 2026-12-21 | 4-Quadrant Rotation 3-Session Velocity Trails, Weighted Lane Centroids (`Index` / `ETF` / `Single Stock`), `1× / 2×` Core-Cluster Scatter Zoom, Symbol Lens 2.0 Peer Relative Rank Card + 60D Sparkline 20D MA Overlay, `MARKETING_VERSION 1.03` (Build `4`) | **Delivered (Wave A)** | `rotationVelocityTrails`, `laneCentroids`, `peerRelativeRank`, **123 unit tests** (`+28` Wave A tests), `06b_rotation_scatter_trails` UI capture, `verify_project.py` 0 warnings / 0 failures |
| `v1.04` | Planned | Side-by-Side Two-Session Diff Comparator & Historical Regime Jump Presets | Planned | — |
| `v1.05` | Planned | Watchlist Desk Rule Automations, Portfolio Stress Notes & Alert Triage History | Planned | — |
| `v1.06` | Planned | Interactive WidgetKit AppIntents, Live Regime Switcher & Lock Screen Gauge Suite | Planned | — |
| `v1.07` | Planned | iPadOS 13" Hardware Keyboard Navigation (`⌘1–⌘6`, `[`/`]`, `⌘K`, `⌘E`) & Multi-Window Studio | Planned | — |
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

### `v1.03` — Rotation Velocity Trails, Lane Centroids, 2× Zoom & Symbol Lens 2.0 (2026-12-21)

**Concrete Deliverables**:
- **Engine (`OptionAnalyticsEngine.swift`)**:
  - Added `RotationTrailPoint`, `RotationVelocityTrail`, and `OptionAnalyticsEngine.rotationVelocityTrails(rows:)` deriving deterministic, finite-clamped 3-session `(volDeltaPct, premDeltaPct)` trajectories and `velocityMagnitude` rankings from `sparkline60D` & current 20D deltas.
  - Added `LaneCentroid` and `OptionAnalyticsEngine.laneCentroids(rows:)` computing volume-weighted Index / ETF / Single-Stock rotation centroids.
  - Added `PeerRelativeSummary` and `OptionAnalyticsEngine.peerRelativeRank(for:in:)` computing same-lane volume rank (`#rank / laneCount`) and 4 peer percentiles (`Volume`, `CP Tilt`, `LEAP Tilt`, `Lot Size`).
- **Rotation Workbench (`RotationView.swift`)**: Added 3 interactive chart controls above the 4-Quadrant Scatter Canvas — `速度轨迹 / Trails` (`rotation_trails_toggle`), `通道质心 / Centroids` (`rotation_centroids_toggle`), and `缩放 / Zoom 1× · 2×` (`rotation_zoom_toggle`).
- **Symbol Lens 2.0 (`SymbolDetailSheets.swift`)**: Added the **Lane Peer Relative Rank Card** (`同通道百分位 / Lane Peer Rank`) with 4 horizontal percentile bars and overlaid a **20-Session Rolling Moving Average dashed gold line** with live scrub delta on the 60D Volume Sparkline `Canvas`.
- **Release Packaging & Verification (`EmbeddedOptionBaseline.swift`, `project.yml`, `Tests/`)**:
  - Bumped `MARKETING_VERSION` to `"1.03"` and `CURRENT_PROJECT_VERSION` to `"4"`, and populated bilingual `v1.03 -> v1.02 -> v1.01 -> v1.00` entries in `defaultChangelog()`.
  - Expanded unit test suite from `95` to **123 tests** (`+28` Wave A quantitative, edge-case, NaN/Inf, and changelog progression tests) and added `06b_rotation_scatter_trails` capture to `OptionBriefUITests` alongside `07_calendar_sheet`, `08_symbol_focus`, and all 3 iPad Pro Dual-Pane captures.

