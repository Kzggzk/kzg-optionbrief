import SwiftUI

// MARK: - OptionsFlowView

@MainActor
public struct OptionsFlowView: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.optionPaletteOverride) private var injectedPalette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var compactLeaderboardTab: CompactLeaderboardTab = .split

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        injectedPalette ?? OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage { viewModel.language }
    private var isChinese: Bool { lang == .zhHans }
    private var isRegularWidth: Bool { horizontalSizeClass == .regular }
    private var horizontalMargin: CGFloat { isRegularWidth ? OptionTheme.horizontalPadding : OptionTheme.compactHorizontalPadding }

    private var snappyAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
    }

    private var editorialAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.editorialSpring
    }

    // Calibrated high-contrast accents for dark obsidian terminal inlays (both Light & Dark UI themes)
    private let terminalChampagneGold = Color(hex: 0xD8A84E)
    private let terminalBullTerracotta = Color(hex: 0xE06B47)
    private let terminalBearCobalt = Color(hex: 0x5B8FC4)
    private let terminalHairline = Color(hex: 0xF4F0E8, alpha: 0.11)
    private let terminalTileFill = Color(hex: 0x171E2B)

    private var snapshot: OptionUniverseSnapshot { viewModel.snapshot }
    private var allEntries: [OptionFlowEntry] { snapshot.flowEntries }
    private var filteredEntries: [OptionFlowEntry] { viewModel.filteredFlowEntries }
    private var rotation: RotationAnalyticsResult { viewModel.rotationAnalytics }

    private var bullishEntries: [OptionFlowEntry] {
        filteredEntries
            .filter { $0.isBullish }
            .sorted { lhs, rhs in
                if lhs.premiumMillions != rhs.premiumMillions {
                    return lhs.premiumMillions > rhs.premiumMillions
                }
                return lhs.hits > rhs.hits
            }
    }

    private var bearishEntries: [OptionFlowEntry] {
        filteredEntries
            .filter { $0.isBullish == false }
            .sorted { lhs, rhs in
                if lhs.premiumMillions != rhs.premiumMillions {
                    return lhs.premiumMillions > rhs.premiumMillions
                }
                return lhs.hits > rhs.hits
            }
    }

    private var premiumAnchorEntry: OptionFlowEntry? {
        (filteredEntries.isEmpty ? allEntries : filteredEntries)
            .max { OptionAnalyticsEngine.finite($0.premiumMillions) < OptionAnalyticsEngine.finite($1.premiumMillions) }
    }

    private var activityLeaderEntry: OptionFlowEntry? {
        (filteredEntries.isEmpty ? allEntries : filteredEntries)
            .max { $0.hits < $1.hits }
    }

    private var topStructureSummary: (label: String, count: Int) {
        let source = filteredEntries.isEmpty ? allEntries : filteredEntries
        var counts: [FlowOrderType: Int] = [:]
        for entry in source {
            counts[entry.orderType, default: 0] += 1
        }
        let best = counts.max { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value < rhs.value }
            return lhs.key.rawValue > rhs.key.rawValue
        }
        if let best {
            let label = isChinese ? best.key.titleZH : best.key.titleEN
            return (label, best.value)
        }
        return (isChinese ? "扫单" : "Sweep", 0)
    }

    private var peakMinuteLabel: String {
        snapshot.intradayBuckets
            .max { OptionAnalyticsEngine.finite($0.volumeTenK) < OptionAnalyticsEngine.finite($1.volumeTenK) }?
            .slot
            ?? allEntries.first?.time
            ?? "09:30"
    }

    private var matrixTickers: [FlowMatrixTicker] {
        var seen: Set<String> = []
        var items: [FlowMatrixTicker] = []
        items.reserveCapacity(16)

        for entry in allEntries {
            let sym = entry.symbol.uppercased()
            if seen.contains(sym) { continue }
            seen.insert(sym)
            items.append(
                FlowMatrixTicker(
                    symbol: sym,
                    peakMinute: entry.time,
                    isBullish: entry.isBullish,
                    premiumMillions: entry.premiumMillions,
                    hits: entry.hits
                )
            )
            if items.count == 16 { break }
        }

        if items.count < 16 {
            for row in snapshot.allRankedRows {
                let sym = row.symbol.uppercased()
                if seen.contains(sym) { continue }
                seen.insert(sym)
                items.append(
                    FlowMatrixTicker(
                        symbol: sym,
                        peakMinute: row.peakSlotLabel,
                        isBullish: row.cpRatio >= 1.25,
                        premiumMillions: row.premiumMillions,
                        hits: max(1, row.avgLotSize)
                    )
                )
                if items.count == 16 { break }
            }
        }
        return items
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 16) {
                darkInkFlowHeroBanner
                flowIntelligenceStripCard
                signalFilterControlPanel
                focusedSymbolAndConsoleSection
                structureMapCard
                optionsFlowTapeCard
                bullBearLeaderboardsSection
            }
            .padding(.horizontal, horizontalMargin)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(palette.canvas)
        .refreshable {
            await viewModel.refreshLiveData()
        }
    }

    // MARK: - 1. Dark-Ink Flow Hero Banner

    private var darkInkFlowHeroBanner: some View {
        let bullCount = bullishEntries.count
        let bearCount = bearishEntries.count
        let sessionCount = max(1, snapshot.crossDayHistory.count)

        return VStack(alignment: .leading, spacing: 14) {
            if isRegularWidth {
                HStack(alignment: .center, spacing: 16) {
                    heroTitleColumn
                    Spacer(minLength: 8)
                    heroSummaryTiles(
                        bullCount: bullCount,
                        bearCount: bearCount,
                        sessionCount: sessionCount
                    )
                }
            } else {
                heroTitleColumn
                heroSummaryTiles(
                    bullCount: bullCount,
                    bearCount: bearCount,
                    sessionCount: sessionCount
                )
            }
        }
        .editorialCard(accent: .gold, padding: 16, isInvertedHero: true)
    }

    private var heroTitleColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.t("最新交易日", "LATEST TRADING DAY", lang))
                .font(OptionTypography.eyebrow)
                .tracking(isChinese ? 0.3 : 0.9)
                .foregroundStyle(terminalChampagneGold)

            Text(L10n.t("期权资金流", "Options Flow", lang))
                .font(isRegularWidth ? OptionTypography.sessionHeadline : OptionTypography.sessionHeadlineCompact)
                .foregroundStyle(palette.heroInkText)

            Text(
                L10n.t(
                    "聚焦最新交易日的方向偏向、权利金集中、活跃结构和高频标的。",
                    "Focus on directional bias, premium concentration, active structures, and high-frequency prints.",
                    lang
                )
            )
            .font(OptionTypography.caption)
            .foregroundStyle(palette.heroInkMuted)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func heroSummaryTiles(
        bullCount: Int,
        bearCount: Int,
        sessionCount: Int
    ) -> some View {
        let columns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        return LazyVGrid(columns: columns, spacing: 8) {
            // Current Date & Total Premium Notional
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("当日概览", "SESSION", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.heroInkMuted)
                    .lineLimit(1)

                Text(snapshot.dateISO)
                    .font(.system(size: isRegularWidth ? 15 : 13, weight: .bold, design: .monospaced))
                    .optionTabularDigits()
                    .foregroundStyle(palette.heroInkText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions))
                    .font(OptionTypography.monoTableBold)
                    .optionTabularDigits()
                    .foregroundStyle(terminalChampagneGold)
                    .lineLimit(1)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(terminalTileFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(terminalHairline, lineWidth: 1)
            )

            // Active Flow Count (28条 / Bull vs Bear)
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("期权资金流", "ACTIVE FLOW", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(terminalChampagneGold)
                    .lineLimit(1)

                Text(isChinese ? "\(filteredEntries.count)条" : "\(filteredEntries.count) prints")
                    .font(.system(size: isRegularWidth ? 16 : 14, weight: .bold, design: .monospaced))
                    .optionTabularDigits()
                    .foregroundStyle(palette.heroInkText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text("\(bullCount) Bull / \(bearCount) Bear")
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.heroInkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(terminalChampagneGold.opacity(0.11))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(terminalChampagneGold.opacity(0.65), lineWidth: 1.1)
            )

            // 576D History Jump Pill
            Button {
                viewModel.selectLens(.crossDay)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text(L10n.t("历史趋势", "HISTORY", lang))
                            .font(OptionTypography.micro)
                            .foregroundStyle(palette.heroInkMuted)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(terminalChampagneGold)
                    }

                    Text(isChinese ? "\(sessionCount)日" : "\(sessionCount)D")
                        .font(.system(size: isRegularWidth ? 16 : 14, weight: .bold, design: .monospaced))
                        .optionTabularDigits()
                        .foregroundStyle(palette.heroInkText)
                        .lineLimit(1)

                    Text(
                        isChinese
                            ? "\(rotation.warmCount)升温·\(rotation.coolCount)降温"
                            : "\(rotation.warmCount)W · \(rotation.coolCount)C"
                    )
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.heroInkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(terminalTileFill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(terminalHairline, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("flow_history_jump_btn")
        }
    }

    // MARK: - 1b. v1.02 Flow Intelligence Strip & 1-Tap Smart Preset Filter Bar

    private var flowIntelligenceStripCard: some View {
        let intelligence = OptionAnalyticsEngine.flowIntelligenceSummary(entries: viewModel.filteredFlowEntries)
        let isNetBullish = intelligence.netBullBearMillions >= 0.0
        let netDeltaColor = isNetBullish ? palette.bullishTerracotta : palette.bearishCobalt
        let isBlockPresetActive = viewModel.flowFilter.minPremiumMillions >= 5.0
        let isSweepPresetActive = viewModel.flowFilter.selectedOrderType == .sweep
        let isZeroDTEPresetActive = viewModel.flowFilter.selectedExpiry == .dte0
        let isLeapPresetActive = viewModel.flowFilter.selectedExpiry == .leap

        let metricCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegularWidth ? 4 : 2)
        let presetCols = Array(repeating: GridItem(.flexible(), spacing: 7), count: isRegularWidth ? 4 : 2)

        return VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("资金流智能引擎", "FLOW INTELLIGENCE", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.2 : 0.7)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)

                    Text(L10n.t("异动扫单与机构大单集群", "Flow Intelligence", lang))
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.88)
                }

                Spacer(minLength: 4)

                if viewModel.flowFilter.isActive {
                    Button {
                        withAnimation(editorialAnimation) {
                            viewModel.resetFlowFilters()
                        }
                    } label: {
                        EditorialBadge(
                            L10n.CommonText.reset(lang),
                            tone: .gold,
                            systemImage: "arrow.counterclockwise"
                        )
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("flow_intelligence_reset_btn")
                } else {
                    EditorialBadge(
                        "\(filteredEntries.count)/\(allEntries.count)",
                        tone: .neutral,
                        isMonospaced: true
                    )
                    .fixedSize(horizontal: true, vertical: false)
                }
            }

            // 4 Live Institutional Metrics (recalculated live on every filter mutation)
            LazyVGrid(columns: metricCols, spacing: 8) {
                intelligenceMetricTile(
                    eyebrow: L10n.t("筛选总权利金", "TOTAL NOTIONAL", lang),
                    value: OptionAnalyticsEngine.safeFormatPremium(millions: intelligence.totalNotionalMillions),
                    subtitle: isChinese
                        ? "\(filteredEntries.count) 条 · \(intelligence.institutionalBlockCount) 笔大单"
                        : "\(filteredEntries.count) prints · \(intelligence.institutionalBlockCount) blocks",
                    valueColor: palette.inkPrimary,
                    railColor: palette.accentGold
                )

                intelligenceMetricTile(
                    eyebrow: L10n.t("多空净差额", "NET BULL-BEAR Δ", lang),
                    value: formatSignedPremium(millions: intelligence.netBullBearMillions),
                    subtitle: isNetBullish
                        ? L10n.t("看涨资金净流入", "Call-side net lead", lang)
                        : L10n.t("看跌对冲净流入", "Put-side net lead", lang),
                    valueColor: netDeltaColor,
                    railColor: netDeltaColor
                )

                intelligenceMetricTile(
                    eyebrow: L10n.t("扫单占比", "SWEEP SHARE", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(intelligence.sweepSharePct, decimals: 1, showPlus: false),
                    subtitle: isChinese
                        ? "\(intelligence.aggressiveSweepCount) 笔激进扫单"
                        : "\(intelligence.aggressiveSweepCount) aggressive sweeps",
                    valueColor: palette.inkPrimary,
                    railColor: palette.bullishTerracotta
                )

                intelligenceMetricTile(
                    eyebrow: L10n.t("单笔均额", "AVG TICKET", lang),
                    value: OptionAnalyticsEngine.safeFormatPremium(millions: intelligence.averageTicketMillions),
                    subtitle: "0DTE \(intelligence.zeroDTEScalpCount) · LEAP \(intelligence.leapPositioningCount)",
                    valueColor: palette.inkPrimary,
                    railColor: palette.bearishCobalt
                )
            }

            HairlineDivider(isGold: true)

            // 1-Tap Smart Preset Filter Bar
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("一键智能预设筛选", "1-TAP SMART PRESETS", lang))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.6)
                    .foregroundStyle(palette.inkMuted)

                LazyVGrid(columns: presetCols, spacing: 7) {
                    smartPresetPill(
                        title: L10n.t("机构大单 ≥$5M", "Blocks $5M+", lang),
                        iconName: "building.columns.fill",
                        count: intelligence.institutionalBlockCount,
                        isSelected: isBlockPresetActive,
                        accentColor: palette.accentGold,
                        identifier: "flow_preset_block"
                    ) {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(snappyAnimation) {
                            viewModel.flowFilter.minPremiumMillions = isBlockPresetActive ? 0.0 : 5.0
                        }
                    }

                    smartPresetPill(
                        title: L10n.t("扫单异动", "Sweeps", lang),
                        iconName: "bolt.fill",
                        count: intelligence.aggressiveSweepCount,
                        isSelected: isSweepPresetActive,
                        accentColor: palette.bullishTerracotta,
                        identifier: "flow_preset_sweep"
                    ) {
                        withAnimation(snappyAnimation) {
                            viewModel.toggleFlowOrderType(.sweep)
                        }
                    }

                    smartPresetPill(
                        title: L10n.t("0DTE 末日", "0DTE Scalp", lang),
                        iconName: "flame.fill",
                        count: intelligence.zeroDTEScalpCount,
                        isSelected: isZeroDTEPresetActive,
                        accentColor: palette.bullishTerracotta,
                        identifier: "flow_preset_0dte"
                    ) {
                        withAnimation(snappyAnimation) {
                            viewModel.toggleFlowExpiry(.dte0)
                        }
                    }

                    smartPresetPill(
                        title: L10n.t("LEAP 远期", "LEAP Flow", lang),
                        iconName: "calendar.badge.clock",
                        count: intelligence.leapPositioningCount,
                        isSelected: isLeapPresetActive,
                        accentColor: palette.bearishCobalt,
                        identifier: "flow_preset_leap"
                    ) {
                        withAnimation(snappyAnimation) {
                            viewModel.toggleFlowExpiry(.leap)
                        }
                    }
                }
            }
        }
        .editorialCard(accent: .gold, padding: isRegularWidth ? 16 : 13)
    }

    private func intelligenceMetricTile(
        eyebrow: String,
        value: String,
        subtitle: String,
        valueColor: Color,
        railColor: Color
    ) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(railColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 3) {
                Text(eyebrow)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(value)
                    .font(OptionTypography.kpiCompact)
                    .optionTabularDigits()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)

                Text(subtitle)
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private func smartPresetPill(
        title: String,
        iconName: String,
        count: Int,
        isSelected: Bool,
        accentColor: Color,
        identifier: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isSelected ? palette.accentGold : accentColor)

                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                    .foregroundStyle(isSelected ? palette.heroInkText : palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 2)

                Text("\(count)")
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(isSelected ? palette.accentGold : palette.inkSecondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(isSelected ? palette.accentGold.opacity(0.18) : palette.surfaceSubtle)
                    )
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(1)
            }
            .padding(.horizontal, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? palette.heroInkSurface : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: isSelected ? 1.25 : 1.0)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func formatSignedPremium(millions: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(millions)
        if safe > 1e-6 {
            return "+\(OptionAnalyticsEngine.safeFormatPremium(millions: safe))"
        }
        return OptionAnalyticsEngine.safeFormatPremium(millions: safe)
    }

    // MARK: - 2. Signal Filter Control Panel & 16-Ticker Dark Matrix

    private var signalFilterControlPanel: some View {
        let bullPct = OptionAnalyticsEngine.safeInt(viewModel.filteredFlowBullishSharePct)
        let anchor = premiumAnchorEntry
        let structure = topStructureSummary
        let leader = activityLeaderEntry

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("筛选面板", "FILTER PANEL", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.2 : 0.7)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)

                    Text(L10n.t("信号筛选", "Signal Filter", lang))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)

                    Text(
                        L10n.t(
                            "按方向、权利金、结构和活跃度整理 \(allEntries.count) 条当日信号。",
                            "Organizes \(allEntries.count) same-day signals by bias, premium, structure, and activity.",
                            lang
                        )
                    )
                    .font(OptionTypography.caption)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkSecondary)
                }

                Spacer(minLength: 4)

                if viewModel.flowFilter.includeSymbols.isEmpty == false {
                    Button {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(snappyAnimation) {
                            viewModel.flowFilter.includeSymbols.removeAll()
                        }
                    } label: {
                        EditorialBadge(
                            L10n.t("清除矩阵筛选", "Clear Ticker", lang),
                            tone: .gold,
                            systemImage: "xmark"
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // 4 KPI Cells
            let kpiCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegularWidth ? 4 : 2)
            LazyVGrid(columns: kpiCols, spacing: 8) {
                signalKPICell(
                    eyebrow: L10n.t("方向", "BIAS", lang),
                    value: "\(bullPct)% Bull",
                    subtitle: isChinese
                        ? "\(bullishEntries.count) 看涨 / \(bearishEntries.count) 看跌"
                        : "\(bullishEntries.count) bull / \(bearishEntries.count) bear",
                    railColor: bullPct >= 50 ? palette.bullishTerracotta : palette.bearishCobalt,
                    action: nil
                )

                signalKPICell(
                    eyebrow: L10n.t("权利金锚", "PREMIUM ANCHOR", lang),
                    value: anchor?.symbol ?? "QQQ",
                    subtitle: OptionAnalyticsEngine.safeFormatPremium(millions: anchor?.premiumMillions ?? 3700.0),
                    railColor: palette.accentGold,
                    action: {
                        if let sym = anchor?.symbol {
                            viewModel.focusSymbol(sym, openSheet: false)
                        }
                    }
                )

                signalKPICell(
                    eyebrow: L10n.t("结构", "STRUCTURE MIX", lang),
                    value: "\(structure.label) \(structure.count)",
                    subtitle: isChinese ? "\(filteredEntries.count) 条逐笔" : "\(filteredEntries.count) prints",
                    railColor: palette.bearishCobalt,
                    action: nil
                )

                signalKPICell(
                    eyebrow: L10n.t("活跃度", "ACTIVITY LEADER", lang),
                    value: leader?.symbol ?? "RIOT",
                    subtitle: "\(leader?.hits ?? 31) hits",
                    railColor: palette.bullishTerracotta,
                    action: {
                        if let sym = leader?.symbol {
                            viewModel.focusSymbol(sym, openSheet: false)
                        }
                    }
                )
            }

            // 16-Ticker Dark Signal Matrix
            darkSignalTickerMatrix

            // Footer Telemetry Strip
            HStack(spacing: 12) {
                telemetryFootnoteItem(
                    label: L10n.t("量价同升", "VOLUME + PREMIUM", lang),
                    value: "\(rotation.bothWarming.count)",
                    tint: palette.bullishTerracotta
                )
                HairlineDivider(axis: .vertical)
                    .frame(height: 16)
                telemetryFootnoteItem(
                    label: L10n.t("同步降温", "COOLING", lang),
                    value: "\(rotation.bothCooling.count)",
                    tint: palette.bearishCobalt
                )
                Spacer(minLength: 4)
                telemetryFootnoteItem(
                    label: L10n.t("峰值分钟", "PEAK MINUTE", lang),
                    value: peakMinuteLabel,
                    tint: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                )
            }
        }
        .editorialCard(accent: .gold, padding: isRegularWidth ? 16 : 14)
    }

    private func signalKPICell(
        eyebrow: String,
        value: String,
        subtitle: String,
        railColor: Color,
        action: (@MainActor () -> Void)?
    ) -> some View {
        let content = HStack(spacing: 0) {
            Rectangle()
                .fill(railColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 4) {
                Text(eyebrow)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)

                Text(value)
                    .font(OptionTypography.kpiCompact)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(subtitle)
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )

        return Group {
            if let action {
                Button(action: action) {
                    content
                }
                .buttonStyle(.plain)
            } else {
                content
            }
        }
    }

    private var darkSignalTickerMatrix: some View {
        let tickers = matrixTickers
        let topRow = Array(tickers.prefix(8))
        let bottomRow = Array(tickers.dropFirst(8).prefix(8))

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("16 标的暗色信号矩阵", "16-TICKER SIGNAL MATRIX", lang))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.7)
                    .foregroundStyle(palette.terminalMuted)

                Spacer()

                Text(L10n.t("点按聚焦并筛选资金流", "Tap ticker to focus & filter", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.terminalMuted)
            }

            if isRegularWidth {
                let gridCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)
                LazyVGrid(columns: gridCols, spacing: 8) {
                    ForEach(tickers) { item in
                        darkMatrixTickerTile(item: item, fixedWidth: nil)
                    }
                }
            } else {
                // 2-row horizontally scrollable 4-column matrix on compact iPhone
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 7) {
                            ForEach(topRow) { item in
                                darkMatrixTickerTile(item: item, fixedWidth: 82)
                            }
                        }
                        if bottomRow.isEmpty == false {
                            HStack(spacing: 7) {
                                ForEach(bottomRow) { item in
                                    darkMatrixTickerTile(item: item, fixedWidth: 82)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.terminalSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(terminalHairline, lineWidth: 1)
        )
    }

    private func darkMatrixTickerTile(
        item: FlowMatrixTicker,
        fixedWidth: CGFloat?
    ) -> some View {
        let isIncluded = viewModel.flowFilter.includeSymbols.contains(item.symbol)
        let isFocused = viewModel.focusedSymbol.uppercased() == item.symbol
        let polarityColor = item.isBullish ? terminalBullTerracotta : terminalBearCobalt
        let isHighlighted = isIncluded || isFocused

        return Button {
            withAnimation(snappyAnimation) {
                viewModel.focusSymbol(item.symbol, openSheet: false)
                viewModel.toggleIncludeFlowSymbol(item.symbol)
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(polarityColor)
                        .frame(width: 6, height: 6)
                    Text(item.symbol)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.terminalInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Spacer(minLength: 2)
                }

                HStack(spacing: 4) {
                    Text(item.peakMinute)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .optionTabularDigits()
                        .foregroundStyle(isHighlighted ? terminalChampagneGold : palette.terminalMuted)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }

                // Bottom Bull/Bear Accent Bar
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(polarityColor.opacity(isHighlighted ? 1.0 : 0.72))
                    .frame(maxWidth: .infinity)
                    .frame(height: 2.5)
            }
            .padding(.horizontal, 8)
            .padding(.top, 7)
            .padding(.bottom, 6)
            .frame(maxWidth: fixedWidth == nil ? CGFloat.infinity : nil)
            .frame(width: fixedWidth)
            .frame(minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isIncluded ? terminalChampagneGold.opacity(0.14) : terminalTileFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        isIncluded ? terminalChampagneGold : (isFocused ? terminalChampagneGold.opacity(0.55) : terminalHairline),
                        lineWidth: isIncluded ? 1.35 : 0.9
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("flow_matrix_\(item.symbol)")
    }

    private func telemetryFootnoteItem(label: String, value: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .optionTabularDigits()
                .foregroundStyle(tint)
                .lineLimit(1)
        }
    }

    // MARK: - 3 & 4. Focused Symbol Flow Overview Card + Interactive Filters & Alerts Console

    private var focusedSymbolAndConsoleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            focusedSymbolFlowOverviewCard
            interactiveFiltersAndAlertsConsole
        }
    }

    private var focusedSymbolFlowOverviewCard: some View {
        let symbol = viewModel.focusedSymbol.uppercased()
        let focusedRow = snapshot.row(for: symbol)
        let focusedFlows = allEntries.filter { $0.symbol.uppercased() == symbol }
        let bullSource = focusedFlows.isEmpty ? bullishEntries : focusedFlows.filter { $0.isBullish }
        let bearSource = focusedFlows.isEmpty ? bearishEntries : focusedFlows.filter { $0.isBullish == false }
        let bullPremM = bullSource.reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1.premiumMillions)) }
        let bearPremM = bearSource.reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1.premiumMillions)) }
        let anchor = premiumAnchorEntry
        let isSymbolBullish = (focusedRow?.cpRatio ?? 1.3) >= 1.2

        let uniqueTags = Set((focusedFlows.isEmpty ? filteredEntries : focusedFlows).map(\.orderType))
        let tagSummary = uniqueTags
            .prefix(3)
            .map { isChinese ? $0.titleZH : $0.titleEN }
            .joined(separator: "/")

        return VStack(alignment: .leading, spacing: 14) {
            // Large Serif Symbol Hero + Quick Sheet Launchers
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(L10n.t("资金流概览", "FLOW OVERVIEW", lang))
                            .font(OptionTypography.eyebrow)
                            .tracking(isChinese ? 0.2 : 0.8)
                            .foregroundStyle(palette.inkMuted)

                        if let lane = focusedRow?.lane {
                            EditorialBadge(isChinese ? lane.titleZH : lane.titleEN, tone: .neutral)
                        }
                    }

                    Text(symbol)
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Text(
                        focusedFlows.isEmpty
                            ? L10n.t(
                                "汇总当日最强信号的方向、结构、权利金与活跃度。",
                                "Summarizes the session's strongest signals by direction, structure, premium, and activity.",
                                lang
                            )
                            : L10n.t(
                                "\(symbol) 当日命中 \(focusedFlows.count) 条大单 · 主导合约 \(focusedRow?.topContract ?? focusedFlows.first?.contractTicker ?? symbol)",
                                "\(symbol) recorded \(focusedFlows.count) institutional prints · top contract \(focusedRow?.topContract ?? focusedFlows.first?.contractTicker ?? symbol)",
                                lang
                            )
                    )
                    .font(OptionTypography.caption)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 6)

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        viewModel.openSymbolFocus(symbol)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "scope")
                                .font(.system(size: 11, weight: .semibold))
                            Text(L10n.t("标的聚焦", "Focus", lang))
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(palette.accentGoldInk)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(palette.accentGold)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("flow_focus_sheet_btn")

                    Button {
                        viewModel.openPayoffLab(for: symbol)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.system(size: 11, weight: .semibold))
                            Text(L10n.t("盈亏实验", "Payoff Lab", lang))
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(palette.surfaceElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("flow_payoff_lab_btn")
                }
            }

            // 4 Metric Boxes
            let boxCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 2)
            LazyVGrid(columns: boxCols, spacing: 8) {
                overviewMetricBox(
                    title: L10n.t("看涨资金流", "Bullish Flow", lang),
                    primaryValue: "\(bullSource.count)",
                    secondaryValue: bullSource.isEmpty
                        ? "—"
                        : OptionAnalyticsEngine.safeFormatPremium(millions: bullPremM),
                    railColor: palette.bullishTerracotta
                )

                overviewMetricBox(
                    title: L10n.t("看跌资金流", "Bearish Flow", lang),
                    primaryValue: "\(bearSource.count)",
                    secondaryValue: bearSource.isEmpty
                        ? "—"
                        : OptionAnalyticsEngine.safeFormatPremium(millions: bearPremM),
                    railColor: palette.bearishCobalt
                )

                overviewMetricBox(
                    title: L10n.t("策略标签", "Strategy Tags", lang),
                    primaryValue: "\(focusedFlows.isEmpty ? filteredEntries.count : focusedFlows.count)",
                    secondaryValue: tagSummary.isEmpty ? "sweep/spread" : tagSummary,
                    railColor: palette.inkMuted
                )

                overviewMetricBox(
                    title: L10n.t("权利金锚", "Premium Anchor", lang),
                    primaryValue: anchor?.symbol ?? "QQQ",
                    secondaryValue: OptionAnalyticsEngine.safeFormatPremium(millions: anchor?.premiumMillions ?? 3700.0),
                    railColor: palette.accentGold
                )
            }

            // 4-Step Reading Rubric (1. Bias, 2. Shape, 3. Density, 4. Trigger)
            VStack(spacing: 0) {
                readingRubricRow(
                    step: "1",
                    title: L10n.t("方向", "Bias", lang),
                    detail: L10n.t("买卖压力与 Call / Put 侧偏向", "Buy/sell pressure and Call / Put side", lang)
                )
                HairlineDivider()
                readingRubricRow(
                    step: "2",
                    title: L10n.t("结构", "Shape", lang),
                    detail: L10n.t("单腿、价差、跨式与日历组合", "Single leg, spread, straddle, and calendar", lang)
                )
                HairlineDivider()
                readingRubricRow(
                    step: "3",
                    title: L10n.t("密度", "Density", lang),
                    detail: L10n.t("权利金规模、命中频次与扫单类型", "Premium notional, frequency, and sweep type", lang)
                )
                HairlineDivider()
                readingRubricRow(
                    step: "4",
                    title: L10n.t("触发", "Trigger", lang),
                    detail: L10n.t("异动排序与标的深度聚焦页", "Anomaly ranking and symbol detail sheet", lang)
                )
            }
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.6 : 0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 1)
            )
        }
        .editorialCard(accent: isSymbolBullish ? .terracotta : .cobalt, padding: isRegularWidth ? 16 : 14)
    }

    private func overviewMetricBox(
        title: String,
        primaryValue: String,
        secondaryValue: String,
        railColor: Color
    ) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(railColor)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)

                Text(primaryValue)
                    .font(OptionTypography.kpiFigure)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(secondaryValue)
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private func readingRubricRow(step: String, title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(step)
                .font(OptionTypography.monoTableBold)
                .optionTabularDigits()
                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                .frame(width: 18, alignment: .leading)

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.inkPrimary)
                .frame(width: isChinese ? 46 : 64, alignment: .leading)

            Text(detail)
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 8)
    }

    // MARK: - 4. Interactive Filters & Alerts Console

    private var interactiveFiltersAndAlertsConsole: some View {
        let queryTicker = sanitizedTypedTicker(viewModel.flowFilter.searchQuery)
        let triggeredCount = viewModel.triggeredAlertRules.count

        return VStack(alignment: .leading, spacing: 13) {
            // Console Header + Anomaly Alert Launcher + Reset
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("过滤器与提醒", "FILTERS AND ALERTS", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.2 : 0.7)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)

                    Text(
                        L10n.t(
                            "噪声过滤与本地异动规则",
                            "Noise gate, expiry window & alert triggers",
                            lang
                        )
                    )
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                }

                Spacer(minLength: 4)

                Button {
                    viewModel.openAlerts()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: triggeredCount > 0 ? "bell.badge.fill" : "bell")
                            .font(.system(size: 12, weight: .semibold))
                        Text(L10n.t("异动提醒", "Anomaly Alert", lang))
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                        if triggeredCount > 0 {
                            Text("\(triggeredCount)")
                                .font(OptionTypography.monoMicro)
                                .optionTabularDigits()
                                .foregroundStyle(palette.accentGoldInk)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    Capsule()
                                        .fill(palette.bullishTerracotta)
                                )
                        }
                    }
                    .foregroundStyle(palette.inkPrimary)
                    .padding(.horizontal, 10)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(triggeredCount > 0 ? palette.bullishTerracotta : palette.hairlineStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("flow_alerts_btn")
            }

            // Minimum Notional Noise-Gate Pills (All / $100k / $500k / $1M / $5M)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.FlowText.minPremium(lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        minNotionalPill(title: L10n.t("全部", "All", lang), millions: 0.0, identifier: "flow_min_prem_all")
                        minNotionalPill(title: "$100k", millions: 0.1, identifier: "flow_min_prem_100k")
                        minNotionalPill(title: "$500k", millions: 0.5, identifier: "flow_min_prem_500k")
                        minNotionalPill(title: "$1M", millions: 1.0, identifier: "flow_min_prem_1m")
                        minNotionalPill(title: "$5M", millions: 5.0, identifier: "flow_min_prem_5m")
                    }
                }
            }

            // Expiration Pills (All / 0DTE / 1W / 2W / Monthly / LEAP)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("到期窗口", "EXPIRATION WINDOW", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        expiryFilterPill(
                            title: L10n.t("全部", "All", lang),
                            count: allEntries.count,
                            isSelected: viewModel.flowFilter.selectedExpiry == nil,
                            identifier: "flow_expiry_all"
                        ) {
                            HapticsManager.shared.playFilterToggle()
                            withAnimation(snappyAnimation) {
                                viewModel.flowFilter.selectedExpiry = nil
                            }
                        }

                        ForEach(ExpiryBucket.allCases) { bucket in
                            expiryFilterPill(
                                title: isChinese ? bucket.titleZH : bucket.titleEN,
                                count: viewModel.flowCount(for: bucket),
                                isSelected: viewModel.flowFilter.selectedExpiry == bucket,
                                identifier: "flow_expiry_\(bucket.rawValue)"
                            ) {
                                withAnimation(snappyAnimation) {
                                    viewModel.toggleFlowExpiry(bucket)
                                }
                            }
                        }
                    }
                }
            }

            // Bias Segmented Control (All / Bullish / Bearish)
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("方向偏向", "DIRECTIONAL BIAS", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)

                HStack(spacing: 4) {
                    biasSegmentButton(
                        bias: .all,
                        title: L10n.FlowText.allBias(lang),
                        activeTint: palette.accentGold,
                        identifier: "flow_bias_all"
                    )
                    biasSegmentButton(
                        bias: .bullish,
                        title: L10n.FlowText.bullishOnly(lang),
                        activeTint: palette.bullishTerracotta,
                        identifier: "flow_bias_bullish"
                    )
                    biasSegmentButton(
                        bias: .bearish,
                        title: L10n.FlowText.bearishOnly(lang),
                        activeTint: palette.bearishCobalt,
                        identifier: "flow_bias_bearish"
                    )
                }
                .padding(3)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
            }

            // Include / Exclude Ticker Search Filter + Reset Button
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(palette.inkMuted)

                        TextField(
                            L10n.FlowText.filterSymbolPlaceholder(lang),
                            text: $viewModel.flowFilter.searchQuery
                        )
                        .font(OptionTypography.bodyMedium)
                        .foregroundStyle(palette.inkPrimary)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled(true)
                        .submitLabel(.search)
                        .accessibilityIdentifier("flow_search_field")

                        if viewModel.flowFilter.searchQuery.isEmpty == false {
                            Button {
                                HapticsManager.shared.playFilterToggle()
                                viewModel.flowFilter.searchQuery = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 15))
                                    .foregroundStyle(palette.inkMuted)
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(
                                viewModel.flowFilter.searchQuery.isEmpty ? palette.hairlineStrong : palette.accentGold,
                                lineWidth: 1
                            )
                    )

                    Button {
                        withAnimation(editorialAnimation) {
                            viewModel.resetFlowFilters()
                        }
                    } label: {
                        Text(L10n.FlowText.resetFilters(lang))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(
                                viewModel.flowFilter.isActive
                                    ? palette.accentGoldInk
                                    : palette.inkSecondary
                            )
                            .padding(.horizontal, 12)
                            .frame(minHeight: OptionTheme.minHitTarget)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(viewModel.flowFilter.isActive ? palette.accentGold : palette.surfaceElevated)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(
                                        viewModel.flowFilter.isActive ? palette.accentGold : palette.hairline,
                                        lineWidth: 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("flow_reset_btn")
                }

                // Quick +Include / -Exclude actions for typed symbol
                if let sym = queryTicker {
                    HStack(spacing: 8) {
                        Button {
                            withAnimation(snappyAnimation) {
                                viewModel.toggleIncludeFlowSymbol(sym)
                                viewModel.flowFilter.searchQuery = ""
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus.circle")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(L10n.t("仅看 \(sym)", "Include \(sym)", lang))
                                    .font(OptionTypography.micro)
                            }
                            .foregroundStyle(palette.positiveEmerald)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(palette.positiveEmerald.opacity(palette.isDark ? 0.16 : 0.11))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(palette.positiveEmerald.opacity(0.35), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(snappyAnimation) {
                                viewModel.toggleExcludeFlowSymbol(sym)
                                viewModel.flowFilter.searchQuery = ""
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "minus.circle")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(L10n.t("排除 \(sym)", "Exclude \(sym)", lang))
                                    .font(OptionTypography.micro)
                            }
                            .foregroundStyle(palette.bearishCobalt)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(palette.bearishCobalt.opacity(palette.isDark ? 0.18 : 0.11))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(palette.bearishCobalt.opacity(0.35), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)

                        Spacer()
                    }
                }

                // Active Include / Exclude Ticker Chips
                if viewModel.flowFilter.includeSymbols.isEmpty == false || viewModel.flowFilter.excludeSymbols.isEmpty == false {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(viewModel.flowFilter.includeSymbols.sorted(), id: \.self) { sym in
                                Button {
                                    withAnimation(snappyAnimation) {
                                        viewModel.toggleIncludeFlowSymbol(sym)
                                    }
                                } label: {
                                    EditorialBadge("+\(sym)", tone: .gold, systemImage: "xmark", isMonospaced: true)
                                }
                                .buttonStyle(.plain)
                            }
                            ForEach(viewModel.flowFilter.excludeSymbols.sorted(), id: \.self) { sym in
                                Button {
                                    withAnimation(snappyAnimation) {
                                        viewModel.toggleExcludeFlowSymbol(sym)
                                    }
                                } label: {
                                    EditorialBadge("-\(sym)", tone: .bearish, systemImage: "xmark", isMonospaced: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
        .editorialCard(accent: .gold, padding: isRegularWidth ? 16 : 14)
    }

    private func minNotionalPill(title: String, millions: Double, identifier: String) -> some View {
        let isSelected = abs(viewModel.flowFilter.minPremiumMillions - millions) < 1e-6
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(snappyAnimation) {
                viewModel.flowFilter.minPremiumMillions = millions
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .semibold, design: .monospaced))
                .optionTabularDigits()
                .foregroundStyle(isSelected ? palette.heroInkText : palette.inkPrimary)
                .padding(.horizontal, 12)
                .frame(minHeight: 38)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? palette.heroInkSurface : palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: isSelected ? 1.2 : 1.0)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func expiryFilterPill(
        title: String,
        count: Int,
        isSelected: Bool,
        identifier: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                    .lineLimit(1)
                Text("\(count)")
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
            }
            .foregroundStyle(isSelected ? palette.heroInkText : palette.inkPrimary)
            .padding(.horizontal, 11)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? palette.heroInkSurface : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: isSelected ? 1.2 : 1.0)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func biasSegmentButton(
        bias: FlowBiasFilter,
        title: String,
        activeTint: Color,
        identifier: String
    ) -> some View {
        let isSelected = viewModel.flowFilter.bias == bias
        return Button {
            withAnimation(snappyAnimation) {
                viewModel.setFlowBias(bias)
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 38)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? palette.card : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(isSelected ? activeTint : Color.clear, lineWidth: 1.2)
                )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - 5. Structure Map (All 15 Tappable Strategy Chips in 5 Categories)

    private var structureMapCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("策略分布", "STRUCTURE MAP", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.2 : 0.7)
                        .foregroundStyle(palette.inkMuted)
                    Text(L10n.FlowText.strategyDistribution(lang))
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                }

                Spacer()

                if let activeTag = viewModel.flowFilter.selectedStrategyTag {
                    Button {
                        withAnimation(snappyAnimation) {
                            viewModel.toggleFlowStrategyTag(activeTag)
                        }
                    } label: {
                        EditorialBadge(
                            isChinese ? activeTag.titleZH : activeTag.titleEN,
                            tone: .gold,
                            systemImage: "xmark"
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(L10n.FlowText.activeStructures(lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkSecondary)
                }
            }

            VStack(spacing: 8) {
                ForEach(OptionStrategyCategory.allCases) { category in
                    HStack(alignment: .center, spacing: isRegularWidth ? 8 : 6) {
                        Text(isChinese ? category.titleZH : category.titleEN)
                            .font(.system(size: isRegularWidth ? 11 : 10.5, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .padding(.horizontal, isRegularWidth ? 8 : 5)
                            .frame(
                                width: isRegularWidth ? (isChinese ? 54 : 84) : (isChinese ? 44 : 68),
                                alignment: .center
                            )
                            .frame(minHeight: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(palette.surfaceSubtle)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(palette.hairlineStrong, lineWidth: 0.9)
                            )

                        HStack(spacing: isRegularWidth ? 7 : 5) {
                            ForEach(category.tags) { tag in
                                strategyTagChip(tag)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .editorialCard(accent: .none, padding: isRegularWidth ? 16 : 14)
    }

    private func strategyTagChip(_ tag: OptionStrategyTag) -> some View {
        let isSelected = viewModel.flowFilter.selectedStrategyTag == tag
        let count = viewModel.flowCount(for: tag)

        return Button {
            withAnimation(snappyAnimation) {
                viewModel.toggleFlowStrategyTag(tag)
            }
        } label: {
            HStack(spacing: 3) {
                Text(isChinese ? tag.titleZH : tag.titleEN)
                    .font(.system(size: isRegularWidth ? 12 : 11.5, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                if count > 0 {
                    Text("\(count)")
                        .font(OptionTypography.monoMicro)
                        .optionTabularDigits()
                        .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .layoutPriority(1)
                }
            }
            .foregroundStyle(isSelected ? palette.inkPrimary : (count > 0 ? palette.inkPrimary : palette.inkMuted))
            .padding(.horizontal, isRegularWidth ? 10 : 5)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 36)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(
                        isSelected
                            ? palette.accentGold.opacity(palette.isDark ? 0.22 : 0.16)
                            : palette.surfaceElevated.opacity(count > 0 ? 1.0 : 0.55)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(
                        isSelected ? palette.accentGold : palette.hairline,
                        lineWidth: isSelected ? 1.4 : 1.0
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("flow_strategy_\(tag.rawValue)")
    }

    // MARK: - 6. OPTIONS FLOW TAPE (Terminal-Grade Deep-Charcoal Panel)

    private var optionsFlowTapeCard: some View {
        let entries = filteredEntries

        return VStack(alignment: .leading, spacing: 10) {
            // Terminal Header + Sort Toggle
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 8) {
                    Text(L10n.FlowText.tapeTitle(lang))
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(isChinese ? 0.2 : 0.9)
                        .foregroundStyle(palette.terminalInk)

                    Text("\(entries.count)/\(allEntries.count)")
                        .font(OptionTypography.monoMicro)
                        .optionTabularDigits()
                        .foregroundStyle(terminalChampagneGold)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(terminalChampagneGold.opacity(0.14))
                        )
                }

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(snappyAnimation) {
                        viewModel.flowFilter.sortByPremiumDescending.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(terminalChampagneGold)
                        Text(
                            viewModel.flowFilter.sortByPremiumDescending
                                ? L10n.FlowText.sortByPremium(lang)
                                : L10n.FlowText.sortByTime(lang)
                        )
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.terminalInk)
                        .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .frame(minHeight: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(terminalTileFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(terminalChampagneGold.opacity(0.45), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("flow_tape_sort_btn")
            }

            if isRegularWidth {
                HStack(spacing: 8) {
                    Text(L10n.FlowText.colTime(lang))
                        .frame(width: 48, alignment: .leading)
                    Text(L10n.ReportText.colSymbol(lang))
                        .frame(width: 58, alignment: .leading)
                    Text(L10n.FlowText.colStrategy(lang))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(L10n.FlowText.colExpiry(lang))
                        .frame(width: 64, alignment: .leading)
                    Text(L10n.FlowText.colPremium(lang))
                        .frame(width: 74, alignment: .trailing)
                    Text(L10n.FlowText.colType(lang))
                        .frame(width: 68, alignment: .trailing)
                }
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.terminalMuted)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(hex: 0x161D2A))
                )
            }

            if entries.isEmpty {
                emptyFlowTapeState
            } else {
                LazyVStack(spacing: 6) {
                    ForEach(entries) { entry in
                        flowTapeRow(entry)
                    }
                }
            }
        }
        .padding(isRegularWidth ? 16 : 13)
        .background(
            RoundedRectangle(cornerRadius: OptionTheme.cardCornerRadius, style: .continuous)
                .fill(palette.terminalSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: OptionTheme.cardCornerRadius, style: .continuous)
                .strokeBorder(terminalChampagneGold.opacity(0.28), lineWidth: 1)
        )
    }

    private func flowTapeRow(_ entry: OptionFlowEntry) -> some View {
        let isFocused = entry.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
        let railColor = entry.isBullish ? terminalBullTerracotta : terminalBearCobalt
        let expiryLabel = isChinese ? entry.expiryBucket.titleZH : entry.expiryBucket.titleEN
        let typeLabel = isChinese ? entry.orderType.titleZH : entry.orderType.titleEN

        return Button {
            viewModel.focusSymbol(entry.symbol, openSheet: true)
        } label: {
            HStack(spacing: 0) {
                Rectangle()
                    .fill(railColor)
                    .frame(width: 3)

                Group {
                    if isRegularWidth {
                        HStack(spacing: 8) {
                            Text(entry.time)
                                .font(OptionTypography.monoTable)
                                .optionTabularDigits()
                                .foregroundStyle(palette.terminalMuted)
                                .frame(width: 48, alignment: .leading)

                            Text(entry.symbol)
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(palette.terminalInk)
                                .frame(width: 58, alignment: .leading)

                            Text(entry.strategyText)
                                .font(OptionTypography.body)
                                .foregroundStyle(palette.terminalInk.opacity(0.9))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Text(expiryLabel)
                                .font(OptionTypography.monoMicro)
                                .foregroundStyle(palette.terminalMuted)
                                .frame(width: 64, alignment: .leading)

                            Text(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions))
                                .font(OptionTypography.monoTableBold)
                                .optionTabularDigits()
                                .foregroundStyle(terminalChampagneGold)
                                .frame(width: 74, alignment: .trailing)

                            Text(typeLabel)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(railColor)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .frame(width: 68, alignment: .center)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(railColor.opacity(0.15))
                                )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                    } else {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 7) {
                                Text(entry.time)
                                    .font(OptionTypography.monoMicro)
                                    .optionTabularDigits()
                                    .foregroundStyle(palette.terminalMuted)

                                Text(entry.symbol)
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                    .foregroundStyle(palette.terminalInk)

                                Text(expiryLabel)
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundStyle(palette.terminalMuted)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(Color(hex: 0x202A3B))
                                    )

                                Spacer(minLength: 4)

                                Text(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions))
                                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                                    .optionTabularDigits()
                                    .foregroundStyle(terminalChampagneGold)
                            }

                            HStack(spacing: 8) {
                                Text(entry.strategyText)
                                    .font(OptionTypography.caption)
                                    .foregroundStyle(palette.terminalInk.opacity(0.84))
                                    .lineLimit(1)

                                Spacer(minLength: 4)

                                Text(typeLabel)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(railColor)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                                            .fill(railColor.opacity(0.16))
                                    )
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: 48)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isFocused ? palette.terminalRowHighlight : terminalTileFill)
            )
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        isFocused ? terminalChampagneGold : terminalHairline,
                        lineWidth: isFocused ? 1.25 : 0.8
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("flow_tape_row_\(entry.id)")
    }

    private var emptyFlowTapeState: some View {
        VStack(spacing: 10) {
            Text(L10n.FlowText.noMatchingPrints(lang))
                .font(OptionTypography.sectionTitle)
                .foregroundStyle(palette.terminalInk)

            Text("0 / \(allEntries.count) \(L10n.t("条资金流", "entries", lang))")
                .font(OptionTypography.monoTable)
                .optionTabularDigits()
                .foregroundStyle(palette.terminalMuted)

            Button {
                withAnimation(editorialAnimation) {
                    viewModel.resetFlowFilters()
                }
            } label: {
                Text(L10n.FlowText.resetFilters(lang))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x0C0F15))
                    .padding(.horizontal, 16)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(terminalChampagneGold)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(terminalTileFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(terminalHairline, lineWidth: 1)
        )
    }

    // MARK: - 7. Split Bullish Flow vs Bearish Flow Leaderboards

    private var bullBearLeaderboardsSection: some View {
        let bullTop = Array(bullishEntries.prefix(8))
        let bearTop = Array(bearishEntries.prefix(8))
        let bullHits = bullishEntries.reduce(0) { $0 + max(0, $1.hits) }
        let bearHits = bearishEntries.reduce(0) { $0 + max(0, $1.hits) }

        return VStack(alignment: .leading, spacing: 10) {
            if isRegularWidth {
                HStack(alignment: .top, spacing: 12) {
                    leaderboardPanel(
                        title: L10n.FlowText.bullishFlow(lang),
                        totalHits: bullHits,
                        entries: bullTop,
                        isBullish: true
                    )
                    leaderboardPanel(
                        title: L10n.FlowText.bearishFlow(lang),
                        totalHits: bearHits,
                        entries: bearTop,
                        isBullish: false
                    )
                }
            } else {
                // Compact iPhone: Segmented quick toggle (Both stacked / Bullish / Bearish)
                HStack(spacing: 4) {
                    compactLeaderboardSegment(.split, title: L10n.t("多空并列", "Both", lang))
                    compactLeaderboardSegment(.bullish, title: "\(L10n.FlowText.bullishOnly(lang)) (\(bullishEntries.count))")
                    compactLeaderboardSegment(.bearish, title: "\(L10n.FlowText.bearishOnly(lang)) (\(bearishEntries.count))")
                }
                .padding(3)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )

                if compactLeaderboardTab == .split || compactLeaderboardTab == .bullish {
                    leaderboardPanel(
                        title: L10n.FlowText.bullishFlow(lang),
                        totalHits: bullHits,
                        entries: bullTop,
                        isBullish: true
                    )
                }

                if compactLeaderboardTab == .split || compactLeaderboardTab == .bearish {
                    leaderboardPanel(
                        title: L10n.FlowText.bearishFlow(lang),
                        totalHits: bearHits,
                        entries: bearTop,
                        isBullish: false
                    )
                }
            }
        }
    }

    private func compactLeaderboardSegment(_ tab: CompactLeaderboardTab, title: String) -> some View {
        let isSelected = compactLeaderboardTab == tab
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(snappyAnimation) {
                compactLeaderboardTab = tab
            }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                .optionTabularDigits()
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 36)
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
    }

    private func leaderboardPanel(
        title: String,
        totalHits: Int,
        entries: [OptionFlowEntry],
        isBullish: Bool
    ) -> some View {
        let accent: EditorialAccentBarStyle = isBullish ? .terracotta : .cobalt
        let accentColor = isBullish ? palette.bullishTerracotta : palette.bearishCobalt
        let panelTint = isBullish ? palette.bullishTint : palette.bearishTint

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.8)
                    .foregroundStyle(accentColor)

                Spacer()

                Text("\(totalHits) \(L10n.t("命中", "hits", lang))")
                    .font(OptionTypography.monoMetric)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkPrimary)
            }

            if entries.isEmpty {
                Text(L10n.t("当前筛选下无匹配记录", "No matching prints under active filters", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkMuted)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 7) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { idx, entry in
                        leaderboardRow(rank: idx + 1, entry: entry, accentColor: accentColor)
                    }
                }
            }
        }
        .editorialCard(
            accent: accent,
            padding: 13,
            backgroundOverride: panelTint
        )
    }

    private func leaderboardRow(
        rank: Int,
        entry: OptionFlowEntry,
        accentColor: Color
    ) -> some View {
        let isFocused = entry.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
        let tagLabel = isChinese ? entry.strategyTag.titleZH : entry.strategyTag.titleEN

        return Button {
            viewModel.focusSymbol(entry.symbol, openSheet: true)
        } label: {
            HStack(spacing: 8) {
                Text("#\(rank)")
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkMuted)
                    .frame(width: 24, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.symbol)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)

                        Text("\(entry.hits)")
                            .font(OptionTypography.monoMicro)
                            .optionTabularDigits()
                            .foregroundStyle(accentColor)
                    }

                    HStack(spacing: 5) {
                        Text(tagLabel)
                            .font(OptionTypography.micro)
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)

                        Text("·")
                            .foregroundStyle(palette.inkMuted)

                        Text(OptionAnalyticsEngine.safeFormatPct(entry.deltaPct))
                            .font(OptionTypography.monoMicro)
                            .optionTabularDigits()
                            .foregroundStyle(entry.deltaPct >= 0 ? palette.positiveEmerald : palette.bearishCobalt)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                Text(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions))
                    .font(OptionTypography.monoTableBold)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isFocused ? palette.accentGold : palette.hairline, lineWidth: isFocused ? 1.3 : 0.9)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("flow_leaderboard_\(entry.isBullish ? "bull" : "bear")_\(entry.symbol)")
    }

    // MARK: - Helpers

    private func sanitizedTypedTicker(_ raw: String) -> String? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard cleaned.isEmpty == false, cleaned.count <= 6 else { return nil }
        for scalar in cleaned.unicodeScalars {
            let isUpperAlpha = (scalar.value >= 65 && scalar.value <= 90)
            let isDigit = (scalar.value >= 48 && scalar.value <= 57)
            if isUpperAlpha == false && isDigit == false {
                return nil
            }
        }
        return cleaned
    }
}

// MARK: - Local Supporting Models

private struct FlowMatrixTicker: Identifiable, Hashable, Sendable {
    var id: String { symbol }
    let symbol: String
    let peakMinute: String
    let isBullish: Bool
    let premiumMillions: Double
    let hits: Int
}

private enum CompactLeaderboardTab: String, CaseIterable, Sendable {
    case split
    case bullish
    case bearish
}
