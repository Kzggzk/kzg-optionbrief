# OptionBrief (KZG Option House · 期权简报) — Evolution Log (`EVOLUTION_LOG.md`)

> **Governance**: Strict **Material-Only RSI (Recursive Self-Improvement)**. Every logged entry MUST correspond to verified code, design specifications, interactive prototypes, or test-verified builds — zero cosmetic churn, zero speculative claims.

---

## Ledger Summary

| Version | Date (UTC) | Scope | Status | Verification Evidence |
| :--- | :--- | :--- | :--- | :--- |
| `v1.00-design` | 2026-12-21 | Visual Constitution (`DESIGN.md`), 10-Iteration Roadmap (`ROADMAP.md`), Dual-Theme SwiftUI Design System (`OptionBriefTheme.swift`), Full ZH/EN Localization (`OptionBriefLocalization.swift`), Pure UIKit Haptics (`HapticsManager.swift`), and Interactive 6-Lens HTML Prototype (`OptionBrief_Live_Preview.html`) | **Delivered** | Visual parity audited directly against 6 live captures of `optionbrief.com` (`2026-12-18` Light ZH, Dark EN, Flow, Dark Intraday, Dark Rotation, Exported Daily Sheet PNG) |
| `v1.00-core` | Pending | Core Data Models, 576-Session Embedded Baseline, Quantitative Analytics Engine, Keychain Persistence, Massive.com API Bridge, and 6-Lens Native SwiftUI Views | In Progress (Parallel Swarm) | Pending Xcode Unit + Simulator UI Build |
| `v1.01` | Planned | Symbol Focus Sheet & Live Massive.com Options Chain + Greeks | Planned | — |
| `v1.02` | Planned | High-DPI Monograph Daily Sheet PNG & Multi-Page PDF Exporter | Planned | — |
| `v1.03` | Planned | Multi-Leg Strategy Payoff Lab & Black-Scholes Greeks Simulator | Planned | — |
| `v1.04` | Planned | 576-Session Trading Calendar Drawer & Session Diff Comparator | Planned | — |
| `v1.05` | Planned | Custom Watchlist Desks, Symbol Notes & Local Alert Rules Engine | Planned | — |
| `v1.06` | Planned | WidgetKit Home Screen (Small/Medium/Large) & Lock Screen Suite | Planned | — |
| `v1.07` | Planned | iPadOS 13" Multi-Column Studio Layout & Keyboard Shortcuts | Planned | — |
| `v1.08` | Planned | Intraday 13-Slot Microstructure Replay & Relay Path Animator | Planned | — |
| `v1.09` | Planned | Accessibility VoiceOver/Dynamic Type AAA & Cold-Launch Profiling | Planned | — |
| `v1.10` | Planned | App Store Release Readiness, Bilingual Screenshots & Release Archive | Planned | — |

---

## Detailed Iteration Entries

### `v1.00-design` — Financial Monograph Design Architecture & Live Prototype (2026-12-21)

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
