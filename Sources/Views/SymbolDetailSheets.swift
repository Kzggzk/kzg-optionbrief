import Foundation
import SwiftUI

// MARK: - 1. SymbolFocusSheet (Full Institutional Single-Symbol Monograph)

@MainActor
public struct SymbolFocusSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel
    public let symbol: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var noteDraft: String = ""
    @State private var noteSavedFeedback: Bool = false
    @State private var scrubbedSparkIndex: Int? = nil
    @State private var selectedIntradayIndex: Int? = nil

    public init(viewModel: OptionBriefViewModel, symbol: String) {
        self.viewModel = viewModel
        self.symbol = symbol
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var resolvedSymbol: String {
        let trimmed = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return trimmed.isEmpty ? viewModel.focusedSymbol : trimmed
    }

    private var row: DailyOptionTickerRow {
        viewModel.snapshot.row(for: resolvedSymbol)
            ?? viewModel.focusedTickerRow
            ?? EmbeddedOptionBaseline.defaultSnapshot().indexRows[0]
    }

    private var spotPrice: Double {
        viewModel.spotPrice(for: row.symbol)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    heroHeaderCard
                    coreMetricsGrid
                    hottestContractCard
                    lanePeerRankCard
                    leapAndLotSection
                    sparkline60DCard
                    intraday13SlotCard
                    watchlistDesksCard
                    researchNoteCard
                }
                .padding(.horizontal, isRegularWidth ? 20 : 14)
                .padding(.vertical, 14)
            }
            .background(palette.canvas)
            .navigationTitle("\(row.symbol) · \(L10n.t("标的镜头", "Symbol Lens", lang))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("symbol_focus_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .onAppear {
            noteDraft = viewModel.noteText(for: row.symbol)
        }
        .onChange(of: symbol) { _, newValue in
            noteDraft = viewModel.noteText(for: newValue)
            scrubbedSparkIndex = nil
            selectedIntradayIndex = nil
        }
        .accessibilityIdentifier("symbol_focus_sheet")
    }

    // MARK: Hero Header & 3 Quick Actions

    private var heroHeaderCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(row.symbol)
                            .font(OptionTypography.symbolHero)
                            .foregroundStyle(palette.heroInkText)
                        EditorialBadge(
                            "#\(row.rank) \(isChinese ? row.lane.titleZH : row.lane.titleEN)",
                            tone: .gold,
                            isMonospaced: true
                        )
                        EditorialBadge(
                            isChinese ? row.quadrant.titleZH : row.quadrant.titleEN,
                            tone: row.isWarming ? .bullish : .bearish
                        )
                    }
                    Text("\(viewModel.snapshot.dateISO) · \(L10n.t("参考现价", "Ref Spot", lang)) \(OptionAnalyticsEngine.safeFormatCurrency(spotPrice))")
                        .font(OptionTypography.monoTable)
                        .monospacedDigit()
                        .foregroundStyle(palette.heroInkMuted)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(L10n.t("单张权利金", "PREM / CT", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.heroInkMuted)
                    Text(OptionAnalyticsEngine.safeFormatCurrency(row.premiumPerContract, decimals: 0))
                        .font(OptionTypography.kpiCompact)
                        .monospacedDigit()
                        .foregroundStyle(palette.accentGold)
                }
            }

            HStack(spacing: 8) {
                quickActionButton(
                    title: L10n.t("期权链与希腊字母", "Option Chain & Greeks", lang),
                    systemImage: "tablecells",
                    isPrimary: true,
                    id: "symbol_focus_chain_btn"
                ) {
                    viewModel.openOptionChain(for: row.symbol)
                }

                quickActionButton(
                    title: L10n.t("盈亏实验", "Payoff Lab", lang),
                    systemImage: "function",
                    isPrimary: false,
                    id: "symbol_focus_payoff_btn"
                ) {
                    viewModel.openPayoffLab(for: row.symbol)
                }

                quickActionButton(
                    title: L10n.t("双标的对决", "Duel", lang),
                    systemImage: "arrow.left.arrow.right",
                    isPrimary: false,
                    id: "symbol_focus_duel_btn"
                ) {
                    viewModel.openSymbolDuel(row.symbol)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 14, isInvertedHero: true)
    }

    private func quickActionButton(
        title: String,
        systemImage: String,
        isPrimary: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isPrimary ? palette.accentGoldInk : palette.heroInkText)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isPrimary ? palette.accentGold : Color.white.opacity(0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isPrimary ? palette.accentGold : Color.white.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: Core 4 KPIs

    private var coreMetricsGrid: some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 10), count: isRegularWidth ? 4 : 2)
        return LazyVGrid(columns: cols, spacing: 10) {
            detailKPICard(
                eyebrow: L10n.t("当日成交量", "TODAY VOL", lang),
                value: OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese),
                sub: "\(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct)) vs 20D",
                valueColor: palette.inkPrimary,
                subColor: row.volDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt,
                accent: row.volDelta20DPct >= 0 ? .terracotta : .cobalt
            )

            detailKPICard(
                eyebrow: L10n.t("权利金成交额", "PREMIUM", lang),
                value: OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions),
                sub: "\(OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct)) vs 20D",
                valueColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft,
                subColor: row.premDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt,
                accent: .gold
            )

            detailKPICard(
                eyebrow: L10n.t("Call / Put 比", "C/P RATIO", lang),
                value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                sub: "\(L10n.t("90日均值", "90D avg", lang)) \(OptionAnalyticsEngine.safeFormatCP(row.cpAvg90D))",
                valueColor: HeatColorScale.cpRatioAccent(cpRatio: row.cpRatio, palette: palette),
                subColor: palette.inkSecondary,
                accent: row.cpRatio >= 1.5 ? .terracotta : (row.cpRatio <= 0.95 ? .cobalt : .gold)
            )

            detailKPICard(
                eyebrow: L10n.t("90日历史分位", "90D PERCENTILE", lang),
                value: "P\(String(format: "%.1f", OptionAnalyticsEngine.clamped(row.percentile90D, min: 0, max: 100)))",
                sub: L10n.t("90日量能席位", "90D volume rank", lang),
                valueColor: HeatColorScale.percentileAccent(percentile: row.percentile90D, palette: palette),
                subColor: palette.inkSecondary,
                accent: row.percentile90D >= 80 ? .terracotta : .gold
            )
        }
    }

    private func detailKPICard(
        eyebrow: String,
        value: String,
        sub: String,
        valueColor: Color,
        subColor: Color,
        accent: EditorialAccentBarStyle
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(sub)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(subColor)
                .lineLimit(1)
        }
        .editorialCard(accent: accent, padding: 12)
    }

    // MARK: Hottest Contract Card

    private var hottestContractCard: some View {
        let isCall = row.topContractSide == .call
        let roleText = isCall ? L10n.t("Call 追击", "Call Chase", lang) : L10n.t("Put 防守", "Put Defense", lang)
        let toneColor = isCall ? palette.bullishTerracotta : palette.bearishCobalt

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("当日最热合约", "HOTTEST CONTRACT", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Text(row.topContract)
                    .font(OptionTypography.kpiFigure)
                    .monospacedDigit()
                    .foregroundStyle(toneColor)
                HStack(spacing: 6) {
                    EditorialBadge(roleText, tone: isCall ? .bullish : .bearish)
                    EditorialBadge(row.topContractDTE, tone: .neutral, isMonospaced: true)
                    Text("\(L10n.t("行权价", "Strike", lang)) \(OptionAnalyticsEngine.safeFormatCurrency(row.topContractStrike, decimals: row.topContractStrike.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1))")
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                }
            }
            Spacer(minLength: 6)
            Button {
                viewModel.openOptionChain(for: row.symbol)
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 20))
                    Text(L10n.t("看链", "Chain", lang))
                        .font(OptionTypography.micro)
                }
                .foregroundStyle(palette.accentGold)
                .frame(minWidth: OptionTheme.minHitTarget, minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
        }
        .editorialCard(accent: isCall ? .terracotta : .cobalt, padding: 14)
    }

    // MARK: Lane Peer Relative Rank Card (v1.03 Symbol Lens 2.0)

    private var lanePeerRankCard: some View {
        let peer = OptionAnalyticsEngine.peerRelativeRank(for: row, in: viewModel.snapshot.allRankedRows)
        let laneTitle = isChinese ? peer.lane.titleZH : peer.lane.titleEN
        let rankBadge = "#\(peer.laneRank) / \(peer.laneCount) \(laneTitle)"

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("同通道百分位", "LANE PEER RANK", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text(L10n.t("与同通道活跃标的横向分位对比", "Cross-sectional percentile within peer lane", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer(minLength: 6)
                EditorialBadge(
                    rankBadge,
                    tone: peer.laneRank <= 3 ? .gold : .neutral,
                    isMonospaced: true
                )
            }

            VStack(spacing: 8) {
                peerPercentileBarRow(
                    label: L10n.t("成交量", "Volume", lang),
                    percentile: peer.volumePercentile,
                    barColor: peer.volumePercentile >= 70.0
                        ? palette.bullishTerracotta
                        : (peer.volumePercentile >= 40.0 ? palette.accentGold : palette.bearishCobalt)
                )
                peerPercentileBarRow(
                    label: L10n.t("CP 偏向", "CP Tilt", lang),
                    percentile: peer.cpPercentile,
                    barColor: peer.cpPercentile >= 65.0
                        ? palette.bullishTerracotta
                        : (peer.cpPercentile <= 35.0 ? palette.bearishCobalt : palette.accentGold)
                )
                peerPercentileBarRow(
                    label: L10n.t("LEAP 偏向", "LEAP Tilt", lang),
                    percentile: peer.leapPercentile,
                    barColor: peer.leapPercentile >= 65.0
                        ? palette.positiveEmerald
                        : (peer.leapPercentile >= 35.0 ? palette.accentGold : palette.bearishCobalt)
                )
                peerPercentileBarRow(
                    label: L10n.t("均笔手数", "Lot Size", lang),
                    percentile: peer.lotSizePercentile,
                    barColor: peer.lotSizePercentile >= 65.0
                        ? (palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        : palette.bearishCobalt
                )
            }
        }
        .editorialCard(accent: .gold, padding: 13)
        .accessibilityIdentifier("symbol_focus_peer_rank_card")
    }

    private func peerPercentileBarRow(label: String, percentile: Double, barColor: Color) -> some View {
        let clampedPct = OptionAnalyticsEngine.clamped(percentile, min: 0.0, max: 100.0)
        let frac = CGFloat(clampedPct / 100.0)

        return HStack(spacing: 10) {
            Text(label)
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .frame(width: 68, alignment: .leading)

            GeometryReader { geo in
                let trackW = max(8.0, geo.size.width)
                let fillW = max(4.0, trackW * frac)
                let midX = trackW * 0.5
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.surfaceSubtle)
                        .frame(width: trackW, height: 7)
                    Capsule()
                        .fill(barColor)
                        .frame(width: min(trackW, fillW), height: 7)
                    Rectangle()
                        .fill(palette.hairlineStrong)
                        .frame(width: 1, height: 11)
                        .offset(x: midX - 0.5)
                }
                .frame(width: trackW, height: 11, alignment: .leading)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 11)

            Text("P\(OptionAnalyticsEngine.safeInt(clampedPct))")
                .font(OptionTypography.monoTableBold)
                .monospacedDigit()
                .foregroundStyle(barColor)
                .lineLimit(1)
                .frame(width: 38, alignment: .trailing)
        }
    }

    // MARK: Far-Dated LEAP Bias + Avg Lot Size Microstructure

    private var leapAndLotSection: some View {
        let spread = OptionAnalyticsEngine.finite(row.leapCPRatio - row.cpRatio)
        let biasNote: String = {
            if spread >= 0.4 {
                return L10n.t("远期多头意愿高于当日，偏向中长期布局。", "Far-dated positioning leans more bullish than today's tape.", lang)
            } else if spread <= -0.4 {
                return L10n.t("当日短线追涨浓于远期，关注事件/0DTE 驱动。", "Near-term tape chases harder than far-dated LEAP positioning.", lang)
            } else {
                return L10n.t("远期与当日情绪基本同步，结构稳定。", "Far-dated and intraday positioning are closely aligned.", lang)
            }
        }()

        let lotInterpretation: String = {
            if row.lotSizePercentile >= 75 {
                return L10n.t("大单手数偏高，机构组合扫单占比突出。", "Elevated contracts/trade indicates institutional block dominance.", lang)
            } else if row.lotSizePercentile <= 40 {
                return L10n.t("小笔高频成交密集，短线活跃交易主导。", "Dense smaller lot sizes suggest rapid retail & market-maker turnover.", lang)
            } else {
                return L10n.t("手数分布居中，机构与活跃短线均衡参与。", "Balanced average lot size across institutional and active desks.", lang)
            }
        }()

        return VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("远期 / LEAP 偏向", "FAR-DATED / LEAP BIAS", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    EditorialBadge(
                        "\(L10n.t("偏向差", "Spread", lang)) \(String(format: "%+.2f", spread))",
                        tone: spread >= 0 ? .bullish : .bearish,
                        isMonospaced: true
                    )
                }

                HStack(spacing: 10) {
                    subMetricCell(
                        label: L10n.t("远期 CP", "Far CP", lang),
                        value: OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio),
                        color: HeatColorScale.cpRatioAccent(cpRatio: row.leapCPRatio, palette: palette)
                    )
                    subMetricCell(
                        label: L10n.t("当日 CP", "Today CP", lang),
                        value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                        color: palette.inkPrimary
                    )
                    subMetricCell(
                        label: L10n.t("远期占比", "Far Share", lang),
                        value: String(format: "%.1f%%", OptionAnalyticsEngine.clamped(row.farDatedSharePct, min: 0, max: 100)),
                        color: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                }

                Text(biasNote)
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            }
            .editorialCard(accent: .gold, padding: 13)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("单笔手数与微观结构", "AVG CONTRACTS / TRADE & LOT RANK", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    EditorialBadge(
                        "P\(OptionAnalyticsEngine.safeInt(row.lotSizePercentile))",
                        tone: .gold,
                        isMonospaced: true
                    )
                }

                HStack(spacing: 10) {
                    subMetricCell(
                        label: L10n.t("均笔张数", "Avg Lot", lang),
                        value: "\(row.avgLotSize) \(L10n.t("张", "cts", lang))",
                        color: palette.inkPrimary
                    )
                    subMetricCell(
                        label: L10n.t("成交笔数", "Trades", lang),
                        value: OptionAnalyticsEngine.safeFormatVolumeTenK(row.tradeCountTenK, isChinese: isChinese),
                        color: palette.inkPrimary
                    )
                    subMetricCell(
                        label: L10n.t("开 / 午 / 尾", "O / M / C", lang),
                        value: String(format: "%.0f/%.0f/%.0f%%", row.openHourSharePct, row.middaySharePct, row.closeHourSharePct),
                        color: palette.bearishCobalt
                    )
                }

                Text(lotInterpretation)
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            }
            .editorialCard(accent: .cobalt, padding: 13)
        }
    }

    private func subMetricCell(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    // MARK: Scrubbable 60-Session Volume Sparkline Canvas (with 20D Rolling MA)

    private var sparkline60DCard: some View {
        let series = row.sparkline60D.filter { $0.isFinite }
        let rollingMA20 = Self.computeRollingMA(series, window: 20)
        let trailing20 = Array(series.suffix(20))
        let avg20 = trailing20.isEmpty ? 0.0 : (trailing20.reduce(0.0, +) / Double(trailing20.count))
        let accentColor = row.isWarming ? palette.bullishTerracotta : palette.bearishCobalt

        let activeIndex: Int? = {
            if let idx = scrubbedSparkIndex, idx >= 0, idx < series.count {
                return idx
            }
            return nil
        }()

        let inspectedIndex = activeIndex ?? max(0, series.count - 1)
        let inspectedVol = series.indices.contains(inspectedIndex) ? series[inspectedIndex] : 0.0
        let inspectedMA = rollingMA20.indices.contains(inspectedIndex) ? rollingMA20[inspectedIndex] : avg20
        let deltaVsMAPct: Double = {
            guard inspectedMA > 1e-6 else { return 0.0 }
            return OptionAnalyticsEngine.finite(((inspectedVol - inspectedMA) / inspectedMA) * 100.0)
        }()

        let readoutText: String = {
            if let idx = activeIndex {
                let offsetFromEnd = (series.count - 1) - idx
                let sessionTag = offsetFromEnd == 0
                    ? L10n.t("当日", "Today", lang)
                    : "T-\(offsetFromEnd)"
                return "\(sessionTag) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspectedVol, isChinese: isChinese))"
            }
            return "\(L10n.t("20日均线", "20D MA", lang)) \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspectedMA, isChinese: isChinese))"
        }()

        let deltaBadgeText = "vs 20D MA \(OptionAnalyticsEngine.safeFormatPct(deltaVsMAPct))"
        let deltaTone: EditorialBadge.BadgeTone = deltaVsMAPct >= 0 ? .bullish : .bearish

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("60 交易日成交量与 20D 均线", "60-SESSION VOLUME & 20D ROLLING MA", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text(readoutText)
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(activeIndex != nil ? palette.accentGold : palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 3) {
                    EditorialBadge(deltaBadgeText, tone: deltaTone, isMonospaced: true)
                    Text(L10n.t("左右拖动读数", "Drag to scrub", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }
            }

            DetailScrubSparklineCanvas(
                values: series,
                rollingMA: rollingMA20,
                referenceLine: avg20,
                strokeColor: accentColor,
                palette: palette,
                scrubIndex: $scrubbedSparkIndex
            )
            .frame(height: 124)

            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Rectangle()
                        .fill(accentColor)
                        .frame(width: 12, height: 2)
                    Text(L10n.t("日成交量", "Daily Vol", lang))
                }
                HStack(spacing: 5) {
                    Rectangle()
                        .fill(palette.accentGold)
                        .frame(width: 12, height: 1.8)
                    Text(L10n.t("20日滚动均线 (虚线)", "20D Rolling MA (dashed)", lang))
                }
                Spacer()
                if activeIndex != nil {
                    Text("MA \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspectedMA, isChinese: isChinese))")
                        .monospacedDigit()
                        .foregroundStyle(palette.accentGold)
                }
            }
            .font(OptionTypography.monoMicro)
            .foregroundStyle(palette.inkMuted)
            .lineLimit(1)
            .minimumScaleFactor(0.78)
        }
        .editorialCard(accent: row.isWarming ? .terracotta : .cobalt, padding: 14)
    }

    private static func computeRollingMA(_ values: [Double], window: Int) -> [Double] {
        guard values.isEmpty == false else { return [] }
        let safeWindow = max(1, window)
        var result: [Double] = []
        result.reserveCapacity(values.count)
        var runningSum = 0.0
        for idx in 0..<values.count {
            let v = OptionAnalyticsEngine.finite(values[idx])
            runningSum += v
            if idx >= safeWindow {
                runningSum -= OptionAnalyticsEngine.finite(values[idx - safeWindow])
            }
            let count = min(idx + 1, safeWindow)
            result.append(OptionAnalyticsEngine.finite(runningSum / Double(count)))
        }
        return result
    }

    // MARK: 13-Slot Intraday Curve Canvas

    private var intraday13SlotCard: some View {
        let slots = row.intraday13Slots
        let labels = IntradayBucketMetric.allSlots
        let total = max(1e-6, row.intradayTotalTenK)
        let peakIdx = row.peakSlotIndex

        let activeIdx = selectedIntradayIndex ?? peakIdx
        let safeIdx = min(max(activeIdx, 0), max(0, min(slots.count, labels.count) - 1))
        let slotVal = slots.indices.contains(safeIdx) ? slots[safeIdx] : 0.0
        let slotLbl = labels.indices.contains(safeIdx) ? labels[safeIdx] : "09:30"
        let slotShare = (slotVal / total) * 100.0

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("日内 13 时段成交曲线", "13-SLOT INTRADAY CURVE", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text("\(slotLbl) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(slotVal, isChinese: isChinese)) (\(String(format: "%.1f%%", slotShare)))")
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                }
                Spacer()
                EditorialBadge(
                    "\(L10n.t("峰值", "Peak", lang)) \(row.peakSlotLabel)",
                    tone: .gold,
                    isMonospaced: true
                )
            }

            DetailIntradayBarCanvas(
                slots: slots,
                labels: labels,
                peakIndex: peakIdx,
                palette: palette,
                selectedIndex: $selectedIntradayIndex
            )
            .frame(height: 118)
        }
        .editorialCard(accent: .cobalt, padding: 14)
    }

    // MARK: Watchlist Desk Chips

    private var watchlistDesksCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("加入自选观察台", "WATCHLIST DESKS", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                Button(L10n.t("管理观察台", "Manage", lang)) {
                    viewModel.openDesks()
                }
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.accentGold)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.watchlists) { desk in
                        let contains = desk.symbols.contains { $0.caseInsensitiveCompare(row.symbol) == .orderedSame }
                        Button {
                            viewModel.toggleSymbol(row.symbol, inDesk: desk.id)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: contains ? "checkmark.circle.fill" : desk.iconName)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(desk.name)
                                    .font(OptionTypography.eyebrow)
                            }
                            .foregroundStyle(contains ? palette.accentGoldInk : palette.inkPrimary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(contains ? palette.accentGold : palette.surfaceElevated)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(contains ? palette.accentGold : palette.hairline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .editorialCard(accent: .none, padding: 14)
    }

    // MARK: Private Symbol Research Note Editor

    private var researchNoteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("私人标的研报笔记", "PRIVATE SYMBOL RESEARCH NOTE", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                if noteSavedFeedback {
                    EditorialBadge(L10n.t("已保存", "Saved", lang), tone: .positive)
                }
            }

            TextEditor(text: $noteDraft)
                .font(OptionTypography.body)
                .foregroundStyle(palette.inkPrimary)
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(minHeight: 92)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )

            HStack {
                Text(L10n.t("仅保存于本机，不上传云端。", "Stored locally on device only.", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                Button {
                    viewModel.saveSymbolNote(symbol: row.symbol, text: noteDraft)
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                        noteSavedFeedback = true
                    }
                } label: {
                    Text(L10n.CommonText.save(lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.accentGoldInk)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.accentGold)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("symbol_focus_save_note_btn")
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }
}

// MARK: - 2. OptionChainSheet (Live Massive.com / Black-Scholes Option Chain & Greeks)

@MainActor
public struct OptionChainSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel
    public let symbol: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private enum ChainSideFilter: String, CaseIterable, Identifiable {
        case all
        case calls
        case puts

        var id: String { rawValue }
    }

    @State private var selectedExpiry: String = ""
    @State private var sideFilter: ChainSideFilter = .all
    @State private var surfaceMode: OptionChainSurfaceMode = .oiWalls
    @State private var scrubbedSurfaceIndex: Int? = nil

    public init(viewModel: OptionBriefViewModel, symbol: String) {
        self.viewModel = viewModel
        self.symbol = symbol
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var resolvedSymbol: String {
        let trimmed = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return trimmed.isEmpty ? viewModel.focusedSymbol : trimmed
    }

    private var allContracts: [OptionContractChainItem] {
        viewModel.optionChain(for: resolvedSymbol)
    }

    private var expirations: [String] {
        Array(Set(allContracts.map(\.expirationISO))).sorted()
    }

    private var activeExpiry: String {
        if expirations.contains(selectedExpiry) {
            return selectedExpiry
        }
        return expirations.first ?? ""
    }

    private var filteredExpiryChain: [OptionContractChainItem] {
        allContracts.filter { item in
            activeExpiry.isEmpty || item.expirationISO == activeExpiry
        }
    }

    private var filteredContracts: [OptionContractChainItem] {
        filteredExpiryChain
            .filter { item in
                switch sideFilter {
                case .all: return true
                case .calls: return item.isCall
                case .puts: return item.isCall == false
                }
            }
            .sorted { lhs, rhs in
                if lhs.strike != rhs.strike {
                    return lhs.strike < rhs.strike
                }
                return lhs.isCall && rhs.isCall == false
            }
    }

    private var spotPrice: Double {
        viewModel.spotPrice(for: resolvedSymbol)
    }

    private var surfaceResult: OptionChainSurfaceResult {
        OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: filteredExpiryChain, spot: spotPrice)
    }

    private var isShowingLiveMassive: Bool {
        viewModel.dataSourceMode.isLive
            && (viewModel.liveChains[resolvedSymbol]?.isEmpty == false)
            && viewModel.lastChainError == nil
    }

    public var body: some View {
        let surface = surfaceResult
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    chainStatusHeader
                    expirySelectorStrip
                    marketMakerSurfaceCard(surface: surface)
                    sideFilterBar
                    if let errorMsg = viewModel.lastChainError {
                        Text(errorMsg)
                            .font(OptionTypography.caption)
                            .foregroundStyle(palette.bullishTerracotta)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(palette.bullishTint)
                            )
                    }
                    strikeTableSection
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 12)
                .padding(.vertical, 12)
            }
            .background(palette.canvas)
            .navigationTitle("\(resolvedSymbol) · \(L10n.MassiveAPIText.optionChainTitle(lang))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Task {
                            await viewModel.loadOptionChain(for: resolvedSymbol, forceRefresh: true)
                        }
                    } label: {
                        if viewModel.loadingChainSymbol == resolvedSymbol {
                            ProgressView()
                                .tint(palette.accentGold)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .foregroundStyle(palette.accentGold)
                        }
                    }
                    .accessibilityIdentifier("chain_refresh_btn")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("chain_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .task(id: resolvedSymbol) {
            await viewModel.loadOptionChain(for: resolvedSymbol, forceRefresh: false)
            if selectedExpiry.isEmpty, let first = expirations.first {
                selectedExpiry = first
            }
        }
        .accessibilityIdentifier("option_chain_sheet")
    }

    private var chainStatusHeader: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(resolvedSymbol)
                        .font(OptionTypography.symbolHero)
                        .foregroundStyle(palette.inkPrimary)
                    EditorialBadge(
                        isShowingLiveMassive
                            ? L10n.t("Live · Massive.com", "Live · Massive.com", lang)
                            : L10n.t("内置 Black-Scholes 链", "Built-in BS Chain", lang),
                        tone: isShowingLiveMassive ? .positive : .gold,
                        systemImage: isShowingLiveMassive ? "bolt.horizontal.fill" : "cpu"
                    )
                }
                Text("\(L10n.t("参考标的价格", "Underlying Spot", lang)) \(OptionAnalyticsEngine.safeFormatCurrency(spotPrice)) · \(filteredContracts.count) \(L10n.t("条合约", "contracts", lang))")
                    .font(OptionTypography.monoTable)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
            }
            Spacer(minLength: 4)
            Button {
                viewModel.openPayoffLab(for: resolvedSymbol)
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: "function")
                        .font(.system(size: 14, weight: .semibold))
                    Text(L10n.t("盈亏", "Payoff", lang))
                        .font(OptionTypography.micro)
                }
                .foregroundStyle(palette.accentGoldInk)
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.accentGold)
                )
            }
            .buttonStyle(.plain)
        }
        .editorialCard(accent: isShowingLiveMassive ? .emerald : .gold, padding: 13)
    }

    private var expirySelectorStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(expirations, id: \.self) { exp in
                    let isSelected = exp == activeExpiry
                    Button {
                        HapticsManager.shared.playFilterToggle()
                        selectedExpiry = exp
                        scrubbedSurfaceIndex = nil
                    } label: {
                        Text(exp)
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkPrimary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isSelected ? palette.accentGold : palette.card)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: v1.04 Market-Maker Surface Card (OI Walls / Net GEX / IV Smile)

    private func marketMakerSurfaceCard(surface: OptionChainSurfaceResult) -> some View {
        let isRegular = horizontalSizeClass == .regular
        let kpiCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegular ? 4 : 2)
        let isPositiveGEX = surface.totalNetGEXMillions >= 0.0
        let regimeText = isPositiveGEX
            ? L10n.t("+GEX 稳压", "+GEX Dampen", lang)
            : L10n.t("-GEX 放大", "-GEX Amplify", lang)
        let maxPainDeltaPct: Double = spotPrice > 1e-6
            ? OptionAnalyticsEngine.finite(((surface.maxPainStrike - spotPrice) / spotPrice) * 100.0)
            : 0.0

        let scrubbedMetric: StrikeWallMetric? = {
            guard let idx = scrubbedSurfaceIndex, surface.strikes.indices.contains(idx) else { return nil }
            return surface.strikes[idx]
        }()

        let headerDetail: String = {
            if let m = scrubbedMetric {
                let kStr = formatStrikePrice(m.strike)
                switch surfaceMode {
                case .oiWalls:
                    return "\(kStr) · C \(formatCompactInt(m.callOI)) / P \(formatCompactInt(m.putOI))"
                case .netGEX:
                    return "\(kStr) · GEX \(formatSignedGEX(m.netGEXMillions))"
                case .ivSmile:
                    let cStr = m.callIV.map { String(format: "%.1f%%", $0) } ?? "—"
                    let pStr = m.putIV.map { String(format: "%.1f%%", $0) } ?? "—"
                    return "\(kStr) · C \(cStr) / P \(pStr)"
                }
            }
            let pcRatioStr = String(format: "%.2f", OptionAnalyticsEngine.finite(surface.putCallOIRatio))
            let gexStr = formatSignedGEX(surface.totalNetGEXMillions)
            return "\(activeExpiry) · P/C OI \(pcRatioStr) · Net \(gexStr)"
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("做市商期权曲面", "MARKET-MAKER SURFACE", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text(headerDetail)
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(scrubbedMetric != nil ? palette.accentGold : palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                EditorialBadge(
                    regimeText,
                    tone: isPositiveGEX ? .positive : .bullish,
                    isMonospaced: true
                )
            }

            LazyVGrid(columns: kpiCols, spacing: 8) {
                surfaceKPIPill(
                    title: L10n.t("最大痛点", "Max Pain", lang),
                    value: formatStrikePrice(surface.maxPainStrike),
                    sub: "\(L10n.t("较现价", "vs Spot", lang)) \(OptionAnalyticsEngine.safeFormatPct(maxPainDeltaPct))",
                    valueColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                )

                surfaceKPIPill(
                    title: L10n.t("伽马翻转", "Gamma Flip", lang),
                    value: formatStrikePrice(surface.gammaFlipStrike),
                    sub: "GEX \(formatSignedGEX(surface.totalNetGEXMillions))",
                    valueColor: isPositiveGEX ? palette.positiveEmerald : palette.bullishTerracotta
                )

                surfaceWallKPIPill(
                    callWall: formatStrikePrice(surface.callWallStrike),
                    putWall: formatStrikePrice(surface.putWallStrike),
                    pcRatio: String(format: "%.2f", OptionAnalyticsEngine.finite(surface.putCallOIRatio))
                )

                surfaceKPIPill(
                    title: L10n.t("平值 IV & 偏度", "ATM IV & Skew", lang),
                    value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(surface.atmIVPct)),
                    sub: "25Δ \(String(format: "%+.1fpt", OptionAnalyticsEngine.finite(surface.skew25DeltaPct)))",
                    valueColor: palette.bearishCobalt
                )
            }

            HStack(spacing: 6) {
                surfaceModeButton(
                    .oiWalls,
                    title: L10n.t("OI 持仓墙", "OI Walls", lang),
                    id: "chain_surface_oi"
                )
                surfaceModeButton(
                    .netGEX,
                    title: L10n.t("GEX 伽马暴露", "Net GEX", lang),
                    id: "chain_surface_gex"
                )
                surfaceModeButton(
                    .ivSmile,
                    title: L10n.t("IV 微笑", "IV Smile", lang),
                    id: "chain_surface_iv"
                )
            }

            OptionChainSurfaceCanvas(
                surface: surface,
                spotPrice: spotPrice,
                mode: surfaceMode,
                palette: palette,
                allowScrub: true,
                scrubIndex: $scrubbedSurfaceIndex
            )
            .frame(height: isRegular ? 182 : 148)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(palette.hairlineStrong, lineWidth: 1)
            )

            surfaceLegendBar
        }
        .editorialCard(accent: .gold, padding: 12)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("chain_surface_card")
    }

    private func surfaceKPIPill(
        title: String,
        value: String,
        sub: String,
        valueColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
            Text(sub)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    private func surfaceWallKPIPill(callWall: String, putWall: String, pcRatio: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L10n.t("看涨 / 看跌墙", "Call / Put Wall", lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            HStack(spacing: 4) {
                Text("C \(callWall)")
                    .foregroundStyle(palette.bullishTerracotta)
                Text("/")
                    .foregroundStyle(palette.inkMuted)
                Text("P \(putWall)")
                    .foregroundStyle(palette.bearishCobalt)
            }
            .font(OptionTypography.monoTableBold)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            Text("P/C OI \(pcRatio)")
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    private func surfaceModeButton(_ target: OptionChainSurfaceMode, title: String, id: String) -> some View {
        let isSelected = surfaceMode == target
        return Button {
            HapticsManager.shared.playFilterToggle()
            surfaceMode = target
            scrubbedSurfaceIndex = nil
        } label: {
            Text(title)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? palette.accentGold : palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var surfaceLegendBar: some View {
        HStack(spacing: 10) {
            switch surfaceMode {
            case .oiWalls:
                surfaceLegendItem(color: palette.bullishTerracotta, text: L10n.t("Call OI", "Call OI", lang))
                surfaceLegendItem(color: palette.bearishCobalt, text: L10n.t("Put OI", "Put OI", lang))
                surfaceLegendItem(color: palette.accentGold, text: L10n.t("最大痛点", "Max Pain", lang))
            case .netGEX:
                surfaceLegendItem(color: palette.positiveEmerald, text: L10n.t("正 GEX", "+GEX", lang))
                surfaceLegendItem(color: palette.bullishTerracotta, text: L10n.t("负 GEX", "-GEX", lang))
                surfaceLegendItem(color: palette.accentGold, text: L10n.t("伽马翻转", "Gamma Flip", lang))
            case .ivSmile:
                surfaceLegendItem(color: palette.bullishTerracotta, text: "Call IV")
                surfaceLegendItem(color: palette.bearishCobalt, text: "Put IV")
                surfaceLegendItem(color: palette.inkMuted, text: L10n.t("现价", "Spot", lang))
            }
            Spacer(minLength: 4)
            Text(L10n.t("拖动读数", "Drag to inspect", lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
        }
    }

    private func surfaceLegendItem(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6.5, height: 6.5)
            Text(text)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private func formatStrikePrice(_ strike: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(strike)
        let decimals = abs(safe.truncatingRemainder(dividingBy: 1.0)) < 1e-4 ? 0 : 1
        return OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: decimals)
    }

    private func formatSignedGEX(_ millions: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(millions)
        let sign = safe > 0.0 ? "+" : ""
        return "\(sign)\(OptionAnalyticsEngine.safeFormatPremium(millions: safe))"
    }

    private var sideFilterBar: some View {
        HStack(spacing: 8) {
            sideFilterPill(.all, title: L10n.t("全部", "All", lang), id: "chain_filter_all")
            sideFilterPill(.calls, title: L10n.t("看涨 Calls", "Calls", lang), id: "chain_filter_calls")
            sideFilterPill(.puts, title: L10n.t("看跌 Puts", "Puts", lang), id: "chain_filter_puts")
        }
    }

    private func sideFilterPill(_ target: ChainSideFilter, title: String, id: String) -> some View {
        let isSelected = sideFilter == target
        return Button {
            HapticsManager.shared.playFilterToggle()
            sideFilter = target
        } label: {
            Text(title)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 38)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? palette.accentGold : palette.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var strikeTableSection: some View {
        let nearestATMStrike: Double = filteredContracts
            .min { abs($0.strike - spotPrice) < abs($1.strike - spotPrice) }?.strike ?? spotPrice

        return LazyVStack(spacing: 8) {
            ForEach(filteredContracts) { item in
                let isATM = abs(item.strike - nearestATMStrike) < 1e-4
                let sideColor = item.isCall ? palette.bullishTerracotta : palette.bearishCobalt

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(item.isCall ? "C" : "P")
                            .font(OptionTypography.monoTableBold)
                            .foregroundStyle(Color.white)
                            .frame(width: 24, height: 24)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(sideColor))

                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 5) {
                                Text(OptionAnalyticsEngine.safeFormatCurrency(item.strike, decimals: item.strike.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1))
                                    .font(OptionTypography.kpiCompact)
                                    .monospacedDigit()
                                    .foregroundStyle(palette.inkPrimary)
                                if isATM {
                                    EditorialBadge("ATM", tone: .gold, isMonospaced: true)
                                }
                            }
                            Text("\(L10n.t("买/卖", "Bid/Ask", lang)) \(OptionAnalyticsEngine.safeFormatCurrency(item.bid)) / \(OptionAnalyticsEngine.safeFormatCurrency(item.ask))")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkSecondary)
                        }

                        Spacer(minLength: 4)

                        VStack(alignment: .trailing, spacing: 1) {
                            Text("IV \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(item.impliedVol) * 100.0))")
                                .font(OptionTypography.monoTableBold)
                                .monospacedDigit()
                                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                            Text("Vol \(formatCompactInt(item.volume)) · OI \(formatCompactInt(item.openInterest))")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkMuted)
                        }
                    }

                    HairlineDivider()

                    HStack(spacing: 5) {
                        greekPill("Δ", String(format: "%+.2f", OptionAnalyticsEngine.finite(item.delta)))
                        greekPill("Γ", String(format: "%.3f", OptionAnalyticsEngine.finite(item.gamma)))
                        greekPill("Θ", String(format: "%+.2f", OptionAnalyticsEngine.finite(item.theta)))
                        greekPill("ν", String(format: "%.2f", OptionAnalyticsEngine.finite(item.vega)))

                        Spacer(minLength: 4)

                        Button {
                            viewModel.addPayoffLeg(from: item, isLong: true)
                        } label: {
                            Text(L10n.t("+ 盈亏图", "+ Payoff", lang))
                                .font(OptionTypography.eyebrow)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(palette.accentGoldInk)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(palette.accentGold)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("chain_send_payoff_\(item.contractTicker)")
                    }
                }
                .editorialCard(
                    accent: item.isCall ? .terracotta : .cobalt,
                    padding: 11,
                    isSelected: isATM
                )
            }
        }
    }

    private func greekPill(_ symbol: String, _ value: String) -> some View {
        HStack(spacing: 2) {
            Text(symbol)
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
            Text(value)
                .font(OptionTypography.monoContract)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    private func formatCompactInt(_ value: Int) -> String {
        if value >= 1_000_000 {
            return String(format: "%.1fM", Double(value) / 1_000_000.0)
        } else if value >= 1_000 {
            return String(format: "%.1fK", Double(value) / 1_000.0)
        }
        return "\(value)"
    }
}

// MARK: - 3. PayoffLabSheet (Interactive Multi-Leg Strategy Payoff & Black-Scholes Greeks Lab)

@MainActor
public struct PayoffLabSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel
    public let symbol: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedPreset: PayoffStrategyPreset = .bullCallSpread
    @State private var scrubPointIndex: Int? = nil
    @State private var ivShiftPct: Double = 0.0
    @State private var daysElapsed: Double = 0.0

    public init(viewModel: OptionBriefViewModel, symbol: String) {
        self.viewModel = viewModel
        self.symbol = symbol
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var activeSymbol: String {
        let trimmed = viewModel.payoffSymbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return trimmed.isEmpty ? symbol.uppercased() : trimmed
    }

    private var baseSpot: Double {
        max(1.0, viewModel.spotPrice(for: activeSymbol))
    }

    private var effectiveSpot: Double {
        max(1.0, viewModel.payoffSpotOverride ?? baseSpot)
    }

    private var strikeIncrement: Double {
        if effectiveSpot >= 500 { return 10.0 }
        if effectiveSpot >= 100 { return 5.0 }
        if effectiveSpot >= 25 { return 1.0 }
        return 0.5
    }

    private var maxLegDTE: Double {
        let maxDTE = viewModel.payoffLegs.map { max(0.0, OptionAnalyticsEngine.finite($0.dteDays)) }.max() ?? 21.0
        return max(1.0, maxDTE.rounded())
    }

    private var clampedDaysElapsed: Double {
        min(max(0.0, daysElapsed), maxLegDTE)
    }

    private var remainingDTE: Double {
        max(0.0, maxLegDTE - clampedDaysElapsed)
    }

    private var scenarioCurveTag: String {
        let elapsedInt = Int(clampedDaysElapsed.rounded())
        return "T+\(elapsedInt)"
    }

    private var hasScenarioAdjustment: Bool {
        abs(ivShiftPct) >= 0.5 || clampedDaysElapsed >= 0.5
    }

    private var payoffResult: PayoffCurveResult {
        OptionAnalyticsEngine.payoffCurveWithScenario(
            legs: viewModel.payoffLegs,
            spot: effectiveSpot,
            ivShiftPct: ivShiftPct,
            daysElapsed: clampedDaysElapsed,
            steps: 81
        )
    }

    public var body: some View {
        let result = payoffResult
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    presetPickerSection
                    payoffCurveCard(result: result)
                    riskAndGreeksSummarySection(result: result)
                    spotAdjustmentCard
                    legsEditorSection
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 12)
                .padding(.vertical, 12)
            }
            .background(palette.canvas)
            .navigationTitle("\(activeSymbol) · \(L10n.PayoffLabText.title(lang))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        ForEach(viewModel.snapshot.allRankedRows) { tickerRow in
                            Button(tickerRow.symbol) {
                                viewModel.loadDefaultPayoffStrategy(for: tickerRow.symbol)
                                selectedPreset = .bullCallSpread
                                scrubPointIndex = nil
                                ivShiftPct = 0.0
                                daysElapsed = 0.0
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(activeSymbol)
                                .font(OptionTypography.monoMetric)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(palette.accentGold)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("payoff_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .onAppear {
            let clean = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            if clean.isEmpty == false && (viewModel.payoffSymbol != clean || viewModel.payoffLegs.isEmpty) {
                viewModel.loadDefaultPayoffStrategy(for: clean)
            }
        }
        .accessibilityIdentifier("payoff_lab_sheet")
    }

    private var presetPickerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("策略模板", "STRATEGY PRESETS", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PayoffStrategyPreset.allCases) { preset in
                        let isSelected = selectedPreset == preset
                        Button {
                            selectedPreset = preset
                            scrubPointIndex = nil
                            viewModel.applyPayoffPreset(preset, for: activeSymbol)
                            if daysElapsed > maxLegDTE {
                                daysElapsed = maxLegDTE
                            }
                        } label: {
                            Text(preset.title(for: lang))
                                .font(OptionTypography.eyebrow)
                                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkPrimary)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 38)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isSelected ? palette.accentGold : palette.card)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("payoff_preset_\(preset.rawValue)")
                    }
                }
            }
        }
    }

    private func payoffCurveCard(result: PayoffCurveResult) -> some View {
        let activePoint: PayoffCurvePoint? = {
            guard let idx = scrubPointIndex, result.points.indices.contains(idx) else { return nil }
            return result.points[idx]
        }()
        let curveTag = scenarioCurveTag
        let ivInt = Int(ivShiftPct.rounded())
        let ivBadgeText = ivInt > 0 ? "IV +\(ivInt)%" : "IV \(ivInt)%"

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("到期 vs \(curveTag) 理论盈亏曲线", "EXPIRATION VS \(curveTag) PAYOFF CURVE", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    if let pt = activePoint {
                        HStack(spacing: 10) {
                            Text("\(L10n.t("标的", "Px", lang)) \(OptionAnalyticsEngine.safeFormatCurrency(pt.underlyingPrice))")
                                .font(OptionTypography.monoMetric)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkPrimary)
                            Text("Exp \(signedDollar(pt.expirationPnL))")
                                .font(OptionTypography.monoTableBold)
                                .monospacedDigit()
                                .foregroundStyle(pt.expirationPnL >= 0 ? palette.positiveEmerald : palette.bullishTerracotta)
                            Text("\(curveTag) \(signedDollar(pt.currentPnL))")
                                .font(OptionTypography.monoTable)
                                .monospacedDigit()
                                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    } else {
                        Text("\(L10n.PayoffLabText.underlyingSpot(lang)) \(OptionAnalyticsEngine.safeFormatCurrency(effectiveSpot)) · \(L10n.t("拖动十字线测算盈亏", "Drag crosshair to inspect P&L", lang))")
                            .font(OptionTypography.monoTable)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 4)
                if hasScenarioAdjustment {
                    EditorialBadge(
                        abs(ivShiftPct) >= 0.5 ? "\(curveTag) · \(ivBadgeText)" : "\(curveTag)D",
                        tone: .gold,
                        isMonospaced: true
                    )
                }
            }

            PayoffCurveCanvas(
                result: result,
                spotPrice: effectiveSpot,
                palette: palette,
                scrubIndex: $scrubPointIndex
            )
            .frame(height: horizontalSizeClass == .regular ? 252 : 200)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(palette.hairlineStrong, lineWidth: 1)
            )
            .accessibilityIdentifier("payoff_curve_canvas")

            HStack(spacing: 14) {
                legendDot(color: palette.positiveEmerald, label: L10n.t("盈利区间", "Profit", lang))
                legendDot(color: palette.bullishTerracotta, label: L10n.t("亏损区间", "Loss", lang))
                legendDot(color: palette.accentGold, label: L10n.t("\(curveTag) 理论(虚线) / 平衡点", "\(curveTag) Dashed / Breakeven", lang))
            }
            .font(OptionTypography.micro)
            .foregroundStyle(palette.inkMuted)
        }
        .editorialCard(accent: .gold, padding: 13)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).lineLimit(1)
        }
    }

    private func riskAndGreeksSummarySection(result: PayoffCurveResult) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: horizontalSizeClass == .regular ? 4 : 2)
        let beText: String = {
            if result.breakEvens.isEmpty { return "—" }
            return result.breakEvens.map { OptionAnalyticsEngine.safeFormatCurrency($0) }.joined(separator: " / ")
        }()
        let netCostLabel = result.netDebitOrCredit >= 0
            ? L10n.t("净支出 Debit", "Net Debit", lang)
            : L10n.t("净收入 Credit", "Net Credit", lang)

        return VStack(spacing: 10) {
            LazyVGrid(columns: cols, spacing: 8) {
                payoffStatCard(
                    title: L10n.PayoffLabText.maxProfit(lang),
                    value: result.isMaxProfitUnlimited
                        ? L10n.PayoffLabText.unlimited(lang)
                        : signedDollar(result.maxProfit),
                    color: palette.positiveEmerald,
                    accent: .emerald
                )
                payoffStatCard(
                    title: L10n.PayoffLabText.maxLoss(lang),
                    value: result.isMaxLossUnlimited
                        ? L10n.PayoffLabText.unlimited(lang)
                        : signedDollar(result.maxLoss),
                    color: palette.bullishTerracotta,
                    accent: .terracotta
                )
                payoffStatCard(
                    title: L10n.PayoffLabText.breakeven(lang),
                    value: beText,
                    color: palette.isDark ? palette.accentGold : palette.accentGoldSoft,
                    accent: .gold
                )
                payoffStatCard(
                    title: netCostLabel,
                    value: OptionAnalyticsEngine.safeFormatCurrency(abs(result.netDebitOrCredit), decimals: 0),
                    color: palette.inkPrimary,
                    accent: .cobalt
                )
            }

            HStack(spacing: 8) {
                portfolioGreekTile("Net Δ", String(format: "%+.1f", result.netDelta))
                portfolioGreekTile("Net Γ", String(format: "%+.2f", result.netGamma))
                portfolioGreekTile("Net Θ/d", signedDollar(result.netThetaDaily))
                portfolioGreekTile("Net ν", signedDollar(result.netVega))
            }
            .editorialCard(accent: .none, padding: 11)
        }
    }

    private func payoffStatCard(title: String, value: String, color: Color, accent: EditorialAccentBarStyle) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .editorialCard(accent: accent, padding: 11)
    }

    private func portfolioGreekTile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var spotAdjustmentCard: some View {
        let lowerSpot = max(1.0, baseSpot * 0.70)
        let upperSpot = max(lowerSpot + 5.0, baseSpot * 1.30)
        let spotBinding = Binding<Double>(
            get: { min(max(effectiveSpot, lowerSpot), upperSpot) },
            set: { newVal in
                HapticsManager.shared.playSliderDetent(intensity: 0.45)
                viewModel.payoffSpotOverride = (newVal * 10.0).rounded() / 10.0
            }
        )

        let ivBinding = Binding<Double>(
            get: { min(max(ivShiftPct, -30.0), 40.0) },
            set: { newVal in
                let snapped = newVal.rounded()
                if snapped == 0.0 && ivShiftPct != 0.0 {
                    HapticsManager.shared.playZeroDetent()
                } else if snapped != ivShiftPct {
                    HapticsManager.shared.playSliderDetent(intensity: 0.45)
                }
                ivShiftPct = snapped
            }
        )

        let dteMax = maxLegDTE
        let dteBinding = Binding<Double>(
            get: { min(max(daysElapsed, 0.0), dteMax) },
            set: { newVal in
                let snapped = newVal.rounded()
                if snapped == 0.0 && daysElapsed != 0.0 {
                    HapticsManager.shared.playZeroDetent()
                } else if snapped != daysElapsed {
                    HapticsManager.shared.playSliderDetent(intensity: 0.45)
                }
                daysElapsed = snapped
            }
        )

        let ivInt = Int(ivShiftPct.rounded())
        let ivValueText = ivInt > 0 ? "+\(ivInt)%" : "\(ivInt)%"
        let ivValueColor: Color = ivInt > 0
            ? palette.bullishTerracotta
            : (ivInt < 0 ? palette.bearishCobalt : palette.inkPrimary)
        let elapsedInt = Int(clampedDaysElapsed.rounded())
        let remInt = Int(remainingDTE.rounded())

        return VStack(alignment: .leading, spacing: 10) {
            // 1. Underlying Spot Slider
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(L10n.PayoffLabText.underlyingSpot(lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Text(OptionAnalyticsEngine.safeFormatCurrency(effectiveSpot))
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                    if viewModel.payoffSpotOverride != nil {
                        scenarioResetPill(title: L10n.CommonText.reset(lang), id: "payoff_spot_reset_btn") {
                            HapticsManager.shared.playZeroDetent()
                            viewModel.payoffSpotOverride = nil
                        }
                    }
                }
                Slider(value: spotBinding, in: lowerSpot...upperSpot)
                    .tint(palette.accentGold)
            }

            HairlineDivider()

            // 2. IV Shift Scenario Slider (-30% to +40%, step 1%)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(L10n.t("IV 变动", "IV SHIFT", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Text(ivValueText)
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(ivValueColor)
                    scenarioResetPill(
                        title: ivInt == 0 ? "0%" : L10n.CommonText.reset(lang),
                        id: "payoff_iv_reset_btn",
                        isActive: ivInt != 0
                    ) {
                        HapticsManager.shared.playZeroDetent()
                        ivShiftPct = 0.0
                    }
                }
                Slider(value: ivBinding, in: -30.0...40.0, step: 1.0)
                    .tint(ivInt >= 0 ? palette.bullishTerracotta : palette.bearishCobalt)
                    .accessibilityIdentifier("payoff_iv_slider")
                HStack {
                    Text("-30%")
                    Spacer()
                    Text("0%")
                    Spacer()
                    Text("+40%")
                }
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
            }

            HairlineDivider()

            // 3. Days Elapsed / Time Decay Slider (0D to max leg DTE)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(L10n.t("时间流逝", "DAYS ELAPSED", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Text("+\(elapsedInt)D · \(L10n.t("剩余", "Rem", lang)) \(remInt)D")
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(elapsedInt > 0 ? palette.accentGold : palette.inkPrimary)
                    if elapsedInt > 0 {
                        scenarioResetPill(title: "0D", id: "payoff_dte_reset_btn", isActive: true) {
                            HapticsManager.shared.playZeroDetent()
                            daysElapsed = 0.0
                        }
                    }
                }
                Slider(value: dteBinding, in: 0.0...dteMax, step: 1.0)
                    .tint(palette.accentGold)
                    .accessibilityIdentifier("payoff_dte_slider")
                HStack {
                    Text("T+0")
                    Spacer()
                    Text("\(L10n.t("到期", "Expiry", lang)) \(Int(dteMax))D")
                }
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
            }
        }
        .editorialCard(accent: hasScenarioAdjustment ? .gold : .none, padding: 12)
    }

    private func scenarioResetPill(
        title: String,
        id: String,
        isActive: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(isActive ? palette.accentGoldInk : palette.inkMuted)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(isActive ? palette.accentGold : palette.surfaceElevated)
                )
        }
        .buttonStyle(.plain)
        .disabled(isActive == false)
        .accessibilityIdentifier(id)
    }

    private var legsEditorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(L10n.t("策略腿配置", "STRATEGY LEGS", lang)) (\(viewModel.payoffLegs.count)/6)")
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                Button {
                    let atm = (effectiveSpot / strikeIncrement).rounded() * strikeIncrement
                    let iv = EmbeddedOptionBaseline.referenceImpliedVol(for: activeSymbol)
                    let bs = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                        spot: effectiveSpot,
                        strike: atm,
                        timeYears: 21.0 / 365.0,
                        iv: iv,
                        isCall: true
                    )
                    viewModel.addPayoffLeg(
                        OptionPayoffLeg(
                            isCall: true,
                            isLong: true,
                            strike: atm,
                            premium: max(0.10, (bs.price * 100.0).rounded() / 100.0),
                            contracts: 1,
                            impliedVol: iv,
                            dteDays: 21.0
                        )
                    )
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text(L10n.PayoffLabText.addLeg(lang))
                    }
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.accentGoldInk)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.accentGold))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.payoffLegs.count >= 6)
                .accessibilityIdentifier("payoff_add_leg_btn")
            }

            ForEach(viewModel.payoffLegs) { leg in
                editableLegRow(leg)
            }
        }
    }

    private func editableLegRow(_ leg: OptionPayoffLeg) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    var updated = leg
                    updated.isLong.toggle()
                    HapticsManager.shared.playFilterToggle()
                    viewModel.updatePayoffLeg(updated)
                } label: {
                    Text(leg.isLong ? L10n.t("买入 Long", "LONG", lang) : L10n.t("卖出 Short", "SHORT", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(leg.isLong ? palette.positiveEmerald : palette.bullishTerracotta)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill((leg.isLong ? palette.positiveEmerald : palette.bullishTerracotta).opacity(0.14))
                        )
                }
                .buttonStyle(.plain)

                Button {
                    var updated = leg
                    updated.isCall.toggle()
                    HapticsManager.shared.playFilterToggle()
                    viewModel.updatePayoffLeg(updated)
                } label: {
                    Text(leg.isCall ? "CALL" : "PUT")
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(leg.isCall ? palette.bullishTerracotta : palette.bearishCobalt)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill((leg.isCall ? palette.bullishTerracotta : palette.bearishCobalt).opacity(0.14))
                        )
                }
                .buttonStyle(.plain)

                Spacer()

                Text("IV \(String(format: "%.0f%%", leg.impliedVol * 100.0)) · \(Int(leg.dteDays.rounded()))D")
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkMuted)

                if viewModel.payoffLegs.count > 1 {
                    Button {
                        viewModel.removePayoffLeg(id: leg.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.inkMuted)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                stepperField(
                    title: L10n.t("行权价", "Strike", lang),
                    valueText: OptionAnalyticsEngine.safeFormatCurrency(leg.strike, decimals: leg.strike.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 1),
                    onMinus: {
                        var updated = leg
                        updated.strike = max(0.5, leg.strike - strikeIncrement)
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    },
                    onPlus: {
                        var updated = leg
                        updated.strike = leg.strike + strikeIncrement
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    }
                )

                stepperField(
                    title: L10n.t("权利金", "Premium", lang),
                    valueText: OptionAnalyticsEngine.safeFormatCurrency(leg.premium),
                    onMinus: {
                        var updated = leg
                        updated.premium = max(0.05, ((leg.premium - 0.25) * 100.0).rounded() / 100.0)
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    },
                    onPlus: {
                        var updated = leg
                        updated.premium = ((leg.premium + 0.25) * 100.0).rounded() / 100.0
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    }
                )

                stepperField(
                    title: L10n.t("张数", "Qty", lang),
                    valueText: "\(leg.contracts)",
                    onMinus: {
                        var updated = leg
                        updated.contracts = max(1, leg.contracts - 1)
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    },
                    onPlus: {
                        var updated = leg
                        updated.contracts = min(50, leg.contracts + 1)
                        HapticsManager.shared.playSliderDetent()
                        viewModel.updatePayoffLeg(updated)
                    }
                )
            }
        }
        .editorialCard(accent: leg.isLong ? .emerald : .terracotta, padding: 12)
    }

    private func stepperField(
        title: String,
        valueText: String,
        onMinus: @escaping () -> Void,
        onPlus: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
            HStack(spacing: 4) {
                Button(action: onMinus) {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                        .frame(width: 28, height: 30)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(palette.surfaceSubtle))
                }
                .buttonStyle(.plain)

                Text(valueText)
                    .font(OptionTypography.monoContract)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Button(action: onPlus) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                        .frame(width: 28, height: 30)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(palette.surfaceSubtle))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(7)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
    }

    private func signedDollar(_ value: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(value)
        let prefix = safe > 0 ? "+" : ""
        return "\(prefix)\(OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: 0))"
    }
}

