import SwiftUI
import UIKit

// MARK: - DailyReportView

@MainActor
public struct DailyReportView: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.optionPaletteOverride) private var injectedPalette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedBucketSlot: String? = nil
    @State private var inspectedHeatmapCell: HeatmapCellSelection? = nil
    @State private var didCopyDigest: Bool = false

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

    private var snapshot: OptionUniverseSnapshot { viewModel.snapshot }

    private var hasActiveReportFilters: Bool {
        viewModel.reportSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            || viewModel.reportLaneFilter != nil
            || viewModel.activeDeskFilterID != nil
    }

    private var totalFilteredCount: Int {
        var count = 0
        if shouldShowLane(.index) { count += viewModel.sortedIndexRows.count }
        if shouldShowLane(.etf) { count += viewModel.sortedETFRows.count }
        if shouldShowLane(.singleStock) { count += viewModel.sortedStockRows.count }
        return count
    }

    private func shouldShowLane(_ lane: OptionAssetLane) -> Bool {
        viewModel.reportLaneFilter == nil || viewModel.reportLaneFilter == lane
    }

    private var activeIntradayBucket: IntradayBucketMetric? {
        let buckets = snapshot.intradayBuckets
        if let selected = selectedBucketSlot ?? viewModel.selectedIntradaySlot,
           let match = buckets.first(where: { $0.slot == selected }) {
            return match
        }
        return buckets.max { OptionAnalyticsEngine.finite($0.volumeTenK) < OptionAnalyticsEngine.finite($1.volumeTenK) }
            ?? buckets.first
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 16) {
                marketDigestAndFilterCard
                interactiveDailySheetCard
            }
            .padding(.horizontal, horizontalMargin)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(palette.canvas)
        .refreshable {
            await viewModel.refreshLiveData()
        }
        .onChange(of: viewModel.selectedDateISO) { _, _ in
            selectedBucketSlot = nil
            inspectedHeatmapCell = nil
        }
        .task(id: didCopyDigest) {
            guard didCopyDigest else { return }
            try? await Task.sleep(for: .seconds(2))
            guard Task.isCancelled == false else { return }
            withAnimation(snappyAnimation) {
                didCopyDigest = false
            }
        }
    }

    // MARK: - 1. Market Digest & Live Filter Card

    private var marketDigestAndFilterCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            digestHeaderRow
            searchAndResetRow
            laneFilterStrip
            watchlistDeskStrip
            if let desk = viewModel.activeDesk {
                activeDeskTelemetryRibbon(desk: desk)
            }
            HairlineDivider(isGold: true)
            digestTakeawayBullets
        }
        .editorialCard(accent: .gold, padding: isRegularWidth ? 16 : 14)
    }

    private var digestHeaderRow: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(L10n.t("市场速览与实时筛选", "MARKET DIGEST", lang))
                        .font(OptionTypography.eyebrow)
                        .tracking(isChinese ? 0.2 : 0.8)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .lineLimit(1)

                    EditorialBadge(
                        "\(totalFilteredCount)/\(snapshot.allRankedRows.count)",
                        tone: hasActiveReportFilters ? .gold : .neutral,
                        isMonospaced: true
                    )
                    .fixedSize(horizontal: true, vertical: false)
                    .accessibilityIdentifier("report_filtered_count_badge")
                }

                Text(L10n.t("日报摘录 · \(snapshot.dateISO)", "Market Digest · \(snapshot.dateISO)", lang))
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                    .optionTabularDigits()

                Text(
                    L10n.t(
                        "随已选交易日联动刷新，支持按通道、观察台与代码实时筛选。",
                        "Refreshes with the selected trading day across lanes, desks, and ticker search.",
                        lang
                    )
                )
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button {
                viewModel.openExportStudio()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .semibold))
                    Text(L10n.t("导出 PNG / PDF", "Export PNG / PDF", lang))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(palette.accentGoldInk)
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.accentGold)
                )
                .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("report_export_btn")
        }
    }

    private var searchAndResetRow: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.inkMuted)

                TextField(
                    L10n.t("筛选标的，如 SPY / NVDA / TSLA", "SPY / NVDA / TSLA", lang),
                    text: $viewModel.reportSearchQuery
                )
                .font(OptionTypography.bodyMedium)
                .foregroundStyle(palette.inkPrimary)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .accessibilityIdentifier("report_search_field")

                if viewModel.reportSearchQuery.isEmpty == false {
                    Button {
                        HapticsManager.shared.playFilterToggle()
                        viewModel.reportSearchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(palette.inkMuted)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.t("清空搜索", "Clear search", lang))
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
                        viewModel.reportSearchQuery.isEmpty ? palette.hairlineStrong : palette.accentGold,
                        lineWidth: 1
                    )
            )

            if hasActiveReportFilters {
                Button {
                    resetReportFilters()
                } label: {
                    Text(L10n.CommonText.reset(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .padding(.horizontal, 12)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(palette.goldHairline, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("report_reset_filters_btn")
            }
        }
    }

    private var laneFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: isRegularWidth ? 8 : 6) {
                laneFilterPill(
                    title: L10n.t("全部", "All", lang),
                    count: snapshot.allRankedRows.count,
                    isSelected: viewModel.reportLaneFilter == nil,
                    identifier: "report_lane_all"
                ) {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(snappyAnimation) {
                        viewModel.reportLaneFilter = nil
                    }
                }

                laneFilterPill(
                    title: L10n.t("指数", "Index", lang),
                    count: snapshot.indexRows.count,
                    isSelected: viewModel.reportLaneFilter == .index,
                    identifier: "report_lane_index"
                ) {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(snappyAnimation) {
                        viewModel.reportLaneFilter = (viewModel.reportLaneFilter == .index) ? nil : .index
                    }
                }

                laneFilterPill(
                    title: "ETF",
                    count: snapshot.etfRows.count,
                    isSelected: viewModel.reportLaneFilter == .etf,
                    identifier: "report_lane_etf"
                ) {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(snappyAnimation) {
                        viewModel.reportLaneFilter = (viewModel.reportLaneFilter == .etf) ? nil : .etf
                    }
                }

                laneFilterPill(
                    title: L10n.t("个股", "Stock", lang),
                    count: snapshot.stockRows.count,
                    isSelected: viewModel.reportLaneFilter == .singleStock,
                    identifier: "report_lane_single_stock"
                ) {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(snappyAnimation) {
                        viewModel.reportLaneFilter = (viewModel.reportLaneFilter == .singleStock) ? nil : .singleStock
                    }
                }
            }
        }
    }

    private func laneFilterPill(
        title: String,
        count: Int,
        isSelected: Bool,
        identifier: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .semibold))
                    .lineLimit(1)
                Text("\(count)")
                    .font(OptionTypography.monoMicro)
                    .optionTabularDigits()
                    .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? palette.heroInkText : palette.inkPrimary)
            .padding(.horizontal, isRegularWidth ? 12 : 10)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? palette.heroInkSurface : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: isSelected ? 1.2 : 1.0)
            )
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private var watchlistDeskStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L10n.t("观察台过滤", "WATCHLIST DESKS", lang))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.6)
                    .foregroundStyle(palette.inkMuted)

                Spacer()

                Button {
                    viewModel.openDesks()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 11, weight: .semibold))
                        Text(L10n.t("管理观察台", "Manage Desks", lang))
                            .font(OptionTypography.micro)
                    }
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("report_manage_desks_btn")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    deskFilterChip(
                        title: L10n.t("全市场", "Full Market", lang),
                        iconName: "globe.americas",
                        symbolCount: nil,
                        isSelected: viewModel.activeDeskFilterID == nil,
                        identifier: "report_desk_all"
                    ) {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(snappyAnimation) {
                            viewModel.activeDeskFilterID = nil
                        }
                    }

                    ForEach(viewModel.watchlists) { desk in
                        let isSelected = viewModel.activeDeskFilterID == desk.id
                        deskFilterChip(
                            title: desk.name,
                            iconName: desk.iconName,
                            symbolCount: desk.symbols.count,
                            isSelected: isSelected,
                            identifier: "report_desk_\(desk.id)"
                        ) {
                            HapticsManager.shared.playFilterToggle()
                            withAnimation(snappyAnimation) {
                                viewModel.activeDeskFilterID = isSelected ? nil : desk.id
                            }
                        }
                    }
                }
                .padding(.trailing, 24)
            }
            .overlay(alignment: .trailing) {
                trailingScrollGradientCue(fadeColor: palette.card, width: 28, showChevron: true)
            }
        }
    }

    private func deskFilterChip(
        title: String,
        iconName: String,
        symbolCount: Int?,
        isSelected: Bool,
        identifier: String,
        action: @escaping @MainActor () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)
                    .lineLimit(1)
                if let symbolCount {
                    Text("\(symbolCount)")
                        .font(OptionTypography.monoMicro)
                        .optionTabularDigits()
                        .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 34)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12) : palette.surfaceSubtle.opacity(0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: 1)
            )
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func activeDeskTelemetryRibbon(desk: WatchlistDesk) -> some View {
        let metrics = viewModel.deskAggregateMetrics(for: desk)
        let goldAccent = palette.isDark ? palette.accentGold : palette.accentGoldSoft
        let volText = OptionAnalyticsEngine.safeFormatVolumeTenK(metrics.totalVolumeTenK, isChinese: isChinese)
        let premText = OptionAnalyticsEngine.safeFormatPremium(millions: metrics.totalPremiumMillions)
        let cpText = OptionAnalyticsEngine.safeFormatCP(metrics.weightedCPRatio)
        let cpColor = HeatColorScale.cpRatioAccent(cpRatio: metrics.weightedCPRatio, palette: palette)
        let breadthPctText = OptionAnalyticsEngine.safeFormatPct(
            metrics.warmingBreadthPct,
            decimals: 0,
            showPlus: false
        )
        let breadthColor = metrics.warmingBreadthPct >= 50.0
            ? palette.bullishTerracotta
            : palette.bearishCobalt
        let hasTopMover = metrics.topMoverSymbol.isEmpty == false
        let topMoverDeltaText = OptionAnalyticsEngine.safeFormatPct(metrics.topMoverDeltaPct)
        let topMoverColor = metrics.topMoverDeltaPct >= 0.0
            ? palette.bullishTerracotta
            : palette.bearishCobalt

        return HStack(spacing: 0) {
            Rectangle()
                .fill(palette.accentGold)
                .frame(width: OptionTheme.accentRailWidth)

            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .center, spacing: 6) {
                    Image(systemName: desk.iconName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.accentGold)

                    Text(desk.name)
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    EditorialBadge(
                        "\(metrics.matchedCount)/\(desk.symbols.count) \(L10n.t("活跃", "Active", lang))",
                        tone: .gold,
                        isMonospaced: true
                    )
                    .fixedSize(horizontal: true, vertical: false)

                    Spacer(minLength: 4)

                    Button {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(snappyAnimation) {
                            viewModel.activeDeskFilterID = nil
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                            Text(L10n.t("退出", "Clear", lang))
                                .font(OptionTypography.micro)
                        }
                        .foregroundStyle(palette.inkSecondary)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(palette.card)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("report_active_desk_clear_btn")
                }

                if isRegularWidth {
                    HStack(spacing: 8) {
                        deskTelemetryCell(
                            label: L10n.t("台面总成交", "Desk Total Vol", lang),
                            value: volText,
                            valueColor: palette.inkPrimary
                        )
                        deskTelemetryCell(
                            label: L10n.t("台面权利金", "Desk Premium", lang),
                            value: premText,
                            valueColor: goldAccent
                        )
                        deskTelemetryCell(
                            label: L10n.t("加权 C/P", "Weighted CP", lang),
                            value: cpText,
                            valueColor: cpColor
                        )
                        deskTelemetryCell(
                            label: L10n.t("升温广度", "Warming Breadth", lang),
                            value: "\(breadthPctText) · \(metrics.warmingCount)/\(metrics.matchedCount)",
                            valueColor: breadthColor
                        )
                        deskTopMoverCell(
                            symbol: metrics.topMoverSymbol,
                            deltaText: topMoverDeltaText,
                            hasTopMover: hasTopMover,
                            deltaColor: topMoverColor
                        )
                    }
                } else {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            deskTelemetryCell(
                                label: L10n.t("台面总成交", "Desk Total Vol", lang),
                                value: volText,
                                valueColor: palette.inkPrimary
                            )
                            deskTelemetryCell(
                                label: L10n.t("台面权利金", "Desk Premium", lang),
                                value: premText,
                                valueColor: goldAccent
                            )
                            deskTelemetryCell(
                                label: L10n.t("加权 C/P", "Weighted CP", lang),
                                value: cpText,
                                valueColor: cpColor
                            )
                        }
                        HStack(spacing: 6) {
                            deskTelemetryCell(
                                label: L10n.t("升温广度", "Warming Breadth", lang),
                                value: "\(breadthPctText) (\(metrics.warmingCount)/\(metrics.matchedCount))",
                                valueColor: breadthColor
                            )
                            deskTopMoverCell(
                                symbol: metrics.topMoverSymbol,
                                deltaText: topMoverDeltaText,
                                hasTopMover: hasTopMover,
                                deltaColor: topMoverColor
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.88 : 0.82))
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.goldHairline, lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report_active_desk_summary")
    }

    private func deskTelemetryCell(
        label: String,
        value: String,
        valueColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .optionTabularDigits()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.75)
        )
    }

    private func deskTopMoverCell(
        symbol: String,
        deltaText: String,
        hasTopMover: Bool,
        deltaColor: Color
    ) -> some View {
        Button {
            guard hasTopMover else { return }
            HapticsManager.shared.playSelection()
            viewModel.focusSymbol(symbol, openSheet: true)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("领动标的", "Top Mover", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                HStack(spacing: 4) {
                    if hasTopMover {
                        Text(symbol)
                            .font(OptionTypography.monoTableBold)
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                        Text(deltaText)
                            .font(OptionTypography.monoTableBold)
                            .optionTabularDigits()
                            .foregroundStyle(deltaColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.76)
                    } else {
                        Text("—")
                            .font(OptionTypography.monoTableBold)
                            .foregroundStyle(palette.inkMuted)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(hasTopMover ? palette.goldHairline : palette.hairline, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .disabled(hasTopMover == false)
        .accessibilityIdentifier("report_active_desk_top_mover_btn")
    }

    private var digestTakeawayBullets: some View {
        let bullets = resolvedDigestBullets()
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("当日要点摘录", "KEY SESSION TAKEAWAYS", lang))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.7)
                    .foregroundStyle(palette.inkMuted)

                Spacer()

                Button {
                    copyDigestToClipboard()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: didCopyDigest ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 11, weight: .semibold))
                        Text(
                            didCopyDigest
                                ? L10n.t("已复制文字简报", "Copied Digest", lang)
                                : L10n.ExportText.copyDigest(lang)
                        )
                        .font(OptionTypography.micro)
                    }
                    .foregroundStyle(didCopyDigest ? palette.positiveEmerald : palette.inkSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("report_copy_digest_btn")
            }

            if isRegularWidth {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10, alignment: .top),
                        GridItem(.flexible(), spacing: 10, alignment: .top)
                    ],
                    alignment: .leading,
                    spacing: 8
                ) {
                    ForEach(Array(bullets.enumerated()), id: \.offset) { _, line in
                        goldRailBulletRow(line)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(Array(bullets.enumerated()), id: \.offset) { _, line in
                        goldRailBulletRow(line)
                    }
                }
            }
        }
    }

    private func goldRailBulletRow(_ text: String) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.accentGold)
                .frame(width: 3)

            Text(text)
                .font(OptionTypography.body)
                .foregroundStyle(palette.inkPrimary)
                .optionTabularDigits()
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.72 : 0.75))
        )
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.75)
        )
    }

    private func resolvedDigestBullets() -> [String] {
        let raw = isChinese ? snapshot.digest.bulletsZH : snapshot.digest.bulletsEN
        let filtered = raw.filter { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
        if filtered.isEmpty == false {
            return filtered
        }
        let vol = OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isChinese)
        let trades = OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalTradesTenK, isChinese: isChinese)
        let cp = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)
        let idxShare = String(format: "%.1f%%", OptionAnalyticsEngine.finite(snapshot.indexLane.sharePct))
        let etfShare = String(format: "%.1f%%", OptionAnalyticsEngine.finite(snapshot.etfLane.sharePct))
        let stkShare = String(format: "%.1f%%", OptionAnalyticsEngine.finite(snapshot.stockLane.sharePct))
        let extreme = snapshot.cpExtremeRow
        let extremeLine: String
        if let extreme {
            extremeLine = L10n.t(
                "极端看多：\(extreme.symbol) CP \(OptionAnalyticsEngine.safeFormatCP(extreme.cpRatio)) (\(OptionAnalyticsEngine.safeFormatVolumeTenK(extreme.volumeTenK, isChinese: true)))",
                "Highest call tilt: \(extreme.symbol) CP \(OptionAnalyticsEngine.safeFormatCP(extreme.cpRatio)) (\(OptionAnalyticsEngine.safeFormatVolumeTenK(extreme.volumeTenK, isChinese: false)))",
                lang
            )
        } else {
            extremeLine = L10n.t("交易日 \(snapshot.dateISO)", "Trading day \(snapshot.dateISO)", lang)
        }
        return [
            L10n.t("全市场 \(vol) · \(trades)笔成交 · CP \(cp)", "Market \(vol) · \(trades) trades · CP \(cp)", lang),
            L10n.t(
                "指数 \(idxShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio)) | ETF \(etfShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.etfLane.cpRatio)) | 个股 \(stkShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio))",
                "Index \(idxShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio)) | ETF \(etfShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.etfLane.cpRatio)) | Stock \(stkShare) CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio))",
                lang
            ),
            extremeLine
        ]
    }

    // MARK: - 2. Interactive KZG Option House Daily Sheet

    private var interactiveDailySheetCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            sheetMastheadHeader
            HairlineDivider(isStrong: true)

            if shouldShowLane(.index) {
                indexOptionsTop3Section
            }

            intradayVolumeDistributionSection
            intradayHeatmapTop15Section

            HairlineDivider(isGold: true)
            reportSortControlBar

            if totalFilteredCount == 0 {
                reportEmptyFilterCard
            } else {
                if shouldShowLane(.etf) {
                    rankedLaneTableSection(
                        title: L10n.ReportText.etfOptionsTop10(lang),
                        rows: viewModel.sortedETFRows,
                        laneAccent: palette.bearishCobalt
                    )
                }
                if shouldShowLane(.singleStock) {
                    rankedLaneTableSection(
                        title: L10n.ReportText.singleStockTop25(lang),
                        rows: viewModel.sortedStockRows,
                        laneAccent: palette.bullishTerracotta
                    )
                }
            }

            sheetFootnoteFooter
        }
        .editorialCard(accent: .none, padding: isRegularWidth ? 18 : 13)
    }

    private var sheetMastheadHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.ReportText.sheetTitle(snapshot.dateISO, lang))
                    .font(OptionTypography.sheetTitle)
                    .foregroundStyle(palette.inkPrimary)
                    .optionTabularDigits()
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Text(L10n.BrandText.curatedBy(lang))
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkSecondary)

                    EditorialBadge(
                        snapshot.dataSource.isLive
                            ? L10n.CommonText.liveBadge(lang)
                            : L10n.CommonText.baselineBadge(lang),
                        tone: snapshot.dataSource.isLive ? .positive : .neutral
                    )
                }
            }

            Spacer(minLength: 6)

            KZGMonogramSeal(
                style: palette.isDark ? .masthead : .paperSheet,
                size: 38
            )
        }
    }

    // MARK: Sheet Part 1 — Index Options Top 3

    private var indexOptionsTop3Section: some View {
        VStack(alignment: .leading, spacing: 10) {
            sheetSubheader(title: L10n.ReportText.indexOptions(lang))

            let rows = viewModel.sortedIndexRows
            if rows.isEmpty {
                compactSectionEmptyHint(L10n.t("当前筛选下无匹配指数标的", "No index symbols match current filter", lang))
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        Text(L10n.ReportText.colRank(lang))
                            .frame(width: 34, alignment: .leading)
                        Text(L10n.ReportText.colSymbol(lang))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(L10n.ReportText.colVolumeUnit(lang))
                            .frame(width: 92, alignment: .trailing)
                        Text(L10n.ReportText.colCPRatio(lang))
                            .frame(width: 78, alignment: .trailing)
                    }
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(palette.surfaceElevated)

                    ForEach(rows) { row in
                        let isFocused = row.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
                        Button {
                            viewModel.focusSymbol(row.symbol, openSheet: true)
                        } label: {
                            HStack(spacing: 8) {
                                Text("\(row.rank)")
                                    .font(OptionTypography.monoTable)
                                    .optionTabularDigits()
                                    .foregroundStyle(palette.inkMuted)
                                    .frame(width: 34, alignment: .leading)

                                HStack(spacing: 6) {
                                    Text(row.symbol)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(palette.inkPrimary)
                                    if isFocused {
                                        Circle()
                                            .fill(palette.accentGold)
                                            .frame(width: 6, height: 6)
                                    }
                                    Spacer(minLength: 4)
                                    Text(OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions))
                                        .font(OptionTypography.monoMicro)
                                        .optionTabularDigits()
                                        .foregroundStyle(palette.inkMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                Text(formatPlainVol(row.volumeTenK))
                                    .font(OptionTypography.monoTableBold)
                                    .optionTabularDigits()
                                    .foregroundStyle(palette.inkPrimary)
                                    .frame(width: 92, alignment: .trailing)

                                Text(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))
                                    .font(OptionTypography.monoTableBold)
                                    .optionTabularDigits()
                                    .foregroundStyle(cpCellForeground(row.cpRatio))
                                    .padding(.horizontal, 8)
                                    .frame(width: 78, alignment: .trailing)
                                    .frame(minHeight: 30)
                                    .background(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .fill(cpCellFill(row.cpRatio))
                                    )
                            }
                            .padding(.horizontal, 10)
                            .frame(minHeight: OptionTheme.minHitTarget)
                            .background(isFocused ? palette.accentGold.opacity(palette.isDark ? 0.12 : 0.08) : Color.clear)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("report_row_\(row.symbol)")

                        HairlineDivider()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
            }
        }
    }

    // MARK: Sheet Part 2 — Full-Market Intraday Volume Distribution (13 Bars)

    private var intradayVolumeDistributionSection: some View {
        let buckets = snapshot.intradayBuckets
        let maxVol = max(
            1.0,
            buckets.map { max(0.0, OptionAnalyticsEngine.finite($0.volumeTenK)) }.max() ?? 1000.0
        )

        return VStack(alignment: .leading, spacing: 10) {
            sheetSubheader(title: L10n.ReportText.intradayDistribution(lang))

            if buckets.isEmpty == false {
                if isRegularWidth {
                    intradayDistributionWideCanvas(buckets: buckets, maxVol: maxVol)
                } else {
                    intradayDistributionCompactScroll(buckets: buckets, maxVol: maxVol)
                }

                if let active = activeIntradayBucket {
                    intradaySelectedSlotInspector(bucket: active)
                }
            }
        }
    }

    private func intradayDistributionWideCanvas(
        buckets: [IntradayBucketMetric],
        maxVol: Double
    ) -> some View {
        let activeSlot = activeIntradayBucket?.slot
        let gridColor = palette.chartGridline
        let selectedColor = palette.accentGold
        let barColor = palette.bearishCobalt
        let avgSelectedColor = palette.inkPrimary
        let avgDefaultColor = palette.inkSecondary.opacity(0.55)

        return VStack(spacing: 6) {
            // Exact top labels (1,049.1..790.4)
            HStack(spacing: 4) {
                ForEach(buckets) { bucket in
                    let isSelected = bucket.slot == activeSlot
                    Text(formatPlainVol(bucket.volumeTenK))
                        .font(.system(size: 11, weight: isSelected ? .bold : .semibold, design: .monospaced))
                        .optionTabularDigits()
                        .foregroundStyle(isSelected ? palette.accentGold : palette.bearishCobalt)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity)
                }
            }

            // Pure SwiftUI Canvas bars with drag-to-scrub
            GeometryReader { proxy in
                let totalW = max(1, proxy.size.width)
                let count = max(1, buckets.count)
                Canvas { ctx, size in
                    Self.drawIntradayBars(
                        context: &ctx,
                        size: size,
                        buckets: buckets,
                        maxVol: maxVol,
                        selectedSlot: activeSlot,
                        gridColor: gridColor,
                        selectedColor: selectedColor,
                        barColor: barColor,
                        avgSelectedColor: avgSelectedColor,
                        avgDefaultColor: avgDefaultColor
                    )
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let rawIdx = Int((value.location.x / totalW) * CGFloat(count))
                            let clampedIdx = min(max(rawIdx, 0), buckets.count - 1)
                            let targetSlot = buckets[clampedIdx].slot
                            if selectedBucketSlot != targetSlot {
                                HapticsManager.shared.playChartScrubTick()
                                selectedBucketSlot = targetSlot
                                viewModel.selectedIntradaySlot = targetSlot
                            }
                        }
                )
            }
            .frame(height: 112)

            // Bottom time axis labels (09:30..15:30)
            HStack(spacing: 4) {
                ForEach(buckets) { bucket in
                    let isSelected = bucket.slot == activeSlot
                    Button {
                        HapticsManager.shared.playChartScrubTick()
                        withAnimation(snappyAnimation) {
                            selectedBucketSlot = bucket.slot
                            viewModel.selectedIntradaySlot = bucket.slot
                        }
                    } label: {
                        Text(bucket.slot)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .monospaced))
                            .optionTabularDigits()
                            .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkMuted)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 24)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("report_intraday_bar_\(bucket.slot)")
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.55 : 0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private func intradayDistributionCompactScroll(
        buckets: [IntradayBucketMetric],
        maxVol: Double
    ) -> some View {
        let activeSlot = activeIntradayBucket?.slot
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(buckets) { bucket in
                    let isSelected = bucket.slot == activeSlot
                    let ratio = HeatColorScale.clampUnit(OptionAnalyticsEngine.finite(bucket.volumeTenK) / maxVol)
                    let avgRatio = HeatColorScale.clampUnit(OptionAnalyticsEngine.finite(bucket.avg20DVolumeTenK) / maxVol)
                    let barFillColor: Color = isSelected ? palette.accentGold : palette.bearishCobalt
                    let avgLineColor: Color = isSelected ? palette.inkPrimary.opacity(0.85) : palette.inkMuted.opacity(0.55)

                    Button {
                        HapticsManager.shared.playChartScrubTick()
                        withAnimation(snappyAnimation) {
                            selectedBucketSlot = bucket.slot
                            viewModel.selectedIntradaySlot = bucket.slot
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(formatPlainVol(bucket.volumeTenK))
                                .font(.system(size: 11, weight: isSelected ? .bold : .semibold, design: .monospaced))
                                .optionTabularDigits()
                                .foregroundStyle(isSelected ? palette.accentGold : palette.bearishCobalt)
                                .lineLimit(1)

                            Canvas { ctx, size in
                                let baselineY = size.height
                                let barHeight = max(6, CGFloat(ratio) * (size.height - 4))
                                let rect = CGRect(
                                    x: 5,
                                    y: baselineY - barHeight,
                                    width: max(8, size.width - 10),
                                    height: barHeight
                                )
                                let barPath = Path(roundedRect: rect, cornerRadius: 3)
                                ctx.fill(barPath, with: .color(barFillColor))
                                // Subtle 20D avg marker line
                                let avgY = baselineY - max(4, CGFloat(avgRatio) * (size.height - 4))
                                var avgLine = Path()
                                avgLine.move(to: CGPoint(x: 2, y: avgY))
                                avgLine.addLine(to: CGPoint(x: size.width - 2, y: avgY))
                                ctx.stroke(
                                    avgLine,
                                    with: .color(avgLineColor),
                                    style: StrokeStyle(lineWidth: 1.2, dash: [2.5, 2.0])
                                )
                            }
                            .frame(width: 46, height: 96)

                            Text(bucket.slot)
                                .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .monospaced))
                                .optionTabularDigits()
                                .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkMuted)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(isSelected ? palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(isSelected ? palette.goldHairline : Color.clear, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("report_intraday_bar_\(bucket.slot)")
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.55 : 0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private nonisolated static func drawIntradayBars(
        context: inout GraphicsContext,
        size: CGSize,
        buckets: [IntradayBucketMetric],
        maxVol: Double,
        selectedSlot: String?,
        gridColor: Color,
        selectedColor: Color,
        barColor: Color,
        avgSelectedColor: Color,
        avgDefaultColor: Color
    ) {
        guard buckets.isEmpty == false, size.width > 1, size.height > 1 else { return }
        let count = buckets.count
        let slotW = size.width / CGFloat(count)
        let padX = min(6.0, slotW * 0.14)

        // Subtle horizontal gridlines
        for step in [0.25, 0.5, 0.75, 1.0] {
            let y = size.height * CGFloat(1.0 - step)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y))
            line.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(line, with: .color(gridColor), lineWidth: 0.75)
        }

        for (idx, bucket) in buckets.enumerated() {
            let ratio = HeatColorScale.clampUnit(OptionAnalyticsEngine.finite(bucket.volumeTenK) / maxVol)
            let avgRatio = HeatColorScale.clampUnit(OptionAnalyticsEngine.finite(bucket.avg20DVolumeTenK) / maxVol)
            let isSelected = bucket.slot == selectedSlot

            let barH = max(6.0, CGFloat(ratio) * (size.height - 6.0))
            let barX = CGFloat(idx) * slotW + padX
            let barW = max(6.0, slotW - padX * 2.0)
            let rect = CGRect(x: barX, y: size.height - barH, width: barW, height: barH)

            let fillColor: Color = isSelected ? selectedColor : barColor
            context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(fillColor))

            // Dashed 20D reference level per slot
            let avgY = size.height - max(4.0, CGFloat(avgRatio) * (size.height - 6.0))
            var avgPath = Path()
            avgPath.move(to: CGPoint(x: barX - 2, y: avgY))
            avgPath.addLine(to: CGPoint(x: barX + barW + 2, y: avgY))
            context.stroke(
                avgPath,
                with: .color(isSelected ? avgSelectedColor : avgDefaultColor),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])
            )
        }
    }

    private func intradaySelectedSlotInspector(bucket: IntradayBucketMetric) -> some View {
        let deltaColor = HeatColorScale.deltaVs20DAccent(deltaPct: bucket.deltaVs20DPct, palette: palette)
        let cpColor = HeatColorScale.cpRatioAccent(cpRatio: bucket.cpRatio, palette: palette)

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(bucket.slot)
                        .font(OptionTypography.monoMetric)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkPrimary)

                    EditorialBadge(
                        OptionAnalyticsEngine.safeFormatPct(bucket.deltaVs20DPct),
                        tone: bucket.deltaVs20DPct >= 5 ? .bullish : (bucket.deltaVs20DPct <= -5 ? .bearish : .gold),
                        isMonospaced: true
                    )
                }
                Text(
                    L10n.t(
                        "20日均值 \(formatPlainVol(bucket.avg20DVolumeTenK))万 · 点击任意柱体切换时段",
                        "20D avg \(formatPlainVol(bucket.avg20DVolumeTenK)) x10k · Tap any bar to inspect",
                        lang
                    )
                )
                .font(OptionTypography.micro)
                .optionTabularDigits()
                .foregroundStyle(palette.inkMuted)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 2) {
                Text(OptionAnalyticsEngine.safeFormatVolumeTenK(bucket.volumeTenK, isChinese: isChinese))
                    .font(OptionTypography.monoMetric)
                    .optionTabularDigits()
                    .foregroundStyle(deltaColor)

                Text("CP \(OptionAnalyticsEngine.safeFormatCP(bucket.cpRatio))")
                    .font(OptionTypography.monoTableBold)
                    .optionTabularDigits()
                    .foregroundStyle(cpColor)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(HeatColorScale.deltaVs20DFill(deltaPct: bucket.deltaVs20DPct, palette: palette))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(deltaColor.opacity(0.32), lineWidth: 1)
        )
    }

    // MARK: Sheet Part 3 — Intraday Heatmap Top 15 (x10k)

    private var intradayHeatmapTop15Section: some View {
        let rows = snapshot.intradayHeatmapTop15
        let slots = IntradayBucketMetric.allSlots
        let maxCell = max(
            1.0,
            rows.flatMap(\.intraday13Slots).map { max(0.0, OptionAnalyticsEngine.finite($0)) }.max() ?? 168.6
        )
        let activeSlot = selectedBucketSlot ?? viewModel.selectedIntradaySlot
        let rowHeight: CGFloat = 44
        let headerHeight: CGFloat = 32
        let slotCellWidth: CGFloat = isRegularWidth ? 54 : 50

        return VStack(alignment: .leading, spacing: 10) {
            sheetSubheader(title: L10n.ReportText.intradayHeatmapTop15(lang))

            if let inspected = inspectedHeatmapCell {
                HStack(spacing: 8) {
                    Text(inspected.symbol)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.inkPrimary)
                    Text("@ \(inspected.slot)")
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkMuted)
                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(inspected.volumeTenK, isChinese: isChinese))
                        .font(OptionTypography.monoTableBold)
                        .optionTabularDigits()
                        .foregroundStyle(palette.accentGold)
                    Spacer()
                    Button {
                        viewModel.focusSymbol(inspected.symbol, openSheet: true)
                    } label: {
                        Text(L10n.t("标的详情", "Inspect", lang))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.accentGoldInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(palette.accentGold)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.goldHairline, lineWidth: 1)
                )
            }

            if isRegularWidth {
                heatmapFullWidthGrid(
                    rows: rows,
                    slots: slots,
                    maxCell: maxCell,
                    activeSlot: activeSlot,
                    rowHeight: rowHeight,
                    headerHeight: headerHeight
                )
            } else {
                heatmapPinnedScrollGrid(
                    rows: rows,
                    slots: slots,
                    maxCell: maxCell,
                    activeSlot: activeSlot,
                    rowHeight: rowHeight,
                    headerHeight: headerHeight,
                    slotCellWidth: slotCellWidth
                )
            }
        }
    }

    private func heatmapFullWidthGrid(
        rows: [DailyOptionTickerRow],
        slots: [String],
        maxCell: Double,
        activeSlot: String?,
        rowHeight: CGFloat,
        headerHeight: CGFloat
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(L10n.ReportText.colSymbol(lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.leading, 8)
                    .frame(width: 68, alignment: .leading)
                    .frame(height: headerHeight)
                    .background(palette.surfaceElevated)

                ForEach(slots, id: \.self) { slot in
                    let isSlotActive = slot == activeSlot
                    Button {
                        HapticsManager.shared.playChartScrubTick()
                        selectedBucketSlot = (selectedBucketSlot == slot) ? nil : slot
                        viewModel.selectedIntradaySlot = selectedBucketSlot
                    } label: {
                        Text(slot)
                            .font(.system(size: 11, weight: isSlotActive ? .bold : .semibold, design: .monospaced))
                            .optionTabularDigits()
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .foregroundStyle(isSlotActive ? palette.accentGold : palette.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: headerHeight)
                            .background(isSlotActive ? palette.accentGold.opacity(0.14) : palette.surfaceElevated)
                    }
                    .buttonStyle(.plain)
                }
            }

            ForEach(rows) { row in
                let isFocused = row.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
                HStack(spacing: 0) {
                    Button {
                        viewModel.focusSymbol(row.symbol, openSheet: true)
                    } label: {
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(isFocused ? palette.accentGold : Color.clear)
                                .frame(width: 3)
                            Text(row.symbol)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(isFocused ? palette.accentGold : palette.inkPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer(minLength: 2)
                        }
                        .padding(.trailing, 4)
                        .frame(width: 68, alignment: .leading)
                        .frame(height: rowHeight)
                        .background(isFocused ? palette.accentGold.opacity(palette.isDark ? 0.14 : 0.08) : palette.card)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("report_heatmap_row_\(row.symbol)")

                    ForEach(0..<slots.count, id: \.self) { idx in
                        heatmapCellButton(
                            row: row,
                            slot: slots[idx],
                            slotIndex: idx,
                            maxCell: maxCell,
                            activeSlot: activeSlot,
                            rowHeight: rowHeight,
                            fixedWidth: nil
                        )
                    }
                }
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 0.5)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private func heatmapPinnedScrollGrid(
        rows: [DailyOptionTickerRow],
        slots: [String],
        maxCell: Double,
        activeSlot: String?,
        rowHeight: CGFloat,
        headerHeight: CGFloat,
        slotCellWidth: CGFloat
    ) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // Pinned Symbol Column
            VStack(spacing: 0) {
                Text(L10n.ReportText.colSymbol(lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .padding(.leading, 8)
                    .frame(width: 72, alignment: .leading)
                    .frame(height: headerHeight)
                    .background(palette.surfaceElevated)

                ForEach(rows) { row in
                    let isFocused = row.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
                    Button {
                        viewModel.focusSymbol(row.symbol, openSheet: true)
                    } label: {
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(isFocused ? palette.accentGold : Color.clear)
                                .frame(width: 3)
                            Text(row.symbol)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(isFocused ? palette.accentGold : palette.inkPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            Spacer(minLength: 2)
                        }
                        .padding(.trailing, 4)
                        .frame(width: 72, alignment: .leading)
                        .frame(height: rowHeight)
                        .background(isFocused ? palette.accentGold.opacity(palette.isDark ? 0.14 : 0.08) : palette.card)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(palette.hairline)
                                .frame(height: 0.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("report_heatmap_row_\(row.symbol)")
                }
            }
            .overlay(alignment: .trailing) {
                Rectangle()
                    .fill(palette.hairlineStrong)
                    .frame(width: 1)
            }

            // Horizontally Scrollable 13 Half-Hour Slots
            ScrollView(.horizontal, showsIndicators: true) {
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(slots, id: \.self) { slot in
                            let isSlotActive = slot == activeSlot
                            Button {
                                HapticsManager.shared.playChartScrubTick()
                                selectedBucketSlot = (selectedBucketSlot == slot) ? nil : slot
                                viewModel.selectedIntradaySlot = selectedBucketSlot
                            } label: {
                                Text(slot)
                                    .font(.system(size: 11, weight: isSlotActive ? .bold : .semibold, design: .monospaced))
                                    .optionTabularDigits()
                                    .foregroundStyle(isSlotActive ? palette.accentGold : palette.inkSecondary)
                                    .frame(width: slotCellWidth)
                                    .frame(height: headerHeight)
                                    .background(isSlotActive ? palette.accentGold.opacity(0.14) : palette.surfaceElevated)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    ForEach(rows) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<slots.count, id: \.self) { idx in
                                heatmapCellButton(
                                    row: row,
                                    slot: slots[idx],
                                    slotIndex: idx,
                                    maxCell: maxCell,
                                    activeSlot: activeSlot,
                                    rowHeight: rowHeight,
                                    fixedWidth: slotCellWidth
                                )
                            }
                        }
                    }
                }
            }
            .overlay(alignment: .trailing) {
                ZStack(alignment: .topTrailing) {
                    LinearGradient(
                        colors: [
                            palette.card.opacity(0.0),
                            palette.card.opacity(0.68)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 22)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.inkMuted.opacity(0.85))
                        .frame(width: 16, height: headerHeight)
                }
                .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func heatmapCellButton(
        row: DailyOptionTickerRow,
        slot: String,
        slotIndex: Int,
        maxCell: Double,
        activeSlot: String?,
        rowHeight: CGFloat,
        fixedWidth: CGFloat?
    ) -> some View {
        let val = slotIndex < row.intraday13Slots.count
            ? max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[slotIndex]))
            : 0.0
        let linear = HeatColorScale.clampUnit(val / maxCell)
        let calibratedRatio = pow(linear, 0.65)
        let isSelectedCell = inspectedHeatmapCell?.symbol == row.symbol && inspectedHeatmapCell?.slot == slot
        let isActiveCol = slot == activeSlot

        Button {
            HapticsManager.shared.playChartScrubTick()
            selectedBucketSlot = slot
            viewModel.selectedIntradaySlot = slot
            viewModel.focusSymbol(row.symbol, openSheet: false)
            inspectedHeatmapCell = HeatmapCellSelection(
                symbol: row.symbol,
                slot: slot,
                volumeTenK: val
            )
        } label: {
            Text(String(format: "%.1f", val))
                .font(.system(size: 11, weight: calibratedRatio >= 0.55 ? .semibold : .medium, design: .monospaced))
                .optionTabularDigits()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(HeatColorScale.intradaySlotForeground(ratio: calibratedRatio, palette: palette))
                .frame(maxWidth: fixedWidth == nil ? CGFloat.infinity : nil)
                .frame(width: fixedWidth, height: rowHeight)
                .background(HeatColorScale.intradaySlotFill(ratio: calibratedRatio, palette: palette))
                .overlay(
                    Rectangle()
                        .strokeBorder(
                            isSelectedCell
                                ? palette.accentGold
                                : (isActiveCol ? palette.accentGold.opacity(0.45) : palette.hairline.opacity(0.55)),
                            lineWidth: isSelectedCell ? 1.6 : 0.5
                        )
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Sheet Part 4 — Sort Bar, ETF Top 10 & Single-Stock Top 25

    private var reportSortControlBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.t("榜单排序", "SORT RANKINGS", lang))
                    .font(OptionTypography.eyebrow)
                    .tracking(isChinese ? 0.2 : 0.7)
                    .foregroundStyle(palette.inkMuted)

                Spacer()

                Text(
                    viewModel.reportSortAscending
                        ? L10n.t("升序排列", "Ascending", lang)
                        : L10n.t("降序排列", "Descending", lang)
                )
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    sortPill(key: .rank, title: L10n.t("默认排名", "Rank", lang), identifier: "report_sort_rank")
                    sortPill(key: .volume, title: L10n.t("成交量", "Vol", lang), identifier: "report_sort_volume")
                    sortPill(key: .premium, title: L10n.t("权利金", "Prem", lang), identifier: "report_sort_premium")
                    sortPill(key: .cpRatio, title: "CP", identifier: "report_sort_cp_ratio")
                    sortPill(key: .leapCPRatio, title: L10n.ReportText.colLeap(lang), identifier: "report_sort_leap_cp_ratio")
                    sortPill(key: .avgLotSize, title: L10n.ReportText.colAvgLot(lang), identifier: "report_sort_avg_lot_size")
                    sortPill(key: .volDelta20D, title: "20D Δ", identifier: "report_sort_vol_delta_20d")
                }
            }
        }
    }

    private func sortPill(key: ReportSortKey, title: String, identifier: String) -> some View {
        let isActive = viewModel.reportSortKey == key
        return Button {
            withAnimation(snappyAnimation) {
                viewModel.toggleReportSort(key)
            }
        } label: {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 12, weight: isActive ? .bold : .semibold))
                    .lineLimit(1)
                if isActive {
                    Image(systemName: viewModel.reportSortAscending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.accentGold)
                }
            }
            .foregroundStyle(isActive ? palette.heroInkText : palette.inkPrimary)
            .padding(.horizontal, 12)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? palette.heroInkSurface : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isActive ? palette.accentGold : palette.hairline, lineWidth: isActive ? 1.2 : 1.0)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func rankedLaneTableSection(
        title: String,
        rows: [DailyOptionTickerRow],
        laneAccent: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(laneAccent)
                    .frame(width: 3, height: 16)
                    .clipShape(RoundedRectangle(cornerRadius: 1.5, style: .continuous))
                sheetSubheader(title: title)
            }

            if rows.isEmpty {
                compactSectionEmptyHint(L10n.t("当前筛选下无匹配标的", "No matching symbols in this lane", lang))
            } else {
                VStack(spacing: 0) {
                    rankedTableHeader

                    ForEach(rows) { row in
                        if isRegularWidth {
                            wideRankedRow(row)
                        } else {
                            compactRankedRow(row)
                        }
                        HairlineDivider()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 1)
                )
            }
        }
    }

    private var rankedTableHeader: some View {
        Group {
            if isRegularWidth {
                HStack(spacing: 8) {
                    Text(L10n.ReportText.colRank(lang))
                        .frame(width: 32, alignment: .leading)
                    Text(L10n.ReportText.colSymbol(lang))
                        .frame(width: 68, alignment: .leading)
                    Text(L10n.ReportText.colVolume(lang))
                        .frame(width: 66, alignment: .trailing)
                    Text(L10n.ReportText.colCPRatio(lang))
                        .frame(width: 68, alignment: .trailing)
                    Text(L10n.ReportText.colLeap(lang))
                        .frame(width: 68, alignment: .trailing)
                    Text(L10n.ReportText.colAvgLot(lang))
                        .frame(width: 44, alignment: .trailing)
                    Text(L10n.ReportText.colTopContract(lang))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack(spacing: 6) {
                    Text("#")
                        .frame(width: 24, alignment: .leading)
                    Text(L10n.ReportText.colSymbol(lang))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(L10n.ReportText.colVolume(lang))
                        .frame(width: 54, alignment: .trailing)
                    Text("CP")
                        .frame(width: 54, alignment: .center)
                    Text(L10n.ReportText.colLeap(lang))
                        .frame(width: 54, alignment: .center)
                    Text(L10n.ReportText.colAvgLot(lang))
                        .frame(width: 32, alignment: .trailing)
                }
            }
        }
        .font(OptionTypography.eyebrow)
        .foregroundStyle(palette.inkSecondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(palette.surfaceElevated)
    }

    private func wideRankedRow(_ row: DailyOptionTickerRow) -> some View {
        let isFocused = row.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
        return HStack(spacing: 8) {
            Button {
                viewModel.focusSymbol(row.symbol, openSheet: true)
            } label: {
                HStack(spacing: 8) {
                    Text("\(row.rank)")
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkMuted)
                        .frame(width: 32, alignment: .leading)

                    HStack(spacing: 5) {
                        Text(row.symbol)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                        if isFocused {
                            Circle()
                                .fill(palette.accentGold)
                                .frame(width: 5, height: 5)
                        }
                    }
                    .frame(width: 68, alignment: .leading)

                    Text(formatPlainVol(row.volumeTenK))
                        .font(OptionTypography.monoTableBold)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkPrimary)
                        .frame(width: 66, alignment: .trailing)

                    Text(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))
                        .font(OptionTypography.monoTableBold)
                        .optionTabularDigits()
                        .foregroundStyle(cpCellForeground(row.cpRatio))
                        .padding(.horizontal, 6)
                        .frame(width: 68, alignment: .trailing)
                        .frame(height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(cpCellFill(row.cpRatio))
                        )

                    Text(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio))
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(cpCellForeground(row.leapCPRatio))
                        .padding(.horizontal, 6)
                        .frame(width: 68, alignment: .trailing)
                        .frame(height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(cpCellFill(row.leapCPRatio))
                        )

                    Text("\(row.avgLotSize)")
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 44, alignment: .trailing)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("report_row_\(row.symbol)")

            Spacer(minLength: 4)

            topContractButton(row)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: OptionTheme.minHitTarget)
        .background(isFocused ? palette.accentGold.opacity(palette.isDark ? 0.12 : 0.08) : Color.clear)
    }

    private func compactRankedRow(_ row: DailyOptionTickerRow) -> some View {
        let isFocused = row.symbol.uppercased() == viewModel.focusedSymbol.uppercased()
        let volDeltaColor = HeatColorScale.deltaVs20DAccent(deltaPct: row.volDelta20DPct, palette: palette)

        return VStack(alignment: .leading, spacing: 6) {
            // Primary metrics line — fits cleanly within 327pt on 375pt iPhone SE
            Button {
                viewModel.focusSymbol(row.symbol, openSheet: true)
            } label: {
                HStack(spacing: 6) {
                    Text("\(row.rank)")
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkMuted)
                        .frame(width: 24, alignment: .leading)

                    HStack(spacing: 4) {
                        Text(row.symbol)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                        if isFocused {
                            Circle()
                                .fill(palette.accentGold)
                                .frame(width: 5, height: 5)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text(formatPlainVol(row.volumeTenK))
                        .font(OptionTypography.monoTableBold)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkPrimary)
                        .frame(width: 54, alignment: .trailing)

                    Text(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))
                        .font(OptionTypography.monoTableBold)
                        .optionTabularDigits()
                        .foregroundStyle(cpCellForeground(row.cpRatio))
                        .frame(width: 54, alignment: .center)
                        .frame(height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(cpCellFill(row.cpRatio))
                        )

                    Text(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio))
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(cpCellForeground(row.leapCPRatio))
                        .frame(width: 54, alignment: .center)
                        .frame(height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(cpCellFill(row.leapCPRatio))
                        )

                    Text("\(row.avgLotSize)")
                        .font(OptionTypography.monoTable)
                        .optionTabularDigits()
                        .foregroundStyle(palette.inkSecondary)
                        .frame(width: 32, alignment: .trailing)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("report_row_\(row.symbol)")

            // Secondary line — premium, 20D delta & tappable Top Contract badge (sibling button!)
            HStack(spacing: 8) {
                Button {
                    viewModel.focusSymbol(row.symbol, openSheet: true)
                } label: {
                    HStack(spacing: 6) {
                        Text(OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions))
                            .font(OptionTypography.monoMicro)
                            .optionTabularDigits()
                            .foregroundStyle(palette.inkSecondary)

                        Text("20D \(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))")
                            .font(OptionTypography.monoMicro)
                            .optionTabularDigits()
                            .foregroundStyle(volDeltaColor)
                    }
                    .padding(.leading, 30)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                topContractButton(row)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(isFocused ? palette.accentGold.opacity(palette.isDark ? 0.12 : 0.08) : Color.clear)
    }

    private func topContractButton(_ row: DailyOptionTickerRow) -> some View {
        let isCall = row.topContractSide == .call
        let sideTint = isCall ? palette.bullishTerracotta : palette.bearishCobalt
        return Button {
            viewModel.openOptionChain(for: row.symbol)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(sideTint)
                    .frame(width: 5, height: 5)
                Text("\(row.topContract) · \(row.topContractDTE)")
                    .font(OptionTypography.monoContract)
                    .optionTabularDigits()
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(palette.inkMuted)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(sideTint.opacity(palette.isDark ? 0.14 : 0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(sideTint.opacity(0.32), lineWidth: 0.85)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("report_contract_\(row.symbol)")
    }

    private var reportEmptyFilterCard: some View {
        VStack(alignment: .center, spacing: 10) {
            Text(L10n.t("当前筛选下无匹配标的", "No matching tickers in Daily Sheet", lang))
                .font(OptionTypography.sectionTitle)
                .foregroundStyle(palette.inkPrimary)

            Text(
                L10n.t(
                    "0 / \(snapshot.allRankedRows.count) 个排位标的匹配当前搜索或观察台条件。",
                    "0 / \(snapshot.allRankedRows.count) ranked symbols match your active search or desk filter.",
                    lang
                )
            )
            .font(OptionTypography.caption)
            .optionTabularDigits()
            .foregroundStyle(palette.inkSecondary)
            .multilineTextAlignment(.center)

            Button {
                resetReportFilters()
            } label: {
                Text(L10n.FlowText.resetFilters(lang))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.accentGoldInk)
                    .padding(.horizontal, 16)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.accentGold)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 1)
        )
    }

    private var sheetFootnoteFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            HairlineDivider()
            Text(L10n.ReportText.leapFootnote(lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Text(L10n.BrandText.curatedFooter(lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkSecondary)
                Spacer()
                Text(snapshot.dataVersionLabel)
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.inkMuted)
            }
        }
    }

    // MARK: - Helpers

    private func trailingScrollGradientCue(
        fadeColor: Color,
        width: CGFloat = 28,
        showChevron: Bool = true
    ) -> some View {
        LinearGradient(
            colors: [
                fadeColor.opacity(0.0),
                fadeColor.opacity(0.76),
                fadeColor
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: width)
        .overlay(alignment: .trailing) {
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.inkMuted.opacity(0.75))
                    .padding(.trailing, 2)
            }
        }
        .allowsHitTesting(false)
    }

    private func sheetSubheader(title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(OptionTypography.cardTitle)
                .foregroundStyle(palette.inkPrimary)
            Spacer(minLength: 6)
            Text(L10n.BrandText.curatedBy(lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
    }

    private func compactSectionEmptyHint(_ message: String) -> some View {
        Text(message)
            .font(OptionTypography.caption)
            .foregroundStyle(palette.inkMuted)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
    }

    private func cpCellFill(_ ratio: Double) -> Color {
        if palette.isDark {
            guard ratio.isFinite, ratio > 0 else { return palette.surfaceElevated }
            let normalized = HeatColorScale.clampUnit(log1p(ratio) / log1p(10.0))
            if ratio >= 5.0 {
                return palette.bullishTerracotta.opacity(0.28 + normalized * 0.34)
            }
            return palette.bearishCobalt.opacity(0.14 + normalized * 0.56)
        }
        return HeatColorScale.sheetCPRatioFill(cpRatio: ratio)
    }

    private func cpCellForeground(_ ratio: Double) -> Color {
        if palette.isDark {
            guard ratio.isFinite, ratio > 0 else { return palette.inkSecondary }
            let normalized = HeatColorScale.clampUnit(log1p(ratio) / log1p(10.0))
            return normalized >= 0.45 ? Color(hex: 0xFFFFFF) : palette.inkPrimary
        }
        return HeatColorScale.sheetCPRatioForeground(cpRatio: ratio)
    }

    private func formatPlainVol(_ value: Double) -> String {
        let safe = max(0.0, OptionAnalyticsEngine.finite(value))
        let raw = String(format: "%.1f", safe)
        let parts = raw.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let intPart = String(parts.first ?? "0")
        let fracPart = parts.count > 1 ? String(parts[1]) : "0"
        var grouped = ""
        for (idx, ch) in intPart.reversed().enumerated() {
            if idx > 0 && idx % 3 == 0 {
                grouped.append(",")
            }
            grouped.append(ch)
        }
        return "\(String(grouped.reversed())).\(fracPart)"
    }

    private func resetReportFilters() {
        HapticsManager.shared.playFilterToggle()
        withAnimation(editorialAnimation) {
            viewModel.reportSearchQuery = ""
            viewModel.reportLaneFilter = nil
            viewModel.activeDeskFilterID = nil
            viewModel.reportSortKey = .rank
            viewModel.reportSortAscending = false
        }
    }

    private func copyDigestToClipboard() {
        UIPasteboard.general.string = viewModel.textDigest(language: lang)
        HapticsManager.shared.playExportSuccess()
        withAnimation(snappyAnimation) {
            didCopyDigest = true
        }
    }
}

// MARK: - Local Supporting Models

private struct HeatmapCellSelection: Equatable, Sendable {
    let symbol: String
    let slot: String
    let volumeTenK: Double
}
