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

### `v1.04` — Option Chain Market-Maker Surface & Strategy Payoff Scenario Lab (**Delivered — CI Audited**)
- **Market-Maker Surface Engine**: Added `StrikeWallMetric`, `OptionChainSurfaceResult`, and `OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain:spot:)` computing exact **Max Pain**, **Call / Put OI Walls**, per-strike & total **Dealer Net GEX ($M)**, interpolated **Gamma Flip**, **Put/Call OI Ratio**, **ATM IV %**, and **25Δ Volatility Skew**.
- **3-Mode Chain Surface Canvas (`OptionChainSheet`)**: Interactive pure SwiftUI `Canvas` card (`chain_surface_card`) with 4 KPI pills and 3 surface lenses — `OI Walls` (`chain_surface_oi`), diverging `Net GEX` (`chain_surface_gex`), and Call/Put `IV Smile` (`chain_surface_iv`).
- **Payoff Scenario Lab (`PayoffLabSheet`)**: Added `OptionAnalyticsEngine.payoffCurveWithScenario(legs:spot:ivShiftPct:daysElapsed:steps:rate:)` plus tactile **IV Shift (`-30%..+40%`)** and **Days Elapsed (`0D..max DTE`)** sliders bending the T+N theoretical curve and Net Greeks live while keeping expiration payoffs invariant.
- **Verification Gate**: `macos-15` Xcode 26.3 CI Run `50732696097` (`1b03f8f`) — **0 warnings**, **155/155 unit tests PASS**, `09`/`09b`/`09c` & `10`/`10b` iPhone + iPad Pro screenshots audited.

### `v1.05` — Publication-Grade Export Studio 2.0 & Obsidian-Gold Symbol Share Cards (**Delivered — CI Audited**)
- **1080×1350 (4:5) Single-Symbol Monograph Share Card**: Added `OptionReportRenderer.renderSymbolCardPNG(...)` rendering an Obsidian Velvet & Burnished Antique Gold KZG Share Card with hero ticker, 4-card institutional telemetry grid, Hottest Contract band, CoreGraphics vector 60D Volume + 20D MA Sparkline, 13-slot Intraday Rhythm Bar Strip, and optional custom analyst commentary note.
- **3-Mode Live Export Studio (`ExportStudioSheet`)**: Upgraded with instant preview mode tabs (`export_preview_sheet` Daily PNG / `export_preview_pdf` 3-Page Research PDF visual cards / `export_preview_card` live Symbol Card + symbol picker + `export_symbol_card_btn`) and single-line Custom Briefing Note input (`export_custom_note_field`).
- **Verification Gate**: CI Run `50732696097` (`1b03f8f`) — Valid `1080×1350` PNG byte/header tests PASS + `11`/`11b`/`11c` Export Studio iPhone + iPad Pro UI captures audited.

### `v1.06` — iPad Pro Multi-Tab Workstation Inspector, Hardware Keyboard Shortcuts & Wave A Pixel Polish (**Delivered — CI Audited**)
- **iPad Pro 13" Multi-Tab Inspector (`SymbolQuickInspectorPane`)**: Upgraded right workstation pane with 4 live tabs (`inspector_tab_summary`, `inspector_tab_chain`, `inspector_tab_payoff`, `inspector_tab_notes`) for zero-modal inspection of telemetry, Chain OI/GEX/Max Pain + top-5 ATM strikes, mini Strategy Payoff Canvas, and inline Notes & Desk toggles.
- **iPadOS Hardware Keyboard Navigation**: Added `⌘1–⌘6` lens switching, `⌘K` Universal Search, `⌘E` Export Studio, `⌘[` / `⌘]` session stepping, `⌘0` latest session jump, `⌘L` ZH/EN toggle, `⌘T` theme cycle, and a quiet iPad-only bottom shortcut hint bar.
- **Wave A Visual Audit Remediation (4/4 CI R4 Defects Verified Resolved)**:
  - Fixed iPad Rotation Extremes strip truncation by relocating `% Δ` badges to the eyebrow row (`ipad_03_rotation_dark`).
  - Fixed iPad 4-column Overview 8-KPI Ribbon clipping (`Call/Put 比` / `51.1% 量 · 43.9% 权`) and removed the redundant plain-text hero subline (`ipad_01_overview_light`).
  - Capped `1×` Rotation Scatter pills to top-10 (+ selected) and elevated Lane Centroid badges with expanded collision-repulsion margin (`iphone_06b_rotation_scatter_trails`).