// MARK: - 4. SymbolDuelSheet (Side-by-Side 2-Ticker Institutional Comparison)

@MainActor
public struct SymbolDuelSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel
    public let leftSymbol: String
    public let rightSymbol: String

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedLeft: String
    @State private var selectedRight: String
    @State private var overlayScrubIndex: Int? = nil

    public init(viewModel: OptionBriefViewModel, leftSymbol: String, rightSymbol: String) {
        self.viewModel = viewModel
        self.leftSymbol = leftSymbol
        self.rightSymbol = rightSymbol
        self._selectedLeft = State(initialValue: leftSymbol.uppercased())
        self._selectedRight = State(initialValue: rightSymbol.uppercased())
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var universeRows: [DailyOptionTickerRow] {
        viewModel.snapshot.allRankedRows
    }

    private var leftRow: DailyOptionTickerRow {
        viewModel.snapshot.row(for: selectedLeft)
            ?? universeRows.first
            ?? EmbeddedOptionBaseline.defaultSnapshot().indexRows[0]
    }

    private var rightRow: DailyOptionTickerRow {
        viewModel.snapshot.row(for: selectedRight)
            ?? universeRows.dropFirst().first
            ?? EmbeddedOptionBaseline.defaultSnapshot().indexRows[1]
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    pickerHeaderCard
                    metricsComparisonCard
                    normalized60DOverlayCard
                    intradayComparisonCard
                    surfaceComparisonCard
                    quickJumpRow
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 12)
                .padding(.vertical, 12)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.t("双标的深度对决", "Symbol Duel", lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("duel_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .accessibilityIdentifier("symbol_duel_sheet")
    }

    private var pickerHeaderCard: some View {
        HStack(spacing: 10) {
            symbolPickerMenu(
                label: L10n.t("标的 A", "LEFT", lang),
                current: leftRow.symbol,
                color: palette.bullishTerracotta,
                id: "duel_left_picker"
            ) { chosen in
                selectedLeft = chosen
                overlayScrubIndex = nil
            }

            Button {
                HapticsManager.shared.playFilterToggle()
                let tmp = selectedLeft
                selectedLeft = selectedRight
                selectedRight = tmp
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(palette.accentGoldInk)
                    .frame(width: OptionTheme.minHitTarget, height: OptionTheme.minHitTarget)
                    .background(Circle().fill(palette.accentGold))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("duel_swap_btn")

            symbolPickerMenu(
                label: L10n.t("标的 B", "RIGHT", lang),
                current: rightRow.symbol,
                color: palette.bearishCobalt,
                id: "duel_right_picker"
            ) { chosen in
                selectedRight = chosen
                overlayScrubIndex = nil
            }
        }
        .editorialCard(accent: .gold, padding: 12)
    }

    private func symbolPickerMenu(
        label: String,
        current: String,
        color: Color,
        id: String,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        Menu {
            ForEach(universeRows) { item in
                Button("\(item.symbol) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(item.volumeTenK, isChinese: isChinese))") {
                    HapticsManager.shared.playSelection()
                    onSelect(item.symbol)
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Circle().fill(color).frame(width: 8, height: 8)
                    Text(label)
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                }
                HStack {
                    Text(current)
                        .font(OptionTypography.symbolHero)
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.inkMuted)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 58)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(color.opacity(0.45), lineWidth: 1.2)
            )
        }
        .accessibilityIdentifier(id)
    }

    private var metricsComparisonCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("核心指标横向对比", "HEAD-TO-HEAD TELEMETRY", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            duelMetricRow(
                label: L10n.t("成交量", "Volume", lang),
                leftText: OptionAnalyticsEngine.safeFormatVolumeTenK(leftRow.volumeTenK, isChinese: isChinese),
                rightText: OptionAnalyticsEngine.safeFormatVolumeTenK(rightRow.volumeTenK, isChinese: isChinese),
                leftHigher: leftRow.volumeTenK >= rightRow.volumeTenK
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("权利金", "Premium", lang),
                leftText: OptionAnalyticsEngine.safeFormatPremium(millions: leftRow.premiumMillions),
                rightText: OptionAnalyticsEngine.safeFormatPremium(millions: rightRow.premiumMillions),
                leftHigher: leftRow.premiumMillions >= rightRow.premiumMillions
            )
            HairlineDivider()
            duelMetricRow(
                label: "C/P Ratio",
                leftText: OptionAnalyticsEngine.safeFormatCP(leftRow.cpRatio),
                rightText: OptionAnalyticsEngine.safeFormatCP(rightRow.cpRatio),
                leftHigher: leftRow.cpRatio >= rightRow.cpRatio
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("远期 LEAP", "LEAP C/P", lang),
                leftText: OptionAnalyticsEngine.safeFormatCP(leftRow.leapCPRatio),
                rightText: OptionAnalyticsEngine.safeFormatCP(rightRow.leapCPRatio),
                leftHigher: leftRow.leapCPRatio >= rightRow.leapCPRatio
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("20D 量变", "20D Vol Δ", lang),
                leftText: OptionAnalyticsEngine.safeFormatPct(leftRow.volDelta20DPct),
                rightText: OptionAnalyticsEngine.safeFormatPct(rightRow.volDelta20DPct),
                leftHigher: leftRow.volDelta20DPct >= rightRow.volDelta20DPct
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("20D 权利金变", "20D Prem Δ", lang),
                leftText: OptionAnalyticsEngine.safeFormatPct(leftRow.premDelta20DPct),
                rightText: OptionAnalyticsEngine.safeFormatPct(rightRow.premDelta20DPct),
                leftHigher: leftRow.premDelta20DPct >= rightRow.premDelta20DPct
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("均笔手数", "Avg Lot", lang),
                leftText: "\(leftRow.avgLotSize) (P\(OptionAnalyticsEngine.safeInt(leftRow.lotSizePercentile)))",
                rightText: "\(rightRow.avgLotSize) (P\(OptionAnalyticsEngine.safeInt(rightRow.lotSizePercentile)))",
                leftHigher: leftRow.avgLotSize >= rightRow.avgLotSize
            )
            HairlineDivider()
            duelMetricRow(
                label: L10n.t("最热合约", "Top Contract", lang),
                leftText: leftRow.topContract,
                rightText: rightRow.topContract,
                leftHigher: nil
            )
        }
        .editorialCard(accent: .none, padding: 14)
    }

    private func duelMetricRow(label: String, leftText: String, rightText: String, leftHigher: Bool?) -> some View {
        HStack(spacing: 8) {
            Text(leftText)
                .font(leftHigher == true ? OptionTypography.monoTableBold : OptionTypography.monoTable)
                .monospacedDigit()
                .foregroundStyle(leftHigher == true ? palette.bullishTerracotta : palette.inkPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .frame(minWidth: 74, alignment: .center)
                .lineLimit(1)

            Text(rightText)
                .font(leftHigher == false ? OptionTypography.monoTableBold : OptionTypography.monoTable)
                .monospacedDigit()
                .foregroundStyle(leftHigher == false ? palette.bearishCobalt : palette.inkPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, 4)
    }

    private var normalized60DOverlayCard: some View {
        let leftNorm = normalizeBase100(leftRow.sparkline60D)
        let rightNorm = normalizeBase100(rightRow.sparkline60D)
        let count = min(leftNorm.count, rightNorm.count)
        let activeIdx = overlayScrubIndex.map { min(max($0, 0), max(0, count - 1)) }

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("60 交易日归一走势 (Base 100)", "NORMALIZED 60D VOLUME OVERLAY (BASE 100)", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    if let idx = activeIdx, idx < leftNorm.count, idx < rightNorm.count {
                        HStack(spacing: 12) {
                            Text("\(leftRow.symbol) \(String(format: "%.1f", leftNorm[idx]))")
                                .foregroundStyle(palette.bullishTerracotta)
                            Text("\(rightRow.symbol) \(String(format: "%.1f", rightNorm[idx]))")
                                .foregroundStyle(palette.bearishCobalt)
                        }
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                    } else {
                        HStack(spacing: 12) {
                            Text("\(leftRow.symbol) \(String(format: "%.1f", leftNorm.last ?? 100.0))")
                                .foregroundStyle(palette.bullishTerracotta)
                            Text("\(rightRow.symbol) \(String(format: "%.1f", rightNorm.last ?? 100.0))")
                                .foregroundStyle(palette.bearishCobalt)
                        }
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                    }
                }
                Spacer()
                Text(L10n.t("拖动对比", "Drag to scrub", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
            }

            DuelBase100Canvas(
                leftSeries: leftNorm,
                rightSeries: rightNorm,
                leftColor: palette.bullishTerracotta,
                rightColor: palette.bearishCobalt,
                palette: palette,
                scrubIndex: $overlayScrubIndex
            )
            .frame(height: 150)
        }
        .editorialCard(accent: .terracotta, padding: 14)
    }

    private var intradayComparisonCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("日内 13 时段节奏占比对比", "13-SLOT INTRADAY SHARE COMPARISON", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Circle().fill(palette.bullishTerracotta).frame(width: 7, height: 7)
                        Text(leftRow.symbol).font(OptionTypography.monoMicro)
                    }
                    HStack(spacing: 4) {
                        Circle().fill(palette.bearishCobalt).frame(width: 7, height: 7)
                        Text(rightRow.symbol).font(OptionTypography.monoMicro)
                    }
                }
                .foregroundStyle(palette.inkSecondary)
            }

            DuelIntradayCanvas(
                leftSlots: leftRow.intraday13Slots,
                rightSlots: rightRow.intraday13Slots,
                labels: IntradayBucketMetric.allSlots,
                leftColor: palette.bullishTerracotta,
                rightColor: palette.bearishCobalt,
                palette: palette
            )
            .frame(height: 130)
        }
        .editorialCard(accent: .cobalt, padding: 14)
    }

    private var surfaceComparisonCard: some View {
        let leftData = frontExpirySurface(for: leftRow.symbol)
        let rightData = frontExpirySurface(for: rightRow.symbol)
        let leftSurface = leftData.surface
        let rightSurface = rightData.surface

        let leftMaxPainPct = spotDistancePct(level: leftSurface.maxPainStrike, spot: leftData.spot)
        let rightMaxPainPct = spotDistancePct(level: rightSurface.maxPainStrike, spot: rightData.spot)
        let leftFlipPct = spotDistancePct(level: leftSurface.gammaFlipStrike, spot: leftData.spot)
        let rightFlipPct = spotDistancePct(level: rightSurface.gammaFlipStrike, spot: rightData.spot)

        let expiryBadgeText: String = {
            if leftData.expiry.isEmpty && rightData.expiry.isEmpty {
                return L10n.t("近月曲面", "Front Expiry", lang)
            }
            if leftData.expiry == rightData.expiry || rightData.expiry.isEmpty {
                return leftData.expiry
            }
            if leftData.expiry.isEmpty {
                return rightData.expiry
            }
            return "\(leftData.expiry) / \(rightData.expiry)"
        }()

        let leftPositiveGEX = leftSurface.totalNetGEXMillions >= 0.0
        let rightPositiveGEX = rightSurface.totalNetGEXMillions >= 0.0
        let goldText = palette.isDark ? palette.accentGold : palette.accentGoldSoft

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("做市商期权曲面对决", "MARKET-MAKER SURFACE DUEL", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    HStack(spacing: 10) {
                        HStack(spacing: 4) {
                            Circle().fill(palette.bullishTerracotta).frame(width: 7, height: 7)
                            Text("\(leftRow.symbol) \(OptionAnalyticsEngine.safeFormatCurrency(leftData.spot))")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkSecondary)
                                .lineLimit(1)
                        }
                        HStack(spacing: 4) {
                            Circle().fill(palette.bearishCobalt).frame(width: 7, height: 7)
                            Text("\(rightRow.symbol) \(OptionAnalyticsEngine.safeFormatCurrency(rightData.spot))")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkSecondary)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 6)
                EditorialBadge(expiryBadgeText, tone: .gold, isMonospaced: true)
            }

            HairlineDivider(isGold: true)

            duelSurfaceRow(
                label: L10n.t("最大痛点", "Max Pain", lang),
                subLabel: L10n.t("较现价 %", "vs Spot %", lang),
                leftPrimary: formatDuelStrike(leftSurface.maxPainStrike),
                leftSecondary: OptionAnalyticsEngine.safeFormatPct(leftMaxPainPct),
                leftColor: goldText,
                rightPrimary: formatDuelStrike(rightSurface.maxPainStrike),
                rightSecondary: OptionAnalyticsEngine.safeFormatPct(rightMaxPainPct),
                rightColor: goldText
            )

            HairlineDivider()

            duelSurfaceRow(
                label: L10n.t("净伽马 GEX", "Net GEX ($M)", lang),
                subLabel: L10n.t("稳压 / 放大", "Dealer Regime", lang),
                leftPrimary: formatDuelSignedGEX(leftSurface.totalNetGEXMillions),
                leftSecondary: leftPositiveGEX ? L10n.t("+GEX 稳压", "+GEX Dampen", lang) : L10n.t("-GEX 放大", "-GEX Amplify", lang),
                leftColor: leftPositiveGEX ? palette.positiveEmerald : palette.bullishTerracotta,
                rightPrimary: formatDuelSignedGEX(rightSurface.totalNetGEXMillions),
                rightSecondary: rightPositiveGEX ? L10n.t("+GEX 稳压", "+GEX Dampen", lang) : L10n.t("-GEX 放大", "-GEX Amplify", lang),
                rightColor: rightPositiveGEX ? palette.positiveEmerald : palette.bullishTerracotta
            )

            HairlineDivider()

            duelSurfaceRow(
                label: L10n.t("伽马翻转", "Gamma Flip", lang),
                subLabel: L10n.t("较现价 %", "vs Spot %", lang),
                leftPrimary: formatDuelStrike(leftSurface.gammaFlipStrike),
                leftSecondary: OptionAnalyticsEngine.safeFormatPct(leftFlipPct),
                leftColor: palette.inkPrimary,
                rightPrimary: formatDuelStrike(rightSurface.gammaFlipStrike),
                rightSecondary: OptionAnalyticsEngine.safeFormatPct(rightFlipPct),
                rightColor: palette.inkPrimary
            )

            HairlineDivider()

            duelSurfaceRow(
                label: L10n.t("多 / 空持仓墙", "Call / Put Wall", lang),
                subLabel: "OI Wall · P/C",
                leftPrimary: "C \(formatDuelStrike(leftSurface.callWallStrike))",
                leftSecondary: "P \(formatDuelStrike(leftSurface.putWallStrike)) · \(String(format: "%.2f", OptionAnalyticsEngine.finite(leftSurface.putCallOIRatio)))",
                leftColor: palette.bullishTerracotta,
                rightPrimary: "C \(formatDuelStrike(rightSurface.callWallStrike))",
                rightSecondary: "P \(formatDuelStrike(rightSurface.putWallStrike)) · \(String(format: "%.2f", OptionAnalyticsEngine.finite(rightSurface.putCallOIRatio)))",
                rightColor: palette.bearishCobalt
            )

            HairlineDivider()

            duelSurfaceRow(
                label: L10n.t("平值 IV & 偏度", "ATM IV & Skew", lang),
                subLabel: "25Δ Skew",
                leftPrimary: String(format: "%.1f%%", OptionAnalyticsEngine.finite(leftSurface.atmIVPct)),
                leftSecondary: "25Δ \(String(format: "%+.1fpt", OptionAnalyticsEngine.finite(leftSurface.skew25DeltaPct)))",
                leftColor: palette.bullishTerracotta,
                rightPrimary: String(format: "%.1f%%", OptionAnalyticsEngine.finite(rightSurface.atmIVPct)),
                rightSecondary: "25Δ \(String(format: "%+.1fpt", OptionAnalyticsEngine.finite(rightSurface.skew25DeltaPct)))",
                rightColor: palette.bearishCobalt
            )

            HStack(spacing: 8) {
                Button {
                    viewModel.openOptionChain(for: leftRow.symbol)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tablecells")
                            .font(.system(size: 11, weight: .semibold))
                        Text("\(leftRow.symbol) \(L10n.t("完整曲面", "Full Surface", lang))")
                            .font(OptionTypography.micro)
                            .lineLimit(1)
                    }
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(palette.bullishTerracotta.opacity(0.45), lineWidth: 0.9)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("duel_left_chain_btn")

                Button {
                    viewModel.openOptionChain(for: rightRow.symbol)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "tablecells")
                            .font(.system(size: 11, weight: .semibold))
                        Text("\(rightRow.symbol) \(L10n.t("完整曲面", "Full Surface", lang))")
                            .font(OptionTypography.micro)
                            .lineLimit(1)
                    }
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 34)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(palette.bearishCobalt.opacity(0.45), lineWidth: 0.9)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("duel_right_chain_btn")
            }
            .padding(.top, 2)
        }
        .editorialCard(accent: .gold, padding: 14)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("duel_surface_comparison_card")
    }

    private func duelSurfaceRow(
        label: String,
        subLabel: String,
        leftPrimary: String,
        leftSecondary: String,
        leftColor: Color,
        rightPrimary: String,
        rightSecondary: String,
        rightColor: Color
    ) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(leftPrimary)
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(leftColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(leftSecondary)
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 1) {
                Text(label)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text(subLabel)
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
            }
            .frame(minWidth: 88, alignment: .center)

            VStack(alignment: .trailing, spacing: 2) {
                Text(rightPrimary)
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(rightColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(rightSecondary)
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.vertical, 3)
    }

    private func frontExpirySurface(for symbol: String) -> (expiry: String, spot: Double, surface: OptionChainSurfaceResult) {
        let spot = viewModel.spotPrice(for: symbol)
        let fullChain = viewModel.optionChain(for: symbol)
        let frontExpiry = Array(Set(fullChain.map(\.expirationISO))).sorted().first ?? ""
        let expiryChain = fullChain.filter { frontExpiry.isEmpty || $0.expirationISO == frontExpiry }
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: expiryChain, spot: spot)
        return (frontExpiry, spot, surface)
    }

    private func formatDuelStrike(_ strike: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(strike)
        let isWhole = abs(safe.truncatingRemainder(dividingBy: 1.0)) < 1e-4
        return OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: isWhole ? 0 : 1)
    }

    private func formatDuelSignedGEX(_ value: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(value)
        let sign = safe >= 0.0 ? "+" : "-"
        return String(format: "%@$%.1fM", sign, abs(safe))
    }

    private func spotDistancePct(level: Double, spot: Double) -> Double {
        let safeSpot = OptionAnalyticsEngine.finite(spot)
        guard safeSpot > 1e-6 else { return 0.0 }
        return OptionAnalyticsEngine.finite(((OptionAnalyticsEngine.finite(level) - safeSpot) / safeSpot) * 100.0)
    }

    private var quickJumpRow: some View {
        HStack(spacing: 10) {
            Button {
                viewModel.openSymbolFocus(leftRow.symbol)
            } label: {
                Text("\(L10n.t("打开", "Open", lang)) \(leftRow.symbol)")
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.card))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.bullishTerracotta.opacity(0.6), lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                viewModel.openSymbolFocus(rightRow.symbol)
            } label: {
                Text("\(L10n.t("打开", "Open", lang)) \(rightRow.symbol)")
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.card))
                    .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.bearishCobalt.opacity(0.6), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private func normalizeBase100(_ raw: [Double]) -> [Double] {
        let valid = raw.filter { $0.isFinite && $0 > 0 }
        guard let first = valid.first, first > 1e-6 else { return [100.0, 100.0] }
        return valid.map { OptionAnalyticsEngine.finite(($0 / first) * 100.0, fallback: 100.0) }
    }
}

