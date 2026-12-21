import SwiftUI

@MainActor
public struct OverviewView: View {
    private enum SessionComparisonMode: String, CaseIterable, Sendable {
        case priorSession
        case avg20D
        case off

        var next: SessionComparisonMode {
            switch self {
            case .priorSession: return .avg20D
            case .avg20D: return .off
            case .off: return .priorSession
            }
        }

        func title(isChinese: Bool) -> String {
            switch self {
            case .priorSession:
                return isChinese ? "对比前日" : "vs Prior Session"
            case .avg20D:
                return isChinese ? "对比20日均" : "vs 20D Avg"
            case .off:
                return isChinese ? "对比: 关" : "Compare: Off"
            }
        }

        var symbolName: String {
            switch self {
            case .priorSession: return "arrow.left.arrow.right"
            case .avg20D: return "chart.line.uptrend.xyaxis"
            case .off: return "eye.slash"
            }
        }
    }

    private struct SessionComparisonDeltas: Sendable {
        let anchorTag: String
        let volumeDeltaPct: Double
        let premiumDeltaBillions: Double
        let cpDelta: Double
        let indexShareDeltaPt: Double
        let etfShareDeltaPt: Double
        let stockShareDeltaPt: Double
    }

    @ObservedObject public var viewModel: OptionBriefViewModel

    @Environment(\.optionPalette) private var palette
    @Environment(\.appLanguage) private var language
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var comparisonMode: SessionComparisonMode = .priorSession

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var snapshot: OptionUniverseSnapshot {
        viewModel.snapshot
    }

    private var isChinese: Bool {
        language == .zhHans
    }

    private var isRegular: Bool {
        horizontalSizeClass == .regular
    }

    private var percentiles: SessionPercentilesResult {
        viewModel.sessionPercentiles
    }

    private var riskRadar: IntradayRiskRadarResult {
        viewModel.intradayRiskRadar
    }