- **Verification Gate**: `macos-15` Xcode 26.3 CI Run `50732696097` (`1b03f8f`, Build #7) — **FIRST-SHOT 100% GREEN (`success`)**, **0 errors / 0 warnings**, **155/155 unit tests PASS (`2.843s`)**, **5/5 iPhone 16 Pro (`166.5s`) + 5/5 iPad Pro 13" M4 (`207.3s`) UI PASS**, **52 real simulator screenshots audited** (`23` iPhone + `29` iPad Pro).

### `v1.07` — WidgetKit 2.0 Flow Widget, Rotation Breadth & Atomic Snapshot Sync (**Delivered — Wave C**)
- **3rd Widget (`OptionBriefFlowWidget`)**: Added Small & Medium Top-3 Options Flow Print widgets featuring bullish/bearish rails, strategy tags, expiry pills, champagne-gold notional, and direct `optionbrief://lens/flow` & `optionbrief://symbol/<SYM>` deep links.
- **Upgraded `OptionBriefPulseWidget`**: Surfaced pre-projected Warm/Cool Rotation Breadth (`32W / 6C · 84%`) and Intraday Risk Radar (`Risk 66`) on `.systemMedium` and `.systemLarge` alongside Volume, Premium, C/P, and the 13-slot Canvas silhouette while staying comfortably under the `<12MB` WidgetKit memory ceiling.
- **Atomic Snapshot Sync (`OptionPersistence.swift`, `OptionBriefViewModel.swift`)**: Wired single-shot sanitized `OptionSnapshotCache.writeWidgetSnapshot` + `loadLatestWidgetSnapshot` and debounced `WidgetCenter.shared.reloadAllTimelines()` strictly on date changes and live refreshes (zero disk writes during `init()`).
- **Verification Gate**: Snapshot cache round-trip & sanitization unit tests + strict WidgetKit target boundary isolation verified by `verify_project.py`.

### `v1.08` — Watchlist Desks 2.0, Market-Maker Surface Duel & Trading Journal Markdown (**Delivered — Wave C**)
- **Desk Aggregate Telemetry Engine (`OptionAnalyticsEngine.deskAggregateMetrics`)**: Computes finite-guarded `matchedCount`, `totalVolumeTenK`, `totalPremiumMillions`, volume-weighted `weightedCPRatio`, `warmingCount`, `warmingBreadthPct`, and `topMoverSymbol` / `topMoverDeltaPct`.
- **Daily Report & Watchlist Desks 2.0**: Surfaced the live gold-rail Desk Aggregate Telemetry Ribbon (`report_active_desk_summary`) in `DailyReportView` and per-desk telemetry cards inside `WatchlistDesksSheet`.
- **Market-Maker Surface Duel (`SymbolDuelSheet`)**: Added side-by-side front-expiry `duel_surface_comparison_card` contrasting Max Pain (vs Spot %), Net GEX ($M), Gamma Flip, Call/Put OI Walls, and ATM IV % + 25Δ Skew for both symbols.
- **Trading Journal Markdown Export (`formatTradingJournalMarkdown`)**: Bilingual ZH/EN Markdown exporter combining Session Market Tape, Watchlist Desks telemetry table, and enriched Symbol Research Notes — wired directly into `WatchlistDesksSheet` (`desks_export_journal_btn`) and `ExportStudioSheet` (`export_journal_md_btn`).
- **Verification Gate**: Exhaustive Desk metrics, Trading Journal Markdown, and ViewModel unit coverage + `17_watchlist_desks_v108` UI capture.

### `v1.09` — Red-Team WCAG AA Contrast Audit, Verifier Hardening & `v1.10` Live Interactive Showcase (**Delivered — Wave C**)
- **WCAG AA Luminance Audit (`OptionBriefTheme.swift`, `DESIGN.md`)**: Programmatically verified relative-luminance contrast ratios across every `OptionPalette.ivoryLight` and `OptionPalette.obsidianDark` surface/ink pair (`>= 4.5:1` body, `>= 3.0:1` large/badge) and documented the full audit table in `DESIGN.md`.
- **Hardened Static & Security Gate (`scripts/verify_project.py`)**: Enforced zero deprecated `UIScreen.main` APIs, zero `TODO:`/`FIXME:` unfinished markers, strict WidgetKit target isolation, exact `1024×1024` opaque RGB AppIcon compliance, zero-secret `BackendProxy/optionbrief_proxy.py` validation, and clean semantic `1.xx` versioning.
- **Upgraded `OptionBrief_Live_Preview.html`**: Refreshed standalone interactive iPhone 16 Pro showcase to `v1.10` reflecting the floating editorial masthead, Flow presets, GEX/OI Wall/IV Smile Surface modal, Payoff IV/DTE sliders, Rotation Velocity Trails, and `1080×1350` Obsidian-Gold NVDA Share Card preview.
- **Verification Gate**: `verify_project.py` **0 warnings / 0 failures** + full static red-team audit pass.

### `v1.10` — App Store Launch Edition, 190 Unit Tests, Bilingual Metadata & Signed Release Pipeline (**Delivered — Launch Wave, Build #11**)
- **Complete 11-Version Changelog & Version Packaging**: Bumped `MARKETING_VERSION: "1.10"` (`CURRENT_PROJECT_VERSION: "11"`) and populated newest-first bilingual `v1.10 → v1.00` entries inside `EmbeddedOptionBaseline.defaultChangelog()`.
- **190 Unit Tests & Expanded UI Verification**: Expanded `OptionBriefTests` from `155` to **190 tests** covering Desk metrics, Trading Journal Markdown, full `optionbrief://` deep-link matrix, WidgetKit cache sync, and 11-version changelog integrity; expanded `OptionBriefUITests` with `17_watchlist_desks_v108` and `18_changelog_v110` captures on iPhone 16 Pro and iPad Pro 13" M4.
- **App Store Launch Readiness**: Finalized bilingual `metadata/{en-US,zh-Hans}/` (`release_notes.txt`, `description.txt`, `promotional_text.txt`, `review_notes.txt`), Apple Distribution signing & provisioning profiles, encrypted GitHub Actions signing secrets, signed Release `.ipa` verification workflow (`archive_verify_only`), and live bilingual Privacy Policy & Support pages.
- **Verification Gate**: Full CI green run (`macos-15` Xcode 26.3, 0 warnings, 190/190 unit tests + 5/5 iPhone + 5/5 iPad Pro UI PASS + signed Release archive verification).