// MARK: - 5. SymbolQuickInspectorPane (Persistent iPad Pro Right-Pane Live Inspector)

@MainActor
public struct SymbolQuickInspectorPane: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum InspectorTab: String, CaseIterable, Identifiable {
        case summary
        case chain
        case payoff
        case notes

        var id: String { rawValue }
    }

    @State private var selectedTab: InspectorTab = .summary
    @State private var inspectorChainSurfaceMode: OptionChainSurfaceMode = .oiWalls
    @State private var inspectorPreset: PayoffStrategyPreset = .bullCallSpread
    @State private var inspectorPayoffScrub: Int? = nil
    @State private var inspectorNoteDraft: String = ""
    @State private var inspectorNoteSaved: Bool = false

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var row: DailyOptionTickerRow {
        viewModel.focusedTickerRow ?? EmbeddedOptionBaseline.defaultSnapshot().indexRows[0]
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                deskSwitcherCard
                focusedHeaderCard
                inspectorTabSelectorBar

                switch selectedTab {
                case .summary:
                    summaryTabContent
                case .chain:
                    chainTabContent
                case .payoff:
                    payoffTabContent
                case .notes:
                    notesTabContent
                }
            }
            .padding(14)
        }
        .background(palette.canvas)
        .onAppear {
            inspectorNoteDraft = viewModel.noteText(for: row.symbol)
        }
        .onChange(of: row.symbol) { _, newSymbol in
            inspectorNoteDraft = viewModel.noteText(for: newSymbol)
            inspectorNoteSaved = false
            inspectorPayoffScrub = nil
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ipad_symbol_inspector_pane")
    }

    // MARK: v1.06 4-Tab Pill Selector

    private var inspectorTabSelectorBar: some View {
        HStack(spacing: 4) {
            inspectorTabPill(
                .summary,
                title: L10n.t("概览", "Summary", lang),
                id: "inspector_tab_summary"
            )
            inspectorTabPill(
                .chain,
                title: L10n.t("期权链", "Chain", lang),
                id: "inspector_tab_chain"
            )
            inspectorTabPill(
                .payoff,
                title: L10n.t("盈亏", "Payoff", lang),
                id: "inspector_tab_payoff"
            )
            inspectorTabPill(
                .notes,
                title: L10n.t("笔记", "Notes", lang),
                id: "inspector_tab_notes"
            )
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private func inspectorTabPill(_ tab: InspectorTab, title: String, id: String) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(reduceMotion ? .easeInOut(duration: 0.14) : OptionTheme.snappySpring) {
                selectedTab = tab
            }
            if tab == .notes {
                inspectorNoteDraft = viewModel.noteText(for: row.symbol)
                inspectorNoteSaved = false
            }
        } label: {
            Text(title)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? palette.accentGold : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: Tab 1 — Summary

    private var summaryTabContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricsQuadCard
            sparklinePreviewCard
            hottestContractMiniCard
            actionButtonsGrid
            workspaceUtilityLinks
        }
    }

    // MARK: Tab 2 — Live Compact Chain (OI Walls / Max Pain / Gamma Flip + Top 5 ATM Strikes)

    private var chainTabContent: some View {
        let spot = viewModel.spotPrice(for: row.symbol)
        let fullChain = viewModel.optionChain(for: row.symbol)
        let frontExpiry = Array(Set(fullChain.map(\.expirationISO))).sorted().first ?? ""
        let expiryChain = fullChain.filter { frontExpiry.isEmpty || $0.expirationISO == frontExpiry }
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: expiryChain, spot: spot)

        let top5ATM: [StrikeWallMetric] = Array(
            surface.strikes
                .sorted { abs($0.strike - spot) < abs($1.strike - spot) }
                .prefix(5)
        ).sorted { $0.strike < $1.strike }

        let nearestATMStrike = top5ATM.min { abs($0.strike - spot) < abs($1.strike - spot) }?.strike ?? spot
        let isPositiveGEX = surface.totalNetGEXMillions >= 0.0
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("曲面定位", "SURFACE LEVELS", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    if frontExpiry.isEmpty == false {
                        EditorialBadge(frontExpiry, tone: .gold, isMonospaced: true)
                    }
                }

                LazyVGrid(columns: cols, spacing: 8) {
                    inspectorMetricTile(
                        label: L10n.t("最大痛点", "Max Pain", lang),
                        value: formatInspectorStrike(surface.maxPainStrike),
                        sub: "P/C OI \(String(format: "%.2f", OptionAnalyticsEngine.finite(surface.putCallOIRatio)))",
                        subColor: palette.inkSecondary
                    )
                    inspectorMetricTile(
                        label: L10n.t("伽马翻转", "Gamma Flip", lang),
                        value: formatInspectorStrike(surface.gammaFlipStrike),
                        sub: formatInspectorSignedGEX(surface.totalNetGEXMillions),
                        subColor: isPositiveGEX ? palette.positiveEmerald : palette.bullishTerracotta
                    )
                    inspectorMetricTile(
                        label: L10n.t("看涨 / 看跌墙", "Call / Put Wall", lang),
                        value: "C \(formatInspectorStrike(surface.callWallStrike))",
                        sub: "P \(formatInspectorStrike(surface.putWallStrike))",
                        subColor: palette.bearishCobalt
                    )
                    inspectorMetricTile(
                        label: L10n.t("平值 IV & 偏度", "ATM IV & Skew", lang),
                        value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(surface.atmIVPct)),
                        sub: "25Δ \(String(format: "%+.1fpt", OptionAnalyticsEngine.finite(surface.skew25DeltaPct)))",
                        subColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                }

                HStack(spacing: 5) {
                    miniSurfaceToggle(.oiWalls, label: "OI")
                    miniSurfaceToggle(.netGEX, label: "GEX")
                    miniSurfaceToggle(.ivSmile, label: "IV")
                }

                OptionChainSurfaceCanvas(
                    surface: surface,
                    spotPrice: spot,
                    mode: inspectorChainSurfaceMode,
                    palette: palette,
                    allowScrub: false,
                    scrubIndex: .constant(nil)
                )
                .frame(height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
            }
            .editorialCard(accent: .gold, padding: 11)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.t("近平值 Top 5 行权价", "TOP 5 ATM STRIKES", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Text("C/P OI · GEX")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkMuted)
                }

                ForEach(top5ATM) { item in
                    let isATM = abs(item.strike - nearestATMStrike) < 1e-4
                    let ivDisplay: String = {
                        if let c = item.callIV, let p = item.putIV {
                            return String(format: "%.0f%%", (c + p) * 0.5)
                        } else if let c = item.callIV {
                            return String(format: "%.0f%%", c)
                        } else if let p = item.putIV {
                            return String(format: "%.0f%%", p)
                        }
                        return "—"
                    }()

                    HStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Text(formatInspectorStrike(item.strike))
                                .font(OptionTypography.monoTableBold)
                                .monospacedDigit()
                                .foregroundStyle(isATM ? palette.accentGold : palette.inkPrimary)
                            if isATM {
                                Circle()
                                    .fill(palette.accentGold)
                                    .frame(width: 5, height: 5)
                            }
                        }
                        .frame(width: 64, alignment: .leading)

                        HStack(spacing: 3) {
                            Text(formatInspectorCompactInt(item.callOI))
                                .foregroundStyle(palette.bullishTerracotta)
                            Text("/")
                                .foregroundStyle(palette.inkMuted)
                            Text(formatInspectorCompactInt(item.putOI))
                                .foregroundStyle(palette.bearishCobalt)
                        }
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                        Spacer(minLength: 4)

                        Text(formatInspectorSignedGEX(item.netGEXMillions))
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(item.netGEXMillions >= 0 ? palette.positiveEmerald : palette.bullishTerracotta)
                            .lineLimit(1)

                        Text(ivDisplay)
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkSecondary)
                            .frame(width: 34, alignment: .trailing)
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isATM ? palette.surfaceElevated : Color.clear)
                    )
                }
            }
            .editorialCard(accent: .cobalt, padding: 11)

            inspectorActionBtn(
                title: L10n.t("展开完整期权链与曲面", "Open Full Chain & Surface", lang),
                icon: "tablecells",
                isPrimary: true,
                id: "inspector_chain_open_btn"
            ) {
                viewModel.openOptionChain(for: row.symbol)
            }
        }
    }

    private func miniSurfaceToggle(_ mode: OptionChainSurfaceMode, label: String) -> some View {
        let isSelected = inspectorChainSurfaceMode == mode
        return Button {
            HapticsManager.shared.playFilterToggle()
            inspectorChainSurfaceMode = mode
        } label: {
            Text(label)
                .font(OptionTypography.monoMicro)
                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 26)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isSelected ? palette.accentGold : palette.surfaceElevated)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Tab 3 — Live Compact Payoff (Strategy Preset Switcher + Mini Payoff Canvas)

    private var payoffTabContent: some View {
        let spot = max(1.0, viewModel.spotPrice(for: row.symbol))
        let refIV = EmbeddedOptionBaseline.referenceImpliedVol(for: row.symbol)
        let previewLegs = Self.buildInspectorPresetLegs(preset: inspectorPreset, spot: spot, iv: refIV)
        let result = OptionAnalyticsEngine.payoffCurveWithScenario(
            legs: previewLegs,
            spot: spot,
            ivShiftPct: 0.0,
            daysElapsed: 0.0,
            steps: 64
        )
        let beText: String = {
            if result.breakEvens.isEmpty { return "—" }
            return result.breakEvens.map { OptionAnalyticsEngine.safeFormatCurrency($0, decimals: 1) }.joined(separator: " / ")
        }()
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.t("策略模板切换", "STRATEGY PRESET", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(PayoffStrategyPreset.allCases) { preset in
                            let isSelected = inspectorPreset == preset
                            Button {
                                HapticsManager.shared.playFilterToggle()
                                inspectorPreset = preset
                                inspectorPayoffScrub = nil
                            } label: {
                                Text(preset.title(for: lang))
                                    .font(OptionTypography.micro)
                                    .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkPrimary)
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 32)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .fill(isSelected ? palette.accentGold : palette.surfaceElevated)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .editorialCard(accent: .none, padding: 11)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(inspectorPreset.title(for: lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    if let idx = inspectorPayoffScrub, result.points.indices.contains(idx) {
                        let pt = result.points[idx]
                        Text("\(OptionAnalyticsEngine.safeFormatCurrency(pt.underlyingPrice, decimals: 1)) · \(formatInspectorSignedDollar(pt.expirationPnL))")
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(pt.expirationPnL >= 0 ? palette.positiveEmerald : palette.bullishTerracotta)
                    } else {
                        Text("Spot \(OptionAnalyticsEngine.safeFormatCurrency(spot, decimals: 1))")
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkMuted)
                    }
                }

                PayoffCurveCanvas(
                    result: result,
                    spotPrice: spot,
                    palette: palette,
                    scrubIndex: $inspectorPayoffScrub
                )
                .frame(height: 152)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )
            }
            .editorialCard(accent: .gold, padding: 11)

            LazyVGrid(columns: cols, spacing: 8) {
                inspectorMetricTile(
                    label: L10n.PayoffLabText.maxProfit(lang),
                    value: result.isMaxProfitUnlimited
                        ? L10n.PayoffLabText.unlimited(lang)
                        : formatInspectorSignedDollar(result.maxProfit),
                    sub: L10n.t("到期峰值", "At expiry", lang),
                    subColor: palette.positiveEmerald
                )
                inspectorMetricTile(
                    label: L10n.PayoffLabText.maxLoss(lang),
                    value: result.isMaxLossUnlimited
                        ? L10n.PayoffLabText.unlimited(lang)
                        : formatInspectorSignedDollar(result.maxLoss),
                    sub: L10n.t("最大回撤", "Downside cap", lang),
                    subColor: palette.bullishTerracotta
                )
                inspectorMetricTile(
                    label: L10n.PayoffLabText.breakeven(lang),
                    value: beText,
                    sub: result.netDebitOrCredit >= 0
                        ? "Debit \(OptionAnalyticsEngine.safeFormatCurrency(abs(result.netDebitOrCredit), decimals: 0))"
                        : "Credit \(OptionAnalyticsEngine.safeFormatCurrency(abs(result.netDebitOrCredit), decimals: 0))",
                    subColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                )
                inspectorMetricTile(
                    label: "Net Δ / Θ",
                    value: String(format: "%+.1f Δ", result.netDelta),
                    sub: "\(formatInspectorSignedDollar(result.netThetaDaily))/d",
                    subColor: palette.inkSecondary
                )
            }

            inspectorActionBtn(
                title: L10n.t("在盈亏实验室深度模拟", "Open in Payoff Lab", lang),
                icon: "function",
                isPrimary: true,
                id: "inspector_payoff_open_btn"
            ) {
                viewModel.applyPayoffPreset(inspectorPreset, for: row.symbol)
                viewModel.openPayoffLab(for: row.symbol)
            }
        }
    }

    // MARK: Tab 4 — Inline Notes Editor & Desk Membership Toggles

    private var notesTabContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("\(row.symbol) · \(L10n.t("研报笔记", "RESEARCH NOTE", lang))")
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    if inspectorNoteSaved {
                        EditorialBadge(L10n.t("已保存", "Saved", lang), tone: .positive)
                    }
                }

                TextEditor(text: $inspectorNoteDraft)
                    .font(OptionTypography.body)
                    .foregroundStyle(palette.inkPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .frame(minHeight: 112)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                    )

                HStack {
                    Text(L10n.t("仅保存于本机。", "Local device only.", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Button {
                        viewModel.saveSymbolNote(symbol: row.symbol, text: inspectorNoteDraft)
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.14) : OptionTheme.snappySpring) {
                            inspectorNoteSaved = true
                        }
                    } label: {
                        Text(L10n.CommonText.save(lang))
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.accentGoldInk)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(palette.accentGold)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("inspector_save_note_btn")
                }
            }
            .editorialCard(accent: .gold, padding: 12)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L10n.t("观察台归属切换", "DESK MEMBERSHIP", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Spacer()
                    Button(L10n.t("管理", "Manage", lang)) {
                        viewModel.openDesks()
                    }
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.accentGold)
                }

                ForEach(viewModel.watchlists) { desk in
                    let isMember = desk.symbols.contains { $0.caseInsensitiveCompare(row.symbol) == .orderedSame }
                    Button {
                        viewModel.toggleSymbol(row.symbol, inDesk: desk.id)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isMember ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(isMember ? palette.accentGold : palette.inkMuted)
                            Image(systemName: desk.iconName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(palette.inkSecondary)
                            Text(desk.name)
                                .font(OptionTypography.bodyMedium)
                                .foregroundStyle(palette.inkPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text("\(desk.symbols.count)")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkMuted)
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isMember ? palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12) : palette.surfaceElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isMember ? palette.accentGold : palette.hairline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .editorialCard(accent: .cobalt, padding: 12)
        }
    }

    private func formatInspectorStrike(_ strike: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(strike)
        let decimals = abs(safe.truncatingRemainder(dividingBy: 1.0)) < 1e-4 ? 0 : 1
        return OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: decimals)
    }

    private func formatInspectorSignedGEX(_ millions: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(millions)
        let sign = safe > 0.0 ? "+" : ""
        return "\(sign)\(OptionAnalyticsEngine.safeFormatPremium(millions: safe))"
    }

    private func formatInspectorSignedDollar(_ value: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(value)
        let sign = safe > 0.0 ? "+" : ""
        return "\(sign)\(OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: 0))"
    }

    private func formatInspectorCompactInt(_ value: Int) -> String {
        if value >= 1_000_000 {
            return String(format: "%.1fM", Double(value) / 1_000_000.0)
        } else if value >= 1_000 {
            return String(format: "%.1fK", Double(value) / 1_000.0)
        }
        return "\(value)"
    }

    private static func buildInspectorPresetLegs(
        preset: PayoffStrategyPreset,
        spot: Double,
        iv: Double
    ) -> [OptionPayoffLeg] {
        let safeSpot = max(1.0, OptionAnalyticsEngine.finite(spot, fallback: 100.0))
        let safeIV = OptionAnalyticsEngine.clamped(iv, min: 0.10, max: 2.0, fallback: 0.38)
        let step: Double = safeSpot >= 500 ? 10.0 : (safeSpot >= 100 ? 5.0 : 2.0)
        let atm = (safeSpot / step).rounded() * step
        let dte = 21.0
        let tYears = dte / 365.0

        func makeLeg(isCall: Bool, isLong: Bool, strike: Double) -> OptionPayoffLeg {
            let k = max(1.0, strike)
            let bs = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                spot: safeSpot,
                strike: k,
                timeYears: tYears,
                iv: safeIV,
                isCall: isCall
            )
            let prem = max(0.05, (bs.price * 100.0).rounded() / 100.0)
            return OptionPayoffLeg(
                isCall: isCall,
                isLong: isLong,
                strike: k,
                premium: prem,
                contracts: 1,
                impliedVol: safeIV,
                dteDays: dte
            )
        }

        switch preset {
        case .longCall:
            return [makeLeg(isCall: true, isLong: true, strike: atm)]
        case .longPut:
            return [makeLeg(isCall: false, isLong: true, strike: atm)]
        case .bullCallSpread:
            return [
                makeLeg(isCall: true, isLong: true, strike: atm),
                makeLeg(isCall: true, isLong: false, strike: atm + step * 2.0)
            ]
        case .bearPutSpread:
            return [
                makeLeg(isCall: false, isLong: true, strike: atm),
                makeLeg(isCall: false, isLong: false, strike: max(step, atm - step * 2.0))
            ]
        case .longStraddle:
            return [
                makeLeg(isCall: true, isLong: true, strike: atm),
                makeLeg(isCall: false, isLong: true, strike: atm)
            ]
        case .ironCondor:
            return [
                makeLeg(isCall: false, isLong: true, strike: max(step, atm - step * 3.0)),
                makeLeg(isCall: false, isLong: false, strike: max(step, atm - step)),
                makeLeg(isCall: true, isLong: false, strike: atm + step),
                makeLeg(isCall: true, isLong: true, strike: atm + step * 3.0)
            ]
        }
    }

    private var deskSwitcherCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("观察台筛选", "WATCHLIST DESK", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                Button(L10n.t("管理", "Edit", lang)) {
                    viewModel.openDesks()
                }
                .font(OptionTypography.micro)
                .foregroundStyle(palette.accentGold)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    inspectorDeskChip(title: L10n.t("全部", "All", lang), deskID: nil)
                    ForEach(viewModel.watchlists) { desk in
                        inspectorDeskChip(title: desk.name, deskID: desk.id)
                    }
                }
            }
        }
        .editorialCard(accent: .none, padding: 11)
    }

    private func inspectorDeskChip(title: String, deskID: String?) -> some View {
        let isActive = viewModel.activeDeskFilterID == deskID
        return Button {
            HapticsManager.shared.playFilterToggle()
            viewModel.activeDeskFilterID = deskID
        } label: {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(isActive ? palette.accentGoldInk : palette.inkSecondary)
                .padding(.horizontal, 10)
                .frame(minHeight: 32)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isActive ? palette.accentGold : palette.surfaceElevated)
                )
        }
        .buttonStyle(.plain)
    }

    private var focusedHeaderCard: some View {
        let spot = viewModel.spotPrice(for: row.symbol)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("实时标的检视器", "LIVE INSPECTOR", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.heroInkMuted)
                    HStack(spacing: 6) {
                        Text(row.symbol)
                            .font(OptionTypography.symbolHero)
                            .foregroundStyle(palette.heroInkText)
                        EditorialBadge("#\(row.rank)", tone: .gold, isMonospaced: true)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(OptionAnalyticsEngine.safeFormatCurrency(spot))
                        .font(OptionTypography.kpiCompact)
                        .monospacedDigit()
                        .foregroundStyle(palette.accentGold)
                    Text(isChinese ? row.quadrant.titleZH : row.quadrant.titleEN)
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.heroInkMuted)
                }
            }
            Text("\(isChinese ? row.lane.titleZH : row.lane.titleEN) · \(viewModel.snapshot.dateISO)")
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.heroInkMuted)
        }
        .editorialCard(accent: .gold, padding: 13, isInvertedHero: true)
    }

    private var metricsQuadCard: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            inspectorMetricTile(
                label: L10n.t("成交量", "Volume", lang),
                value: OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese),
                sub: OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct),
                subColor: row.volDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
            )
            inspectorMetricTile(
                label: L10n.t("权利金", "Premium", lang),
                value: OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions),
                sub: OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct),
                subColor: row.premDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
            )
            inspectorMetricTile(
                label: "C/P Ratio",
                value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                sub: "90D \(OptionAnalyticsEngine.safeFormatCP(row.cpAvg90D))",
                subColor: palette.inkSecondary
            )
            inspectorMetricTile(
                label: L10n.t("远期 / 90D分位", "LEAP / P90", lang),
                value: OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio),
                sub: "P\(OptionAnalyticsEngine.safeInt(row.percentile90D))",
                subColor: HeatColorScale.percentileAccent(percentile: row.percentile90D, palette: palette)
            )
        }
    }

    private func inspectorMetricTile(label: String, value: String, sub: String, subColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
            Text(sub)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(subColor)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .editorialCard(accent: .none, padding: 10)
    }

    private var sparklinePreviewCard: some View {
        let color = row.isWarming ? palette.bullishTerracotta : palette.bearishCobalt
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L10n.t("60日量能曲线", "60D VOLUME CURVE", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                Text(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(color)
            }

            DetailStaticSparklineCanvas(
                values: row.sparkline60D,
                strokeColor: color,
                fillColor: color.opacity(palette.isDark ? 0.20 : 0.13)
            )
            .frame(height: 58)
        }
        .editorialCard(accent: row.isWarming ? .terracotta : .cobalt, padding: 11)
    }

    private var hottestContractMiniCard: some View {
        let isCall = row.topContractSide == .call
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("最热合约", "HOTTEST CONTRACT", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                Text(row.topContract)
                    .font(OptionTypography.monoMetric)
                    .monospacedDigit()
                    .foregroundStyle(isCall ? palette.bullishTerracotta : palette.bearishCobalt)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                EditorialBadge(row.topContractDTE, tone: isCall ? .bullish : .bearish, isMonospaced: true)
                Text("\(L10n.t("均手", "Avg", lang)) \(row.avgLotSize) · P\(OptionAnalyticsEngine.safeInt(row.lotSizePercentile))")
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
            }
        }
        .editorialCard(accent: isCall ? .terracotta : .cobalt, padding: 11)
    }

    private var actionButtonsGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            inspectorActionBtn(
                title: L10n.t("完整镜头", "Full Lens", lang),
                icon: "scope",
                isPrimary: true,
                id: "inspector_full_lens_btn"
            ) {
                viewModel.openSymbolFocus(row.symbol)
            }
            inspectorActionBtn(
                title: L10n.t("期权链", "Chain", lang),
                icon: "tablecells",
                isPrimary: false,
                id: "inspector_chain_btn"
            ) {
                viewModel.openOptionChain(for: row.symbol)
            }
            inspectorActionBtn(
                title: L10n.t("盈亏实验", "Payoff", lang),
                icon: "function",
                isPrimary: false,
                id: "inspector_payoff_btn"
            ) {
                viewModel.openPayoffLab(for: row.symbol)
            }
            inspectorActionBtn(
                title: L10n.t("双标对决", "Duel", lang),
                icon: "arrow.left.arrow.right",
                isPrimary: false,
                id: "inspector_duel_btn"
            ) {
                viewModel.openSymbolDuel(row.symbol)
            }
        }
    }

    private func inspectorActionBtn(
        title: String,
        icon: String,
        isPrimary: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .lineLimit(1)
            }
            .foregroundStyle(isPrimary ? palette.accentGoldInk : palette.inkPrimary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isPrimary ? palette.accentGold : palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isPrimary ? palette.accentGold : palette.hairlineStrong, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private var workspaceUtilityLinks: some View {
        VStack(spacing: 0) {
            utilityRow(
                icon: "bell.badge",
                title: L10n.SettingsText.alerts(lang),
                badge: "\(viewModel.triggeredAlertRules.count)",
                badgeTone: viewModel.triggeredAlertRules.isEmpty ? .neutral : .bullish
            ) {
                viewModel.openAlerts()
            }
            HairlineDivider()
            utilityRow(
                icon: "square.and.arrow.up",
                title: L10n.ExportText.title(lang),
                badge: "PNG/PDF",
                badgeTone: .gold
            ) {
                viewModel.openExportStudio()
            }
            HairlineDivider()
            utilityRow(
                icon: "slider.horizontal.3",
                title: L10n.MassiveAPIText.sectionTitle(lang),
                badge: viewModel.liveStatus.badgeText(language: lang),
                badgeTone: viewModel.liveStatus.isLive ? .positive : .neutral
            ) {
                viewModel.openMassiveSettings()
            }
        }
        .editorialCard(accent: .none, padding: 10)
    }

    private func utilityRow(
        icon: String,
        title: String,
        badge: String,
        badgeTone: EditorialBadge.BadgeTone,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.accentGold)
                    .frame(width: 20)
                Text(title)
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                EditorialBadge(badge, tone: badgeTone, isMonospaced: true)
            }
            .frame(minHeight: OptionTheme.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Private Pure SwiftUI Canvas Helpers (Scoped to SymbolDetailSheets.swift)

private struct DetailStaticSparklineCanvas: View {
    let values: [Double]
    let strokeColor: Color
    let fillColor: Color

    var body: some View {
        let localValues = values
        let localStroke = strokeColor
        let localFill = fillColor

        Canvas { context, size in
            let valid = localValues.filter { $0.isFinite }
            guard valid.count >= 2, size.width > 4, size.height > 4 else { return }
            let lo = valid.min() ?? 0
            let hi = valid.max() ?? 1
            let span = max(1e-6, hi - lo)
            let padY: CGFloat = 4
            let usableH = max(1, size.height - padY * 2)

            var line = Path()
            var fill = Path()
            var last = CGPoint.zero

            for (idx, val) in valid.enumerated() {
                let x = (CGFloat(idx) / CGFloat(valid.count - 1)) * size.width
                let y = padY + (1.0 - CGFloat((val - lo) / span)) * usableH
                let pt = CGPoint(x: x, y: y)
                if idx == 0 {
                    line.move(to: pt)
                    fill.move(to: CGPoint(x: x, y: size.height))
                    fill.addLine(to: pt)
                } else {
                    line.addLine(to: pt)
                    fill.addLine(to: pt)
                }
                last = pt
            }
            fill.addLine(to: CGPoint(x: size.width, y: size.height))
            fill.closeSubpath()

            context.fill(fill, with: .color(localFill))
            context.stroke(line, with: .color(localStroke), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            context.fill(Path(ellipseIn: CGRect(x: last.x - 3, y: last.y - 3, width: 6, height: 6)), with: .color(localStroke))
        }
    }
}

private struct DetailScrubSparklineCanvas: View {
    let values: [Double]
    let rollingMA: [Double]
    let referenceLine: Double
    let strokeColor: Color
    let palette: OptionPalette
    @Binding var scrubIndex: Int?

    var body: some View {
        let localValues = values
        let localMA = rollingMA
        let localRef = referenceLine
        let localStroke = strokeColor
        let localPalette = palette
        let localScrub = scrubIndex

        GeometryReader { proxy in
            let size = proxy.size
            Canvas { context, canvasSize in
                guard localValues.count >= 2, canvasSize.width > 8, canvasSize.height > 8 else { return }
                let maValid = localMA.filter { $0.isFinite }
                let minBase = min(localValues.min() ?? 0, localRef)
                let maxBase = max(localValues.max() ?? 1, localRef)
                let lo = min(minBase, maValid.min() ?? minBase)
                let hi = max(maxBase, maValid.max() ?? maxBase)
                let span = max(1e-6, hi - lo)
                let padY: CGFloat = 10
                let usableH = max(1, canvasSize.height - padY * 2)

                let denomX = CGFloat(localValues.count - 1)
                func mapX(_ idx: Int) -> CGFloat {
                    (CGFloat(idx) / denomX) * canvasSize.width
                }
                func mapY(_ val: Double) -> CGFloat {
                    let norm = CGFloat((OptionAnalyticsEngine.finite(val) - lo) / span)
                    return padY + (1.0 - norm) * usableH
                }

                // Subtle trailing-20D flat anchor reference line
                let refY = mapY(localRef)
                var refPath = Path()
                refPath.move(to: CGPoint(x: 0, y: refY))
                refPath.addLine(to: CGPoint(x: canvasSize.width, y: refY))
                context.stroke(
                    refPath,
                    with: .color(localPalette.hairlineStrong.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 0.8, dash: [2, 3])
                )

                var line = Path()
                var fill = Path()
                var pts: [CGPoint] = []
                pts.reserveCapacity(localValues.count)

                for (idx, val) in localValues.enumerated() {
                    let pt = CGPoint(x: mapX(idx), y: mapY(val))
                    pts.append(pt)
                    if idx == 0 {
                        line.move(to: pt)
                        fill.move(to: CGPoint(x: pt.x, y: canvasSize.height))
                        fill.addLine(to: pt)
                    } else {
                        line.addLine(to: pt)
                        fill.addLine(to: pt)
                    }
                }
                fill.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height))
                fill.closeSubpath()

                context.fill(fill, with: .color(localStroke.opacity(localPalette.isDark ? 0.18 : 0.12)))
                context.stroke(line, with: .color(localStroke), style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))

                // Overlaid 20-Session Rolling Moving Average dashed gold line
                var maPts: [CGPoint] = []
                if localMA.count == localValues.count {
                    var maPath = Path()
                    maPts.reserveCapacity(localMA.count)
                    for (idx, maVal) in localMA.enumerated() {
                        let mpt = CGPoint(x: mapX(idx), y: mapY(maVal))
                        maPts.append(mpt)
                        if idx == 0 {
                            maPath.move(to: mpt)
                        } else {
                            maPath.addLine(to: mpt)
                        }
                    }
                    context.stroke(
                        maPath,
                        with: .color(localPalette.accentGold.opacity(0.95)),
                        style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round, dash: [5, 3])
                    )
                }

                if let active = localScrub, pts.indices.contains(active) {
                    let pt = pts[active]
                    var vLine = Path()
                    vLine.move(to: CGPoint(x: pt.x, y: 0))
                    vLine.addLine(to: CGPoint(x: pt.x, y: canvasSize.height))
                    context.stroke(vLine, with: .color(localPalette.accentGold.opacity(0.75)), style: StrokeStyle(lineWidth: 1.1, dash: [3, 3]))

                    if maPts.indices.contains(active) {
                        let mpt = maPts[active]
                        var spreadLine = Path()
                        spreadLine.move(to: mpt)
                        spreadLine.addLine(to: pt)
                        context.stroke(spreadLine, with: .color(localPalette.accentGold), style: StrokeStyle(lineWidth: 2.0))

                        let maDot = CGRect(x: mpt.x - 3.5, y: mpt.y - 3.5, width: 7, height: 7)
                        context.fill(Path(ellipseIn: maDot), with: .color(localPalette.card))
                        context.stroke(Path(ellipseIn: maDot), with: .color(localPalette.accentGold), style: StrokeStyle(lineWidth: 1.8))
                    }

                    context.fill(Path(ellipseIn: CGRect(x: pt.x - 4.5, y: pt.y - 4.5, width: 9, height: 9)), with: .color(localPalette.accentGold))
                } else if let last = pts.last {
                    if let lastMA = maPts.last {
                        let maEndDot = CGRect(x: lastMA.x - 2.6, y: lastMA.y - 2.6, width: 5.2, height: 5.2)
                        context.fill(Path(ellipseIn: maEndDot), with: .color(localPalette.accentGold))
                    }
                    context.fill(Path(ellipseIn: CGRect(x: last.x - 3.5, y: last.y - 3.5, width: 7, height: 7)), with: .color(localStroke))
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard localValues.count >= 2, size.width > 1 else { return }
                        let frac = min(max(value.location.x / size.width, 0), 1)
                        let idx = Int((frac * CGFloat(localValues.count - 1)).rounded())
                        if scrubIndex != idx {
                            scrubIndex = idx
                            HapticsManager.shared.playChartScrubTick()
                        }
                    }
                    .onEnded { _ in
                        scrubIndex = nil
                    }
            )
        }
    }
}

