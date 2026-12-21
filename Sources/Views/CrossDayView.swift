import Foundation
import SwiftUI

/// Cross-Day Historical Trends & Market Structure Lens for OptionBrief (KZG Option House · 期权简报).
/// Pure SwiftUI + `Canvas` multi-series charting, architectural lane gauge, pulse/rhythm ribbons,
/// 120-day interactive trading-day temperature matrix, and non-truncating stage diagnostics.
@MainActor
public struct CrossDayView: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum CrossDaySeriesLens: String, CaseIterable, Identifiable, Sendable {
        case volPrem
        case cpDrift
        case stockShare

        var id: String { rawValue }
    }

    @State private var scrubbedPoint: CrossDaySessionPoint? = nil
    @State private var lastScrubbedDateISO: String? = nil
    @State private var inspectedThermalDateISO: String? = nil
    @State private var seriesLens: CrossDaySeriesLens = .volPrem

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    // MARK: - Derived Environment & Analytics

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isZH: Bool {
        lang == .zhHans
    }

    private var isRegularWidth: Bool {
        sizeClass == .regular
    }

    private var snapshot: OptionUniverseSnapshot {
        viewModel.snapshot
    }

    private var series: [CrossDaySessionPoint] {
        viewModel.crossDaySeries
    }

    private var historyUpToSelected: [CrossDaySessionPoint] {
        viewModel.historyUpToSelectedDate
    }

    private var percentiles: SessionPercentilesResult {
        viewModel.sessionPercentiles
    }

    private var stage5D: FiveDayStageSummary {
        viewModel.fiveDayStage
    }

    private var rhythm: ShortMidLongRhythm {
        viewModel.rhythm5_20_60
    }

    private var confirmation: ClosingDayConfirmation {
        viewModel.closingConfirmation
    }

    private var rangePos: RangePositionSummary {
        viewModel.rangePosition
    }

    private var radar: IntradayRiskRadarResult {
        viewModel.intradayRiskRadar
    }

    private var rotation: RotationAnalyticsResult {
        viewModel.rotationAnalytics
    }

    private var activeSeriesPoint: CrossDaySessionPoint? {
        if let scrubbedPoint {
            return scrubbedPoint
        }
        if let selectedISO = viewModel.selectedCrossDayDateISO,
           let match = series.first(where: { $0.dateISO == selectedISO }) {
            return match
        }
        return series.last
    }

    private var windowVolumeDriftPct: Double {
        guard let first = series.first, let last = series.last else { return 0.0 }
        let startVol = OptionAnalyticsEngine.finite(first.totalVolumeTenK)
        let endVol = OptionAnalyticsEngine.finite(last.totalVolumeTenK)
        guard startVol > 1e-6 else { return 0.0 }
        return OptionAnalyticsEngine.finite(((endVol - startVol) / startVol) * 100.0)
    }

    private var windowAvgCP: Double {
        let valid = series.map(\.cpRatio).filter { $0.isFinite && $0 > 0 }
        guard valid.isEmpty == false else { return OptionAnalyticsEngine.finite(snapshot.overallCPRatio, fallback: 1.0) }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    private var windowAvgVol: Double {
        let valid = series.map(\.totalVolumeTenK).filter { $0.isFinite && $0 > 0 }
        guard valid.isEmpty == false else { return OptionAnalyticsEngine.finite(snapshot.totalVolumeTenK) }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    private var windowAvgPrem: Double {
        let valid = series.map(\.premiumBillions).filter { $0.isFinite && $0 > 0 }
        guard valid.isEmpty == false else { return OptionAnalyticsEngine.finite(snapshot.totalPremiumBillions) }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    private var windowAvgStockShare: Double {
        let valid = series.map(\.stockSharePct).filter { $0.isFinite }
        guard valid.isEmpty == false else { return OptionAnalyticsEngine.finite(snapshot.stockLane.sharePct) }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    /// Trailing 20-session volume moving average aligned 1:1 with `series`, computed from full history
    /// so even the leading edge of a 30D window reflects an accurate 20D baseline.
    private var series20DVolumeMA: [Double] {
        guard series.isEmpty == false else { return [] }
        let full = historyUpToSelected.isEmpty ? series : historyUpToSelected
        var maByDate: [String: Double] = [:]
        var rollingWindow: [Double] = []
        rollingWindow.reserveCapacity(20)
        var rollingSum = 0.0

        for pt in full {
            let v = max(0.0, OptionAnalyticsEngine.finite(pt.totalVolumeTenK))
            rollingWindow.append(v)
            rollingSum += v
            if rollingWindow.count > 20 {
                let oldest = rollingWindow.removeFirst()
                rollingSum -= oldest
            }
            let avg = rollingWindow.isEmpty ? v : (rollingSum / Double(rollingWindow.count))
            maByDate[pt.dateISO] = OptionAnalyticsEngine.finite(avg)
        }

        return series.map { pt in
            maByDate[pt.dateISO] ?? max(0.0, OptionAnalyticsEngine.finite(pt.totalVolumeTenK))
        }
    }

    private var activePoint20DVolumeMA: Double {
        let maSeries = series20DVolumeMA
        guard maSeries.isEmpty == false else { return windowAvgVol }
        if let activeISO = activeSeriesPoint?.dateISO,
           let idx = series.firstIndex(where: { $0.dateISO == activeISO }),
           idx < maSeries.count {
            return maSeries[idx]
        }
        return maSeries.last ?? windowAvgVol
    }

    private var windowPercentileForActivePoint: Double {
        guard let point = activeSeriesPoint else { return percentiles.volume.percentile }
        let vols = series.map(\.totalVolumeTenK).filter { $0.isFinite }
        guard vols.isEmpty == false else { return percentiles.volume.percentile }
        let cur = OptionAnalyticsEngine.finite(point.totalVolumeTenK)
        let higher = vols.filter { $0 > cur + 1e-9 }.count
        return OptionAnalyticsEngine.clamped((Double(vols.count - higher) / Double(vols.count)) * 100.0, min: 0.0, max: 100.0)
    }

    private var thermal120Sessions: [CrossDaySessionPoint] {
        let full = snapshot.crossDayHistory
        guard full.isEmpty == false else { return [] }
        let trailing120 = Array(full.suffix(120))
        if trailing120.contains(where: { $0.dateISO == viewModel.selectedDateISO }) {
            return trailing120
        }
        return Array(historyUpToSelected.suffix(120))
    }

    // MARK: - Body

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 14) {
                heroHeaderSection
                crossDayFlowChartCard
                marketStructureCard
                pulseAndRhythmRibbonsSection
                temperatureMatrix120DCard
                diagnosticStageGridSection
            }
            .padding(.horizontal, isRegularWidth ? OptionTheme.horizontalPadding : OptionTheme.compactHorizontalPadding)
            .padding(.vertical, 12)
        }
        .background(palette.canvas.ignoresSafeArea())
        .refreshable {
            await viewModel.refreshLiveData()
        }
        .accessibilityIdentifier("crossday_root_scroll")
        .onChange(of: viewModel.selectedDateISO) { _, _ in
            scrubbedPoint = nil
            lastScrubbedDateISO = nil
            inspectedThermalDateISO = nil
        }
    }

    // MARK: - 1. Dark-Ink Hero Header & Quick Entry Strip

    private var heroHeaderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isRegularWidth {
                HStack(alignment: .top, spacing: 12) {
                    heroInkTitleBox
                        .frame(maxWidth: 320, alignment: .leading)
                    heroFiveKPIGrid
                }
            } else {
                heroInkTitleBox
                heroFiveKPIGrid
            }

            HairlineDivider()

            quickEntryAndHighlightsStrip
        }
        .editorialCard(accent: .gold, padding: 14)
        .accessibilityIdentifier("crossday_hero_card")
    }

    private var heroInkTitleBox: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.t("历史日内数据", "HISTORICAL INTRADAY DATA", lang))
                .font(OptionTypography.eyebrow)
                .tracking(0.8)
                .foregroundStyle(palette.accentGold)

            Text(L10n.t("历史趋势与轮动", "Historical trends and rotation", lang))
                .font(isRegularWidth ? OptionTypography.sessionHeadline : OptionTypography.sessionHeadlineCompact)
                .foregroundStyle(palette.heroInkText)
                .fixedSize(horizontal: false, vertical: true)

            Text(
                L10n.t(
                    "这里查看跨日成交、权利金、轮动象限和日内节奏，重点看量价同升、同步降温和标的扩散。",
                    "Review cross-day volume, premium, rotation quadrants, and intraday rhythm, with focus on warming, cooling, and breadth.",
                    lang
                )
            )
            .font(OptionTypography.caption)
            .foregroundStyle(palette.heroInkMuted)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.heroInkSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.goldHairline, lineWidth: 1)
        )
    }

    private var heroFiveKPIGrid: some View {
        let warmingLeader = rotation.bothWarming.first ?? rotation.warmingRanked.first
        let coolingLeader = rotation.bothCooling.first ?? rotation.coolingRanked.first
        let volLead = snapshot.allRankedRows.max {
            OptionAnalyticsEngine.finite($0.volDelta20DPct) < OptionAnalyticsEngine.finite($1.volDelta20DPct)
        }
        let premLead = snapshot.allRankedRows.max {
            OptionAnalyticsEngine.finite($0.premDelta20DPct) < OptionAnalyticsEngine.finite($1.premDelta20DPct)
        }
        let startISO = series.first?.dateISO ?? snapshot.crossDayHistory.first?.dateISO ?? snapshot.dateISO
        let endISO = series.last?.dateISO ?? snapshot.dateISO
        let totalSessions = max(1, snapshot.crossDayHistory.count)

        let columns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 110), spacing: 8),
                GridItem(.flexible(minimum: 110), spacing: 8),
                GridItem(.flexible(minimum: 110), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 120), spacing: 8),
                GridItem(.flexible(minimum: 120), spacing: 8)
            ]

        return VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: columns, spacing: 8) {
                Button {
                    if let sym = warmingLeader?.symbol {
                        viewModel.focusSymbol(sym, openSheet: true)
                    } else {
                        viewModel.selectLens(.rotation)
                    }
                } label: {
                    heroKPITile(
                        eyebrow: L10n.t("量价同升", "Warming Vol+Prem", lang),
                        value: "\(rotation.bothWarming.count)",
                        detail: warmingLeader?.symbol ?? "--",
                        accent: .terracotta
                    )
                }
                .buttonStyle(.plain)

                Button {
                    if let sym = coolingLeader?.symbol {
                        viewModel.focusSymbol(sym, openSheet: true)
                    } else {
                        viewModel.selectLens(.rotation)
                    }
                } label: {
                    heroKPITile(
                        eyebrow: L10n.t("同步降温", "Cooling", lang),
                        value: "\(rotation.bothCooling.count)",
                        detail: coolingLeader?.symbol ?? "--",
                        accent: .cobalt
                    )
                }
                .buttonStyle(.plain)

                Button {
                    if let sym = volLead?.symbol {
                        viewModel.focusSymbol(sym, openSheet: true)
                    }
                } label: {
                    heroKPITile(
                        eyebrow: L10n.t("成交领头", "Volume Lead", lang),
                        value: volLead?.symbol ?? "--",
                        detail: volLead.map { OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct) } ?? "--",
                        accent: .terracotta
                    )
                }
                .buttonStyle(.plain)

                Button {
                    if let sym = premLead?.symbol {
                        viewModel.focusSymbol(sym, openSheet: true)
                    }
                } label: {
                    heroKPITile(
                        eyebrow: L10n.t("权利金领头", "Premium Lead", lang),
                        value: premLead?.symbol ?? "--",
                        detail: premLead.map { OptionAnalyticsEngine.safeFormatPct($0.premDelta20DPct) } ?? "--",
                        accent: .gold
                    )
                }
                .buttonStyle(.plain)

                if isRegularWidth {
                    Button {
                        viewModel.openCalendar()
                    } label: {
                        heroKPITile(
                            eyebrow: L10n.t("窗口", "Window", lang),
                            value: "\(shortMMDD(startISO)) → \(shortMMDD(endISO))",
                            detail: isZH ? "\(totalSessions) 个交易日" : "\(totalSessions) sessions",
                            accent: .gold
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if isRegularWidth == false {
                Button {
                    viewModel.openCalendar()
                } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.t("历史窗口", "SESSION WINDOW", lang))
                                .font(OptionTypography.eyebrow)
                                .foregroundStyle(palette.inkMuted)
                            Text("\(shortMMDD(startISO)) → \(shortMMDD(endISO))")
                                .font(OptionTypography.kpiCompact)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkPrimary)
                        }
                        Spacer(minLength: 8)
                        EditorialBadge(
                            isZH ? "\(totalSessions) 个交易日" : "\(totalSessions) sessions",
                            tone: .gold,
                            systemImage: "calendar",
                            isMonospaced: true
                        )
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func heroKPITile(
        eyebrow: String,
        value: String,
        detail: String,
        accent: EditorialAccentBarStyle
    ) -> some View {
        let railColor = accent.color(in: palette) ?? palette.hairlineStrong
        return VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Text(detail)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.vertical, 9)
        .padding(.trailing, 10)
        .padding(.leading, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .leading) {
                palette.surfaceElevated
                Rectangle()
                    .fill(railColor)
                    .frame(width: 2.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    private var quickEntryAndHighlightsStrip: some View {
        let startISO = series.first?.dateISO ?? snapshot.dateISO
        let endISO = series.last?.dateISO ?? snapshot.dateISO
        let focusedRow = viewModel.focusedTickerRow
        let premAnchor = snapshot.premiumAnchorRow
        let peakVolFormatted = OptionAnalyticsEngine.safeFormatVolumeTenK(radar.peakVolumeTenK, isChinese: isZH)

        return VStack(alignment: .leading, spacing: 10) {
            // Row 1: Quick Entry
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(L10n.t("历史快速入口", "HISTORICAL QUICK ENTRY", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text("·")
                        .foregroundStyle(palette.inkMuted)
                    Text(L10n.t("趋势 / 日内桶 / 轮动 / 标的", "Trend / Buckets / Rotation / Symbol", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkSecondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        quickEntryChip(
                            index: "1",
                            title: L10n.t("跨日趋势", "Cross-day", lang),
                            metric: "\(shortMMDD(startISO)) → \(shortMMDD(endISO))",
                            footnote: OptionAnalyticsEngine.safeFormatPct(windowVolumeDriftPct),
                            accent: .gold
                        ) {
                            viewModel.openCalendar()
                        }

                        quickEntryChip(
                            index: "2",
                            title: L10n.t("日内桶", "Intraday buckets", lang),
                            metric: radar.peakVolumeSlot,
                            footnote: isZH ? "\(peakVolFormatted) 峰值" : "\(peakVolFormatted) peak",
                            accent: .cobalt
                        ) {
                            viewModel.selectLens(.intraday)
                        }

                        quickEntryChip(
                            index: "3",
                            title: L10n.t("轮动象限", "Rotation map", lang),
                            metric: "\(rotation.bothWarming.count) / \(rotation.bothCooling.count)",
                            footnote: isZH
                                ? "\(rotation.bothWarming.first?.symbol ?? "SPY") 量价方向"
                                : "\(rotation.bothWarming.first?.symbol ?? "SPY") direction",
                            accent: .terracotta
                        ) {
                            viewModel.selectLens(.rotation)
                        }

                        quickEntryChip(
                            index: "4",
                            title: L10n.t("标的聚焦", "Symbol lens", lang),
                            metric: focusedRow?.symbol ?? viewModel.focusedSymbol,
                            footnote: focusedRow.map { OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions) } ?? "--",
                            accent: .gold
                        ) {
                            viewModel.openSymbolFocus(focusedRow?.symbol ?? viewModel.focusedSymbol)
                        }
                    }
                    .padding(.vertical, 1)
                }
            }

            // Row 2: Intraday Highlights
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(L10n.t("日内重点", "INTRADAY HIGHLIGHTS", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text("·")
                        .foregroundStyle(palette.inkMuted)
                    Text(L10n.t("量能 / 压力 / 扩散 / 权利金", "Volume / Pressure / Breadth / Premium", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkSecondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        quickEntryChip(
                            index: "1",
                            title: L10n.t("量变", "Drift", lang),
                            metric: OptionAnalyticsEngine.safeFormatPct(windowVolumeDriftPct),
                            footnote: isZH ? "先看总量是否进入上行带" : "Tracks upper-band volume lift",
                            accent: windowVolumeDriftPct >= 0 ? .terracotta : .cobalt
                        ) {
                            viewModel.crossDayRange = .d90
                        }

                        quickEntryChip(
                            index: "2",
                            title: L10n.t("压力分钟", "Pressure minute", lang),
                            metric: radar.peakVolumeSlot,
                            footnote: isZH ? "\(peakVolFormatted) 锚定节奏" : "\(peakVolFormatted) rhythm anchor",
                            accent: .cobalt
                        ) {
                            viewModel.selectedIntradaySlot = radar.peakVolumeSlot
                            viewModel.selectLens(.intraday)
                        }

                        quickEntryChip(
                            index: "3",
                            title: L10n.t("扩散", "Breadth", lang),
                            metric: "\(rotation.warmCount) / \(rotation.coolCount)",
                            footnote: isZH
                                ? "\(String(format: "%.1f%%", rotation.breadthPct)) 升温广度"
                                : "\(String(format: "%.1f%%", rotation.breadthPct)) warming breadth",
                            accent: .terracotta
                        ) {
                            viewModel.selectLens(.rotation)
                        }

                        quickEntryChip(
                            index: "4",
                            title: L10n.t("权利金锚点", "Premium anchor", lang),
                            metric: premAnchor?.symbol ?? "QQQ",
                            footnote: premAnchor.map {
                                isZH
                                    ? "\(OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions)) 资金权重入口"
                                    : "\(OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions)) capital anchor"
                            } ?? "$3.7B",
                            accent: .gold
                        ) {
                            viewModel.openSymbolFocus(premAnchor?.symbol ?? "QQQ")
                        }
                    }
                    .padding(.vertical, 1)
                }
            }
        }
    }

    private func quickEntryChip(
        index: String,
        title: String,
        metric: String,
        footnote: String,
        accent: EditorialAccentBarStyle,
        action: @escaping () -> Void
    ) -> some View {
        let rail = accent.color(in: palette) ?? palette.accentGold
        return Button(action: action) {
            HStack(alignment: .top, spacing: 8) {
                Text(index)
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .frame(width: 20, height: 20)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(palette.surfaceSubtle)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                    Text(metric)
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                    Text(footnote)
                        .font(OptionTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 9)
            .padding(.trailing, 12)
            .padding(.leading, 10)
            .frame(minWidth: 164, alignment: .leading)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(
                ZStack(alignment: .leading) {
                    palette.card
                    Rectangle()
                        .fill(rail)
                        .frame(width: 2.5)
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 0.9)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 2. Interactive Cross-Day Flow Multi-Series Chart

    private var crossDayFlowChartCard: some View {
        let active = activeSeriesPoint
        let startISO = series.first?.dateISO ?? snapshot.dateISO
        let endISO = series.last?.dateISO ?? snapshot.dateISO

        return VStack(alignment: .leading, spacing: 12) {
            // Header + Segmented Timeframe Switcher
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 12) {
                    crossDayChartTitleBlock
                    Spacer(minLength: 8)
                    timeframeSwitcher
                }
                VStack(alignment: .leading, spacing: 8) {
                    crossDayChartTitleBlock
                    timeframeSwitcher
                }
            }

            // 3-Lens Series Switcher (Vol & Prem / CP Drift / Stock Share)
            crossDaySeriesLensSwitcher

            // Inner Chart Well
            VStack(alignment: .leading, spacing: 10) {
                // Dynamic Lens-Aware Header Figures
                crossDayHeaderFigures(active: active, startISO: startISO, endISO: endISO)

                // Floating Scrub HUD when dragging or inspecting a specific historical point
                if let hudPoint = scrubbedPoint {
                    scrubbingHUD(for: hudPoint)
                        .transition(.opacity)
                }

                // Dynamic Lens-Aware Legend
                crossDaySeriesLegend

                // Pure SwiftUI Canvas Multi-Lens Chart with Shared DragGesture & Haptic Detents
                crossDayMultiSeriesCanvas
                    .frame(height: isRegularWidth ? 240 : 210)
                    .accessibilityIdentifier("crossday_flow_canvas")

                // Bottom 4 Window Summary Chips
                windowSummaryStrip
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.65 : 0.72))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
        .editorialCard(accent: .terracotta, padding: 14)
        .accessibilityIdentifier("crossday_flow_card")
    }

    private var crossDaySeriesLensSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(CrossDaySeriesLens.allCases) { lens in
                let isSelected = (seriesLens == lens)
                let dotColor = lensIndicatorColor(for: lens)
                let title = lensTitle(for: lens)
                let accessID = accessibilityID(for: lens)

                Button {
                    guard seriesLens != lens else { return }
                    HapticsManager.shared.playFilterToggle()
                    let anim: Animation = reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
                    withAnimation(anim) {
                        seriesLens = lens
                    }
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(isSelected ? dotColor : dotColor.opacity(0.45))
                            .frame(width: 5.5, height: 5.5)
                        Text(title)
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isSelected ? palette.card : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(isSelected ? palette.accentGold : Color.clear, lineWidth: 1.1)
                    )
                }
                .buttonStyle(.plain)
                .frame(minHeight: OptionTheme.minHitTarget)
                .contentShape(Rectangle())
                .accessibilityIdentifier(accessID)
            }
        }
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(palette.hairlineStrong, lineWidth: 0.9)
        )
    }

    private func lensTitle(for lens: CrossDaySeriesLens) -> String {
        switch lens {
        case .volPrem: return L10n.t("量能+权利金", "Vol & Prem", lang)
        case .cpDrift: return L10n.t("CP 偏向轨迹", "CP Drift", lang)
        case .stockShare: return L10n.t("个股权重", "Stock Share", lang)
        }
    }

    private func lensIndicatorColor(for lens: CrossDaySeriesLens) -> Color {
        switch lens {
        case .volPrem: return palette.bullishTerracotta
        case .cpDrift: return palette.bearishCobalt
        case .stockShare: return palette.accentGold
        }
    }

    private func accessibilityID(for lens: CrossDaySeriesLens) -> String {
        switch lens {
        case .volPrem: return "crossday_series_volprem"
        case .cpDrift: return "crossday_series_cp"
        case .stockShare: return "crossday_series_stock"
        }
    }

    @ViewBuilder
    private func crossDayHeaderFigures(
        active: CrossDaySessionPoint?,
        startISO: String,
        endISO: String
    ) -> some View {
        let displayVol = active?.totalVolumeTenK ?? snapshot.totalVolumeTenK
        let displayPrem = active?.premiumBillions ?? snapshot.totalPremiumBillions
        let displayCP = active?.cpRatio ?? snapshot.overallCPRatio
        let displayPct = windowPercentileForActivePoint
        let activeMA20 = max(1e-6, activePoint20DVolumeMA)
        let volVsMA20Pct = OptionAnalyticsEngine.finite(((displayVol - activeMA20) / activeMA20) * 100.0)
        let activeDateLabel = scrubbedPoint.map { shortMMDD($0.dateISO) } ?? "\(shortMMDD(startISO)) - \(shortMMDD(endISO))"

        switch seriesLens {
        case .volPrem:
            let deltaPct = scrubbedPoint != nil ? volVsMA20Pct : snapshot.volumeVsPrevPct
            let deltaSuffix = scrubbedPoint != nil ? " vs 20D" : ""
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(displayVol, isChinese: isZH))
                        .font(OptionTypography.kpiHero)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 6) {
                        Text(activeDateLabel)
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkSecondary)
                        Text("·")
                            .foregroundStyle(palette.inkMuted)
                        Text("\(OptionAnalyticsEngine.safeFormatPct(deltaPct))\(deltaSuffix)")
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(
                                deltaPct >= 0 ? palette.positiveEmerald : palette.bearishCobalt
                            )
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(
                        isZH
                            ? "权利金 \(OptionAnalyticsEngine.safeFormatPremium(billions: displayPrem))"
                            : "Premium \(OptionAnalyticsEngine.safeFormatPremium(billions: displayPrem))"
                    )
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(palette.positiveEmerald)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                    Text(
                        isZH
                            ? "20D 均线 \(OptionAnalyticsEngine.safeFormatVolumeTenK(activeMA20, isChinese: true))"
                            : "20D MA \(OptionAnalyticsEngine.safeFormatVolumeTenK(activeMA20, isChinese: false))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                    Text(
                        isZH
                            ? "区间分位 \(Int(displayPct.rounded()))%"
                            : "Percentile \(Int(displayPct.rounded()))%"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(HeatColorScale.percentileAccent(percentile: displayPct, palette: palette))
                    .lineLimit(1)
                }
            }

        case .cpDrift:
            let rawCPDiff = OptionAnalyticsEngine.finite(displayCP - 1.0)
            let cpVsNeutral = abs(rawCPDiff) < 0.005 ? 0.0 : rawCPDiff
            let cpRegime: String = {
                if displayCP >= 1.35 {
                    return L10n.t("Call 极热区", "Extreme Call Heat", lang)
                } else if displayCP >= 1.05 {
                    return L10n.t("偏多 Call 主导", "Call-Dominant Tilt", lang)
                } else if displayCP >= 0.95 {
                    return L10n.t("中性均衡带", "Neutral Balance", lang)
                } else {
                    return L10n.t("Put 防守主导", "Defensive Put Tilt", lang)
                }
            }()

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CP \(OptionAnalyticsEngine.safeFormatCP(displayCP))")
                        .font(OptionTypography.kpiHero)
                        .monospacedDigit()
                        .foregroundStyle(HeatColorScale.cpRatioAccent(cpRatio: displayCP, palette: palette))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 6) {
                        Text(activeDateLabel)
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkSecondary)
                        Text("·")
                            .foregroundStyle(palette.inkMuted)
                        Text(String(format: "%@%.2f vs 1.00", cpVsNeutral >= 0 ? "+" : "", cpVsNeutral))
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(cpVsNeutral >= 0 ? palette.bullishTerracotta : palette.bearishCobalt)
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(cpRegime)
                        .font(OptionTypography.monoTableBold)
                        .foregroundStyle(HeatColorScale.cpRatioAccent(cpRatio: displayCP, palette: palette))
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    Text(
                        isZH
                            ? "区间均值 \(OptionAnalyticsEngine.safeFormatCP(windowAvgCP))"
                            : "Window avg \(OptionAnalyticsEngine.safeFormatCP(windowAvgCP))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)

                    Text(L10n.t("中性基线 1.00", "Neutral base 1.00", lang))
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .lineLimit(1)
                }
            }

        case .stockShare:
            let stockPct = OptionAnalyticsEngine.clamped(active?.stockSharePct ?? snapshot.stockLane.sharePct, min: 0.0, max: 100.0)
            let idxPct = OptionAnalyticsEngine.clamped(active?.indexSharePct ?? snapshot.indexLane.sharePct, min: 0.0, max: 100.0)
            let etfPct = OptionAnalyticsEngine.clamped(active?.etfSharePct ?? snapshot.etfLane.sharePct, min: 0.0, max: 100.0)
            let idxEtfPct = OptionAnalyticsEngine.clamped(idxPct + etfPct, min: 0.0, max: 100.0)
            let rawStockSpread = OptionAnalyticsEngine.finite(stockPct - windowAvgStockShare)
            let stockSpread = abs(rawStockSpread) < 0.05 ? 0.0 : rawStockSpread

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(format: "%.1f%%", stockPct))
                        .font(OptionTypography.kpiHero)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 6) {
                        Text(activeDateLabel)
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkSecondary)
                        Text("·")
                            .foregroundStyle(palette.inkMuted)
                        Text(
                            isZH
                                ? String(format: "%@%.1fpt vs 均值", stockSpread >= 0 ? "+" : "", stockSpread)
                                : String(format: "%@%.1fpt vs avg", stockSpread >= 0 ? "+" : "", stockSpread)
                        )
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(stockSpread >= 0 ? palette.bullishTerracotta : palette.bearishCobalt)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                    }
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(
                        isZH
                            ? "指数+ETF \(String(format: "%.1f%%", idxEtfPct))"
                            : "Idx+ETF \(String(format: "%.1f%%", idxEtfPct))"
                    )
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(palette.bearishCobalt)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                    Text(
                        isZH
                            ? "指数 \(String(format: "%.1f%%", idxPct)) · ETF \(String(format: "%.1f%%", etfPct))"
                            : "Idx \(String(format: "%.1f%%", idxPct)) · ETF \(String(format: "%.1f%%", etfPct))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                    Text(
                        isZH
                            ? "区间个股均 \(String(format: "%.1f%%", windowAvgStockShare))"
                            : "Avg Stock \(String(format: "%.1f%%", windowAvgStockShare))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.bullishTerracotta)
                    .lineLimit(1)
                }
            }
        }
    }

    private var crossDaySeriesLegend: some View {
        HStack(spacing: 8) {
            switch seriesLens {
            case .volPrem:
                legendChip(color: palette.bullishTerracotta.opacity(0.65), label: L10n.t("成交量柱", "Volume", lang), isLine: false)
                legendChip(color: palette.accentGold, label: L10n.t("20D 均线", "20D MA", lang), isLine: true, isDashed: true)
                legendChip(color: palette.positiveEmerald, label: L10n.t("权利金线", "Premium", lang), isLine: true)
            case .cpDrift:
                legendChip(color: palette.bullishTerracotta, label: L10n.t("CP>1 偏多", "Call >1", lang), isLine: true)
                legendChip(color: palette.bearishCobalt, label: L10n.t("CP<1 防守", "Put <1", lang), isLine: true)
                legendChip(color: palette.accentGold, label: L10n.t("1.00 中性", "1.00 Base", lang), isLine: true, isDashed: true)
            case .stockShare:
                legendChip(color: palette.bullishTerracotta, label: L10n.t("个股占比", "Stock", lang), isLine: false)
                legendChip(color: palette.bearishCobalt, label: L10n.t("指数+ETF", "Idx+ETF", lang), isLine: false)
                legendChip(color: palette.accentGold, label: L10n.t("50% 分界", "50% Split", lang), isLine: true, isDashed: true)
            }
            Spacer(minLength: 4)
            Text(L10n.t("滑动查日", "Drag to scrub", lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.84)
        }
    }

    private var crossDayChartTitleBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(L10n.t("跨日成交趋势", "Cross-Day Flow", lang))
                .font(OptionTypography.sectionTitle)
                .foregroundStyle(palette.inkPrimary)
            Text(L10n.t("成交量、20日均线、权利金、CP 与个股结构多维切换。", "Multi-lens volume, 20D MA, premium, CP drift, and structural share.", lang))
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var timeframeSwitcher: some View {
        HStack(spacing: 4) {
            ForEach(CrossDayRange.allCases) { range in
                let isSelected = viewModel.crossDayRange == range
                Button {
                    guard viewModel.crossDayRange != range else { return }
                    HapticsManager.shared.playFilterToggle()
                    let anim: Animation = reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
                    withAnimation(anim) {
                        viewModel.crossDayRange = range
                        scrubbedPoint = nil
                        lastScrubbedDateISO = nil
                    }
                } label: {
                    Text(range.rawValue)
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(
                            isSelected
                                ? (palette.isDark ? palette.accentGoldInk : palette.heroInkText)
                                : palette.inkSecondary
                        )
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(
                                    isSelected
                                        ? (palette.isDark ? palette.accentGold : palette.heroInkSurface)
                                        : Color.clear
                                )
                        )
                }
                .buttonStyle(.plain)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityIdentifier(accessibilityID(for: range))
            }
        }
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(palette.hairlineStrong, lineWidth: 0.9)
        )
    }

    private func accessibilityID(for range: CrossDayRange) -> String {
        switch range {
        case .d30: return "crossday_range_d30"
        case .d90: return "crossday_range_d90"
        case .y1: return "crossday_range_y1"
        case .all: return "crossday_range_all"
        }
    }

    private func scrubbingHUD(for point: CrossDaySessionPoint) -> some View {
        let isCurrentLoaded = (point.dateISO == viewModel.selectedDateISO)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(palette.accentGold)
                        .frame(width: 7, height: 7)
                    Text(point.dateISO)
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                }

                Spacer(minLength: 4)

                Button {
                    viewModel.selectDateISO(point.dateISO, playHaptic: true)
                    scrubbedPoint = nil
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCurrentLoaded ? "checkmark.circle.fill" : "arrow.down.circle")
                            .font(.system(size: 11, weight: .semibold))
                        Text(
                            isCurrentLoaded
                                ? L10n.t("当前交易日", "Active Day", lang)
                                : L10n.t("加载该日", "Load Session", lang)
                        )
                        .font(OptionTypography.eyebrow)
                    }
                    .foregroundStyle(palette.accentGoldInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(palette.accentGold)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("crossday_hud_load_btn")

                Button {
                    scrubbedPoint = nil
                    viewModel.selectedCrossDayDateISO = nil
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkMuted)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(palette.surfaceElevated)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.CommonText.close(lang))
            }

            HStack(spacing: 12) {
                hudMetricColumn(
                    label: L10n.t("成交量", "Vol", lang),
                    value: OptionAnalyticsEngine.safeFormatVolumeTenK(point.totalVolumeTenK, isChinese: isZH),
                    color: palette.inkPrimary
                )
                hudMetricColumn(
                    label: L10n.t("权利金", "Prem", lang),
                    value: OptionAnalyticsEngine.safeFormatPremium(billions: point.premiumBillions),
                    color: palette.positiveEmerald
                )
                hudMetricColumn(
                    label: "CP",
                    value: OptionAnalyticsEngine.safeFormatCP(point.cpRatio),
                    color: HeatColorScale.cpRatioAccent(cpRatio: point.cpRatio, palette: palette)
                )
                hudMetricColumn(
                    label: L10n.t("个股占比", "Stock", lang),
                    value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(point.stockSharePct)),
                    color: palette.bullishTerracotta
                )
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(palette.accentGold, lineWidth: 1.2)
        )
        .accessibilityIdentifier("crossday_scrub_hud")
    }

    private func hudMetricColumn(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func legendChip(color: Color, label: String, isLine: Bool, isDashed: Bool = false) -> some View {
        HStack(spacing: 4) {
            if isLine && isDashed {
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(color)
                        .frame(width: 5, height: 2)
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(color)
                        .frame(width: 5, height: 2)
                }
            } else if isLine {
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(color)
                    .frame(width: 12, height: 2.5)
            } else {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(color)
                    .frame(width: 8, height: 10)
            }
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.86)
        }
    }

    private var crossDayMultiSeriesCanvas: some View {
        // Capture plain Sendable value copies before entering Canvas for strict Swift 6 concurrency safety
        let points = series
        let localPalette = palette
        let activeISO = activeSeriesPoint?.dateISO
        let activeLens = seriesLens
        let avgVol = max(1.0, windowAvgVol)
        let ma20Values = series20DVolumeMA

        let axisTickIndices: [Int] = {
            let n = points.count
            guard n >= 2 else { return n == 1 ? [0] : [] }
            let raw = [0, n / 4, n / 2, (3 * n) / 4, n - 1]
            var seen: Set<Int> = []
            return raw.filter { idx in
                guard idx >= 0 && idx < n && seen.contains(idx) == false else { return false }
                seen.insert(idx)
                return true
            }
        }()

        let padLeft: CGFloat = (activeLens == .volPrem) ? 6 : 32
        let padRight: CGFloat = 8

        return GeometryReader { geo in
            let totalWidth = max(1.0, geo.size.width)
            let plotW = max(1.0, totalWidth - padLeft - padRight)

            ZStack(alignment: .bottom) {
                Canvas { context, size in
                    guard size.width > 40, size.height > 40, points.isEmpty == false else { return }
                    let pLeft = padLeft
                    let pRight = padRight
                    let pTop: CGFloat = 10
                    let pBottom: CGFloat = 22
                    let w = max(1.0, size.width - pLeft - pRight)
                    let h = max(1.0, size.height - pTop - pBottom)

                    switch activeLens {
                    case .volPrem:
                        Self.drawVolPremSeries(
                            context: &context,
                            points: points,
                            ma20Values: ma20Values,
                            avgVol: avgVol,
                            activeISO: activeISO,
                            palette: localPalette,
                            pLeft: pLeft,
                            pTop: pTop,
                            w: w,
                            h: h
                        )
                    case .cpDrift:
                        Self.drawCPDriftSeries(
                            context: &context,
                            points: points,
                            activeISO: activeISO,
                            palette: localPalette,
                            pLeft: pLeft,
                            pTop: pTop,
                            w: w,
                            h: h
                        )
                    case .stockShare:
                        Self.drawStockShareSeries(
                            context: &context,
                            points: points,
                            activeISO: activeISO,
                            palette: localPalette,
                            pLeft: pLeft,
                            pTop: pTop,
                            w: w,
                            h: h
                        )
                    }

                    // Shared X-Axis MM/DD Tick Labels across all 3 series lenses
                    Self.drawCrossDayXAxisTicks(
                        context: &context,
                        points: points,
                        tickIndices: axisTickIndices,
                        palette: localPalette,
                        pLeft: pLeft,
                        pRight: pRight,
                        w: w,
                        totalWidth: size.width,
                        totalHeight: size.height
                    )
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            scrubCrossDayPoint(atX: value.location.x, padLeft: padLeft, plotW: plotW, points: points)
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            if scrubbedPoint != nil || abs(value.translation.width) >= abs(value.translation.height) * 0.55 {
                                scrubCrossDayPoint(atX: value.location.x, padLeft: padLeft, plotW: plotW, points: points)
                            }
                        }
                )
            }
        }
    }

    private nonisolated static func crossDayXPos(
        for idx: Int,
        count: Int,
        pLeft: CGFloat,
        w: CGFloat
    ) -> CGFloat {
        guard count > 1 else { return pLeft + w * 0.5 }
        let frac = CGFloat(idx) / CGFloat(count - 1)
        return pLeft + frac * w
    }

    private nonisolated static func drawCrossDayXAxisTicks(
        context: inout GraphicsContext,
        points: [CrossDaySessionPoint],
        tickIndices: [Int],
        palette: OptionPalette,
        pLeft: CGFloat,
        pRight: CGFloat,
        w: CGFloat,
        totalWidth: CGFloat,
        totalHeight: CGFloat
    ) {
        let count = points.count
        let minX = pLeft + 18
        let maxX = totalWidth - pRight - 18
        let labelY = totalHeight - 9

        for idx in tickIndices where idx >= 0 && idx < count {
            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            let rawDate = points[idx].dateISO
            let labelText = rawDate.count >= 10
                ? String(rawDate.suffix(5)).replacingOccurrences(of: "-", with: "/")
                : rawDate
            let resolved = context.resolve(
                Text(labelText)
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(palette.inkMuted)
            )
            let clampedX = min(max(cx, minX), maxX)
            context.draw(resolved, at: CGPoint(x: clampedX, y: labelY), anchor: .center)
        }
    }

    /// Lens 1: Volume vertical bars + 20D moving-average dashed antique-gold guide line + Premium emerald curve.
    private nonisolated static func drawVolPremSeries(
        context: inout GraphicsContext,
        points: [CrossDaySessionPoint],
        ma20Values: [Double],
        avgVol: Double,
        activeISO: String?,
        palette: OptionPalette,
        pLeft: CGFloat,
        pTop: CGFloat,
        w: CGFloat,
        h: CGFloat
    ) {
        let count = points.count
        let vols = points.map { max(0.0, OptionAnalyticsEngine.finite($0.totalVolumeTenK)) }
        let prems = points.map { max(0.0, OptionAnalyticsEngine.finite($0.premiumBillions)) }
        let maPeak = ma20Values.max() ?? 0.0
        let volPeak = max(vols.max() ?? 100.0, maPeak)
        let maxVol = max(1.0, volPeak * 1.12)

        let maxPrem = max(1.0, (prems.max() ?? 10.0) * 1.14)
        let minPrem = max(0.0, (prems.min() ?? 0.0) * 0.85)
        let premSpan = max(1.0, maxPrem - minPrem)

        // 1. Horizontal Gridlines
        for step in 0...3 {
            let frac = CGFloat(step) / 3.0
            let y = pTop + frac * h
            var gridPath = Path()
            gridPath.move(to: CGPoint(x: pLeft, y: y))
            gridPath.addLine(to: CGPoint(x: pLeft + w, y: y))
            context.stroke(gridPath, with: .color(palette.chartGridline), lineWidth: 1)
        }

        // 2. Volume Vertical Bars (occupying lower 80% of plot height)
        let barZoneH = h * 0.80
        let slotStep = count > 1 ? (w / CGFloat(count)) : w
        let barWidth = max(1.2, min(10.0, slotStep * 0.68))

        for idx in 0..<count {
            let vol = vols[idx]
            let frac = CGFloat(OptionAnalyticsEngine.clamped(vol / maxVol, min: 0.02, max: 1.0))
            let barH = max(2.0, frac * barZoneH)
            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            let rect = CGRect(
                x: cx - barWidth * 0.5,
                y: pTop + h - barH,
                width: barWidth,
                height: barH
            )
            let isHotBar = vol >= avgVol * 1.08
            let isCoolBar = vol <= avgVol * 0.90
            let isActiveBar = (points[idx].dateISO == activeISO)

            let barColor: Color
            if isActiveBar {
                barColor = palette.accentGold
            } else if isHotBar {
                barColor = palette.bullishTerracotta.opacity(palette.isDark ? 0.42 : 0.32)
            } else if isCoolBar {
                barColor = palette.bearishCobalt.opacity(palette.isDark ? 0.36 : 0.26)
            } else {
                barColor = palette.inkMuted.opacity(palette.isDark ? 0.32 : 0.22)
            }

            let cornerR = min(2.0, barWidth * 0.35)
            context.fill(Path(roundedRect: rect, cornerRadius: cornerR), with: .color(barColor))
        }

        // 3. 20D Moving-Average Dashed Antique-Gold Guide Line (same Volume Y-axis scale)
        var maPoints: [CGPoint] = []
        maPoints.reserveCapacity(count)
        for idx in 0..<count {
            let maVal = idx < ma20Values.count ? max(0.0, OptionAnalyticsEngine.finite(ma20Values[idx])) : vols[idx]
            let norm = CGFloat(OptionAnalyticsEngine.clamped(maVal / maxVol, min: 0.02, max: 1.0))
            let maY = pTop + h - norm * barZoneH
            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            maPoints.append(CGPoint(x: cx, y: maY))
        }

        if maPoints.count >= 2 {
            var maPath = Path()
            maPath.move(to: maPoints[0])
            for idx in 1..<maPoints.count {
                maPath.addLine(to: maPoints[idx])
            }
            context.stroke(
                maPath,
                with: .color(palette.accentGold),
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round, dash: [5, 3.5])
            )
        }

        // 4. Premium Notional Emerald Area & Solid Line
        var premPoints: [CGPoint] = []
        premPoints.reserveCapacity(count)
        let premZoneH = h * 0.88
        for idx in 0..<count {
            let norm = OptionAnalyticsEngine.clamped((prems[idx] - minPrem) / premSpan, min: 0.0, max: 1.0)
            let premY = pTop + CGFloat(1.0 - norm) * premZoneH
            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            premPoints.append(CGPoint(x: cx, y: premY))
        }

        if premPoints.count >= 2 {
            var areaPath = Path()
            areaPath.move(to: CGPoint(x: premPoints[0].x, y: pTop + h))
            for pt in premPoints {
                areaPath.addLine(to: pt)
            }
            if let lastPt = premPoints.last {
                areaPath.addLine(to: CGPoint(x: lastPt.x, y: pTop + h))
            }
            areaPath.closeSubpath()

            context.fill(
                areaPath,
                with: .linearGradient(
                    Gradient(colors: [
                        palette.positiveEmerald.opacity(palette.isDark ? 0.16 : 0.12),
                        palette.positiveEmerald.opacity(0.01)
                    ]),
                    startPoint: CGPoint(x: 0, y: pTop),
                    endPoint: CGPoint(x: 0, y: pTop + h)
                )
            )

            var linePath = Path()
            linePath.move(to: premPoints[0])
            for idx in 1..<premPoints.count {
                linePath.addLine(to: premPoints[idx])
            }
            context.stroke(
                linePath,
                with: .color(palette.positiveEmerald),
                style: StrokeStyle(lineWidth: 2.1, lineCap: .round, lineJoin: .round)
            )
        }

        // 5. Active Crosshair & Dual Rings (Premium + 20D MA)
        if let activeISO,
           let activeIdx = points.firstIndex(where: { $0.dateISO == activeISO }),
           activeIdx < premPoints.count,
           activeIdx < maPoints.count {
            let cx = crossDayXPos(for: activeIdx, count: count, pLeft: pLeft, w: w)
            var crosshair = Path()
            crosshair.move(to: CGPoint(x: cx, y: pTop))
            crosshair.addLine(to: CGPoint(x: cx, y: pTop + h))
            context.stroke(
                crosshair,
                with: .color(palette.accentGold.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])
            )

            let maPt = maPoints[activeIdx]
            let maRect = CGRect(x: maPt.x - 3.8, y: maPt.y - 3.8, width: 7.6, height: 7.6)
            context.fill(Path(ellipseIn: maRect), with: .color(palette.card))
            context.stroke(Path(ellipseIn: maRect), with: .color(palette.accentGold), lineWidth: 2.0)

            let pPt = premPoints[activeIdx]
            let pRect = CGRect(x: pPt.x - 4.5, y: pPt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: pRect), with: .color(palette.card))
            context.stroke(Path(ellipseIn: pRect), with: .color(palette.positiveEmerald), lineWidth: 2.2)
        }
    }

    /// Lens 2: Call/Put Ratio curve with 1.00 neutral baseline & extreme heat fill.
    private nonisolated static func drawCPDriftSeries(
        context: inout GraphicsContext,
        points: [CrossDaySessionPoint],
        activeISO: String?,
        palette: OptionPalette,
        pLeft: CGFloat,
        pTop: CGFloat,
        w: CGFloat,
        h: CGFloat
    ) {
        let count = points.count
        let cps = points.map { max(0.1, OptionAnalyticsEngine.finite($0.cpRatio, fallback: 1.0)) }
        let rawMax = cps.max() ?? 1.60
        let rawMin = cps.min() ?? 0.80
        let maxCP = max(1.45, rawMax + 0.12)
        let minCP = max(0.25, min(0.75, rawMin - 0.10))
        let cpSpan = max(0.30, maxCP - minCP)

        func yPos(for cp: Double) -> CGFloat {
            let norm = OptionAnalyticsEngine.clamped((cp - minCP) / cpSpan, min: 0.0, max: 1.0)
            return pTop + CGFloat(1.0 - norm) * h
        }

        // 1. Horizontal Gridlines + Y-axis bounds
        for step in 0...3 {
            let frac = CGFloat(step) / 3.0
            let y = pTop + frac * h
            var gridPath = Path()
            gridPath.move(to: CGPoint(x: pLeft, y: y))
            gridPath.addLine(to: CGPoint(x: pLeft + w, y: y))
            context.stroke(gridPath, with: .color(palette.chartGridline), lineWidth: 1)
        }

        let topLabel = context.resolve(
            Text(String(format: "%.2f", maxCP))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.inkMuted)
        )
        context.draw(topLabel, at: CGPoint(x: pLeft - 5, y: pTop + 2), anchor: .trailing)

        let botLabel = context.resolve(
            Text(String(format: "%.2f", minCP))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.inkMuted)
        )
        context.draw(botLabel, at: CGPoint(x: pLeft - 5, y: pTop + h - 2), anchor: .trailing)

        // 2. Neutral 1.00 Baseline
        let neutralY = yPos(for: 1.00)
        var neutralPath = Path()
        neutralPath.move(to: CGPoint(x: pLeft, y: neutralY))
        neutralPath.addLine(to: CGPoint(x: pLeft + w, y: neutralY))
        context.stroke(
            neutralPath,
            with: .color(palette.accentGold.opacity(0.85)),
            style: StrokeStyle(lineWidth: 1.2, dash: [5, 3])
        )

        let neutralLabel = context.resolve(
            Text("1.00")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
        )
        context.draw(neutralLabel, at: CGPoint(x: pLeft - 5, y: neutralY), anchor: .trailing)

        // Subtle extreme Call-heat guide hairline at 1.35 if inside Y bounds
        if maxCP > 1.38 {
            let heatY = yPos(for: 1.35)
            var heatLine = Path()
            heatLine.move(to: CGPoint(x: pLeft, y: heatY))
            heatLine.addLine(to: CGPoint(x: pLeft + w, y: heatY))
            context.stroke(
                heatLine,
                with: .color(palette.bullishTerracotta.opacity(0.32)),
                style: StrokeStyle(lineWidth: 0.8, dash: [2.5, 3])
            )
        }

        // 3. CP Coordinates
        var cpCoords: [CGPoint] = []
        cpCoords.reserveCapacity(count)
        for idx in 0..<count {
            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            cpCoords.append(CGPoint(x: cx, y: yPos(for: cps[idx])))
        }

        // 4. Extreme Heat & Defense Fill Against 1.00 Neutral Baseline
        let bullWarmFill = palette.bullishTerracotta.opacity(palette.isDark ? 0.16 : 0.12)
        let bullHotFill = palette.bullishTerracotta.opacity(palette.isDark ? 0.30 : 0.24)
        let bearCoolFill = palette.bearishCobalt.opacity(palette.isDark ? 0.15 : 0.11)
        let bearColdFill = palette.bearishCobalt.opacity(palette.isDark ? 0.28 : 0.22)

        if count >= 2 {
            for idx in 1..<count {
                let p0 = cpCoords[idx - 1]
                let p1 = cpCoords[idx]
                let v0 = cps[idx - 1]
                let v1 = cps[idx]
                let d0 = v0 - 1.0
                let d1 = v1 - 1.0
                let base0 = CGPoint(x: p0.x, y: neutralY)
                let base1 = CGPoint(x: p1.x, y: neutralY)

                let crosses = (d0 > 0.0 && d1 < 0.0) || (d0 < 0.0 && d1 > 0.0)
                if crosses {
                    let denom = max(1e-6, abs(d0) + abs(d1))
                    let frac = CGFloat(abs(d0) / denom)
                    let crossX = p0.x + frac * (p1.x - p0.x)
                    let crossPt = CGPoint(x: crossX, y: neutralY)

                    var leftTri = Path()
                    leftTri.move(to: base0)
                    leftTri.addLine(to: p0)
                    leftTri.addLine(to: crossPt)
                    leftTri.closeSubpath()
                    let leftColor = d0 >= 0.0 ? (v0 >= 1.35 ? bullHotFill : bullWarmFill) : (v0 <= 0.85 ? bearColdFill : bearCoolFill)
                    context.fill(leftTri, with: .color(leftColor))

                    var rightTri = Path()
                    rightTri.move(to: crossPt)
                    rightTri.addLine(to: p1)
                    rightTri.addLine(to: base1)
                    rightTri.closeSubpath()
                    let rightColor = d1 >= 0.0 ? (v1 >= 1.35 ? bullHotFill : bullWarmFill) : (v1 <= 0.85 ? bearColdFill : bearCoolFill)
                    context.fill(rightTri, with: .color(rightColor))
                } else {
                    var quad = Path()
                    quad.move(to: base0)
                    quad.addLine(to: p0)
                    quad.addLine(to: p1)
                    quad.addLine(to: base1)
                    quad.closeSubpath()

                    let avgSeg = (v0 + v1) * 0.5
                    let segFill: Color
                    if avgSeg >= 1.35 {
                        segFill = bullHotFill
                    } else if avgSeg >= 1.0 {
                        segFill = bullWarmFill
                    } else if avgSeg <= 0.85 {
                        segFill = bearColdFill
                    } else {
                        segFill = bearCoolFill
                    }
                    context.fill(quad, with: .color(segFill))
                }
            }

            // 5. Crisp CP Curve Stroke
            for idx in 1..<count {
                var seg = Path()
                seg.move(to: cpCoords[idx - 1])
                seg.addLine(to: cpCoords[idx])
                let segColor = cps[idx] >= 1.0 ? palette.bullishTerracotta : palette.bearishCobalt
                context.stroke(
                    seg,
                    with: .color(segColor),
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                )
            }
        }

        // 6. Active Crosshair & CP Marker Ring
        if let activeISO,
           let activeIdx = points.firstIndex(where: { $0.dateISO == activeISO }),
           activeIdx < cpCoords.count {
            let pt = cpCoords[activeIdx]
            var crosshair = Path()
            crosshair.move(to: CGPoint(x: pt.x, y: pTop))
            crosshair.addLine(to: CGPoint(x: pt.x, y: pTop + h))
            context.stroke(
                crosshair,
                with: .color(palette.accentGold.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])
            )

            let ringColor = cps[activeIdx] >= 1.0 ? palette.bullishTerracotta : palette.bearishCobalt
            let ringRect = CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: ringRect), with: .color(palette.card))
            context.stroke(Path(ellipseIn: ringRect), with: .color(ringColor), lineWidth: 2.3)
        }
    }

    /// Lens 3: Single-Stock vs Index+ETF structural share area ribbon (0%...100%).
    private nonisolated static func drawStockShareSeries(
        context: inout GraphicsContext,
        points: [CrossDaySessionPoint],
        activeISO: String?,
        palette: OptionPalette,
        pLeft: CGFloat,
        pTop: CGFloat,
        w: CGFloat,
        h: CGFloat
    ) {
        let count = points.count

        var stockCoords: [CGPoint] = []
        var etfSeamCoords: [CGPoint] = []
        stockCoords.reserveCapacity(count)
        etfSeamCoords.reserveCapacity(count)

        for idx in 0..<count {
            let pt = points[idx]
            let stk = max(0.0, OptionAnalyticsEngine.finite(pt.stockSharePct))
            let etf = max(0.0, OptionAnalyticsEngine.finite(pt.etfSharePct))
            let idxShare = max(0.0, OptionAnalyticsEngine.finite(pt.indexSharePct))
            let sum = stk + etf + idxShare
            let stkFrac = sum > 1e-6 ? OptionAnalyticsEngine.clamped(stk / sum, min: 0.0, max: 1.0) : 0.5
            let stkEtfFrac = sum > 1e-6 ? OptionAnalyticsEngine.clamped((stk + etf) / sum, min: stkFrac, max: 1.0) : 0.85

            let cx = crossDayXPos(for: idx, count: count, pLeft: pLeft, w: w)
            let stkY = pTop + CGFloat(1.0 - stkFrac) * h
            let seamY = pTop + CGFloat(1.0 - stkEtfFrac) * h
            stockCoords.append(CGPoint(x: cx, y: stkY))
            etfSeamCoords.append(CGPoint(x: cx, y: seamY))
        }

        // 1. Structural Stacked Area Ribbons
        if count >= 2 {
            // Bottom Ribbon: Single-Stock Share (0% -> stockShare)
            var stockArea = Path()
            stockArea.move(to: CGPoint(x: stockCoords[0].x, y: pTop + h))
            for pt in stockCoords {
                stockArea.addLine(to: pt)
            }
            if let lastPt = stockCoords.last {
                stockArea.addLine(to: CGPoint(x: lastPt.x, y: pTop + h))
            }
            stockArea.closeSubpath()

            context.fill(
                stockArea,
                with: .linearGradient(
                    Gradient(colors: [
                        palette.bullishTerracotta.opacity(palette.isDark ? 0.34 : 0.26),
                        palette.bullishTerracotta.opacity(palette.isDark ? 0.14 : 0.10)
                    ]),
                    startPoint: CGPoint(x: 0, y: pTop + h * 0.35),
                    endPoint: CGPoint(x: 0, y: pTop + h)
                )
            )

            // Top Ribbon: Index + ETF Share (stockShare -> 100%)
            var idxEtfArea = Path()
            idxEtfArea.move(to: CGPoint(x: stockCoords[0].x, y: pTop))
            if let lastPt = stockCoords.last {
                idxEtfArea.addLine(to: CGPoint(x: lastPt.x, y: pTop))
            }
            for pt in stockCoords.reversed() {
                idxEtfArea.addLine(to: pt)
            }
            idxEtfArea.closeSubpath()

            context.fill(
                idxEtfArea,
                with: .linearGradient(
                    Gradient(colors: [
                        palette.bearishCobalt.opacity(palette.isDark ? 0.26 : 0.20),
                        palette.bearishCobalt.opacity(palette.isDark ? 0.10 : 0.07)
                    ]),
                    startPoint: CGPoint(x: 0, y: pTop),
                    endPoint: CGPoint(x: 0, y: pTop + h * 0.65)
                )
            )

            // Subtle internal seam separating ETF vs Index inside upper ribbon
            var seamPath = Path()
            seamPath.move(to: etfSeamCoords[0])
            for idx in 1..<count {
                seamPath.addLine(to: etfSeamCoords[idx])
            }
            context.stroke(
                seamPath,
                with: .color(palette.bearishCobalt.opacity(0.45)),
                style: StrokeStyle(lineWidth: 1.0, dash: [3, 3])
            )
        }

        // 2. Horizontal Gridlines + Y-axis Percentage Labels (100%, 50%, 0%)
        let marks: [(frac: CGFloat, text: String, isMid: Bool)] = [
            (0.0, "100%", false),
            (0.5, "50%", true),
            (1.0, "0%", false)
        ]
        for mark in marks {
            let y = pTop + mark.frac * h
            var line = Path()
            line.move(to: CGPoint(x: pLeft, y: y))
            line.addLine(to: CGPoint(x: pLeft + w, y: y))
            if mark.isMid {
                context.stroke(
                    line,
                    with: .color(palette.accentGold.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                )
            } else {
                context.stroke(line, with: .color(palette.chartGridline), lineWidth: 1)
            }

            let labelColor = mark.isMid ? (palette.isDark ? palette.accentGold : palette.accentGoldSoft) : palette.inkMuted
            let labelWeight: Font.Weight = mark.isMid ? .bold : .medium
            let resolved = context.resolve(
                Text(mark.text)
                    .font(.system(size: 9.5, weight: labelWeight, design: .monospaced))
                    .foregroundStyle(labelColor)
            )
            context.draw(resolved, at: CGPoint(x: pLeft - 5, y: y), anchor: .trailing)
        }

        // 3. Single-Stock Boundary Ridge Line
        if stockCoords.count >= 2 {
            var ridge = Path()
            ridge.move(to: stockCoords[0])
            for idx in 1..<stockCoords.count {
                ridge.addLine(to: stockCoords[idx])
            }
            context.stroke(
                ridge,
                with: .color(palette.bullishTerracotta),
                style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
            )
        }

        // 4. Active Crosshair & Single-Stock Ridge Ring
        if let activeISO,
           let activeIdx = points.firstIndex(where: { $0.dateISO == activeISO }),
           activeIdx < stockCoords.count {
            let pt = stockCoords[activeIdx]
            var crosshair = Path()
            crosshair.move(to: CGPoint(x: pt.x, y: pTop))
            crosshair.addLine(to: CGPoint(x: pt.x, y: pTop + h))
            context.stroke(
                crosshair,
                with: .color(palette.accentGold.opacity(0.85)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])
            )

            let ringRect = CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9.0, height: 9.0)
            context.fill(Path(ellipseIn: ringRect), with: .color(palette.card))
            context.stroke(Path(ellipseIn: ringRect), with: .color(palette.bullishTerracotta), lineWidth: 2.3)
        }
    }

    private func scrubCrossDayPoint(
        atX x: CGFloat,
        padLeft: CGFloat,
        plotW: CGFloat,
        points: [CrossDaySessionPoint]
    ) {
        guard points.isEmpty == false, plotW > 0 else { return }
        let localX = min(max(x - padLeft, 0.0), plotW)
        let fraction = Double(localX / plotW)
        let idx = min(max(Int((fraction * Double(max(1, points.count - 1))).rounded()), 0), points.count - 1)
        let picked = points[idx]
        if lastScrubbedDateISO != picked.dateISO {
            lastScrubbedDateISO = picked.dateISO
            HapticsManager.shared.playChartScrubTick()
        }
        scrubbedPoint = picked
        viewModel.selectedCrossDayDateISO = picked.dateISO
    }

    private var windowSummaryStrip: some View {
        let firstCP = series.first?.cpRatio ?? snapshot.overallCPRatio
        let lastCP = series.last?.cpRatio ?? snapshot.overallCPRatio
        let cpDrift = OptionAnalyticsEngine.finite(lastCP - firstCP)
        let columns = [
            GridItem(.flexible(minimum: 74), spacing: 6),
            GridItem(.flexible(minimum: 74), spacing: 6),
            GridItem(.flexible(minimum: 74), spacing: 6),
            GridItem(.flexible(minimum: 74), spacing: 6)
        ]

        return LazyVGrid(columns: isRegularWidth ? columns : Array(columns.prefix(2)), spacing: 6) {
            miniMetricWell(
                label: L10n.t("区间均量", "Window Vol Avg", lang),
                value: OptionAnalyticsEngine.safeFormatVolumeTenK(windowAvgVol, isChinese: isZH)
            )
            miniMetricWell(
                label: L10n.t("区间均额", "Window Prem Avg", lang),
                value: OptionAnalyticsEngine.safeFormatPremium(billions: windowAvgPrem)
            )
            miniMetricWell(
                label: L10n.t("CP 漂移", "CP Drift", lang),
                value: String(format: "%@%.2f", cpDrift >= 0 ? "+" : "", cpDrift)
            )
            miniMetricWell(
                label: L10n.t("个股均占比", "Avg Stock Share", lang),
                value: String(format: "%.1f%%", windowAvgStockShare)
            )
        }
    }

    private func miniMetricWell(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.8)
        )
    }

    // MARK: - 3. Market Structure Gauge & Breakdown Card

    private var marketStructureCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.t("市场结构情报", "Market Structure", lang))
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                Text(L10n.t("同步展示成交、权利金、CP、开收盘节奏。", "Volume, premium, CP, open and close rhythm shown together.", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if isRegularWidth {
                HStack(alignment: .center, spacing: 18) {
                    marketStructureGauge
                        .frame(width: 240, height: 148)
                    laneBreakdownBars
                        .frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: 12) {
                    marketStructureGauge
                        .frame(height: 146)
                        .frame(maxWidth: .infinity)
                    laneBreakdownBars
                }
            }

            HairlineDivider()

            marketStructureSixKPIGrid
        }
        .editorialCard(accent: .gold, padding: 14)
        .accessibilityIdentifier("crossday_market_structure_card")
    }

    private var marketStructureGauge: some View {
        let idxShare = max(0.0, OptionAnalyticsEngine.finite(snapshot.indexLane.sharePct))
        let etfShare = max(0.0, OptionAnalyticsEngine.finite(snapshot.etfLane.sharePct))
        let stkShare = max(0.0, OptionAnalyticsEngine.finite(snapshot.stockLane.sharePct))
        let total = max(1e-6, idxShare + etfShare + stkShare)
        let fIdx = idxShare / total
        let fEtf = etfShare / total
        let fStk = stkShare / total

        let localPalette = palette
        let dominantTitle = isZH ? snapshot.dominantLane.lane.titleZH : snapshot.dominantLane.lane.titleEN
        let dominantShare = String(format: "%.1f%%", OptionAnalyticsEngine.finite(snapshot.dominantLane.sharePct))
        let overallCP = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)

        return ZStack(alignment: .bottom) {
            Canvas { context, size in
                guard size.width > 40, size.height > 40 else { return }
                let thickness: CGFloat = 24
                let radius = min(size.width * 0.46, size.height - 16) - thickness * 0.5
                guard radius > 16 else { return }
                let center = CGPoint(x: size.width * 0.5, y: size.height - 10)

                // Track background arch
                var track = Path()
                track.addArc(
                    center: center,
                    radius: radius,
                    startAngle: .degrees(180),
                    endAngle: .degrees(360),
                    clockwise: false
                )
                context.stroke(
                    track,
                    with: .color(localPalette.surfaceSubtle),
                    style: StrokeStyle(lineWidth: thickness, lineCap: .butt)
                )

                // Proportional 3-lane segments with crisp 2-degree architectural gaps
                let gapDeg: Double = 2.0
                let usableDeg: Double = 180.0 - gapDeg * 2.0
                let segments: [(fraction: Double, color: Color)] = [
                    (fIdx, localPalette.bearishCobalt),
                    (fEtf, localPalette.accentGold),
                    (fStk, localPalette.bullishTerracotta)
                ]

                var cursor = 180.0
                for (segIdx, seg) in segments.enumerated() {
                    let span = max(1.0, seg.fraction * usableDeg)
                    let endAngle = min(360.0, cursor + span)
                    var path = Path()
                    path.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(cursor),
                        endAngle: .degrees(endAngle),
                        clockwise: false
                    )
                    context.stroke(
                        path,
                        with: .color(seg.color),
                        style: StrokeStyle(lineWidth: thickness, lineCap: .butt)
                    )
                    cursor = endAngle + (segIdx < segments.count - 1 ? gapDeg : 0.0)
                }

                // Subtle inner hairline arch
                var innerRule = Path()
                innerRule.addArc(
                    center: center,
                    radius: max(8.0, radius - thickness * 0.5 - 6),
                    startAngle: .degrees(184),
                    endAngle: .degrees(356),
                    clockwise: false
                )
                context.stroke(
                    innerRule,
                    with: .color(localPalette.hairlineStrong),
                    lineWidth: 1
                )
            }

            VStack(spacing: 2) {
                Text(dominantTitle)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                Text(dominantShare)
                    .font(OptionTypography.kpiFigure)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkPrimary)
                Text("CP \(overallCP)")
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
            }
            .padding(.bottom, 10)
        }
    }

    private var laneBreakdownBars: some View {
        VStack(spacing: 8) {
            laneProgressRow(
                title: L10n.OverviewText.indexLane(lang),
                sharePct: snapshot.indexLane.sharePct,
                cpRatio: snapshot.indexLane.cpRatio,
                premiumB: snapshot.indexLane.premiumBillions,
                barColor: palette.bearishCobalt
            )
            laneProgressRow(
                title: L10n.OverviewText.etfLane(lang),
                sharePct: snapshot.etfLane.sharePct,
                cpRatio: snapshot.etfLane.cpRatio,
                premiumB: snapshot.etfLane.premiumBillions,
                barColor: palette.accentGold
            )
            laneProgressRow(
                title: L10n.OverviewText.singleStockLane(lang),
                sharePct: snapshot.stockLane.sharePct,
                cpRatio: snapshot.stockLane.cpRatio,
                premiumB: snapshot.stockLane.premiumBillions,
                barColor: palette.bullishTerracotta
            )
        }
    }

    private func laneProgressRow(
        title: String,
        sharePct: Double,
        cpRatio: Double,
        premiumB: Double,
        barColor: Color
    ) -> some View {
        let safeShare = OptionAnalyticsEngine.clamped(sharePct, min: 0.0, max: 100.0)
        return VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let w = max(1.0, geo.size.width)
                let fillW = max(6.0, w * CGFloat(safeShare / 100.0))
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.surfaceSubtle)
                    Capsule()
                        .fill(barColor)
                        .frame(width: min(w, fillW))
                }
            }
            .frame(height: 5)

            HStack(spacing: 8) {
                Text(title)
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(palette.inkPrimary)
                Spacer(minLength: 4)
                Text(String(format: "%.1f%%", safeShare))
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkPrimary)
                Text("·")
                    .foregroundStyle(palette.inkMuted)
                Text("CP \(OptionAnalyticsEngine.safeFormatCP(cpRatio))")
                    .font(OptionTypography.monoTable)
                    .monospacedDigit()
                    .foregroundStyle(barColor)
                Text("·")
                    .foregroundStyle(palette.inkMuted)
                Text(OptionAnalyticsEngine.safeFormatPremium(billions: premiumB))
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    private var marketStructureSixKPIGrid: some View {
        let volRankPct = OptionAnalyticsEngine.clamped(percentiles.volume.percentile, min: 0.0, max: 100.0)
        let cpPct = OptionAnalyticsEngine.clamped(percentiles.cpRatio.percentile, min: 0.0, max: 100.0)
        let ppcPct = OptionAnalyticsEngine.clamped(percentiles.premiumPerContract.percentile, min: 0.0, max: 100.0)

        let columns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 150), spacing: 8),
                GridItem(.flexible(minimum: 150), spacing: 8),
                GridItem(.flexible(minimum: 150), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 140), spacing: 8),
                GridItem(.flexible(minimum: 140), spacing: 8)
            ]

        return LazyVGrid(columns: columns, spacing: 8) {
            structureKPITile(
                eyebrow: L10n.t("量能分位", "Volume Rank", lang),
                value: "\(Int(volRankPct.rounded()))%",
                subtitle: isZH
                    ? "\(OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVs20DPct)) vs 20日均值"
                    : "\(OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVs20DPct)) vs 20D avg",
                ratio: volRankPct / 100.0,
                barColor: HeatColorScale.percentileAccent(percentile: volRankPct, palette: palette)
            )

            structureKPITile(
                eyebrow: L10n.t("单张权利金", "Premium/Contract", lang),
                value: OptionAnalyticsEngine.safeFormatCurrency(snapshot.premiumPerContract, decimals: 0),
                subtitle: isZH
                    ? "P\(String(format: "%.1f", ppcPct)) · 历史 #\(percentiles.premiumPerContract.highRank)/\(percentiles.totalSessions)"
                    : "P\(String(format: "%.1f", ppcPct)) · rank #\(percentiles.premiumPerContract.highRank)/\(percentiles.totalSessions)",
                ratio: ppcPct / 100.0,
                barColor: palette.bullishTerracotta
            )

            structureKPITile(
                eyebrow: L10n.t("开盘集中度", "Open Concentration", lang),
                value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.openHourPct)),
                subtitle: isZH
                    ? "前 60 分钟 · \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.middayPct))) 午盘"
                    : "First 60m · \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.middayPct))) midday",
                ratio: OptionAnalyticsEngine.clamped(radar.openHourPct / 45.0, min: 0.05, max: 1.0),
                barColor: palette.accentGold
            )

            structureKPITile(
                eyebrow: L10n.t("尾盘集中度", "Close Concentration", lang),
                value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.closeHourPct)),
                subtitle: isZH
                    ? "\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct)) vs 20日桶均值"
                    : "\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct)) vs 20D",
                ratio: OptionAnalyticsEngine.clamped(radar.closeHourPct / 45.0, min: 0.05, max: 1.0),
                barColor: palette.accentGold
            )

            structureKPITile(
                eyebrow: L10n.t("主导类别", "Dominant Lane", lang),
                value: isZH ? snapshot.dominantLane.lane.titleZH : snapshot.dominantLane.lane.titleEN,
                subtitle: "\(String(format: "%.1f%%", OptionAnalyticsEngine.finite(snapshot.dominantLane.sharePct))) · CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.dominantLane.cpRatio))",
                ratio: OptionAnalyticsEngine.clamped(snapshot.dominantLane.sharePct / 100.0, min: 0.05, max: 1.0),
                barColor: palette.bullishTerracotta
            )

            structureKPITile(
                eyebrow: L10n.t("CP 结构", "CP Structure", lang),
                value: OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio),
                subtitle: isZH
                    ? "\(Int(cpPct.rounded()))% 历史分位 · Call/Put"
                    : "\(Int(cpPct.rounded()))th pct · Call / Put",
                ratio: cpPct / 100.0,
                barColor: HeatColorScale.cpRatioAccent(cpRatio: snapshot.overallCPRatio, palette: palette)
            )
        }
    }

    private func structureKPITile(
        eyebrow: String,
        value: String,
        subtitle: String,
        ratio: Double,
        barColor: Color
    ) -> some View {
        let clampedRatio = OptionAnalyticsEngine.clamped(ratio, min: 0.05, max: 1.0)
        return VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)

            Text(value)
                .font(OptionTypography.kpiFigure)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text(subtitle)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 2)

            GeometryReader { geo in
                let w = max(1.0, geo.size.width)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.surfaceSubtle)
                    Capsule()
                        .fill(barColor)
                        .frame(width: min(w, max(6.0, w * CGFloat(clampedRatio))))
                }
            }
            .frame(height: 3.5)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    // MARK: - 4. 28-Day Pulse Bar Ribbon & 18-Day Rhythm Ribbon

    private var pulseAndRhythmRibbonsSection: some View {
        let slice28 = Array(historyUpToSelected.suffix(28))
        let slice18 = Array(historyUpToSelected.suffix(18))

        let rhythm18Delta: Double = {
            guard slice18.count >= 2 else { return 0.0 }
            let mid = slice18.count / 2
            let early = slice18[0..<mid].map(\.totalVolumeTenK).filter { $0.isFinite }
            let recent = slice18[mid..<slice18.count].map(\.totalVolumeTenK).filter { $0.isFinite }
            let eAvg = early.isEmpty ? 0.0 : early.reduce(0.0, +) / Double(early.count)
            let rAvg = recent.isEmpty ? 0.0 : recent.reduce(0.0, +) / Double(recent.count)
            guard eAvg > 1e-6 else { return 0.0 }
            return OptionAnalyticsEngine.finite(((rAvg - eAvg) / eAvg) * 100.0)
        }()

        return Group {
            if isRegularWidth {
                HStack(alignment: .top, spacing: 12) {
                    pulseRibbonCard(
                        eyebrow: L10n.t("最近脉冲", "RECENT PULSE", lang),
                        headline: "28D",
                        badgeText: shortMMDD(slice28.last?.dateISO ?? snapshot.dateISO),
                        points: slice28,
                        accent: .terracotta
                    )
                    pulseRibbonCard(
                        eyebrow: L10n.t("18日节奏", "18D RHYTHM", lang),
                        headline: OptionAnalyticsEngine.safeFormatPct(rhythm18Delta),
                        badgeText: "\(slice18.count)D",
                        points: slice18,
                        accent: rhythm18Delta >= 0 ? .gold : .cobalt
                    )
                }
            } else {
                VStack(spacing: 12) {
                    pulseRibbonCard(
                        eyebrow: L10n.t("最近脉冲", "RECENT PULSE", lang),
                        headline: "28D",
                        badgeText: shortMMDD(slice28.last?.dateISO ?? snapshot.dateISO),
                        points: slice28,
                        accent: .terracotta
                    )
                    pulseRibbonCard(
                        eyebrow: L10n.t("18日节奏", "18D RHYTHM", lang),
                        headline: OptionAnalyticsEngine.safeFormatPct(rhythm18Delta),
                        badgeText: "\(slice18.count)D",
                        points: slice18,
                        accent: rhythm18Delta >= 0 ? .gold : .cobalt
                    )
                }
            }
        }
    }

    private func pulseRibbonCard(
        eyebrow: String,
        headline: String,
        badgeText: String,
        points: [CrossDaySessionPoint],
        accent: EditorialAccentBarStyle
    ) -> some View {
        let localPalette = palette
        let vols = points.map { max(0.0, OptionAnalyticsEngine.finite($0.totalVolumeTenK)) }
        let avgV = vols.isEmpty ? 1.0 : max(1.0, vols.reduce(0.0, +) / Double(vols.count))
        let maxV = max(1.0, vols.max() ?? avgV)
        let minV = min(maxV, vols.min() ?? 0.0)
        let spanV = max(1.0, maxV - minV * 0.55)

        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(eyebrow)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                Text(headline)
                    .font(OptionTypography.kpiCompact)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                EditorialBadge(badgeText, tone: .gold, isMonospaced: true)
            }
            .frame(width: 86, alignment: .leading)

            GeometryReader { geo in
                let totalW = max(1.0, geo.size.width)
                Canvas { context, size in
                    guard size.width > 8, size.height > 12, points.isEmpty == false else { return }
                    let n = points.count
                    let gap: CGFloat = n > 20 ? 2.5 : 3.5
                    let barW = max(2.0, (size.width - gap * CGFloat(max(0, n - 1))) / CGFloat(n))
                    let baselineY = size.height - 2

                    // Subtle base hairline
                    var baseRule = Path()
                    baseRule.move(to: CGPoint(x: 0, y: baselineY))
                    baseRule.addLine(to: CGPoint(x: size.width, y: baselineY))
                    context.stroke(baseRule, with: .color(localPalette.goldHairline), lineWidth: 1)

                    for idx in 0..<n {
                        let v = vols[idx]
                        let norm = OptionAnalyticsEngine.clamped((v - minV * 0.55) / spanV, min: 0.22, max: 1.0)
                        let h = max(8.0, CGFloat(norm) * (size.height - 8))
                        let x = CGFloat(idx) * (barW + gap)
                        let rect = CGRect(x: x, y: baselineY - h - 2, width: barW, height: h)

                        let color: Color
                        if v >= avgV * 1.07 {
                            color = localPalette.bullishTerracotta
                        } else if v <= avgV * 0.93 {
                            color = localPalette.bearishCobalt
                        } else {
                            color = localPalette.accentGold
                        }

                        let isLatest = (idx == n - 1)
                        let rounded = Path(roundedRect: rect, cornerRadius: 2)
                        context.fill(rounded, with: .color(isLatest ? color : color.opacity(0.82)))
                        if isLatest {
                            context.stroke(rounded, with: .color(localPalette.inkPrimary), lineWidth: 1.2)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            guard points.isEmpty == false else { return }
                            let frac = Double(min(max(value.location.x / totalW, 0.0), 1.0))
                            let idx = min(max(Int((frac * Double(max(1, points.count - 1))).rounded()), 0), points.count - 1)
                            viewModel.selectDateISO(points[idx].dateISO, playHaptic: true)
                        }
                )
            }
            .frame(height: 58)
        }
        .editorialCard(accent: accent, padding: 12)
    }

    // MARK: - 5. 120-Day Trading-Day Temperature Matrix (5 rows × 24 cols)

    private var temperatureMatrix120DCard: some View {
        let sessions = thermal120Sessions
        let vols = sessions.map { max(0.0, OptionAnalyticsEngine.finite($0.totalVolumeTenK)) }
        let avgVol = vols.isEmpty ? 1.0 : max(1.0, vols.reduce(0.0, +) / Double(vols.count))
        let hotSessions = sessions.filter { OptionAnalyticsEngine.finite($0.totalVolumeTenK) >= avgVol * 1.08 }
        let coolSessions = sessions.filter { OptionAnalyticsEngine.finite($0.totalVolumeTenK) <= avgVol * 0.92 }
        let peakHot = sessions.max { $0.totalVolumeTenK < $1.totalVolumeTenK }
        let troughCool = sessions.min { $0.totalVolumeTenK < $1.totalVolumeTenK }

        let rows = 5
        let cols = 24

        let activeInspected: CrossDaySessionPoint? = {
            if let iso = inspectedThermalDateISO,
               let match = sessions.first(where: { $0.dateISO == iso }) {
                return match
            }
            return sessions.first(where: { $0.dateISO == viewModel.selectedDateISO }) ?? sessions.last
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("交易日温度带", "120-Day Temperature Matrix", lang))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Text(
                        L10n.t(
                            "最近 120 个交易日的热冷切换，点击任意方格直接切换该交易日。",
                            "Thermal shift across 120 trading sessions. Tap any tile to jump directly to that day.",
                            lang
                        )
                    )
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                EditorialBadge("5 × 24", tone: .outlined, isMonospaced: true)
            }

            // 5 rows × 24 cols interactive heat tile matrix
            VStack(spacing: 4) {
                ForEach(0..<rows, id: \.self) { rowIdx in
                    HStack(spacing: 3) {
                        ForEach(0..<cols, id: \.self) { colIdx in
                            let flatIdx = rowIdx * cols + colIdx
                            if flatIdx < sessions.count {
                                let pt = sessions[flatIdx]
                                let isSelected = (pt.dateISO == viewModel.selectedDateISO)
                                let tileFill = thermalTileColor(for: pt.totalVolumeTenK, mean: avgVol)
                                Button {
                                    inspectedThermalDateISO = pt.dateISO
                                    viewModel.selectDateISO(pt.dateISO, playHaptic: true)
                                } label: {
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .fill(tileFill)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: isRegularWidth ? 18 : 15)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .strokeBorder(
                                                    isSelected ? palette.inkPrimary : palette.hairline.opacity(0.6),
                                                    lineWidth: isSelected ? 1.8 : 0.5
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(
                                    "\(pt.dateISO), \(OptionAnalyticsEngine.safeFormatVolumeTenK(pt.totalVolumeTenK, isChinese: isZH))"
                                )
                            } else {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(palette.surfaceSubtle.opacity(0.4))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: isRegularWidth ? 18 : 15)
                            }
                        }
                    }
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 0.9)
            )
            .accessibilityIdentifier("crossday_thermal_matrix")

            // Active Tile Readout + Thermal Scale Legend
            if let pt = activeInspected {
                let deltaVs120 = avgVol > 1e-6 ? ((pt.totalVolumeTenK - avgVol) / avgVol) * 100.0 : 0.0
                HStack(spacing: 8) {
                    EditorialBadge(pt.dateISO, tone: .gold, isMonospaced: true)
                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(pt.totalVolumeTenK, isChinese: isZH))
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                    Text(OptionAnalyticsEngine.safeFormatPct(deltaVs120))
                        .font(OptionTypography.monoTable)
                        .monospacedDigit()
                        .foregroundStyle(HeatColorScale.deltaVs20DAccent(deltaPct: deltaVs120, palette: palette))
                    Spacer(minLength: 4)
                    Text("CP \(OptionAnalyticsEngine.safeFormatCP(pt.cpRatio))")
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                }
            }

            // Hot / Cool Summary Strip
            HStack(spacing: 8) {
                thermalSummaryTile(
                    title: L10n.t("热日", "Hot Sessions", lang),
                    count: "\(hotSessions.count) / \(sessions.count)",
                    detail: peakHot.map {
                        "\(shortMMDD($0.dateISO)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK($0.totalVolumeTenK, isChinese: isZH))"
                    } ?? "--",
                    accent: .terracotta
                )
                thermalSummaryTile(
                    title: L10n.t("冷日", "Cool Sessions", lang),
                    count: "\(coolSessions.count) / \(sessions.count)",
                    detail: troughCool.map {
                        "\(shortMMDD($0.dateISO)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK($0.totalVolumeTenK, isChinese: isZH))"
                    } ?? "--",
                    accent: .cobalt
                )
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private func thermalTileColor(for volumeTenK: Double, mean: Double) -> Color {
        let safeMean = max(1.0, OptionAnalyticsEngine.finite(mean, fallback: 1.0))
        let safeVol = max(0.0, OptionAnalyticsEngine.finite(volumeTenK))
        let rel = (safeVol - safeMean) / safeMean

        if rel >= 0.08 {
            let strength = OptionAnalyticsEngine.clamped((rel - 0.05) / 0.45, min: 0.20, max: 1.0)
            return palette.bullishTerracotta.opacity(palette.isDark ? (0.35 + strength * 0.60) : (0.28 + strength * 0.65))
        } else if rel <= -0.08 {
            let strength = OptionAnalyticsEngine.clamped((abs(rel) - 0.05) / 0.40, min: 0.20, max: 1.0)
            return palette.bearishCobalt.opacity(palette.isDark ? (0.35 + strength * 0.60) : (0.28 + strength * 0.62))
        } else {
            return palette.accentGold.opacity(palette.isDark ? 0.34 : 0.28)
        }
    }

    private func thermalSummaryTile(
        title: String,
        count: String,
        detail: String,
        accent: EditorialAccentBarStyle
    ) -> some View {
        let rail = accent.color(in: palette) ?? palette.accentGold
        return VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
            Text(count)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
            Text(detail)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.vertical, 9)
        .padding(.trailing, 10)
        .padding(.leading, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .leading) {
                palette.surfaceElevated
                Rectangle()
                    .fill(rail)
                    .frame(width: 2.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    // MARK: - 6. Diagnostic Stage Grid (Zero Label Truncation)

    private var diagnosticStageGridSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            fiveDayStageCard
            fiveDayPathCard
            closingConfirmationCard
            rangePosition20D60DCard
            horizonRhythm5_20_60Card
        }
        .accessibilityIdentifier("crossday_diagnostics_grid")
    }

    // 6a. 5D Stage Diagnosis
    private var fiveDayStageCard: some View {
        let cols = twoOrFourColumns
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("5D 阶段读盘", "5D STAGE DIAGNOSIS", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(isZH ? stage5D.verdictZH : stage5D.verdictEN)
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(
                        isZH
                            ? "\(shortMMDD(stage5D.startDateISO)) → \(shortMMDD(stage5D.endDateISO)) 对比前 5 个交易日"
                            : "\(shortMMDD(stage5D.startDateISO)) → \(shortMMDD(stage5D.endDateISO)) vs prior 5 sessions"
                    )
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    OptionAnalyticsEngine.safeFormatPct(stage5D.volChangePct),
                    tone: stage5D.volChangePct >= 0 ? .bullish : .bearish,
                    isMonospaced: true
                )
            }

            LazyVGrid(columns: cols, spacing: 8) {
                diagnosticSubTile(
                    title: L10n.t("量能均值", "Volume Avg", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(stage5D.volChangePct),
                    detail: "\(OptionAnalyticsEngine.safeFormatVolumeTenK(stage5D.currentAvgVolTenK, isChinese: isZH)) / \(OptionAnalyticsEngine.safeFormatVolumeTenK(stage5D.priorAvgVolTenK, isChinese: isZH))",
                    topBarColor: stage5D.volChangePct >= 0 ? palette.accentGold : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("权利金均值", "Premium Avg", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(stage5D.premChangePct),
                    detail: "\(OptionAnalyticsEngine.safeFormatPremium(billions: stage5D.currentAvgPremB)) / \(OptionAnalyticsEngine.safeFormatPremium(billions: stage5D.priorAvgPremB))",
                    topBarColor: stage5D.premChangePct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("CP 均值", "CP Avg", lang),
                    value: String(format: "%@%.2f", stage5D.cpDelta >= 0 ? "+" : "", OptionAnalyticsEngine.finite(stage5D.cpDelta)),
                    detail: "\(OptionAnalyticsEngine.safeFormatCP(stage5D.priorAvgCP)) → \(OptionAnalyticsEngine.safeFormatCP(stage5D.currentAvgCP))",
                    topBarColor: stage5D.cpDelta >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("个股份额", "Stock Share", lang),
                    value: String(format: "%@%.1fpt", stage5D.stockShareDeltaPt >= 0 ? "+" : "", OptionAnalyticsEngine.finite(stage5D.stockShareDeltaPt)),
                    detail: "\(String(format: "%.1f%%", OptionAnalyticsEngine.finite(stage5D.priorStockSharePct))) → \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(stage5D.currentStockSharePct)))",
                    topBarColor: stage5D.stockShareDeltaPt >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                )
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    // 6b. 5D Path (e.g. 3 up / 1 down)
    private var fiveDayPathCard: some View {
        let downSteps = max(0, stage5D.totalSteps - stage5D.upSteps)
        let isUpTilt = stage5D.upSteps >= downSteps
        let cols = twoOrFourColumns

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("5D 路径", "5D PATH", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(
                        isUpTilt
                            ? L10n.t("升温占优", "Upward step dominance", lang)
                            : L10n.t("降温占优", "Cooling step tilt", lang)
                    )
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                    Text(
                        isZH
                            ? "\(stage5D.upSteps) 升 / \(downSteps) 降，当前位于本阶段第 #\(stage5D.closingRankInStage) 位。"
                            : "\(stage5D.upSteps) up / \(downSteps) down; current session ranks #\(stage5D.closingRankInStage) in stage."
                    )
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    isZH ? "\(stage5D.upSteps)升 / \(downSteps)降" : "\(stage5D.upSteps) up / \(downSteps) down",
                    tone: isUpTilt ? .bullish : .bearish,
                    isMonospaced: true
                )
            }

            LazyVGrid(columns: cols, spacing: 8) {
                diagnosticSubTile(
                    title: L10n.t("升降节奏", "Step Cadence", lang),
                    value: "\(stage5D.upSteps)/\(max(1, stage5D.totalSteps))",
                    detail: isZH ? "\(stage5D.upSteps) 升 / \(downSteps) 降" : "\(stage5D.upSteps) up / \(downSteps) down",
                    topBarColor: isUpTilt ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("阶段高点", "Stage High", lang),
                    value: shortMMDD(stage5D.stageHighDateISO),
                    detail: OptionAnalyticsEngine.safeFormatVolumeTenK(stage5D.stageHighVolTenK, isChinese: isZH),
                    topBarColor: palette.bullishTerracotta
                )

                diagnosticSubTile(
                    title: L10n.t("阶段低点", "Stage Low", lang),
                    value: shortMMDD(stage5D.stageLowDateISO),
                    detail: OptionAnalyticsEngine.safeFormatVolumeTenK(stage5D.stageLowVolTenK, isChinese: isZH),
                    topBarColor: palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("尾日位置", "Closing Rank", lang),
                    value: "#\(stage5D.closingRankInStage)",
                    detail: "\(shortMMDD(stage5D.endDateISO)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isZH))",
                    topBarColor: palette.accentGold
                )
            }
        }
        .editorialCard(accent: isUpTilt ? .terracotta : .cobalt, padding: 14)
    }

    // 6c. Closing-Day Confirmation (2/4)
    private var closingConfirmationCard: some View {
        let cols: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 120), spacing: 8),
                GridItem(.flexible(minimum: 120), spacing: 8),
                GridItem(.flexible(minimum: 120), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 135), spacing: 8),
                GridItem(.flexible(minimum: 135), spacing: 8)
            ]

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("尾日确认", "CLOSING-DAY CONFIRMATION", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(isZH ? confirmation.verdictZH : confirmation.verdictEN)
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(shortMMDD(confirmation.prevDateISO)) → \(shortMMDD(confirmation.currentDateISO))")
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    "\(confirmation.confirmedCount)/4",
                    tone: confirmation.confirmedCount >= 3 ? .bullish : (confirmation.confirmedCount == 2 ? .gold : .bearish),
                    isMonospaced: true
                )
            }

            LazyVGrid(columns: cols, spacing: 8) {
                diagnosticSubTile(
                    title: L10n.t("成交量", "Volume", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(confirmation.volDeltaPct),
                    detail: isZH ? "较前一交易日" : "vs prior session",
                    topBarColor: confirmation.volDeltaPct > 2.0 ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("权利金", "Premium", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(confirmation.premDeltaPct),
                    detail: isZH ? "权利金名义变动" : "Notional delta",
                    topBarColor: confirmation.premDeltaPct > 2.0 ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("CP 变化", "CP Delta", lang),
                    value: String(format: "%@%.2f", confirmation.cpDelta >= 0 ? "+" : "", OptionAnalyticsEngine.finite(confirmation.cpDelta)),
                    detail: "\(OptionAnalyticsEngine.safeFormatCP(confirmation.prevCP)) → \(OptionAnalyticsEngine.safeFormatCP(confirmation.currentCP))",
                    topBarColor: confirmation.cpDelta > 0.05 ? palette.bullishTerracotta : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("个股份额", "Stock Share", lang),
                    value: String(format: "%@%.1fpt", confirmation.stockShareDeltaPt >= 0 ? "+" : "", OptionAnalyticsEngine.finite(confirmation.stockShareDeltaPt)),
                    detail: "\(String(format: "%.1f%%", OptionAnalyticsEngine.finite(confirmation.prevStockSharePct))) → \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(confirmation.currentStockSharePct)))",
                    topBarColor: confirmation.stockShareDeltaPt >= 0 ? palette.accentGold : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("金量弹性", "Prem / Contract", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(confirmation.premPerContractDeltaPct),
                    detail: "\(OptionAnalyticsEngine.safeFormatCurrency(confirmation.prevPremPerContract, decimals: 0)) → \(OptionAnalyticsEngine.safeFormatCurrency(confirmation.currentPremPerContract, decimals: 0))",
                    topBarColor: confirmation.premPerContractDeltaPct >= 0 ? palette.positiveEmerald : palette.bearishCobalt
                )

                diagnosticSubTile(
                    title: L10n.t("确认度", "Confirmation", lang),
                    value: "\(confirmation.confirmedCount)/4",
                    detail: L10n.t("升温证据达标项", "Warming checks passed", lang),
                    topBarColor: confirmation.confirmedCount >= 3 ? palette.bullishTerracotta : palette.accentGold
                )
            }
        }
        .editorialCard(accent: .terracotta, padding: 14)
    }

    // 6d. 20D & 60D Range Position (#1/20, #1/60)
    private var rangePosition20D60DCard: some View {
        let cols = twoOrFourColumns
        let isNearTop = rangePos.position20DPct >= 75.0

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("尾日区间位置", "20D & 60D RANGE POSITION", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(
                        isNearTop
                            ? L10n.t("尾日靠近区间上沿", "Closing near upper range", lang)
                            : L10n.t("尾日处于区间中枢", "Closing inside mid-range", lang)
                    )
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                    Text(
                        isZH
                            ? "20D #\(rangePos.rankIn20D)/\(max(1, rangePos.count20D)) · 60D #\(rangePos.rankIn60D)/\(max(1, rangePos.count60D))"
                            : "20D #\(rangePos.rankIn20D)/\(max(1, rangePos.count20D)) · 60D #\(rangePos.rankIn60D)/\(max(1, rangePos.count60D))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    "#\(rangePos.rankIn20D)/\(max(1, rangePos.count20D))",
                    tone: isNearTop ? .bullish : .gold,
                    isMonospaced: true
                )
            }

            LazyVGrid(columns: cols, spacing: 8) {
                diagnosticSubTile(
                    title: "20D",
                    value: "#\(rangePos.rankIn20D)/\(max(1, rangePos.count20D))",
                    detail: isZH
                        ? "区间 \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(rangePos.position20DPct)))"
                        : "Range \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(rangePos.position20DPct)))",
                    topBarColor: palette.bullishTerracotta
                )

                diagnosticSubTile(
                    title: "60D",
                    value: "#\(rangePos.rankIn60D)/\(max(1, rangePos.count60D))",
                    detail: isZH
                        ? "区间 \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(rangePos.position60DPct)))"
                        : "Range \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(rangePos.position60DPct)))",
                    topBarColor: palette.bullishTerracotta
                )

                diagnosticSubTile(
                    title: L10n.t("20D 高点", "20D High", lang),
                    value: shortMMDD(rangePos.high20DDateISO),
                    detail: OptionAnalyticsEngine.safeFormatVolumeTenK(rangePos.high20DVolTenK, isChinese: isZH),
                    topBarColor: palette.accentGold
                )

                diagnosticSubTile(
                    title: L10n.t("20D 低点", "20D Low", lang),
                    value: shortMMDD(rangePos.low20DDateISO),
                    detail: OptionAnalyticsEngine.safeFormatVolumeTenK(rangePos.low20DVolTenK, isChinese: isZH),
                    topBarColor: palette.bearishCobalt
                )
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    // 6e. Short-Mid-Long Horizon Rhythm (5D / 20D / 60D)
    private var horizonRhythm5_20_60Card: some View {
        let bands: [RhythmBandMetric] = [rhythm.band5D, rhythm.band20D, rhythm.band60D]
        let columns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 150), spacing: 8),
                GridItem(.flexible(minimum: 150), spacing: 8),
                GridItem(.flexible(minimum: 150), spacing: 8)
            ]
            : [GridItem(.flexible(minimum: 220), spacing: 8)]

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("短 / 中 / 长周期节奏", "SHORT-MID-LONG HORIZON RHYTHM", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(L10n.t("5D / 20D / 60D 动量共振", "5D / 20D / 60D Horizon Alignment", lang))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(L10n.t("综合", "Composite", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                    Text(OptionAnalyticsEngine.safeFormatPct(rhythm.compositeDeltaPct))
                        .font(OptionTypography.kpiCompact)
                        .monospacedDigit()
                        .foregroundStyle(
                            rhythm.compositeDeltaPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                        )
                }
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(bands, id: \.label) { band in
                    horizonBandCard(band)
                }
            }
        }
        .editorialCard(accent: .cobalt, padding: 14)
    }

    private func horizonBandCard(_ band: RhythmBandMetric) -> some View {
        let accentColor = band.volDeltaPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
        let cpStr = String(format: "%@%.2f", band.cpDelta >= 0 ? "+" : "", OptionAnalyticsEngine.finite(band.cpDelta))
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                EditorialBadge(band.label, tone: band.volDeltaPct >= 0 ? .bullish : .bearish, isMonospaced: true)
                Spacer(minLength: 4)
                Text(OptionAnalyticsEngine.safeFormatPct(band.volDeltaPct))
                    .font(OptionTypography.kpiCompact)
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
            }

            HStack(spacing: 10) {
                Text(
                    isZH
                        ? "权利金 \(OptionAnalyticsEngine.safeFormatPct(band.premDeltaPct))"
                        : "Premium \(OptionAnalyticsEngine.safeFormatPct(band.premDeltaPct))"
                )
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)

                Text("·")
                    .foregroundStyle(palette.inkMuted)

                Text("CP \(cpStr)")
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            VStack(spacing: 0) {
                Rectangle()
                    .fill(accentColor)
                    .frame(height: 2.5)
                palette.surfaceElevated
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    private var twoOrFourColumns: [GridItem] {
        if isRegularWidth {
            return [
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8)
            ]
        }
        return [
            GridItem(.flexible(minimum: 135), spacing: 8),
            GridItem(.flexible(minimum: 135), spacing: 8)
        ]
    }

    private func diagnosticSubTile(
        title: String,
        value: String,
        detail: String,
        topBarColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Text(detail)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 10)
        .padding(.bottom, 9)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            VStack(spacing: 0) {
                Rectangle()
                    .fill(topBarColor)
                    .frame(height: 2.5)
                palette.surfaceElevated
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    // MARK: - Helpers

    private func shortMMDD(_ iso: String) -> String {
        guard iso.count >= 10 else { return iso.isEmpty ? "--" : iso }
        return String(iso.suffix(5)).replacingOccurrences(of: "-", with: "/")
    }
}