    private var rotation: RotationAnalyticsResult {
        viewModel.rotationAnalytics
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 14) {
                if viewModel.isRefreshing || viewModel.liveStatus.isLive {
                    liveTelemetryNoticeBar
                }

                tradingTimelineCard
                eightMetricRibbon
                sessionTapeHeroAndMatrix
                historicalRankStrip
                crossLaneHedgeSplitSection
                quickViewLaunchersSection
                workstationShortcutsSection
                editorialFooter
            }
            .padding(.horizontal, isRegular ? 18 : 14)
            .padding(.top, 14)
            .padding(.bottom, 32)
        }
        .background(palette.canvas)
        .refreshable {
            await viewModel.refreshLiveData()
        }
        .accessibilityIdentifier("overview_scroll_view")
    }

    // MARK: - Live Telemetry Status Strip (Non-Blocking)

    private var liveTelemetryNoticeBar: some View {
        HStack(spacing: 10) {
            if viewModel.isRefreshing {
                ProgressView()
                    .controlSize(.small)
                    .tint(palette.accentGold)
            } else {
                Circle()
                    .fill(palette.positiveEmerald)
                    .frame(width: 8, height: 8)
            }

            Text(viewModel.liveStatus.detailText(language: language))
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer(minLength: 6)

            Button {
                viewModel.openMassiveSettings()
            } label: {
                Text(L10n.t("数据源", "Source", language))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
            }
            .buttonStyle(.plain)
        }
        .editorialCard(accent: viewModel.liveStatus.isLive ? .emerald : .gold, padding: 10)
    }

    // MARK: - Section 1: 576-Session Trading-Day Timeline Scrubber Card

    private var tradingTimelineCard: some View {
        let history = snapshot.crossDayHistory
        let dates = viewModel.allSessionDatesISO
        let currentIdx = viewModel.selectedDateIndex
        let totalCount = max(1, dates.count)
        let startDisplay = Self.slashDate(dates.first ?? EmbeddedOptionBaseline.earliestDateISO)
        let endDisplay = Self.slashDate(dates.last ?? EmbeddedOptionBaseline.latestDateISO)
        let canStepPrev = currentIdx > 0
        let canStepNext = currentIdx < (totalCount - 1)

        return VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.OverviewText.tradingTimeline(language))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)

                    Text(isChinese ? "\(startDisplay) 至 \(endDisplay)" : "\(startDisplay) → \(endDisplay)")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkSecondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 8)

                EditorialBadge(
                    "#\(currentIdx + 1) / \(totalCount)",
                    tone: .gold,
                    isMonospaced: true
                )
            }

            // Steppers + Interactive 576-Session Silhouette Scrubber
            HStack(alignment: .center, spacing: 8) {
                timelineStepButton(
                    systemImage: "chevron.left",
                    enabled: canStepPrev,
                    identifier: "timeline_prev_btn",
                    label: L10n.t("上一交易日", "Previous trading day", language)
                ) {
                    viewModel.stepSession(by: -1)
                }

                VStack(spacing: 4) {
                    timelineDateTickLabels(dates: dates)

                    timelineScrubberCanvas(
                        history: history,
                        dates: dates,
                        selectedIndex: currentIdx
                    )
                }
                .frame(maxWidth: .infinity)

                timelineStepButton(
                    systemImage: "chevron.right",
                    enabled: canStepNext,
                    identifier: "timeline_next_btn",
                    label: L10n.t("下一交易日", "Next trading day", language)
                ) {
                    viewModel.stepSession(by: 1)
                }
            }

            // Selected Date Trigger Pill + Data Landed Legend (Adaptive for 375pt iPhone & iPad)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    calendarTriggerButton
                    Spacer(minLength: 4)
                    HStack(spacing: 12) {
                        legendItem(
                            color: palette.accentGold,
                            label: L10n.OverviewText.dataLanded(language)
                        )
                        legendItem(
                            color: palette.inkMuted.opacity(0.45),
                            label: L10n.OverviewText.noLocalData(language)
                        )
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    calendarTriggerButton
                    HStack(spacing: 14) {
                        legendItem(
                            color: palette.accentGold,
                            label: L10n.OverviewText.dataLanded(language)
                        )
                        legendItem(
                            color: palette.inkMuted.opacity(0.45),
                            label: L10n.OverviewText.noLocalData(language)
                        )
                    }
                    .padding(.leading, 2)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private var calendarTriggerButton: some View {
        Button {
            viewModel.openCalendar()
        } label: {
            HStack(spacing: 7) {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(palette.accentGold)
                    .frame(width: 12, height: 3)

                Text(L10n.OverviewText.selectedTradingDay(language))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)

                Text(viewModel.selectedDateISO)
                    .font(OptionTypography.monoTableBold)
                    .foregroundStyle(palette.inkPrimary)
                    .monospacedDigit()
                    .lineLimit(1)

                Text(L10n.OverviewText.openCalendar(language))
                    .font(.system(size: 11.5, weight: .semibold, design: .default))
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .lineLimit(1)

                Image(systemName: "calendar")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.goldHairline, lineWidth: 1)
            )
            .frame(minHeight: OptionTheme.minHitTarget)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("open_calendar_btn")
    }

    private func timelineStepButton(
        systemImage: String,
        enabled: Bool,
        identifier: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(enabled ? palette.inkPrimary : palette.inkMuted.opacity(0.4))
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )
                .frame(minWidth: OptionTheme.minHitTarget, minHeight: OptionTheme.minHitTarget)
        }
        .buttonStyle(.plain)
        .disabled(enabled == false)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    private func timelineDateTickLabels(dates: [String]) -> some View {
        let count = dates.count
        let tickFractions: [Double] = isRegular ? [0.0, 0.25, 0.50, 0.75, 1.0] : [0.0, 0.34, 0.67, 1.0]

        return HStack {
            ForEach(Array(tickFractions.enumerated()), id: \.offset) { offset, frac in
                let idx = count > 1 ? min(count - 1, max(0, Int((Double(count - 1) * frac).rounded()))) : 0
                let label = dates.indices.contains(idx) ? Self.compactYearMonth(dates[idx], isChinese: isChinese) : ""
                Text(label)
                    .font(.system(size: 10, weight: offset == tickFractions.count - 1 ? .semibold : .medium, design: .monospaced))
                    .foregroundStyle(offset == tickFractions.count - 1 ? palette.inkPrimary : palette.inkMuted)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
                if offset < tickFractions.count - 1 {
                    Spacer(minLength: 4)
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private func timelineScrubberCanvas(
        history: [CrossDaySessionPoint],
        dates: [String],
        selectedIndex: Int
    ) -> some View {
        let count = max(1, dates.count)
        let progress = count > 1 ? Double(selectedIndex) / Double(count - 1) : 1.0
        let maxVol = max(
            1.0,
            history.map { OptionAnalyticsEngine.finite($0.totalVolumeTenK) }.max() ?? 9000.0
        )

        return GeometryReader { geo in
            let width = max(1.0, geo.size.width)
            let knobRadius: CGFloat = 7.0
            let trackInset: CGFloat = knobRadius + 2.0
            let usableWidth = max(1.0, width - trackInset * 2.0)
            let activeX = trackInset + CGFloat(progress) * usableWidth

            Canvas { context, size in
                let trackY = size.height - 9.0
                let maxBarHeight = max(8.0, trackY - 6.0)
                let barAreaWidth = max(1.0, size.width - trackInset * 2.0)

                // Downsample 576 points to ~120 crisp silhouette columns for museum-grade sharpness
                let buckets = min(max(36, Int(barAreaWidth / 2.6)), max(1, history.count))
                let colWidth = barAreaWidth / CGFloat(buckets)

                if history.isEmpty == false {
                    for b in 0..<buckets {
                        let startIdx = (b * history.count) / buckets
                        let endIdx = max(startIdx + 1, ((b + 1) * history.count) / buckets)
                        let clampedEnd = min(history.count, endIdx)
                        var peak = 0.0
                        for i in startIdx..<clampedEnd {
                            let v = OptionAnalyticsEngine.finite(history[i].totalVolumeTenK)
                            if v > peak { peak = v }
                        }
                        let ratio = HeatColorScale.clampUnit(peak / maxVol)
                        let barH = max(3.0, CGFloat(ratio) * maxBarHeight)
                        let x = trackInset + CGFloat(b) * colWidth
                        let isNearCursor = abs((x + colWidth * 0.5) - activeX) <= max(6.0, colWidth * 2.2)

                        let barRect = CGRect(
                            x: x,
                            y: trackY - barH - 2.0,
                            width: max(1.2, colWidth - 0.6),
                            height: barH
                        )
                        let barColor = isNearCursor
                            ? palette.accentGold.opacity(palette.isDark ? 0.52 : 0.42)
                            : (palette.isDark ? Color(hex: 0x334157, alpha: 0.72) : Color(hex: 0xD5CFC2, alpha: 0.90))
                        context.fill(Path(barRect), with: .color(barColor))
                    }
                }

                // Highlight beacon behind active session thumb
                let beaconRect = CGRect(
                    x: activeX - 5.5,
                    y: 4.0,
                    width: 11.0,
                    height: max(10.0, trackY - 6.0)
                )
                context.fill(
                    Path(roundedRect: beaconRect, cornerRadius: 3.5),
                    with: .color(palette.accentGold.opacity(palette.isDark ? 0.24 : 0.20))
                )

                // Full baseline track
                var baseLine = Path()
                baseLine.move(to: CGPoint(x: trackInset, y: trackY))
                baseLine.addLine(to: CGPoint(x: size.width - trackInset, y: trackY))
                context.stroke(baseLine, with: .color(palette.hairlineStrong), lineWidth: 2.2)

                // Active antique-gold progress rail
                var activeLine = Path()
                activeLine.move(to: CGPoint(x: trackInset, y: trackY))
                activeLine.addLine(to: CGPoint(x: activeX, y: trackY))
                context.stroke(activeLine, with: .color(palette.accentGold), lineWidth: 2.6)

                // Antique-gold scrubber thumb
                let knobRect = CGRect(
                    x: activeX - knobRadius,
                    y: trackY - knobRadius,
                    width: knobRadius * 2.0,
                    height: knobRadius * 2.0
                )
                context.fill(Path(ellipseIn: knobRect), with: .color(palette.card))
                context.stroke(Path(ellipseIn: knobRect), with: .color(palette.accentGold), lineWidth: 2.6)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard dates.count > 1 else { return }
                        let clampedX = min(max(value.location.x - trackInset, 0.0), usableWidth)
                        let frac = clampedX / usableWidth
                        let targetIdx = min(dates.count - 1, max(0, Int((Double(frac) * Double(dates.count - 1)).rounded())))
                        if targetIdx != viewModel.selectedDateIndex {
                            viewModel.selectDateISO(dates[targetIdx], playHaptic: true)
                        }
                    }
            )
        }
        .frame(height: 52)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.OverviewText.tradingTimeline(language))
        .accessibilityValue(viewModel.selectedDateISO)
        .accessibilityIdentifier("timeline_scrubber_canvas")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                viewModel.stepSession(by: 1)
            case .decrement:
                viewModel.stepSession(by: -1)
            @unknown default:
                break
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(color)
                .frame(width: 10, height: 2.5)
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
        }
    }

    // MARK: - Section 2: 8-Metric Ribbon (2-col iPhone / 4-col iPad) + v1.01 Session Comparison Ghost Overlay

    private var eightMetricRibbon: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 4 : 2
        )

        let deltas = activeComparisonDeltas
        let volFormatted = OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isChinese)
        let volDeltaPrevFormatted = OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVsPrevPct)
        let volDelta20DFormatted = OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVs20DPct)
        let volSubtitle: String = {
            if comparisonMode == .avg20D {
                return "\(L10n.CommonText.vs20D(language)) \(volDelta20DFormatted)"
            }
            return "\(L10n.CommonText.vsPrev(language)) \(volDeltaPrevFormatted)"
        }()
        let volSubtitlePositive = (comparisonMode == .avg20D ? snapshot.volumeVs20DPct : snapshot.volumeVsPrevPct) >= 0

        let premFormatted = OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions)
        let cpFormatted = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)
        let rowsFormatted = Self.formatIntegerWithCommas(snapshot.validRowsCount)
        let premPerContractFormatted = OptionAnalyticsEngine.safeFormatCurrency(snapshot.premiumPerContract, decimals: 0)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 5) {
                    Text(L10n.t("当日结构指标", "SESSION METRICS", language))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.3 : 0.75)
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)

                    if let deltas {
                        Text("· vs \(deltas.anchorTag)")
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                        comparisonMode = comparisonMode.next
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: comparisonMode.symbolName)
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(comparisonMode.title(isChinese: isChinese))
                            .font(.system(size: 11, weight: .semibold, design: .default))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .opacity(0.75)
                    }
                    .foregroundStyle(
                        comparisonMode == .off
                            ? palette.inkSecondary
                            : (palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    )
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                comparisonMode == .off
                                    ? palette.surfaceElevated
                                    : palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12)
                            )
                    )
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                comparisonMode == .off ? palette.hairlineStrong : palette.goldHairline,
                                lineWidth: 0.9
                            )
                    )
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview_compare_mode_btn")
                .accessibilityLabel(L10n.t("切换对比基线", "Switch comparison baseline", language))
                .accessibilityValue(comparisonMode.title(isChinese: isChinese))
            }

            LazyVGrid(columns: columns, spacing: 10) {
                // 1. Current Day (Inverted dark ink anchor tile in Light mode)
                Button {
                    viewModel.openCalendar()
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .center, spacing: 4) {
                            Text(L10n.OverviewText.currentDay(language))
                                .font(OptionTypography.eyebrow)
                                .foregroundStyle(palette.isDark ? palette.inkSecondary : palette.heroInkMuted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)

                            if let deltas {
                                Spacer(minLength: 2)
                                Text("vs \(deltas.anchorTag)")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0xD8A84E))
                                    .monospacedDigit()
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                                            .fill(Color(hex: 0xD8A84E, alpha: 0.16))
                                    )
                            }
                        }

                        Text(snapshot.dateISO)
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.isDark ? palette.inkPrimary : palette.heroInkText)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        Text("\(rowsFormatted) \(L10n.OverviewText.validRows(language))")
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.isDark ? palette.inkMuted : palette.heroInkMuted)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .editorialCard(
                        accent: palette.isDark ? .gold : .none,
                        padding: 12,
                        isInvertedHero: palette.isDark == false
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview_kpi_current_day")

                // 2. Total Option Volume
                kpiRibbonTile(
                    label: L10n.OverviewText.totalOptionVolume(language),
                    value: volFormatted,
                    subtitle: volSubtitle,
                    subtitleColor: volSubtitlePositive ? palette.positiveEmerald : palette.bearishCobalt,
                    accent: .gold,
                    deltaText: deltas.map { OptionAnalyticsEngine.safeFormatPct($0.volumeDeltaPct) },
                    deltaColor: deltas.map { $0.volumeDeltaPct >= 0 ? palette.positiveEmerald : palette.bearishCobalt }
                )

                // 3. Premium Notional
                kpiRibbonTile(
                    label: L10n.OverviewText.premiumNotional(language),
                    value: premFormatted,
                    subtitle: "\(premPerContractFormatted) / \(L10n.t("张", "contract", language))",
                    subtitleColor: palette.inkMuted,
                    accent: .none,
                    deltaText: deltas.map { Self.formatSignedPremiumDelta($0.premiumDeltaBillions) },
                    deltaColor: deltas.map { $0.premiumDeltaBillions >= 0 ? palette.positiveEmerald : palette.bearishCobalt }
                )

                // 4. Call / Put Ratio
                kpiRibbonTile(
                    label: L10n.t("Call/Put 比", "Call / Put", language),
                    value: cpFormatted,
                    subtitle: isChinese ? "Call / Put" : "C/P Ratio",
                    subtitleColor: HeatColorScale.cpRatioAccent(cpRatio: snapshot.overallCPRatio, palette: palette),
                    accent: .none,
                    deltaText: deltas.map { Self.formatSignedCPDelta($0.cpDelta) },
                    deltaColor: deltas.map { Self.cpDeltaColor($0.cpDelta, palette: palette) },
                    labelMinimumScaleFactor: 0.84
                )

                // 5. Index Lane
                kpiRibbonTile(
                    label: L10n.OverviewText.indexLane(language),
                    value: OptionAnalyticsEngine.safeFormatPct(snapshot.indexLane.sharePct, showPlus: false),
                    subtitle: "CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio)) · \(OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.indexLane.premiumBillions))",
                    subtitleColor: palette.inkMuted,
                    accent: .cobalt,
                    deltaText: deltas.map { Self.formatSignedPointDelta($0.indexShareDeltaPt) },
                    deltaColor: deltas.map { Self.shareDeltaColor($0.indexShareDeltaPt, palette: palette) }
                )

                // 6. ETF Lane
                kpiRibbonTile(
                    label: L10n.OverviewText.etfLane(language),
                    value: OptionAnalyticsEngine.safeFormatPct(snapshot.etfLane.sharePct, showPlus: false),
                    subtitle: "CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.etfLane.cpRatio)) · \(OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.etfLane.premiumBillions))",
                    subtitleColor: palette.inkMuted,
                    accent: .cobalt,
                    deltaText: deltas.map { Self.formatSignedPointDelta($0.etfShareDeltaPt) },
                    deltaColor: deltas.map { Self.shareDeltaColor($0.etfShareDeltaPt, palette: palette) }
                )

                // 7. Single Stock Lane
                kpiRibbonTile(
                    label: L10n.OverviewText.singleStockLane(language),
                    value: OptionAnalyticsEngine.safeFormatPct(snapshot.stockLane.sharePct, showPlus: false),
                    subtitle: "CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio)) · \(OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.stockLane.premiumBillions))",
                    subtitleColor: palette.inkMuted,
                    accent: .terracotta,
                    deltaText: deltas.map { Self.formatSignedPointDelta($0.stockShareDeltaPt) },
                    deltaColor: deltas.map { Self.shareDeltaColor($0.stockShareDeltaPt, palette: palette) }
                )

                // 8. Data Version
                kpiRibbonTile(
                    label: L10n.OverviewText.dataVersion(language),
                    value: rowsFormatted,
                    subtitle: snapshot.dataVersionLabel,
                    subtitleColor: palette.inkMuted,
                    accent: .none
                )
            }
        }
    }

    private func kpiRibbonTile(
        label: String,
        value: String,
        subtitle: String,
        subtitleColor: Color,
        accent: EditorialAccentBarStyle,
        deltaText: String? = nil,
        deltaColor: Color? = nil,
        labelMinimumScaleFactor: CGFloat = 0.76
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 3) {
                Text(label)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(labelMinimumScaleFactor)

                if let deltaText, let deltaColor {
                    Spacer(minLength: 1)
                    ghostDeltaBadge(deltaText, color: deltaColor)
                }
            }

            Text(value)
                .font(.system(size: 19, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.78)

            Text(subtitle)
                .font(OptionTypography.monoMicro)
                .foregroundStyle(subtitleColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .editorialCard(accent: accent, padding: 12)
    }

    private func ghostDeltaBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .foregroundStyle(color)
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(color.opacity(palette.isDark ? 0.16 : 0.11))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .strokeBorder(color.opacity(palette.isDark ? 0.34 : 0.28), lineWidth: 0.75)
            )
    }

    // MARK: - Section 3: Session Tape Hero + 6 KPI Tiles

    private var sessionTapeHeroAndMatrix: some View {
        VStack(alignment: .leading, spacing: 10) {
            sessionTapeHeroCard
            sessionTapeSixTiles
        }
    }

    private var sessionTapeHeroCard: some View {
        let headline = isChinese ? snapshot.digest.headlineZH : snapshot.digest.headlineEN
        let vsPrev = OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVsPrevPct)
        let cpText = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)
        let leaderSymbols = buildHeroLeaderSymbols()

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.OverviewText.sessionTapeEyebrow(language))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.4 : 0.9)
                    .foregroundStyle(Color(hex: 0xD8A84E))

                Spacer()

                Text(snapshot.dateISO)
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.heroInkMuted)
                    .monospacedDigit()
            }

            Text(headline)
                .font(isRegular ? OptionTypography.sessionHeadline : OptionTypography.sessionHeadlineCompact)
                .lineSpacing(4)
                .foregroundStyle(palette.heroInkText)
                .fixedSize(horizontal: false, vertical: true)

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 1)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 8) {
                    Text("\(L10n.CommonText.vsPrev(language)) \(vsPrev) · CP \(cpText)")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.heroInkMuted)
                        .monospacedDigit()
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    heroLeaderChips(leaderSymbols)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("\(L10n.CommonText.vsPrev(language)) \(vsPrev) · CP \(cpText)")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.heroInkMuted)
                        .monospacedDigit()
                        .lineLimit(1)

                    heroLeaderChips(leaderSymbols)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 16, isInvertedHero: true)
        .accessibilityIdentifier("overview_session_tape_hero")
    }

    private func heroLeaderChips(_ leaderSymbols: [String]) -> some View {
        HStack(spacing: 5) {
            Text(L10n.CommonText.leadersPrefix(language))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.heroInkMuted)
                .lineLimit(1)

            ForEach(leaderSymbols, id: \.self) { sym in
                Button {
                    viewModel.openSymbolFocus(sym)
                } label: {
                    Text(sym)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: 0xD8A84E))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var sessionTapeSixTiles: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 3 : 2
        )

        let heatPct = OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVs20DPct)
        let dominant = snapshot.dominantLane
        let dominantName = isChinese ? dominant.lane.titleZH : dominant.lane.titleEN
        let dominantDetail = "\(OptionAnalyticsEngine.safeFormatPct(dominant.sharePct, showPlus: false)) · CP \(OptionAnalyticsEngine.safeFormatCP(dominant.cpRatio))"

        let openLeads = riskRadar.openHourPct >= riskRadar.closeHourPct
        let rhythmTitle = openLeads
            ? L10n.t("开盘成交主导", "open leads close", language)
            : L10n.t("尾盘放量主导", "close leads open", language)
        let rhythmSub = String(format: "%.1f%% / %.1f%%", riskRadar.openHourPct, riskRadar.closeHourPct)

        let high28D = compute28DHighSession()
        let anchorRow = snapshot.premiumAnchorRow
        let extremeRow = snapshot.cpExtremeRow

        return LazyVGrid(columns: columns, spacing: 10) {
            // 1. Volume Heat
            sessionMicroTile(
                eyebrow: L10n.OverviewText.volumeHeat(language),
                headline: heatPct,
                detail: L10n.CommonText.vs20D(language),
                accent: snapshot.volumeVs20DPct >= 0 ? .terracotta : .cobalt,
                isMonospacedHeadline: true
            )

            // 2. Dominant Lane
            sessionMicroTile(
                eyebrow: L10n.OverviewText.dominantLane(language),
                headline: dominantName,
                detail: dominantDetail,
                accent: dominant.lane == .singleStock ? .terracotta : .cobalt,
                isMonospacedHeadline: false
            )

            // 3. Intraday Rhythm
            sessionMicroTile(
                eyebrow: L10n.OverviewText.intradayRhythm(language),
                headline: rhythmTitle,
                detail: rhythmSub,
                accent: .gold,
                isMonospacedHeadline: false
            )

            // 4. 28D High
            sessionMicroTile(
                eyebrow: L10n.OverviewText.high28D(language),
                headline: Self.mmddLabel(high28D.dateISO),
                detail: OptionAnalyticsEngine.safeFormatVolumeTenK(high28D.totalVolumeTenK, isChinese: isChinese),
                accent: .gold,
                isMonospacedHeadline: true
            )

            // 5. Premium Anchor (Interactive -> focuses symbol)
            Button {
                let sym = anchorRow?.symbol ?? "QQQ"
                viewModel.openSymbolFocus(sym)
            } label: {
                sessionMicroTile(
                    eyebrow: L10n.OverviewText.premiumAnchor(language),
                    headline: anchorRow?.symbol ?? "QQQ",
                    detail: OptionAnalyticsEngine.safeFormatPremium(millions: anchorRow?.premiumMillions ?? 3700.0),
                    accent: .terracotta,
                    isMonospacedHeadline: true,
                    showsChevron: true
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("overview_premium_anchor_btn")

            // 6. CP Extreme (Interactive -> focuses symbol)
            Button {
                let sym = extremeRow?.symbol ?? "RIOT"
                viewModel.openSymbolFocus(sym)
            } label: {
                sessionMicroTile(
                    eyebrow: L10n.OverviewText.cpExtreme(language),
                    headline: extremeRow?.symbol ?? "RIOT",
                    detail: "CP \(OptionAnalyticsEngine.safeFormatCP(extremeRow?.cpRatio ?? 17.14))",
                    accent: .terracotta,
                    isMonospacedHeadline: true,
                    showsChevron: true
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("overview_cp_extreme_btn")
        }
    }

    private func sessionMicroTile(
        eyebrow: String,
        headline: String,
        detail: String,
        accent: EditorialAccentBarStyle,
        isMonospacedHeadline: Bool,
        showsChevron: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text(eyebrow)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)

                Spacer(minLength: 2)

                if showsChevron {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                }
            }

            Text(headline)
                .font(
                    isMonospacedHeadline
                        ? OptionTypography.kpiCompact
                        : .system(size: 15, weight: .bold, design: .default)
                )
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text(detail)
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .editorialCard(accent: accent, padding: 11)
    }

    // MARK: - Section 4: 576-Session Historical Rank Strip

    private var historicalRankStrip: some View {
        let pct = percentiles
        let total = max(1, pct.totalSessions)
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 5 : 2
        )

        let items: [(id: String, label: String, metric: SessionPercentileMetric)] = [
            ("vol", L10n.OverviewText.volumeMetric(language), pct.volume),
            ("prem", L10n.OverviewText.premiumMetric(language), pct.premium),
            ("ppc", L10n.OverviewText.premPerContract(language), pct.premiumPerContract),
            ("cp", L10n.OverviewText.cpPercentile(language), pct.cpRatio),
            ("stock", L10n.OverviewText.stockShare(language), pct.stockShare)
        ]

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(isChinese ? "\(total)日历史席位" : "\(total)-SESSION RANK")
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.3 : 0.8)
                    .foregroundStyle(palette.inkPrimary)

                Spacer(minLength: 6)

                Text(
                    L10n.t(
                        "量、权利金、单张强度、CP、个股权重历史分位",
                        "Volume, premium, intensity, CP, stock share vs archive",
                        language
                    )
                )
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(items, id: \.id) { item in
                    percentileRankTile(
                        label: item.label,
                        metric: item.metric,
                        totalSessions: total
                    )
                }
            }
        }
        .editorialCard(accent: .none, padding: 13)
        .accessibilityIdentifier("overview_historical_rank_strip")
    }

    private func percentileRankTile(
        label: String,
        metric: SessionPercentileMetric,
        totalSessions: Int
    ) -> some View {
        let safePct = OptionAnalyticsEngine.clamped(metric.percentile, min: 0.0, max: 100.0)
        let barColor = HeatColorScale.percentileAccent(percentile: safePct, palette: palette)

        return VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            Text(String(format: "P%.1f", safePct))
                .font(OptionTypography.kpiCompact)
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)

            Text(L10n.CommonText.highRank(rank: metric.highRank, total: totalSessions, language))
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            GeometryReader { geo in
                let barWidth = geo.size.width > 0
                    ? min(geo.size.width, max(4.0, geo.size.width * CGFloat(safePct / 100.0)))
                    : 0.0
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.surfaceSubtle)
                    Capsule()
                        .fill(barColor)
                        .frame(width: barWidth)
                }
            }
            .frame(height: 3)
        }
        .padding(10)
        .padding(.leading, OptionTheme.accentRailWidth)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .leading) {
                palette.surfaceElevated.opacity(palette.isDark ? 0.72 : 0.55)
                Rectangle()
                    .fill(barColor)
                    .frame(width: OptionTheme.accentRailWidth)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    // MARK: - Section 5: Cross-Lane Hedge Split

    private var crossLaneHedgeSplitSection: some View {
        let stockCP = snapshot.stockLane.cpRatio
        let hedgeCP = snapshot.hedgeLaneCPRatio
        let stockPremPct = snapshot.stockPremiumSharePct
        let hedgePremPct = snapshot.hedgePremiumSharePct

        let verdictHeadline: String = {
            if stockCP > hedgeCP + 0.15 {
                return L10n.t("个股通道偏 Call", "Single-stock lane leans call", language)
            }
            if hedgeCP > stockCP + 0.15 {
                return L10n.t("对冲通道偏 Call", "Hedge lane leads call", language)
            }
            return L10n.t("跨通道情绪均衡", "Cross-lane sentiment balanced", language)
        }()

        let verdictBody = isChinese
            ? "个股 CP \(OptionAnalyticsEngine.safeFormatCP(stockCP))，对冲通道 CP \(OptionAnalyticsEngine.safeFormatCP(hedgeCP))。"
            : "Stock CP \(OptionAnalyticsEngine.safeFormatCP(stockCP)); hedge-lane CP \(OptionAnalyticsEngine.safeFormatCP(hedgeCP))."

        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 4 : 2
        )

        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.OverviewText.crossLaneHedgeSplit(language))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verdictHeadline)
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(palette.inkPrimary)

                    Spacer(minLength: 4)

                    EditorialBadge(
                        "ΔCP \(OptionAnalyticsEngine.safeFormatPct(((stockCP - hedgeCP) / max(0.1, hedgeCP)) * 100.0, decimals: 0))",
                        tone: stockCP >= hedgeCP ? .bullish : .bearish,
                        isMonospaced: true
                    )
                }

                Text(verdictBody)
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkMuted)
                    .monospacedDigit()
            }

            LazyVGrid(columns: columns, spacing: 10) {
                hedgeSplitTile(
                    eyebrow: L10n.OverviewText.stockChase(language),
                    metric: "CP \(OptionAnalyticsEngine.safeFormatCP(stockCP))",
                    detail: String(
                        format: "%.1f%% %@ · %.1f%% %@",
                        snapshot.stockLane.sharePct,
                        L10n.t("量", "Vol", language),
                        stockPremPct,
                        L10n.t("权", "Prem", language)
                    ),
                    accent: .terracotta
                )

                hedgeSplitTile(
                    eyebrow: L10n.OverviewText.indexHedge(language),
                    metric: "CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio))",
                    detail: OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.indexLane.premiumBillions),
                    accent: .cobalt
                )

                hedgeSplitTile(
                    eyebrow: L10n.OverviewText.etfHedge(language),
                    metric: "CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.etfLane.cpRatio))",
                    detail: OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.etfLane.premiumBillions),
                    accent: .cobalt
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(L10n.OverviewText.premiumSplit(language))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    Text(String(format: "%.1f / %.1f%%", stockPremPct, hedgePremPct))
                        .font(OptionTypography.kpiCompact)
                        .foregroundStyle(palette.inkPrimary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)

                    GeometryReader { geo in
                        let avail = max(0.0, geo.size.width - 2.0)
                        let leftW = avail > 0
                            ? min(avail, max(4.0, avail * CGFloat(HeatColorScale.clampUnit(stockPremPct / 100.0))))
                            : 0.0
                        HStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(palette.bullishTerracotta)
                                .frame(width: leftW)
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(palette.bearishCobalt)
                        }
                    }
                    .frame(height: 4)

                    Text(L10n.t("个股 / 指数+ETF", "stock / index+ETF", language))
                        .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 9)
                .padding(.leading, OptionTheme.accentRailWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    ZStack(alignment: .leading) {
                        palette.surfaceElevated.opacity(palette.isDark ? 0.72 : 0.55)
                        Rectangle()
                            .fill(palette.accentGold)
                            .frame(width: OptionTheme.accentRailWidth)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.9)
                )
            }
        }
        .editorialCard(accent: stockCP >= hedgeCP ? .terracotta : .cobalt, padding: 14)
        .accessibilityIdentifier("overview_cross_lane_split")
    }

    private func hedgeSplitTile(
        eyebrow: String,
        metric: String,
        detail: String,
        accent: EditorialAccentBarStyle
    ) -> some View {
        let railColor = accent.color(in: palette) ?? palette.accentGold
        return VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            Text(metric)
                .font(OptionTypography.kpiCompact)
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            Text(detail)
                .font(.system(size: 10.5, weight: .regular, design: .monospaced))
                .foregroundStyle(palette.inkMuted)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 9)
        .padding(.leading, OptionTheme.accentRailWidth)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .leading) {
                palette.surfaceElevated.opacity(palette.isDark ? 0.72 : 0.55)
                Rectangle()
                    .fill(railColor)
                    .frame(width: OptionTheme.accentRailWidth)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    // MARK: - Section 6: Quick View Launchers (01 Daily Overview / 02 Options Flow / 03 Historical Trends)

    private var quickViewLaunchersSection: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 3 : 1
        )
        let anchorSym = snapshot.premiumAnchorRow?.symbol ?? "QQQ"
        let sessionCount = max(1, snapshot.crossDayHistory.count)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.OverviewText.dataViewsLabel(language))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    Text(L10n.OverviewText.dataViewsHeadline(language))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                }

                Spacer()

                Button {
                    viewModel.selectLens(.intraday)
                } label: {
                    HStack(spacing: 4) {
                        Text(L10n.TabsText.intraday(language))
                            .font(OptionTypography.eyebrow)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(palette.inkSecondary)
                    .frame(minHeight: OptionTheme.minHitTarget)
                }
                .buttonStyle(.plain)
            }

            LazyVGrid(columns: columns, spacing: 10) {
                quickLauncherCard(
                    indexText: "01",
                    eyebrow: L10n.t("昨日总览", "DAILY OVERVIEW", language),
                    trailingMetric: OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isChinese),
                    title: L10n.OverviewText.dailyOverviewCard(language),
                    subtitle: "\(snapshot.dateISO) · \(OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions))",
                    accent: .gold,
                    identifier: "overview_launch_report_btn"
                ) {
                    viewModel.selectLens(.report)
                }

                quickLauncherCard(
                    indexText: "02",
                    eyebrow: L10n.t("期权资金流", "OPTIONS FLOW", language),
                    trailingMetric: anchorSym,
                    title: L10n.OverviewText.optionsFlowCard(language),
                    subtitle: isChinese
                        ? "方向 · 结构 · 权利金 (\(snapshot.flowEntries.count) 笔)"
                        : "bias · structure · premium (\(snapshot.flowEntries.count) prints)",
                    accent: .terracotta,
                    identifier: "overview_launch_flow_btn"
                ) {
                    viewModel.selectLens(.flow)
                }

                quickLauncherCard(
                    indexText: "03",
                    eyebrow: L10n.t("历史趋势", "HISTORICAL TRENDS", language),
                    trailingMetric: isChinese ? "\(sessionCount)日" : "\(sessionCount)D",
                    title: L10n.OverviewText.historicalTrendsCard(language),
                    subtitle: isChinese
                        ? "\(rotation.warmCount) 升温 · \(rotation.coolCount) 降温"
                        : "\(rotation.warmCount) warm · \(rotation.coolCount) cool",
                    accent: .cobalt,
                    identifier: "overview_launch_rotation_btn"
                ) {
                    viewModel.selectLens(.rotation)
                }
            }
        }
    }

    private func quickLauncherCard(
        indexText: String,
        eyebrow: String,
        trailingMetric: String,
        title: String,
        subtitle: String,
        accent: EditorialAccentBarStyle,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.editorialSpring) {
                action()
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(indexText)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .monospacedDigit()

                    Text(eyebrow)
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(trailingMetric)
                        .font(OptionTypography.monoMetric)
                        .foregroundStyle(palette.inkPrimary)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .bold, design: .default))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)

                        Text(subtitle)
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.inkMuted)
                            .monospacedDigit()
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.inkMuted)
                }
            }
            .editorialCard(accent: accent, padding: 13)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Section 7: Watchlist Desks, Alerts, Payoff Lab & Live Sync Row

    private var workstationShortcutsSection: some View {
        let triggeredCount = viewModel.triggeredAlertRules.count
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 4 : 2
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.SettingsText.title(language))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)

                Spacer()

                Button {
                    Task {
                        await viewModel.refreshLiveData()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L10n.MassiveAPIText.syncNow(language))
                            .font(OptionTypography.eyebrow)
                    }
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .frame(minHeight: OptionTheme.minHitTarget)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isRefreshing)
                .accessibilityIdentifier("overview_sync_now_btn")
            }

            LazyVGrid(columns: columns, spacing: 10) {
                workstationShortcutTile(
                    icon: "tray.full",
                    title: L10n.SettingsText.watchlists(language),
                    subtitle: viewModel.activeDesk?.name
                        ?? L10n.t("\(viewModel.watchlists.count) 个观察台", "\(viewModel.watchlists.count) desks", language),
                    badgeText: viewModel.activeDesk != nil ? L10n.t("已筛选", "Active", language) : nil,
                    badgeTone: .gold,
                    identifier: "overview_desks_btn"
                ) {
                    viewModel.openDesks()
                }

                workstationShortcutTile(
                    icon: "bell.badge",
                    title: L10n.SettingsText.alerts(language),
                    subtitle: triggeredCount > 0
                        ? L10n.t("今日触发 \(triggeredCount) 条", "\(triggeredCount) triggered today", language)
                        : L10n.t("\(viewModel.alerts.count) 条监控规则", "\(viewModel.alerts.count) rules armed", language),
                    badgeText: triggeredCount > 0 ? "\(triggeredCount)" : nil,
                    badgeTone: .bullish,
                    identifier: "overview_alerts_btn"
                ) {
                    viewModel.openAlerts()
                }

                workstationShortcutTile(
                    icon: "function",
                    title: L10n.PayoffLabText.title(language),
                    subtitle: "\(viewModel.focusedSymbol) · Black-Scholes",
                    badgeText: nil,
                    badgeTone: .neutral,
                    identifier: "overview_payoff_btn"
                ) {
                    viewModel.openPayoffLab(for: viewModel.focusedSymbol)
                }

                workstationShortcutTile(
                    icon: "arrow.left.arrow.right",
                    title: L10n.t("标的对比", "Symbol Duel", language),
                    subtitle: "\(viewModel.focusedSymbol) vs \(viewModel.focusedSymbol == "QQQ" ? "SPY" : "QQQ")",
                    badgeText: nil,
                    badgeTone: .neutral,
                    identifier: "overview_duel_btn"
                ) {
                    viewModel.openSymbolDuel(viewModel.focusedSymbol)
                }
            }
        }
    }

    private func workstationShortcutTile(
        icon: String,
        title: String,
        subtitle: String,
        badgeText: String?,
        badgeTone: EditorialBadge.BadgeTone,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)

                    Spacer(minLength: 4)

                    if let badgeText {
                        EditorialBadge(badgeText, tone: badgeTone, isMonospaced: true)
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(palette.inkMuted)
                    }
                }

                Text(title)
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.86)

                Text(subtitle)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .editorialCard(accent: .none, padding: 12)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Editorial Footer & Research Disclosure

    private var editorialFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            HairlineDivider(axis: .horizontal)

            HStack(alignment: .center, spacing: 8) {
                Text(L10n.BrandText.curatedFooter(language))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 4)

                Button {
                    viewModel.openChangelog()
                } label: {
                    EditorialBadge(footerVersionBadgeText, tone: .gold, isMonospaced: true)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("overview_changelog_btn")
            }

            Text(L10n.BrandText.disclaimer(language))
                .font(.system(size: 11, weight: .regular, design: .default))
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Pure Derived Helpers

    private var footerVersionBadgeText: String {
        let raw = (viewModel.changelog.first?.version ?? "1.03")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.isEmpty == false else { return "v1.03" }
        return raw.lowercased().hasPrefix("v") ? raw : "v\(raw)"
    }

    private var activeComparisonDeltas: SessionComparisonDeltas? {
        switch comparisonMode {
        case .off:
            return nil

        case .priorSession:
            let history = viewModel.historyUpToSelectedDate
            guard history.count >= 2 else { return nil }
            let prior = history[history.count - 2]
            return SessionComparisonDeltas(
                anchorTag: Self.mmddLabel(prior.dateISO),
                volumeDeltaPct: OptionAnalyticsEngine.finite(snapshot.volumeVsPrevPct),
                premiumDeltaBillions: OptionAnalyticsEngine.finite(snapshot.totalPremiumBillions - prior.premiumBillions),
                cpDelta: OptionAnalyticsEngine.finite(snapshot.overallCPRatio - prior.cpRatio),
                indexShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.indexLane.sharePct - prior.indexSharePct),
                etfShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.etfLane.sharePct - prior.etfSharePct),
                stockShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.stockLane.sharePct - prior.stockSharePct)
            )

        case .avg20D:
            let history = viewModel.historyUpToSelectedDate
            let trailing = history.count > 1 ? Array(history.dropLast().suffix(20)) : history
            guard trailing.isEmpty == false else { return nil }
            let meanPrem = Self.finiteMean(trailing.map(\.premiumBillions))
            let meanCP = Self.finiteMean(trailing.map(\.cpRatio))
            let meanIndex = Self.finiteMean(trailing.map(\.indexSharePct))
            let meanETF = Self.finiteMean(trailing.map(\.etfSharePct))
            let meanStock = Self.finiteMean(trailing.map(\.stockSharePct))
            return SessionComparisonDeltas(
                anchorTag: isChinese ? "20日均" : "20D",
                volumeDeltaPct: OptionAnalyticsEngine.finite(snapshot.volumeVs20DPct),
                premiumDeltaBillions: OptionAnalyticsEngine.finite(snapshot.totalPremiumBillions - meanPrem),
                cpDelta: OptionAnalyticsEngine.finite(snapshot.overallCPRatio - meanCP),
                indexShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.indexLane.sharePct - meanIndex),
                etfShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.etfLane.sharePct - meanETF),
                stockShareDeltaPt: OptionAnalyticsEngine.finite(snapshot.stockLane.sharePct - meanStock)
            )
        }
    }

    private func compute28DHighSession() -> CrossDaySessionPoint {
        let slice = Array(viewModel.historyUpToSelectedDate.suffix(28))
        if let best = slice.max(by: {
            OptionAnalyticsEngine.finite($0.totalVolumeTenK) < OptionAnalyticsEngine.finite($1.totalVolumeTenK)
        }) {
            return best
        }
        return CrossDaySessionPoint(
            dateISO: snapshot.dateISO,
            totalVolumeTenK: snapshot.totalVolumeTenK,
            premiumBillions: snapshot.totalPremiumBillions,
            cpRatio: snapshot.overallCPRatio,
            indexSharePct: snapshot.indexLane.sharePct,
            etfSharePct: snapshot.etfLane.sharePct,
            stockSharePct: snapshot.stockLane.sharePct,
            openHourPct: riskRadar.openHourPct,
            middayPct: riskRadar.middayPct,
            closeHourPct: riskRadar.closeHourPct,
            validRowsCount: snapshot.validRowsCount,
            topLeaderSymbol: snapshot.indexRows.first?.symbol ?? "SPY"
        )
    }

    private func buildHeroLeaderSymbols() -> [String] {
        var result: [String] = []
        let candidates: [String?] = [
            snapshot.indexRows.first?.symbol,
            snapshot.premiumAnchorRow?.symbol,
            snapshot.cpExtremeRow?.symbol,
            snapshot.stockRows.first?.symbol
        ]
        for candidate in candidates {
            guard let sym = candidate, sym.isEmpty == false else { continue }
            if result.contains(sym) == false {
                result.append(sym)
            }
            if result.count == 3 { break }
        }
        return result.isEmpty ? ["SPY", "QQQ", "RIOT"] : result
    }

    private static func finiteMean(_ values: [Double]) -> Double {
        let valid = values.filter { $0.isFinite }
        guard valid.isEmpty == false else { return 0.0 }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    private static func formatSignedPremiumDelta(_ billions: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(billions)
        let sign = safe >= 0.0 ? "+" : "-"
        let absVal = abs(safe)
        if absVal >= 0.1 {
            return String(format: "%@$%.1fB", sign, absVal)
        }
        return String(format: "%@$%.0fM", sign, absVal * 1000.0)
    }

    private static func formatSignedCPDelta(_ delta: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(delta)
        let sign = safe >= 0.0 ? "+" : "-"
        return String(format: "%@%.2f CP", sign, abs(safe))
    }

    private static func formatSignedPointDelta(_ deltaPt: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(deltaPt)
        let sign = safe >= 0.0 ? "+" : "-"
        return String(format: "%@%.1fpt", sign, abs(safe))
    }

    private static func cpDeltaColor(_ delta: Double, palette: OptionPalette) -> Color {
        let safe = OptionAnalyticsEngine.finite(delta)
        if safe >= 0.03 { return palette.bullishTerracotta }
        if safe <= -0.03 { return palette.bearishCobalt }
        return palette.isDark ? palette.accentGold : palette.accentGoldSoft
    }

    private static func shareDeltaColor(_ deltaPt: Double, palette: OptionPalette) -> Color {
        let safe = OptionAnalyticsEngine.finite(deltaPt)
        if safe >= 0.15 { return palette.positiveEmerald }
        if safe <= -0.15 { return palette.bearishCobalt }
        return palette.inkMuted
    }

    private static func slashDate(_ iso: String) -> String {
        iso.replacingOccurrences(of: "-", with: "/")
    }

    private static func mmddLabel(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[1])/\(parts[2])"
    }

    private static func compactYearMonth(_ iso: String, isChinese: Bool) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count >= 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]) else {
            return iso
        }
        let yy = year % 100
        if isChinese {
            return String(format: "%02d年%d月", yy, month)
        }
        return String(format: "%02d/%02d", yy, month)
    }

    private static func formatIntegerWithCommas(_ value: Int) -> String {
        let negative = value < 0
        let digits = String(abs(value))
        var grouped = ""
        grouped.reserveCapacity(digits.count + digits.count / 3)
        for (idx, ch) in digits.reversed().enumerated() {
            if idx > 0 && idx % 3 == 0 {
                grouped.append(",")
            }
            grouped.append(ch)
        }
        return (negative ? "-" : "") + String(grouped.reversed())
    }
}