private struct DetailIntradayBarCanvas: View {
    let slots: [Double]
    let labels: [String]
    let peakIndex: Int
    let palette: OptionPalette
    @Binding var selectedIndex: Int?

    var body: some View {
        let localSlots = slots
        let localLabels = labels
        let localPeak = peakIndex
        let localPalette = palette
        let localSelected = selectedIndex

        GeometryReader { proxy in
            let size = proxy.size
            Canvas { context, canvasSize in
                guard localSlots.isEmpty == false, canvasSize.width > 10, canvasSize.height > 24 else { return }
                let count = localSlots.count
                let maxVal = max(1e-6, localSlots.filter { $0.isFinite }.max() ?? 1.0)
                let labelBandH: CGFloat = 18
                let barAreaH = max(10, canvasSize.height - labelBandH - 6)
                let slotW = canvasSize.width / CGFloat(count)
                let barW = max(6, slotW - 5)

                for (idx, raw) in localSlots.enumerated() {
                    let val = raw.isFinite ? max(0.0, raw) : 0.0
                    let h = max(3, CGFloat(val / maxVal) * barAreaH)
                    let x = CGFloat(idx) * slotW + (slotW - barW) * 0.5
                    let y = barAreaH - h + 4
                    let rect = CGRect(x: x, y: y, width: barW, height: h)
                    let isSelected = localSelected == idx
                    let isPeak = idx == localPeak
                    let barColor: Color = isSelected
                        ? localPalette.accentGold
                        : (isPeak ? localPalette.bullishTerracotta : localPalette.bearishCobalt)
                    context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(barColor))

                    if idx % 3 == 0 || idx == count - 1, localLabels.indices.contains(idx) {
                        context.draw(
                            Text(localLabels[idx])
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(localPalette.inkMuted),
                            at: CGPoint(x: CGFloat(idx) * slotW + slotW * 0.5, y: canvasSize.height - 8),
                            anchor: .center
                        )
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard localSlots.isEmpty == false, size.width > 1 else { return }
                        let idx = min(max(Int((value.location.x / size.width) * CGFloat(localSlots.count)), 0), localSlots.count - 1)
                        if selectedIndex != idx {
                            selectedIndex = idx
                            HapticsManager.shared.playChartScrubTick()
                        }
                    }
            )
        }
    }
}

private struct PayoffCurveCanvas: View {
    let result: PayoffCurveResult
    let spotPrice: Double
    let palette: OptionPalette
    @Binding var scrubIndex: Int?

    var body: some View {
        let localResult = result
        let localSpot = spotPrice
        let localPalette = palette
        let localScrub = scrubIndex

        GeometryReader { proxy in
            let size = proxy.size
            Canvas { context, canvasSize in
                let bg = localPalette.isDark ? localPalette.terminalSurface : localPalette.card
                context.fill(Path(CGRect(origin: .zero, size: canvasSize)), with: .color(bg))

                let pts = localResult.points
                guard pts.count >= 2, canvasSize.width > 20, canvasSize.height > 30 else { return }

                let padL: CGFloat = 10
                let padR: CGFloat = 10
                let padT: CGFloat = 20
                let padB: CGFloat = 22
                let plotW = max(10, canvasSize.width - padL - padR)
                let plotH = max(10, canvasSize.height - padT - padB)

                let minX = pts.first?.underlyingPrice ?? 0
                let maxX = pts.last?.underlyingPrice ?? 1
                let xSpan = max(1e-4, maxX - minX)

                let allY = pts.flatMap { [$0.expirationPnL, $0.currentPnL] } + [0.0]
                let rawMinY = allY.filter { $0.isFinite }.min() ?? -100
                let rawMaxY = allY.filter { $0.isFinite }.max() ?? 100
                let marginY = max(25.0, (rawMaxY - rawMinY) * 0.14)
                let minY = rawMinY - marginY
                let maxY = rawMaxY + marginY
                let ySpan = max(1.0, maxY - minY)

                func mapX(_ px: Double) -> CGFloat {
                    padL + CGFloat((px - minX) / xSpan) * plotW
                }
                func mapY(_ pnl: Double) -> CGFloat {
                    padT + CGFloat(1.0 - (pnl - minY) / ySpan) * plotH
                }

                let zeroY = mapY(0.0)

                var zeroLine = Path()
                zeroLine.move(to: CGPoint(x: padL, y: zeroY))
                zeroLine.addLine(to: CGPoint(x: canvasSize.width - padR, y: zeroY))
                context.stroke(zeroLine, with: .color(localPalette.hairlineStrong), style: StrokeStyle(lineWidth: 1.2))

                let spotX = mapX(localSpot)
                if spotX >= padL && spotX <= canvasSize.width - padR {
                    var spotPath = Path()
                    spotPath.move(to: CGPoint(x: spotX, y: padT))
                    spotPath.addLine(to: CGPoint(x: spotX, y: canvasSize.height - padB))
                    context.stroke(spotPath, with: .color(localPalette.inkMuted.opacity(0.65)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }

                for idx in 1..<pts.count {
                    let p0 = pts[idx - 1]
                    let p1 = pts[idx]
                    let x0 = mapX(p0.underlyingPrice)
                    let y0 = mapY(p0.expirationPnL)
                    let x1 = mapX(p1.underlyingPrice)
                    let y1 = mapY(p1.expirationPnL)

                    let avgPnL = (p0.expirationPnL + p1.expirationPnL) * 0.5
                    let fillColor = avgPnL >= 0
                        ? localPalette.positiveEmerald.opacity(localPalette.isDark ? 0.24 : 0.18)
                        : localPalette.bullishTerracotta.opacity(localPalette.isDark ? 0.24 : 0.18)
                    let strokeColor = avgPnL >= 0 ? localPalette.positiveEmerald : localPalette.bullishTerracotta

                    var poly = Path()
                    poly.move(to: CGPoint(x: x0, y: zeroY))
                    poly.addLine(to: CGPoint(x: x0, y: y0))
                    poly.addLine(to: CGPoint(x: x1, y: y1))
                    poly.addLine(to: CGPoint(x: x1, y: zeroY))
                    poly.closeSubpath()
                    context.fill(poly, with: .color(fillColor))

                    var seg = Path()
                    seg.move(to: CGPoint(x: x0, y: y0))
                    seg.addLine(to: CGPoint(x: x1, y: y1))
                    context.stroke(seg, with: .color(strokeColor), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                }

                var t0Path = Path()
                for (idx, pt) in pts.enumerated() {
                    let cg = CGPoint(x: mapX(pt.underlyingPrice), y: mapY(pt.currentPnL))
                    if idx == 0 { t0Path.move(to: cg) } else { t0Path.addLine(to: cg) }
                }
                context.stroke(
                    t0Path,
                    with: .color(localPalette.accentGold),
                    style: StrokeStyle(lineWidth: 1.7, lineCap: .round, dash: [5, 4])
                )

                for be in localResult.breakEvens {
                    let bx = mapX(be)
                    guard bx >= padL && bx <= canvasSize.width - padR else { continue }
                    var bePath = Path()
                    bePath.move(to: CGPoint(x: bx, y: padT))
                    bePath.addLine(to: CGPoint(x: bx, y: canvasSize.height - padB))
                    context.stroke(bePath, with: .color(localPalette.accentGold.opacity(0.85)), style: StrokeStyle(lineWidth: 1.1, dash: [2, 2]))
                    context.fill(Path(ellipseIn: CGRect(x: bx - 3.5, y: zeroY - 3.5, width: 7, height: 7)), with: .color(localPalette.accentGold))
                    context.draw(
                        Text("BE \(OptionAnalyticsEngine.safeFormatCurrency(be, decimals: 1))")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(localPalette.accentGold),
                        at: CGPoint(x: min(max(bx, 42), canvasSize.width - 42), y: 10),
                        anchor: .center
                    )
                }

                context.draw(
                    Text(OptionAnalyticsEngine.safeFormatCurrency(minX, decimals: 0))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(localPalette.inkMuted),
                    at: CGPoint(x: padL + 2, y: canvasSize.height - 9),
                    anchor: .leading
                )
                context.draw(
                    Text("Spot \(OptionAnalyticsEngine.safeFormatCurrency(localSpot, decimals: 0))")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(localPalette.inkSecondary),
                    at: CGPoint(x: min(max(spotX, 50), canvasSize.width - 50), y: canvasSize.height - 9),
                    anchor: .center
                )
                context.draw(
                    Text(OptionAnalyticsEngine.safeFormatCurrency(maxX, decimals: 0))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(localPalette.inkMuted),
                    at: CGPoint(x: canvasSize.width - padR - 2, y: canvasSize.height - 9),
                    anchor: .trailing
                )

                if let active = localScrub, pts.indices.contains(active) {
                    let pt = pts[active]
                    let cx = mapX(pt.underlyingPrice)
                    let cyExp = mapY(pt.expirationPnL)
                    let cyCur = mapY(pt.currentPnL)
                    var cross = Path()
                    cross.move(to: CGPoint(x: cx, y: padT))
                    cross.addLine(to: CGPoint(x: cx, y: canvasSize.height - padB))
                    context.stroke(cross, with: .color(localPalette.inkPrimary.opacity(0.65)), style: StrokeStyle(lineWidth: 1.1))
                    context.fill(
                        Path(ellipseIn: CGRect(x: cx - 4.5, y: cyExp - 4.5, width: 9, height: 9)),
                        with: .color(pt.expirationPnL >= 0 ? localPalette.positiveEmerald : localPalette.bullishTerracotta)
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(x: cx - 3.5, y: cyCur - 3.5, width: 7, height: 7)),
                        with: .color(localPalette.accentGold)
                    )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard localResult.points.count >= 2, size.width > 1 else { return }
                        let frac = min(max(value.location.x / size.width, 0), 1)
                        let idx = Int((frac * CGFloat(localResult.points.count - 1)).rounded())
                        if scrubIndex != idx {
                            let prevIdx = scrubIndex
                            scrubIndex = idx
                            if let prev = prevIdx,
                               localResult.points.indices.contains(prev),
                               localResult.points.indices.contains(idx) {
                                let y0 = localResult.points[prev].expirationPnL
                                let y1 = localResult.points[idx].expirationPnL
                                if (y0 < 0 && y1 >= 0) || (y0 >= 0 && y1 < 0) {
                                    HapticsManager.shared.playZeroDetent()
                                    return
                                }
                            }
                            HapticsManager.shared.playChartScrubTick()
                        }
                    }
                    .onEnded { _ in
                        scrubIndex = nil
                    }
            )
        }
    }
}

private struct DuelBase100Canvas: View {
    let leftSeries: [Double]
    let rightSeries: [Double]
    let leftColor: Color
    let rightColor: Color
    let palette: OptionPalette
    @Binding var scrubIndex: Int?

    var body: some View {
        let localLeft = leftSeries
        let localRight = rightSeries
        let localLeftColor = leftColor
        let localRightColor = rightColor
        let localPalette = palette
        let localScrub = scrubIndex

        GeometryReader { proxy in
            let size = proxy.size
            let count = min(localLeft.count, localRight.count)

            Canvas { context, canvasSize in
                guard count >= 2, canvasSize.width > 8, canvasSize.height > 12 else { return }
                let all = Array(localLeft.prefix(count)) + Array(localRight.prefix(count)) + [100.0]
                let lo = (all.min() ?? 80.0) * 0.96
                let hi = (all.max() ?? 120.0) * 1.04
                let span = max(1.0, hi - lo)
                let padY: CGFloat = 10
                let usableH = max(1, canvasSize.height - padY * 2)

                func mapX(_ idx: Int) -> CGFloat {
                    (CGFloat(idx) / CGFloat(count - 1)) * canvasSize.width
                }
                func mapY(_ val: Double) -> CGFloat {
                    padY + (1.0 - CGFloat((val - lo) / span)) * usableH
                }

                let baseY = mapY(100.0)
                var basePath = Path()
                basePath.move(to: CGPoint(x: 0, y: baseY))
                basePath.addLine(to: CGPoint(x: canvasSize.width, y: baseY))
                context.stroke(basePath, with: .color(localPalette.hairlineStrong), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

                var lPath = Path()
                var rPath = Path()
                for idx in 0..<count {
                    let lp = CGPoint(x: mapX(idx), y: mapY(localLeft[idx]))
                    let rp = CGPoint(x: mapX(idx), y: mapY(localRight[idx]))
                    if idx == 0 {
                        lPath.move(to: lp)
                        rPath.move(to: rp)
                    } else {
                        lPath.addLine(to: lp)
                        rPath.addLine(to: rp)
                    }
                }
                context.stroke(rPath, with: .color(localRightColor), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                context.stroke(lPath, with: .color(localLeftColor), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

                if let active = localScrub, active >= 0, active < count {
                    let x = mapX(active)
                    var vLine = Path()
                    vLine.move(to: CGPoint(x: x, y: 0))
                    vLine.addLine(to: CGPoint(x: x, y: canvasSize.height))
                    context.stroke(vLine, with: .color(localPalette.accentGold), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    let ly = mapY(localLeft[active])
                    let ry = mapY(localRight[active])
                    context.fill(Path(ellipseIn: CGRect(x: x - 4, y: ly - 4, width: 8, height: 8)), with: .color(localLeftColor))
                    context.fill(Path(ellipseIn: CGRect(x: x - 4, y: ry - 4, width: 8, height: 8)), with: .color(localRightColor))
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard count >= 2, size.width > 1 else { return }
                        let frac = min(max(value.location.x / size.width, 0), 1)
                        let idx = Int((frac * CGFloat(count - 1)).rounded())
                        if scrubIndex != idx {
                            scrubIndex = idx
                            HapticsManager.shared.playChartScrubTick()
                        }
                    }
                    .onEnded { _ in
                        scrubIndex = nil
                    }
            )
        }
    }
}

private struct DuelIntradayCanvas: View {
    let leftSlots: [Double]
    let rightSlots: [Double]
    let labels: [String]
    let leftColor: Color
    let rightColor: Color
    let palette: OptionPalette

    var body: some View {
        let localLeft = leftSlots
        let localRight = rightSlots
        let localLabels = labels
        let localLeftColor = leftColor
        let localRightColor = rightColor
        let localPalette = palette

        Canvas { context, size in
            let count = min(localLeft.count, localRight.count)
            guard count > 0, size.width > 20, size.height > 26 else { return }

            let lTotal = max(1e-6, localLeft.prefix(count).reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1)) })
            let rTotal = max(1e-6, localRight.prefix(count).reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1)) })
            let lShares = localLeft.prefix(count).map { max(0.0, OptionAnalyticsEngine.finite($0)) / lTotal }
            let rShares = localRight.prefix(count).map { max(0.0, OptionAnalyticsEngine.finite($0)) / rTotal }
            let maxShare = max(0.05, (lShares + rShares).max() ?? 0.20)

            let labelH: CGFloat = 18
            let barAreaH = max(10, size.height - labelH - 6)
            let groupW = size.width / CGFloat(count)
            let pairGap: CGFloat = 2
            let barW = max(3, (groupW - 6 - pairGap) * 0.5)

            for idx in 0..<count {
                let gx = CGFloat(idx) * groupW + 3
                let lh = max(2, CGFloat(lShares[idx] / maxShare) * barAreaH)
                let rh = max(2, CGFloat(rShares[idx] / maxShare) * barAreaH)

                let lRect = CGRect(x: gx, y: barAreaH - lh + 4, width: barW, height: lh)
                let rRect = CGRect(x: gx + barW + pairGap, y: barAreaH - rh + 4, width: barW, height: rh)
                context.fill(Path(roundedRect: lRect, cornerRadius: 2), with: .color(localLeftColor))
                context.fill(Path(roundedRect: rRect, cornerRadius: 2), with: .color(localRightColor))

                if idx % 3 == 0 || idx == count - 1, localLabels.indices.contains(idx) {
                    context.draw(
                        Text(localLabels[idx])
                            .font(.system(size: 9.5, design: .monospaced))
                            .foregroundStyle(localPalette.inkMuted),
                        at: CGPoint(x: CGFloat(idx) * groupW + groupW * 0.5, y: size.height - 8),
                        anchor: .center
                    )
                }
            }
        }
    }
}

// MARK: - Option Chain Market-Maker Surface Canvas (v1.04 OI Walls / Net GEX / IV Smile)

private enum OptionChainSurfaceMode: String, CaseIterable, Identifiable, Sendable {
    case oiWalls
    case netGEX
    case ivSmile

    var id: String { rawValue }
}

private struct OptionChainSurfaceCanvas: View {
    let surface: OptionChainSurfaceResult
    let spotPrice: Double
    let mode: OptionChainSurfaceMode
    let palette: OptionPalette
    let allowScrub: Bool
    @Binding var scrubIndex: Int?

    var body: some View {
        let localSurface = surface
        let localSpot = spotPrice
        let localMode = mode
        let localPalette = palette
        let localScrub = scrubIndex
        let localAllowScrub = allowScrub

        GeometryReader { proxy in
            let size = proxy.size
            let canvasView = Canvas { context, canvasSize in
                let bg = localPalette.isDark ? localPalette.terminalSurface : localPalette.card
                let fullRect = CGRect(origin: .zero, size: canvasSize)
                context.fill(Path(fullRect), with: .color(bg))

                let strikes = localSurface.strikes
                guard strikes.isEmpty == false, canvasSize.width > 24, canvasSize.height > 36 else { return }

                let padL: CGFloat = 10.0
                let padR: CGFloat = 10.0
                let padT: CGFloat = 20.0
                let padB: CGFloat = 20.0
                let plotW = max(12.0, canvasSize.width - padL - padR)
                let plotH = max(12.0, canvasSize.height - padT - padB)
                let slotW = plotW / CGFloat(strikes.count)

                if let active = localScrub, strikes.indices.contains(active) {
                    let hlX = padL + CGFloat(active) * slotW
                    let hlRect = CGRect(x: hlX, y: padT, width: slotW, height: plotH)
                    context.fill(
                        Path(hlRect),
                        with: .color(localPalette.accentGold.opacity(localPalette.isDark ? 0.14 : 0.10))
                    )
                }

                switch localMode {
                case .oiWalls:
                    Self.drawOIWalls(
                        context: &context,
                        surface: localSurface,
                        spot: localSpot,
                        canvasSize: canvasSize,
                        padL: padL,
                        padT: padT,
                        plotW: plotW,
                        plotH: plotH,
                        slotW: slotW,
                        palette: localPalette
                    )
                case .netGEX:
                    Self.drawNetGEX(
                        context: &context,
                        surface: localSurface,
                        spot: localSpot,
                        canvasSize: canvasSize,
                        padL: padL,
                        padT: padT,
                        plotW: plotW,
                        plotH: plotH,
                        slotW: slotW,
                        palette: localPalette
                    )
                case .ivSmile:
                    Self.drawIVSmile(
                        context: &context,
                        surface: localSurface,
                        spot: localSpot,
                        canvasSize: canvasSize,
                        padL: padL,
                        padT: padT,
                        plotW: plotW,
                        plotH: plotH,
                        slotW: slotW,
                        palette: localPalette
                    )
                }

                Self.drawStrikeAxis(
                    context: &context,
                    strikes: strikes,
                    canvasSize: canvasSize,
                    padL: padL,
                    plotW: plotW,
                    slotW: slotW,
                    scrubIndex: localScrub,
                    palette: localPalette
                )
            }

            if localAllowScrub {
                canvasView
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let count = localSurface.strikes.count
                                guard count > 0, size.width > 1.0 else { return }
                                let frac = min(max(value.location.x / size.width, 0.0), 0.9999)
                                let idx = min(max(Int(frac * CGFloat(count)), 0), count - 1)
                                if scrubIndex != idx {
                                    scrubIndex = idx
                                    HapticsManager.shared.playChartScrubTick()
                                }
                            }
                            .onEnded { _ in
                                scrubIndex = nil
                            }
                    )
            } else {
                canvasView
            }
        }
    }

    nonisolated private static func drawOIWalls(
        context: inout GraphicsContext,
        surface: OptionChainSurfaceResult,
        spot: Double,
        canvasSize: CGSize,
        padL: CGFloat,
        padT: CGFloat,
        plotW: CGFloat,
        plotH: CGFloat,
        slotW: CGFloat,
        palette: OptionPalette
    ) {
        let strikes = surface.strikes
        let baseY = padT + plotH
        let rightX = padL + plotW

        for frac in [0.33, 0.67] {
            let gy = padT + CGFloat(frac) * plotH
            var grid = Path()
            grid.move(to: CGPoint(x: padL, y: gy))
            grid.addLine(to: CGPoint(x: rightX, y: gy))
            context.stroke(grid, with: .color(palette.chartGridline), style: StrokeStyle(lineWidth: 0.7))
        }

        var baseline = Path()
        baseline.move(to: CGPoint(x: padL, y: baseY))
        baseline.addLine(to: CGPoint(x: rightX, y: baseY))
        context.stroke(baseline, with: .color(palette.hairlineStrong), style: StrokeStyle(lineWidth: 1.0))

        let maxOI = max(1, strikes.map { max($0.callOI, $0.putOI) }.max() ?? 1)
        let barGap: CGFloat = 2.0
        let pairMaxW = max(6.0, min(slotW * 0.72, 26.0))
        let barW = max(2.5, (pairMaxW - barGap) * 0.5)
        let usableH = max(6.0, plotH - 4.0)

        for (idx, metric) in strikes.enumerated() {
            let cx = padL + (CGFloat(idx) + 0.5) * slotW
            let callRatio = CGFloat(Double(max(0, metric.callOI)) / Double(maxOI))
            let putRatio = CGFloat(Double(max(0, metric.putOI)) / Double(maxOI))
            let callH: CGFloat = metric.callOI > 0 ? max(2.5, callRatio * usableH) : 0.0
            let putH: CGFloat = metric.putOI > 0 ? max(2.5, putRatio * usableH) : 0.0

            let isCallWall = abs(metric.strike - surface.callWallStrike) < 1e-4
            let isPutWall = abs(metric.strike - surface.putWallStrike) < 1e-4

            if callH > 0.0 {
                let cX = cx - barGap * 0.5 - barW
                let cRect = CGRect(x: cX, y: baseY - callH, width: barW, height: callH)
                let cColor = palette.bullishTerracotta.opacity(isCallWall ? 0.96 : 0.80)
                context.fill(Path(roundedRect: cRect, cornerRadius: 2.0), with: .color(cColor))
                if isCallWall && callH >= 4.0 {
                    let capRect = CGRect(x: cX, y: baseY - callH, width: barW, height: 2.2)
                    context.fill(Path(roundedRect: capRect, cornerRadius: 1.0), with: .color(palette.accentGold))
                }
            }

            if putH > 0.0 {
                let pX = cx + barGap * 0.5
                let pRect = CGRect(x: pX, y: baseY - putH, width: barW, height: putH)
                let pColor = palette.bearishCobalt.opacity(isPutWall ? 0.96 : 0.80)
                context.fill(Path(roundedRect: pRect, cornerRadius: 2.0), with: .color(pColor))
                if isPutWall && putH >= 4.0 {
                    let capRect = CGRect(x: pX, y: baseY - putH, width: barW, height: 2.2)
                    context.fill(Path(roundedRect: capRect, cornerRadius: 1.0), with: .color(palette.accentGold))
                }
            }
        }

        let spotX = interpolatedX(for: spot, strikes: strikes, padL: padL, slotW: slotW)
        var spotLine = Path()
        spotLine.move(to: CGPoint(x: spotX, y: padT))
        spotLine.addLine(to: CGPoint(x: spotX, y: baseY))
        context.stroke(
            spotLine,
            with: .color(palette.inkSecondary.opacity(0.65)),
            style: StrokeStyle(lineWidth: 1.0, dash: [3, 3])
        )

        let mpX = interpolatedX(for: surface.maxPainStrike, strikes: strikes, padL: padL, slotW: slotW)
        var mpLine = Path()
        mpLine.move(to: CGPoint(x: mpX, y: padT))
        mpLine.addLine(to: CGPoint(x: mpX, y: baseY))
        context.stroke(
            mpLine,
            with: .color(palette.accentGold),
            style: StrokeStyle(lineWidth: 1.4, dash: [4, 2.5])
        )

        let mpText = "MP \(shortStrikeTag(surface.maxPainStrike))"
        let clampedMPX = min(max(mpX, 34.0), max(34.0, canvasSize.width - 34.0))
        drawTopMarkerBadge(
            context: &context,
            text: mpText,
            centerX: clampedMPX,
            y: 10.0,
            color: palette.accentGold,
            palette: palette
        )

        if abs(mpX - spotX) >= 48.0 {
            let clampedSpotX = min(max(spotX, 24.0), max(24.0, canvasSize.width - 24.0))
            context.draw(
                Text("Spot")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.inkMuted),
                at: CGPoint(x: clampedSpotX, y: 10.0),
                anchor: .center
            )
        }
    }

    nonisolated private static func drawNetGEX(
        context: inout GraphicsContext,
        surface: OptionChainSurfaceResult,
        spot: Double,
        canvasSize: CGSize,
        padL: CGFloat,
        padT: CGFloat,
        plotW: CGFloat,
        plotH: CGFloat,
        slotW: CGFloat,
        palette: OptionPalette
    ) {
        let strikes = surface.strikes
        let rightX = padL + plotW
        let baseY = padT + plotH

        let values = strikes.map { OptionAnalyticsEngine.finite($0.netGEXMillions) }
        let maxPos = max(0.0, values.max() ?? 0.0)
        let minNeg = min(0.0, values.min() ?? 0.0)
        let totalRange = max(1e-6, maxPos - minNeg)
        let posRatio = OptionAnalyticsEngine.clamped(maxPos / totalRange, min: 0.28, max: 0.72)
        let zeroY = padT + CGFloat(posRatio) * plotH

        let upSpace = max(6.0, zeroY - padT - 3.0)
        let downSpace = max(6.0, baseY - zeroY - 3.0)
        let upScale: CGFloat = maxPos > 1e-6 ? (upSpace / CGFloat(maxPos)) : CGFloat.greatestFiniteMagnitude
        let downScale: CGFloat = abs(minNeg) > 1e-6 ? (downSpace / CGFloat(abs(minNeg))) : CGFloat.greatestFiniteMagnitude
        let rawScale = min(upScale, downScale)
        let pxPerUnit: CGFloat = (rawScale.isFinite && rawScale < 1e9) ? rawScale : 0.0

        var zeroLine = Path()
        zeroLine.move(to: CGPoint(x: padL, y: zeroY))
        zeroLine.addLine(to: CGPoint(x: rightX, y: zeroY))
        context.stroke(zeroLine, with: .color(palette.hairlineStrong), style: StrokeStyle(lineWidth: 1.1))

        let barW = max(5.0, min(slotW * 0.54, 22.0))
        for (idx, metric) in strikes.enumerated() {
            let val = OptionAnalyticsEngine.finite(metric.netGEXMillions)
            let cx = padL + (CGFloat(idx) + 0.5) * slotW
            let barX = cx - barW * 0.5
            let rawH = CGFloat(abs(val)) * pxPerUnit
            let maxAllowedH = val >= 0.0 ? upSpace : downSpace
            let clampedH = min(maxAllowedH, max(2.5, rawH))
            let barH: CGFloat = abs(val) > 1e-9 ? clampedH : 1.5

            if val >= 0.0 {
                let rect = CGRect(x: barX, y: zeroY - barH, width: barW, height: barH)
                let path = Path(roundedRect: rect, cornerRadius: 2.5)
                context.fill(path, with: .color(palette.positiveEmerald.opacity(0.88)))
                context.stroke(path, with: .color(palette.accentGold.opacity(0.45)), style: StrokeStyle(lineWidth: 0.7))
            } else {
                let rect = CGRect(x: barX, y: zeroY, width: barW, height: barH)
                let path = Path(roundedRect: rect, cornerRadius: 2.5)
                context.fill(path, with: .color(palette.bullishTerracotta.opacity(0.88)))
            }
        }

        let flipX = interpolatedX(for: surface.gammaFlipStrike, strikes: strikes, padL: padL, slotW: slotW)
        var flipLine = Path()
        flipLine.move(to: CGPoint(x: flipX, y: padT))
        flipLine.addLine(to: CGPoint(x: flipX, y: baseY))
        context.stroke(
            flipLine,
            with: .color(palette.accentGold),
            style: StrokeStyle(lineWidth: 1.4, dash: [4, 2.5])
        )

        let flipDot = CGRect(x: flipX - 3.5, y: zeroY - 3.5, width: 7.0, height: 7.0)
        context.fill(Path(ellipseIn: flipDot), with: .color(palette.accentGold))

        let clampedFlipX = min(max(flipX, 38.0), max(38.0, canvasSize.width - 38.0))
        drawTopMarkerBadge(
            context: &context,
            text: "Flip \(shortStrikeTag(surface.gammaFlipStrike))",
            centerX: clampedFlipX,
            y: 10.0,
            color: palette.accentGold,
            palette: palette
        )

        let spotX = interpolatedX(for: spot, strikes: strikes, padL: padL, slotW: slotW)
        if abs(spotX - flipX) >= 48.0 {
            var spotLine = Path()
            spotLine.move(to: CGPoint(x: spotX, y: padT))
            spotLine.addLine(to: CGPoint(x: spotX, y: baseY))
            context.stroke(
                spotLine,
                with: .color(palette.inkMuted.opacity(0.45)),
                style: StrokeStyle(lineWidth: 0.9, dash: [2.5, 3.0])
            )
        }

        context.draw(
            Text("+GEX")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.positiveEmerald),
            at: CGPoint(x: padL + 2.0, y: padT + 6.0),
            anchor: .leading
        )
        context.draw(
            Text("-GEX")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.bullishTerracotta),
            at: CGPoint(x: padL + 2.0, y: baseY - 6.0),
            anchor: .leading
        )
    }

    nonisolated private static func drawIVSmile(
        context: inout GraphicsContext,
        surface: OptionChainSurfaceResult,
        spot: Double,
        canvasSize: CGSize,
        padL: CGFloat,
        padT: CGFloat,
        plotW: CGFloat,
        plotH: CGFloat,
        slotW: CGFloat,
        palette: OptionPalette
    ) {
        let strikes = surface.strikes
        let rightX = padL + plotW
        let baseY = padT + plotH

        var allIVs: [Double] = []
        for m in strikes {
            if let c = m.callIV, c.isFinite, c > 0.0 { allIVs.append(c) }
            if let p = m.putIV, p.isFinite, p > 0.0 { allIVs.append(p) }
        }
        guard let rawLo = allIVs.min(), let rawHi = allIVs.max() else { return }

        let padIV = max(2.0, (rawHi - rawLo) * 0.16)
        let loIV = max(0.0, rawLo - padIV)
        let hiIV = rawHi + padIV
        let spanIV = max(2.0, hiIV - loIV)

        func mapY(_ iv: Double) -> CGFloat {
            let norm = CGFloat((iv - loIV) / spanIV)
            return padT + (1.0 - norm) * plotH
        }

        for frac in [0.0, 0.5, 1.0] {
            let gy = padT + CGFloat(frac) * plotH
            var grid = Path()
            grid.move(to: CGPoint(x: padL, y: gy))
            grid.addLine(to: CGPoint(x: rightX, y: gy))
            context.stroke(grid, with: .color(palette.chartGridline), style: StrokeStyle(lineWidth: 0.7))
        }

        let spotX = interpolatedX(for: spot, strikes: strikes, padL: padL, slotW: slotW)
        var spotLine = Path()
        spotLine.move(to: CGPoint(x: spotX, y: padT))
        spotLine.addLine(to: CGPoint(x: spotX, y: baseY))
        context.stroke(
            spotLine,
            with: .color(palette.inkMuted.opacity(0.6)),
            style: StrokeStyle(lineWidth: 1.0, dash: [3, 3])
        )

        let clampedSpotX = min(max(spotX, 26.0), max(26.0, canvasSize.width - 26.0))
        context.draw(
            Text("Spot")
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.inkMuted),
            at: CGPoint(x: clampedSpotX, y: 10.0),
            anchor: .center
        )

        var callPts: [CGPoint] = []
        var putPts: [CGPoint] = []
        for (idx, metric) in strikes.enumerated() {
            let cx = padL + (CGFloat(idx) + 0.5) * slotW
            if let cIV = metric.callIV, cIV.isFinite, cIV > 0.0 {
                callPts.append(CGPoint(x: cx, y: mapY(cIV)))
            }
            if let pIV = metric.putIV, pIV.isFinite, pIV > 0.0 {
                putPts.append(CGPoint(x: cx, y: mapY(pIV)))
            }
        }

        if putPts.count >= 2 {
            let putCurve = smoothCurvePath(through: putPts)
            context.stroke(
                putCurve,
                with: .color(palette.bearishCobalt),
                style: StrokeStyle(lineWidth: 2.1, lineCap: .round, lineJoin: .round)
            )
        }
        if callPts.count >= 2 {
            let callCurve = smoothCurvePath(through: callPts)
            context.stroke(
                callCurve,
                with: .color(palette.bullishTerracotta),
                style: StrokeStyle(lineWidth: 2.1, lineCap: .round, lineJoin: .round)
            )
        }

        for pt in putPts {
            let dot = CGRect(x: pt.x - 2.8, y: pt.y - 2.8, width: 5.6, height: 5.6)
            context.fill(Path(ellipseIn: dot), with: .color(palette.bearishCobalt))
        }
        for pt in callPts {
            let dot = CGRect(x: pt.x - 2.8, y: pt.y - 2.8, width: 5.6, height: 5.6)
            context.fill(Path(ellipseIn: dot), with: .color(palette.bullishTerracotta))
        }

        context.draw(
            Text("\(Int(rawHi.rounded()))%")
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.inkMuted),
            at: CGPoint(x: padL + 2.0, y: padT + 6.0),
            anchor: .leading
        )
        context.draw(
            Text("\(Int(rawLo.rounded()))%")
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(palette.inkMuted),
            at: CGPoint(x: padL + 2.0, y: baseY - 6.0),
            anchor: .leading
        )
    }

    nonisolated private static func drawStrikeAxis(
        context: inout GraphicsContext,
        strikes: [StrikeWallMetric],
        canvasSize: CGSize,
        padL: CGFloat,
        plotW: CGFloat,
        slotW: CGFloat,
        scrubIndex: Int?,
        palette: OptionPalette
    ) {
        let count = strikes.count
        guard count > 0 else { return }
        let labelStep = max(1, Int((CGFloat(count) * 44.0 / max(1.0, plotW)).rounded(.up)))
        let labelY = canvasSize.height - 9.0

        for idx in 0..<count {
            let isEdge = (idx == 0 || idx == count - 1)
            let isScrubbed = (scrubIndex == idx)
            if isEdge || isScrubbed || (idx % labelStep == 0) {
                let cx = padL + (CGFloat(idx) + 0.5) * slotW
                let clampedX = min(max(cx, 20.0), max(20.0, canvasSize.width - 20.0))
                let textColor = isScrubbed ? palette.accentGold : palette.inkMuted
                context.draw(
                    Text(shortStrikeTag(strikes[idx].strike))
                        .font(.system(size: 9.0, weight: isScrubbed ? .bold : .medium, design: .monospaced))
                        .foregroundStyle(textColor),
                    at: CGPoint(x: clampedX, y: labelY),
                    anchor: .center
                )
            }
        }
    }

    nonisolated private static func drawTopMarkerBadge(
        context: inout GraphicsContext,
        text: String,
        centerX: CGFloat,
        y: CGFloat,
        color: Color,
        palette: OptionPalette
    ) {
        let approxW = max(46.0, CGFloat(text.count) * 5.6 + 10.0)
        let badgeH: CGFloat = 14.0
        let rect = CGRect(x: centerX - approxW * 0.5, y: y - badgeH * 0.5, width: approxW, height: badgeH)
        let path = Path(roundedRect: rect, cornerRadius: 3.5)
        context.fill(path, with: .color(color.opacity(palette.isDark ? 0.22 : 0.16)))
        context.stroke(path, with: .color(color.opacity(0.78)), style: StrokeStyle(lineWidth: 0.8))
        context.draw(
            Text(text)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.isDark ? color : palette.accentGoldSoft),
            at: CGPoint(x: centerX, y: y),
            anchor: .center
        )
    }

    nonisolated private static func interpolatedX(
        for targetStrike: Double,
        strikes: [StrikeWallMetric],
        padL: CGFloat,
        slotW: CGFloat
    ) -> CGFloat {
        let count = strikes.count
        guard count > 0 else { return padL }
        if count == 1 {
            return padL + slotW * 0.5
        }
        let firstK = strikes[0].strike
        let lastK = strikes[count - 1].strike
        let safeTarget = OptionAnalyticsEngine.finite(targetStrike, fallback: firstK)
        if safeTarget <= firstK {
            return padL + slotW * 0.5
        }
        if safeTarget >= lastK {
            return padL + (CGFloat(count - 1) + 0.5) * slotW
        }
        for idx in 0..<(count - 1) {
            let k0 = strikes[idx].strike
            let k1 = strikes[idx + 1].strike
            if safeTarget >= k0 && safeTarget <= k1 {
                let denom = max(1e-6, k1 - k0)
                let frac = (safeTarget - k0) / denom
                return padL + (CGFloat(idx) + 0.5 + CGFloat(frac)) * slotW
            }
        }
        return padL + slotW * 0.5
    }

    nonisolated private static func smoothCurvePath(through points: [CGPoint]) -> Path {
        var path = Path()
        guard points.isEmpty == false else { return path }
        path.move(to: points[0])
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for idx in 1..<(points.count - 1) {
            let cur = points[idx]
            let nxt = points[idx + 1]
            let midX = (cur.x + nxt.x) * 0.5
            let midY = (cur.y + nxt.y) * 0.5
            path.addQuadCurve(to: CGPoint(x: midX, y: midY), control: cur)
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }

    nonisolated private static func shortStrikeTag(_ strike: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(strike)
        let isWhole = abs(safe.truncatingRemainder(dividingBy: 1.0)) < 1e-4
        return isWhole ? String(format: "$%.0f", safe) : String(format: "$%.1f", safe)
    }
}

