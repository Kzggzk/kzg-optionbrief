import Foundation
import SwiftUI

// MARK: - RotationView (Lens 06: 4-Quadrant Symbol Rotation & 3-Step Momentum Drilldown)

@MainActor
public struct RotationView: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedScatterSymbol: String? = nil
    @State private var activeDrillStep: Int = 1
    @State private var showAllWarming: Bool = false
    @State private var showAllCooling: Bool = false
    @State private var showVelocityTrails: Bool = true
    @State private var showLaneCentroids: Bool = true
    @State private var isCoreZoomed: Bool = false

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

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var analytics: RotationAnalyticsResult {
        viewModel.rotationAnalytics
    }

    private var scatterRows: [DailyOptionTickerRow] {
        viewModel.filteredRotationRows
    }

    private var topVelocityTrails: [RotationVelocityTrail] {
        let allTrails = OptionAnalyticsEngine.rotationVelocityTrails(rows: scatterRows)
        let sorted = allTrails.sorted { lhs, rhs in
            let lv = OptionAnalyticsEngine.finite(lhs.velocityMagnitude)
            let rv = OptionAnalyticsEngine.finite(rhs.velocityMagnitude)
            if lv != rv { return lv > rv }
            return lhs.symbol < rhs.symbol
        }
        var selected = Array(sorted.prefix(12))
        if let sym = selectedScatterSymbol,
           selected.contains(where: { $0.symbol.caseInsensitiveCompare(sym) == .orderedSame }) == false,
           let match = sorted.first(where: { $0.symbol.caseInsensitiveCompare(sym) == .orderedSame }) {
            selected.append(match)
        }
        return selected
    }

    private var scatterLaneCentroids: [LaneCentroid] {
        OptionAnalyticsEngine.laneCentroids(rows: scatterRows)
    }

    private var activeCalloutRow: DailyOptionTickerRow? {
        if let sym = selectedScatterSymbol,
           let match = scatterRows.first(where: { $0.symbol.caseInsensitiveCompare(sym) == .orderedSame }) {
            return match
        }
        return nil
    }

    private var focusedRow: DailyOptionTickerRow? {
        viewModel.focusedTickerRow ?? analytics.warmingRanked.first ?? viewModel.snapshot.allRankedRows.first
    }

    private var momentumQueueRows: [DailyOptionTickerRow] {
        // Canonical 18-ticker momentum queue prioritizing major indices, top ETFs, and leading single stocks
        let all = viewModel.snapshot.allRankedRows
        let indexSlice = Array(viewModel.snapshot.indexRows.prefix(3))
        let etfSlice = Array(viewModel.snapshot.etfRows.prefix(9))
        let stockSlice = Array(viewModel.snapshot.stockRows.prefix(6))
        var seen = Set<String>()
        var combined: [DailyOptionTickerRow] = []
        for row in (indexSlice + etfSlice + stockSlice + all) {
            let key = row.symbol.uppercased()
            if seen.contains(key) == false {
                seen.insert(key)
                combined.append(row)
            }
            if combined.count >= 18 { break }
        }
        return combined
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                headerAndFiltersSection
                breadthAndExtremesSection
                quadrantAndScatterSection
                confirmationAndAccelerationSection
                warmingVsCoolingSection
                momentumDrilldownSection
            }
            .padding(.horizontal, isRegularWidth ? OptionTheme.horizontalPadding : OptionTheme.compactHorizontalPadding)
            .padding(.vertical, 12)
        }
        .background(palette.canvas)
        .accessibilityIdentifier("rotation_view_root")
    }

    // MARK: - 1. Header & Lane Filter Bar

    private var headerAndFiltersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.RotationText.title(lang))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Text(L10n.RotationText.subtitle(lang))
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                EditorialBadge(
                    "\(analytics.totalCount) \(L10n.t("标的", "symbols", lang))",
                    tone: .gold,
                    isMonospaced: true
                )
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    laneFilterChip(label: L10n.t("全市场", "All Lanes", lang), lane: nil, id: "rotation_lane_all")
                    ForEach(OptionAssetLane.allCases) { lane in
                        laneFilterChip(
                            label: isChinese ? lane.titleZH : lane.titleEN,
                            lane: lane,
                            id: "rotation_lane_\(lane.rawValue)"
                        )
                    }

                    if let desk = viewModel.activeDesk {
                        Button {
                            HapticsManager.shared.playFilterToggle()
                            viewModel.activeDeskFilterID = nil
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: desk.iconName)
                                    .font(.system(size: 11, weight: .semibold))
                                Text(desk.name)
                                    .font(OptionTypography.eyebrow)
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(palette.accentGoldInk)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 36)
                            .background(Capsule().fill(palette.accentGold))
                        }
                        .buttonStyle(.plain)
                    }

                    if let quad = viewModel.rotationQuadrantFilter {
                        Button {
                            viewModel.toggleRotationQuadrant(quad)
                        } label: {
                            HStack(spacing: 4) {
                                Text(isChinese ? quad.titleZH : quad.titleEN)
                                    .font(OptionTypography.eyebrow)
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            .foregroundStyle(palette.inkPrimary)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 36)
                            .background(
                                Capsule().fill(palette.surfaceElevated)
                            )
                            .overlay(
                                Capsule().strokeBorder(palette.accentGold, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("rotation_clear_quadrant_btn")
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func laneFilterChip(label: String, lane: OptionAssetLane?, id: String) -> some View {
        let isSelected = viewModel.rotationLaneFilter == lane
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                viewModel.rotationLaneFilter = lane
                selectedScatterSymbol = nil
            }
        } label: {
            Text(label)
                .font(OptionTypography.eyebrow)
                .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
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

    // MARK: - 2. Breadth & Extremes Strip

    private var breadthAndExtremesSection: some View {
        let topThreeLeaders = analytics.warmingRanked.prefix(3).map(\.symbol).joined(separator: " / ")
        let premLeadRow = analytics.premiumAccelerationLeader
        let premLeadValue = premLeadRow.map {
            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPct($0.premDelta20DPct))"
        } ?? "—"
        let callLeadText = analytics.callLead.map {
            "\($0.symbol) CP \(OptionAnalyticsEngine.safeFormatCP($0.cpRatio))"
        } ?? "—"
        let putDefenseText = analytics.putDefenseLead.map {
            "\($0.symbol) CP \(OptionAnalyticsEngine.safeFormatCP($0.cpRatio))"
        } ?? "—"
        let premDollarText = premLeadRow.map {
            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions))"
        } ?? "—"

        let narrative: String = {
            let pSym = premLeadRow?.symbol ?? "—"
            let cSym = analytics.callLead?.symbol ?? "—"
            let dSym = analytics.putDefenseLead?.symbol ?? "—"
            if isChinese {
                return "升温广度：\(analytics.warmCount) 个升温 vs \(analytics.coolCount) 个降温。权利金领跑落在 \(pSym)；CP 极端分别为 \(cSym) 与 \(dSym)。"
            } else {
                return "Warming breadth: \(analytics.warmCount) warming vs \(analytics.coolCount) cooling. Premium leadership sits in \(pSym); CP extremes are \(cSym) and \(dSym)."
            }
        }()

        let kpiColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: isRegularWidth ? 4 : 2)
        let extremeColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: isRegularWidth ? 3 : 1)

        return VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: kpiColumns, spacing: 10) {
                rotationKPITile(
                    eyebrow: L10n.RotationText.breadth(lang),
                    value: OptionAnalyticsEngine.safeFormatPct(analytics.breadthPct, decimals: 1, showPlus: false),
                    detail: "\(L10n.t("净扩散", "Net", lang)) \(analytics.netBreadth >= 0 ? "+\(analytics.netBreadth)" : "\(analytics.netBreadth)")",
                    valueColor: analytics.breadthPct >= 50 ? palette.bullishTerracotta : palette.bearishCobalt,
                    accent: analytics.breadthPct >= 50 ? .terracotta : .cobalt
                )

                rotationKPITile(
                    eyebrow: L10n.RotationText.warmCool(lang),
                    value: "\(analytics.warmCount) / \(analytics.coolCount)",
                    detail: "\(analytics.totalCount) \(L10n.t("已统计", "tracked", lang))",
                    valueColor: palette.inkPrimary,
                    accent: .gold
                )

                Button {
                    if let first = analytics.warmingRanked.first {
                        viewModel.focusSymbol(first.symbol, openSheet: true)
                    }
                } label: {
                    rotationKPITile(
                        eyebrow: L10n.RotationText.topLeaders(lang),
                        value: topThreeLeaders.isEmpty ? "—" : topThreeLeaders,
                        detail: analytics.warmingRanked.first.map {
                            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
                        } ?? "—",
                        valueColor: palette.inkPrimary,
                        accent: .terracotta
                    )
                }
                .buttonStyle(.plain)

                Button {
                    if let lead = premLeadRow {
                        viewModel.focusSymbol(lead.symbol, openSheet: true)
                    }
                } label: {
                    rotationKPITile(
                        eyebrow: L10n.RotationText.premiumLead(lang),
                        value: premLeadValue,
                        detail: premLeadRow.map {
                            OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions)
                        } ?? "—",
                        valueColor: palette.bullishTerracotta,
                        accent: .gold
                    )
                }
                .buttonStyle(.plain)
            }

            Text(narrative)
                .font(OptionTypography.body)
                .foregroundStyle(palette.inkSecondary)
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

            LazyVGrid(columns: extremeColumns, spacing: 10) {
                Button {
                    if let row = analytics.callLead {
                        viewModel.focusSymbol(row.symbol, openSheet: true)
                    }
                } label: {
                    extremeRailCard(
                        eyebrow: L10n.RotationText.callLead(lang),
                        value: callLeadText,
                        trailingHint: analytics.callLead.map { OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct) } ?? "",
                        accent: .terracotta,
                        valueColor: palette.bullishTerracotta
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rotation_extreme_call_lead")

                Button {
                    if let row = analytics.putDefenseLead {
                        viewModel.focusSymbol(row.symbol, openSheet: true)
                    }
                } label: {
                    extremeRailCard(
                        eyebrow: L10n.RotationText.putDefense(lang),
                        value: putDefenseText,
                        trailingHint: analytics.putDefenseLead.map { OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct) } ?? "",
                        accent: .cobalt,
                        valueColor: palette.bearishCobalt
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rotation_extreme_put_defense")

                Button {
                    if let row = premLeadRow {
                        viewModel.focusSymbol(row.symbol, openSheet: true)
                    }
                } label: {
                    extremeRailCard(
                        eyebrow: L10n.t("权利金领衔", "Premium Leader", lang),
                        value: premDollarText,
                        trailingHint: premLeadRow.map { OptionAnalyticsEngine.safeFormatPct($0.premDelta20DPct) } ?? "",
                        accent: .gold,
                        valueColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rotation_extreme_prem_lead")
            }
        }
    }

    private func rotationKPITile(
        eyebrow: String,
        value: String,
        detail: String,
        valueColor: Color,
        accent: EditorialAccentBarStyle
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow.uppercased())
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(detail)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
        }
        .editorialCard(accent: accent, padding: 12)
    }

    private func extremeRailCard(
        eyebrow: String,
        value: String,
        trailingHint: String,
        accent: EditorialAccentBarStyle,
        valueColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(eyebrow.uppercased())
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 4)

                if trailingHint.isEmpty == false {
                    Text(trailingHint)
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(palette.surfaceElevated)
                        )
                }
            }

            HStack(alignment: .center, spacing: 6) {
                Text(value)
                    .font(OptionTypography.kpiCompact)
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.inkMuted)
            }
        }
        .frame(minHeight: OptionTheme.minHitTarget)
        .editorialCard(accent: accent, padding: 11)
    }

    // MARK: - 3. 4-Quadrant Filter Cards & Interactive Collision-Free Scatter Plot

    private var quadrantAndScatterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.RotationText.rotationQuadrant(lang))
                        .font(OptionTypography.sheetTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Text(L10n.RotationText.quadrantGuide(lang))
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkSecondary)
                }
                Spacer(minLength: 8)
                if let lead = analytics.bothWarming.first {
                    EditorialBadge(lead.symbol, tone: .bullish, isMonospaced: true)
                }
            }

            let quadColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: isRegularWidth ? 4 : 2)
            LazyVGrid(columns: quadColumns, spacing: 10) {
                quadrantCard(
                    quadrant: .bothWarming,
                    title: L10n.RotationText.bothWarming(lang),
                    count: analytics.bothWarming.count,
                    leader: analytics.bothWarming.first?.symbol ?? "—",
                    accent: .terracotta,
                    toneColor: palette.bullishTerracotta,
                    id: "rotation_quad_bothWarming"
                )
                quadrantCard(
                    quadrant: .premiumFirst,
                    title: L10n.RotationText.premiumFirst(lang),
                    count: analytics.premiumFirst.count,
                    leader: analytics.premiumFirst.first?.symbol ?? "—",
                    accent: .gold,
                    toneColor: palette.isDark ? palette.accentGold : palette.accentGoldSoft,
                    id: "rotation_quad_premiumFirst"
                )
                quadrantCard(
                    quadrant: .volumeFirst,
                    title: L10n.RotationText.volumeFirst(lang),
                    count: analytics.volumeFirst.count,
                    leader: analytics.volumeFirst.first?.symbol ?? "—",
                    accent: .emerald,
                    toneColor: palette.positiveEmerald,
                    id: "rotation_quad_volumeFirst"
                )
                quadrantCard(
                    quadrant: .bothCooling,
                    title: L10n.RotationText.bothCooling(lang),
                    count: analytics.bothCooling.count,
                    leader: analytics.bothCooling.first?.symbol ?? "—",
                    accent: .cobalt,
                    toneColor: palette.bearishCobalt,
                    id: "rotation_quad_bothCooling"
                )
            }

            // Interactive Symlog Collision-Repelled Canvas Scatter Plot (v1.03 Trails, Centroids & Zoom)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(L10n.t("量能 × 权利金 20D 轮动散点图", "Volume × Premium 20D Rotation Scatter", lang))
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    Text(L10n.t("点按气泡查看详情", "Tap bubble to inspect", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }

                // 3 Sleek Scatter Chart Control Toggles: Trails · Centroids · Zoom 1× / 2×
                HStack(spacing: 6) {
                    scatterControlToggleButton(
                        title: L10n.t("速度轨迹", "Trails", lang),
                        systemImage: "arrow.up.right.circle.fill",
                        isActive: showVelocityTrails,
                        isStrongHighlight: false,
                        id: "rotation_trails_toggle"
                    ) {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                            showVelocityTrails.toggle()
                        }
                    }

                    scatterControlToggleButton(
                        title: L10n.t("通道质心", "Centroids", lang),
                        systemImage: "diamond.fill",
                        isActive: showLaneCentroids,
                        isStrongHighlight: false,
                        id: "rotation_centroids_toggle"
                    ) {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                            showLaneCentroids.toggle()
                        }
                    }

                    scatterControlToggleButton(
                        title: isCoreZoomed
                            ? L10n.t("缩放 2×", "Zoom 2×", lang)
                            : L10n.t("缩放 1×", "Zoom 1×", lang),
                        systemImage: isCoreZoomed ? "minus.magnifyingglass" : "plus.magnifyingglass",
                        isActive: isCoreZoomed,
                        isStrongHighlight: true,
                        id: "rotation_zoom_toggle"
                    ) {
                        HapticsManager.shared.playFilterToggle()
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.editorialSpring) {
                            isCoreZoomed.toggle()
                        }
                    }

                    Spacer(minLength: 0)
                }

                RotationScatterCanvas(
                    rows: scatterRows,
                    trails: showVelocityTrails ? topVelocityTrails : [],
                    centroids: showLaneCentroids ? scatterLaneCentroids : [],
                    showTrails: showVelocityTrails,
                    showCentroids: showLaneCentroids,
                    isCoreZoomed: isCoreZoomed,
                    focusedSymbol: viewModel.focusedSymbol,
                    selectedSymbol: selectedScatterSymbol,
                    palette: palette,
                    language: lang,
                    onSelectRow: { row in
                        HapticsManager.shared.playTickerFocus()
                        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                            selectedScatterSymbol = row.symbol
                        }
                        viewModel.focusSymbol(row.symbol, openSheet: false)
                    }
                )
                .frame(height: isRegularWidth ? 360 : 300)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(isCoreZoomed ? palette.accentGold : palette.hairlineStrong, lineWidth: isCoreZoomed ? 1.25 : 1)
                )
                .accessibilityIdentifier("rotation_scatter_canvas")

                if let selected = activeCalloutRow {
                    scatterCalloutCard(for: selected)
                        .transition(.opacity)
                }

                HStack(spacing: 8) {
                    Text(
                        isCoreZoomed
                            ? L10n.t("核心区 ±60% 聚焦 · X量能 / Y权利金", "Core ±60% Zoom · X Vol Δ / Y Prem Δ", lang)
                            : L10n.t("X:量能20D · Y:权利金20D (对数)", "X: Vol Δ · Y: Prem Δ (symlog)", lang)
                    )
                    if showVelocityTrails {
                        Text("· ↗3D")
                            .foregroundStyle(palette.bullishTerracotta)
                    }
                    if showLaneCentroids {
                        Text(L10n.t("· ◆质心", "· ◆Centroid", lang))
                            .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    }
                    Spacer(minLength: 4)
                    Text(L10n.t("气泡:权利金", "Size: Notional", lang))
                }
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private func scatterControlToggleButton(
        title: String,
        systemImage: String,
        isActive: Bool,
        isStrongHighlight: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        let fgColor: Color
        let iconColor: Color
        let bgColor: Color
        let borderColor: Color

        if isActive && isStrongHighlight {
            fgColor = palette.accentGoldInk
            iconColor = palette.accentGoldInk
            bgColor = palette.accentGold
            borderColor = palette.accentGold
        } else if isActive {
            fgColor = palette.inkPrimary
            iconColor = palette.isDark ? palette.accentGold : palette.accentGoldSoft
            bgColor = palette.accentGold.opacity(palette.isDark ? 0.20 : 0.14)
            borderColor = palette.accentGold
        } else {
            fgColor = palette.inkMuted
            iconColor = palette.inkMuted
            bgColor = palette.surfaceElevated
            borderColor = palette.hairline
        }

        return Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(iconColor)
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(fgColor)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 34)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(bgColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isActive ? 1.1 : 1.0)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func quadrantCard(
        quadrant: RotationQuadrant,
        title: String,
        count: Int,
        leader: String,
        accent: EditorialAccentBarStyle,
        toneColor: Color,
        id: String
    ) -> some View {
        let isSelected = viewModel.rotationQuadrantFilter == quadrant
        return Button {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                viewModel.toggleRotationQuadrant(quadrant)
                selectedScatterSymbol = nil
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(isSelected ? toneColor : palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.accentGold)
                    }
                }
                Text("\(count)")
                    .font(OptionTypography.kpiFigure)
                    .monospacedDigit()
                    .foregroundStyle(toneColor)
                Text("\(L10n.t("领跑", "Lead", lang)) · \(leader)")
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
            }
            .frame(minHeight: OptionTheme.minHitTarget)
            .editorialCard(
                accent: accent,
                padding: 11,
                cornerRadius: 10,
                isSelected: isSelected,
                backgroundOverride: isSelected ? palette.surfaceElevated : palette.card
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func scatterCalloutCard(for row: DailyOptionTickerRow) -> some View {
        let quadColor = HeatColorScale.quadrantAccent(
            volDeltaPct: row.volDelta20DPct,
            premDeltaPct: row.premDelta20DPct,
            palette: palette
        )
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(quadColor)
                    .frame(width: 10, height: 10)
                Text(row.symbol)
                    .font(OptionTypography.sheetTitle)
                    .foregroundStyle(palette.inkPrimary)
                EditorialBadge(
                    isChinese ? row.quadrant.titleZH : row.quadrant.titleEN,
                    tone: row.quadrant == .bothWarming ? .bullish : (row.quadrant == .bothCooling ? .bearish : .gold)
                )
                Spacer(minLength: 6)
                Button {
                    viewModel.openSymbolFocus(row.symbol)
                } label: {
                    HStack(spacing: 4) {
                        Text(L10n.t("打开标的镜头", "Open Lens", lang))
                            .font(OptionTypography.eyebrow)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(palette.accentGoldInk)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.accentGold)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rotation_callout_open_lens")
            }

            HStack(spacing: 12) {
                calloutMiniMetric(
                    label: L10n.t("量能 20D", "Vol Δ", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct),
                    color: row.volDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                )
                calloutMiniMetric(
                    label: L10n.t("权利金 20D", "Prem Δ", lang),
                    value: OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct),
                    color: row.premDelta20DPct >= 0 ? palette.bullishTerracotta : palette.bearishCobalt
                )
                calloutMiniMetric(
                    label: "CP",
                    value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                    color: HeatColorScale.cpRatioAccent(cpRatio: row.cpRatio, palette: palette)
                )
                calloutMiniMetric(
                    label: L10n.t("权利金", "Notional", lang),
                    value: OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions),
                    color: palette.inkPrimary
                )
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.goldHairline, lineWidth: 1.2)
        )
    }

    private func calloutMiniMetric(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 4. Capital Confirmation & Premium Acceleration Strips

    private var confirmationAndAccelerationSection: some View {
        let confirmLead = analytics.bothWarming.first.map {
            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
        } ?? "—"
        let volOnlyNames = analytics.volumeFirst.prefix(4).map(\.symbol).joined(separator: " / ")
        let premFirstNames = analytics.premiumFirst.prefix(3).map(\.symbol).joined(separator: " / ")

        let premFastLead = analytics.premiumAccelerationLeader
        let volFastLead = analytics.volumeAccelerationLeader
        let accelHeadline: String = {
            if analytics.volumeFastCount >= analytics.premiumFastCount, let vLead = volFastLead {
                return isChinese
                    ? "成交加速领先 \(vLead.symbol) \(String(format: "%.1fpt", analytics.volumeAccelerationSpreadPt))"
                    : "Volume speed leads: \(vLead.symbol) \(String(format: "%.1fpt", analytics.volumeAccelerationSpreadPt))"
            } else if let pLead = premFastLead {
                return isChinese
                    ? "权利金加速领先 \(pLead.symbol) +\(String(format: "%.1fpt", analytics.premiumAccelerationSpreadPt))"
                    : "Premium speed leads: \(pLead.symbol) +\(String(format: "%.1fpt", analytics.premiumAccelerationSpreadPt))"
            }
            return L10n.t("量价同步演进", "Balanced acceleration", lang)
        }()

        let stripColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: isRegularWidth ? 4 : 2)

        return VStack(spacing: 12) {
            // Capital Confirmation
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.RotationText.capitalConfirmation(lang).uppercased())
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.inkMuted)
                        Text(confirmLead)
                            .font(OptionTypography.sheetTitle)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                    }
                    Spacer()
                    EditorialBadge(
                        OptionAnalyticsEngine.safeFormatPct(analytics.capitalConfirmationRatePct, decimals: 1, showPlus: false),
                        tone: .bullish,
                        isMonospaced: true
                    )
                }

                LazyVGrid(columns: stripColumns, spacing: 8) {
                    miniStatTile(
                        title: L10n.t("确认率", "Confirmed", lang),
                        value: OptionAnalyticsEngine.safeFormatPct(analytics.capitalConfirmationRatePct, decimals: 1, showPlus: false),
                        sub: "\(analytics.bothWarming.count)/\(analytics.warmCount) \(L10n.t("升温标的", "warming", lang))",
                        color: palette.bullishTerracotta
                    )
                    miniStatTile(
                        title: L10n.t("仅量升", "Volume-Only", lang),
                        value: "\(analytics.volumeFirst.count)",
                        sub: volOnlyNames.isEmpty ? "—" : volOnlyNames,
                        color: palette.positiveEmerald
                    )
                    miniStatTile(
                        title: L10n.t("资金先行", "Premium-First", lang),
                        value: "\(analytics.premiumFirst.count)",
                        sub: premFirstNames.isEmpty ? "—" : premFirstNames,
                        color: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                    miniStatTile(
                        title: L10n.t("净扩散", "Net Breadth", lang),
                        value: analytics.netBreadth >= 0 ? "+\(analytics.netBreadth)" : "\(analytics.netBreadth)",
                        sub: "\(analytics.warmCount) / \(analytics.coolCount)",
                        color: palette.inkPrimary
                    )
                }
            }
            .editorialCard(accent: .terracotta, padding: 13)

            // Premium Acceleration
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("资金加速度", "PREMIUM ACCELERATION", lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text(accelHeadline)
                        .font(OptionTypography.sheetTitle)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                }

                LazyVGrid(columns: stripColumns, spacing: 8) {
                    miniStatTile(
                        title: L10n.t("资金更快", "Premium Faster", lang),
                        value: premFastLead.map { "\($0.symbol) +\(String(format: "%.1fpt", analytics.premiumAccelerationSpreadPt))" } ?? "—",
                        sub: premFastLead.map {
                            "P \(OptionAnalyticsEngine.safeFormatPct($0.premDelta20DPct)) / V \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
                        } ?? "—",
                        color: palette.bullishTerracotta
                    )
                    miniStatTile(
                        title: L10n.t("成交更快", "Volume Faster", lang),
                        value: volFastLead.map { "\($0.symbol) \(String(format: "%.1fpt", analytics.volumeAccelerationSpreadPt))" } ?? "—",
                        sub: volFastLead.map {
                            "P \(OptionAnalyticsEngine.safeFormatPct($0.premDelta20DPct)) / V \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
                        } ?? "—",
                        color: palette.bearishCobalt
                    )
                    miniStatTile(
                        title: L10n.t("同向数量", "Same Direction", lang),
                        value: "\(analytics.sameDirectionCount)/\(analytics.totalCount)",
                        sub: L10n.t("量与权利金同升或同降", "Volume & prem aligned", lang),
                        color: palette.inkPrimary
                    )
                    miniStatTile(
                        title: L10n.t("加速分裂", "Accel Split", lang),
                        value: "\(analytics.premiumFastCount) / \(analytics.volumeFastCount)",
                        sub: L10n.t("资金快 / 成交快", "Prem-fast / Vol-fast", lang),
                        color: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                }
            }
            .editorialCard(accent: .gold, padding: 13)
        }
    }

    private func miniStatTile(title: String, value: String, sub: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.monoMetric)
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(sub)
                .font(OptionTypography.monoMicro)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    // MARK: - 5. Warming vs Cooling Ranked Sparkline Lists

    @ViewBuilder
    private var warmingVsCoolingSection: some View {
        if isRegularWidth {
            HStack(alignment: .top, spacing: 12) {
                rankedListCard(
                    title: L10n.RotationText.warmingList(lang),
                    rows: analytics.warmingRanked,
                    isWarming: true,
                    showAll: $showAllWarming
                )
                rankedListCard(
                    title: L10n.RotationText.coolingList(lang),
                    rows: analytics.coolingRanked,
                    isWarming: false,
                    showAll: $showAllCooling
                )
            }
        } else {
            VStack(spacing: 12) {
                rankedListCard(
                    title: L10n.RotationText.warmingList(lang),
                    rows: analytics.warmingRanked,
                    isWarming: true,
                    showAll: $showAllWarming
                )
                rankedListCard(
                    title: L10n.RotationText.coolingList(lang),
                    rows: analytics.coolingRanked,
                    isWarming: false,
                    showAll: $showAllCooling
                )
            }
        }
    }

    private func rankedListCard(
        title: String,
        rows: [DailyOptionTickerRow],
        isWarming: Bool,
        showAll: Binding<Bool>
    ) -> some View {
        let limit = showAll.wrappedValue ? rows.count : min(rows.count, 7)
        let displayed = Array(rows.prefix(limit))
        let lineColor = isWarming ? palette.bullishTerracotta : palette.bearishCobalt

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                EditorialBadge(
                    "\(rows.count) \(L10n.t("个", "", lang))".trimmingCharacters(in: .whitespaces),
                    tone: isWarming ? .bullish : .bearish,
                    isMonospaced: true
                )
            }

            if displayed.isEmpty {
                Text(L10n.t("当前筛选下无匹配标的", "No symbols in this bucket under current filter.", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkMuted)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(displayed.enumerated()), id: \.element.id) { idx, row in
                        Button {
                            viewModel.focusSymbol(row.symbol, openSheet: true)
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.symbol)
                                        .font(OptionTypography.cardTitle)
                                        .foregroundStyle(palette.inkPrimary)
                                    Text("\(OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions)) · \(OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct))")
                                        .font(OptionTypography.monoMicro)
                                        .monospacedDigit()
                                        .foregroundStyle(palette.inkSecondary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .frame(minWidth: 108, alignment: .leading)

                                Spacer(minLength: 4)

                                RotationSparklineCanvas(
                                    values: row.sparkline60D,
                                    strokeColor: lineColor,
                                    fillColor: lineColor.opacity(palette.isDark ? 0.20 : 0.14)
                                )
                                .frame(width: 78, height: 26)

                                Text(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))
                                    .font(OptionTypography.monoMetric)
                                    .monospacedDigit()
                                    .foregroundStyle(lineColor)
                                    .frame(minWidth: 68, alignment: .trailing)
                            }
                            .padding(.vertical, 10)
                            .frame(minHeight: 50)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("rotation_rank_row_\(row.symbol)")

                        if idx < displayed.count - 1 {
                            HairlineDivider()
                        }
                    }
                }
            }

            if rows.count > 7 {
                Button {
                    HapticsManager.shared.playFilterToggle()
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                        showAll.wrappedValue.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(showAll.wrappedValue
                             ? L10n.t("收起至前 7 名", "Show Top 7", lang)
                             : L10n.t("展开全部 \(rows.count) 个", "Show All \(rows.count)", lang))
                            .font(OptionTypography.eyebrow)
                        Image(systemName: showAll.wrappedValue ? "chevron.up" : "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.surfaceElevated)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .editorialCard(accent: isWarming ? .terracotta : .cobalt, padding: 13)
    }

    // MARK: - 6. 3-Step Momentum Drilldown & 18-Ticker Momentum Queue

    private var momentumDrilldownSection: some View {
        let queue = momentumQueueRows
        let activeFocus = focusedRow
        let focusQueueIndex: Int? = activeFocus.flatMap { target in
            queue.firstIndex { $0.symbol.caseInsensitiveCompare(target.symbol) == .orderedSame }
        }
        let warmQueueCount = queue.filter { $0.volDelta20DPct > 5.0 }.count
        let coolQueueCount = queue.filter { $0.volDelta20DPct < -5.0 }.count
        let queuePremAnchor = queue.max { $0.premiumMillions < $1.premiumMillions }
        let queueCPLead = queue.max { $0.cpRatio < $1.cpRatio }

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("核心标的动量", "Core Symbol Momentum", lang))
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                Text(L10n.t("三步钻取：轮动位置 → 标的镜头 → 18 标的动量队列。", "3-step drilldown: Rotation → Symbol Lens → 18-ticker Momentum Queue.", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            }

            // 3-Step Interactive Stepper Bar
            HStack(spacing: 8) {
                drillStepPill(
                    step: 0,
                    number: "01",
                    title: L10n.t("轮动位置", "Rotation", lang),
                    subtitle: activeFocus.map { isChinese ? $0.quadrant.titleZH : $0.quadrant.titleEN } ?? "—"
                )
                drillStepPill(
                    step: 1,
                    number: "02",
                    title: L10n.t("标的镜头", "Symbol Lens", lang),
                    subtitle: activeFocus.map { "\($0.symbol) · \(isChinese ? $0.lane.titleZH : $0.lane.titleEN)" } ?? "—"
                )
                drillStepPill(
                    step: 2,
                    number: "03",
                    title: L10n.t("动量队列", "Queue", lang),
                    subtitle: focusQueueIndex.map { "#\($0 + 1)/\(queue.count)" } ?? "\(queue.count) \(L10n.t("只", "rows", lang))"
                )
            }

            // Inline Focused Symbol Monograph Card
            if let row = activeFocus {
                inlineFocusedSymbolCard(row: row)
            }

            // 18-Ticker Momentum Queue Summary & 2-Column Grid
            VStack(alignment: .leading, spacing: 10) {
                let qSumCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegularWidth ? 4 : 2)
                LazyVGrid(columns: qSumCols, spacing: 8) {
                    miniStatTile(
                        title: L10n.t("升温队列", "Warming Queue", lang),
                        value: "\(warmQueueCount)/\(queue.count)",
                        sub: queue.max(by: { $0.volDelta20DPct < $1.volDelta20DPct }).map {
                            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
                        } ?? "—",
                        color: palette.bullishTerracotta
                    )
                    miniStatTile(
                        title: L10n.t("降温队列", "Cooling Queue", lang),
                        value: "\(coolQueueCount)/\(queue.count)",
                        sub: queue.min(by: { $0.volDelta20DPct < $1.volDelta20DPct }).map {
                            "\($0.symbol) \(OptionAnalyticsEngine.safeFormatPct($0.volDelta20DPct))"
                        } ?? "—",
                        color: palette.bearishCobalt
                    )
                    miniStatTile(
                        title: L10n.t("权利金锚点", "Premium Anchor", lang),
                        value: queuePremAnchor?.symbol ?? "—",
                        sub: queuePremAnchor.map { OptionAnalyticsEngine.safeFormatPremium(millions: $0.premiumMillions) } ?? "—",
                        color: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                    )
                    miniStatTile(
                        title: L10n.t("CP 领头", "CP Lead", lang),
                        value: queueCPLead?.symbol ?? "—",
                        sub: queueCPLead.map { "CP \(OptionAnalyticsEngine.safeFormatCP($0.cpRatio))" } ?? "—",
                        color: palette.bullishTerracotta
                    )
                }

                // 2-Column 18-Ticker Queue Grid
                let queueColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 2)
                LazyVGrid(columns: queueColumns, spacing: 8) {
                    ForEach(queue) { row in
                        momentumQueueTile(row: row)
                    }
                }
            }
            .editorialCard(accent: .none, padding: 13)
        }
    }

    private func drillStepPill(step: Int, number: String, title: String, subtitle: String) -> some View {
        let isActive = activeDrillStep == step
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                activeDrillStep = step
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(number)
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(isActive ? palette.accentGoldInk : palette.inkMuted)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(isActive ? palette.accentGold : palette.surfaceSubtle)
                        )
                    Text(title)
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(isActive ? palette.inkPrimary : palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                Text(subtitle)
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 50)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isActive ? palette.card : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isActive ? palette.accentGold : palette.hairline, lineWidth: isActive ? 1.25 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func inlineFocusedSymbolCard(row: DailyOptionTickerRow) -> some View {
        let leapSpread = OptionAnalyticsEngine.finite(row.leapCPRatio - row.cpRatio)
        let contractTone: EditorialBadge.BadgeTone = row.topContractSide == .call ? .bullish : .bearish
        let contractCallout = row.topContractSide == .call
            ? L10n.t("Call 追击", "Call Chase", lang)
            : L10n.t("Put 防守", "Put Defense", lang)
        let kpiCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegularWidth ? 4 : 2)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.t("标的聚焦", "SYMBOL LENS", lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(row.symbol)
                            .font(OptionTypography.symbolHero)
                            .foregroundStyle(palette.inkPrimary)
                        EditorialBadge(isChinese ? row.lane.titleZH : row.lane.titleEN, tone: .neutral)
                    }
                    Text("\(viewModel.snapshot.dateISO) · \(L10n.t("90日历史对比", "90D history context", lang))")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkSecondary)
                }

                Spacer(minLength: 8)

                // Hottest Contract Box
                VStack(alignment: .trailing, spacing: 3) {
                    Text(L10n.t("最热合约", "HOTTEST CONTRACT", lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkMuted)
                    Text(row.topContract)
                        .font(OptionTypography.monoMetric)
                        .monospacedDigit()
                        .foregroundStyle(row.topContractSide == .call ? palette.bullishTerracotta : palette.bearishCobalt)
                    EditorialBadge("\(contractCallout) · \(row.topContractDTE)", tone: contractTone, isMonospaced: true)
                }
            }

            LazyVGrid(columns: kpiCols, spacing: 8) {
                miniStatTile(
                    title: L10n.t("当日成交", "Today Vol", lang),
                    value: OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese),
                    sub: "\(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct)) vs 20D",
                    color: palette.inkPrimary
                )
                miniStatTile(
                    title: L10n.t("权利金", "Premium", lang),
                    value: OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions),
                    sub: "\(OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct)) vs 20D",
                    color: palette.isDark ? palette.accentGold : palette.accentGoldSoft
                )
                miniStatTile(
                    title: "CP",
                    value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                    sub: "\(L10n.t("90D均值", "90D avg", lang)) \(OptionAnalyticsEngine.safeFormatCP(row.cpAvg90D))",
                    color: HeatColorScale.cpRatioAccent(cpRatio: row.cpRatio, palette: palette)
                )
                miniStatTile(
                    title: L10n.t("90D 分位", "90D Pct", lang),
                    value: "P\(String(format: "%.0f", OptionAnalyticsEngine.clamped(row.percentile90D, min: 0, max: 100)))",
                    sub: L10n.t("90日成交区间", "90D vol range", lang),
                    color: HeatColorScale.percentileAccent(percentile: row.percentile90D, palette: palette)
                )
            }

            // Far-Dated LEAP Bias + Avg Lot Size strip
            let subCols = Array(repeating: GridItem(.flexible(), spacing: 8), count: isRegularWidth ? 2 : 1)
            LazyVGrid(columns: subCols, spacing: 8) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("远期 LEAP 偏向", "FAR-DATED LEAP BIAS", lang).uppercased())
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.inkMuted)
                        Text("LEAP CP \(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio)) · \(L10n.t("占比", "Share", lang)) \(String(format: "%.1f%%", row.farDatedSharePct))")
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                    }
                    Spacer()
                    EditorialBadge(
                        String(format: "%+.2f", leapSpread),
                        tone: leapSpread >= 0 ? .bullish : .bearish,
                        isMonospaced: true
                    )
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("单笔手数与席位", "AVG LOT SIZE & RANK", lang).uppercased())
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.inkMuted)
                        Text("\(row.avgLotSize) \(L10n.t("张/笔", "cts/trade", lang)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(row.tradeCountTenK, isChinese: isChinese)) \(L10n.t("笔", "trades", lang))")
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                    }
                    Spacer()
                    EditorialBadge(
                        "P\(OptionAnalyticsEngine.safeInt(row.lotSizePercentile))",
                        tone: .gold,
                        isMonospaced: true
                    )
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
            }

            // Action Buttons
            HStack(spacing: 8) {
                Button {
                    viewModel.openSymbolFocus(row.symbol)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "scope")
                            .font(.system(size: 13, weight: .semibold))
                        Text(L10n.t("完整标的镜头", "Open Full Lens", lang))
                            .font(OptionTypography.eyebrow)
                    }
                    .foregroundStyle(palette.accentGoldInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(palette.accentGold)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rotation_open_full_lens")

                Button {
                    viewModel.openOptionChain(for: row.symbol)
                } label: {
                    Text(L10n.t("期权链", "Chain", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 14)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(palette.surfaceElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    viewModel.openPayoffLab(for: row.symbol)
                } label: {
                    Text(L10n.t("盈亏", "Payoff", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkPrimary)
                        .padding(.horizontal, 14)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(palette.surfaceElevated)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .editorialCard(accent: .terracotta, padding: 14)
    }

    private func momentumQueueTile(row: DailyOptionTickerRow) -> some View {
        let isFocused = viewModel.focusedSymbol.caseInsensitiveCompare(row.symbol) == .orderedSame
        let sparkColor = HeatColorScale.deltaVs20DAccent(deltaPct: row.volDelta20DPct, palette: palette)

        return Button {
            if isFocused {
                viewModel.openSymbolFocus(row.symbol)
            } else {
                viewModel.focusSymbol(row.symbol, openSheet: false)
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(row.symbol)
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(sparkColor)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    RotationSparklineCanvas(
                        values: row.sparkline60D,
                        strokeColor: sparkColor,
                        fillColor: sparkColor.opacity(palette.isDark ? 0.18 : 0.12)
                    )
                    .frame(height: 24)
                    .frame(maxWidth: .infinity)

                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese))
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(10)
            .frame(minHeight: 62)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isFocused ? palette.surfaceElevated : palette.canvas.opacity(palette.isDark ? 0.55 : 0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isFocused ? palette.accentGold : palette.hairline, lineWidth: isFocused ? 1.3 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("rotation_queue_tile_\(row.symbol)")
    }
}

// MARK: - Pure SwiftUI Canvas 60D Sparkline (Private to RotationView)

private struct RotationSparklineCanvas: View {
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

            let minVal = valid.min() ?? 0
            let maxVal = valid.max() ?? 1
            let span = max(1e-6, maxVal - minVal)
            let padY: CGFloat = 2.5
            let usableH = max(1, size.height - padY * 2)

            var linePath = Path()
            var fillPath = Path()
            var lastPoint = CGPoint.zero

            for (idx, val) in valid.enumerated() {
                let x = (CGFloat(idx) / CGFloat(valid.count - 1)) * size.width
                let norm = (val - minVal) / span
                let y = padY + (1.0 - CGFloat(norm)) * usableH
                let pt = CGPoint(x: x, y: y)
                if idx == 0 {
                    linePath.move(to: pt)
                    fillPath.move(to: CGPoint(x: x, y: size.height))
                    fillPath.addLine(to: pt)
                } else {
                    linePath.addLine(to: pt)
                    fillPath.addLine(to: pt)
                }
                lastPoint = pt
            }

            fillPath.addLine(to: CGPoint(x: size.width, y: size.height))
            fillPath.closeSubpath()

            context.fill(fillPath, with: .color(localFill))
            context.stroke(
                linePath,
                with: .color(localStroke),
                style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
            )

            let dotRect = CGRect(x: lastPoint.x - 2.2, y: lastPoint.y - 2.2, width: 4.4, height: 4.4)
            context.fill(Path(ellipseIn: dotRect), with: .color(localStroke))
        }
    }
}

// MARK: - Collision-Repelled Symlog Rotation Scatter Canvas (v1.03 Trails, Centroids & Zoom)

private struct RotationScatterCanvas: View {
    let rows: [DailyOptionTickerRow]
    let trails: [RotationVelocityTrail]
    let centroids: [LaneCentroid]
    let showTrails: Bool
    let showCentroids: Bool
    let isCoreZoomed: Bool
    let focusedSymbol: String
    let selectedSymbol: String?
    let palette: OptionPalette
    let language: AppLanguage
    let onSelectRow: (DailyOptionTickerRow) -> Void

    private struct PlottedPoint: Sendable {
        let row: DailyOptionTickerRow
        let center: CGPoint
        let radius: CGFloat
        let color: Color
        let isInPlotBounds: Bool
        let showLabel: Bool
        var labelCenter: CGPoint
        let labelSize: CGSize
    }

    private struct PlottedTrail: Sendable {
        let symbol: String
        let points: [CGPoint]
        let bubbleRadius: CGFloat
        let color: Color
        let isHighlighted: Bool
    }

    private struct PlottedCentroid: Sendable {
        let lane: OptionAssetLane
        let count: Int
        let center: CGPoint
        let fillColor: Color
        let borderColor: Color
        let tagText: String
        var labelCenter: CGPoint
        let labelSize: CGSize
    }

    private struct ScatterLayout: Sendable {
        let points: [PlottedPoint]
        let trails: [PlottedTrail]
        let centroids: [PlottedCentroid]
        let zeroPoint: CGPoint
        let zoomGridX: [CGFloat]
        let zoomGridY: [CGFloat]
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let layout = computeLayout(in: size)
            let localPoints = layout.points
            let localTrails = layout.trails
            let localCentroids = layout.centroids
            let localZero = layout.zeroPoint
            let localGridX = layout.zoomGridX
            let localGridY = layout.zoomGridY
            let localShowTrails = showTrails
            let localShowCentroids = showCentroids
            let localIsZoomed = isCoreZoomed
            let localPalette = palette
            let localLanguage = language
            let localFocused = focusedSymbol
            let localSelected = selectedSymbol

            Canvas { context, canvasSize in
                Self.drawBackgroundAndCrosshairs(
                    context: &context,
                    size: canvasSize,
                    zeroPoint: localZero,
                    zoomGridX: localGridX,
                    zoomGridY: localGridY,
                    isCoreZoomed: localIsZoomed,
                    palette: localPalette,
                    language: localLanguage
                )
                if localShowTrails {
                    Self.drawVelocityTrails(
                        context: &context,
                        trails: localTrails,
                        palette: localPalette
                    )
                }
                Self.drawBubbles(
                    context: &context,
                    points: localPoints,
                    focusedSymbol: localFocused,
                    selectedSymbol: localSelected,
                    palette: localPalette
                )
                Self.drawRepelledLabels(
                    context: &context,
                    points: localPoints,
                    focusedSymbol: localFocused,
                    selectedSymbol: localSelected,
                    palette: localPalette
                )
                if localShowCentroids {
                    Self.drawLaneCentroids(
                        context: &context,
                        centroids: localCentroids,
                        palette: localPalette
                    )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        selectNearest(to: value.location, in: localPoints)
                    }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onEnded { value in
                        selectNearest(to: value.location, in: localPoints)
                    }
            )
        }
    }

    private func selectNearest(to point: CGPoint, in plotted: [PlottedPoint]) {
        var best: (row: DailyOptionTickerRow, dist: CGFloat)? = nil
        for item in plotted where item.isInPlotBounds {
            let dx = item.center.x - point.x
            let dy = item.center.y - point.y
            let dist = hypot(dx, dy)
            let hitAllowance = max(44.0, item.radius + 26.0)
            if dist <= hitAllowance {
                if let current = best {
                    if dist < current.dist {
                        best = (item.row, dist)
                    }
                } else {
                    best = (item.row, dist)
                }
            }
        }
        if let hit = best {
            onSelectRow(hit.row)
        }
    }

    private func symlog(_ value: Double, scale: Double) -> Double {
        let safe = OptionAnalyticsEngine.finite(value)
        let k = max(1.0, scale)
        return (safe >= 0 ? 1.0 : -1.0) * log1p(abs(safe) / k)
    }

    private func computeLayout(in size: CGSize) -> ScatterLayout {
        let padL: CGFloat = 24
        let padR: CGFloat = 24
        let padT: CGFloat = 26
        let padB: CGFloat = 26
        let plotW = max(20, size.width - padL - padR)
        let plotH = max(20, size.height - padT - padB)

        guard rows.isEmpty == false else {
            return ScatterLayout(
                points: [],
                trails: [],
                centroids: [],
                zeroPoint: CGPoint(x: size.width * 0.5, y: size.height * 0.5),
                zoomGridX: [],
                zoomGridY: []
            )
        }

        let xRaw = rows.map { symlog($0.volDelta20DPct, scale: 32.0) }
        let yRaw = rows.map { symlog($0.premDelta20DPct, scale: 42.0) }

        let xMin: Double
        let xMax: Double
        let yMin: Double
        let yMax: Double

        if isCoreZoomed {
            let coreX = symlog(60.0, scale: 32.0)
            let coreY = symlog(60.0, scale: 42.0)
            xMin = -coreX
            xMax = coreX
            yMin = -coreY
            yMax = coreY
        } else {
            xMin = min(-0.65, (xRaw.min() ?? -1.0) - 0.18)
            xMax = max(1.15, (xRaw.max() ?? 1.5) + 0.22)
            yMin = min(-0.65, (yRaw.min() ?? -1.0) - 0.18)
            yMax = max(1.15, (yRaw.max() ?? 1.5) + 0.22)
        }

        let xSpan = max(0.5, xMax - xMin)
        let ySpan = max(0.5, yMax - yMin)

        func mapX(_ sx: Double) -> CGFloat {
            let norm = CGFloat((sx - xMin) / xSpan)
            return padL + norm * plotW
        }
        func mapY(_ sy: Double) -> CGFloat {
            let norm = CGFloat(1.0 - (sy - yMin) / ySpan)
            return padT + norm * plotH
        }

        let zeroPt = CGPoint(x: mapX(0.0), y: mapY(0.0))
        let zoomGridX: [CGFloat] = isCoreZoomed
            ? [mapX(symlog(-30.0, scale: 32.0)), mapX(symlog(30.0, scale: 32.0))]
            : []
        let zoomGridY: [CGFloat] = isCoreZoomed
            ? [mapY(symlog(-30.0, scale: 42.0)), mapY(symlog(30.0, scale: 42.0))]
            : []

        let maxLogPrem = rows.map { log1p(max(0.0, OptionAnalyticsEngine.finite($0.premiumMillions))) }.max() ?? 1.0
        let safeMaxLog = max(1.0, maxLogPrem)

        let minBoundX: CGFloat = padL - 10.0
        let maxBoundX: CGFloat = size.width - padR + 10.0
        let minBoundY: CGFloat = padT - 10.0
        let maxBoundY: CGFloat = size.height - padB + 10.0

        var radiusBySymbol: [String: CGFloat] = [:]
        var preliminaryPoints: [PlottedPoint] = []
        preliminaryPoints.reserveCapacity(rows.count)

        for (idx, row) in rows.enumerated() {
            let cx = mapX(xRaw[idx])
            let cy = mapY(yRaw[idx])
            let inBounds = cx >= minBoundX && cx <= maxBoundX && cy >= minBoundY && cy <= maxBoundY
            let logPrem = log1p(max(0.0, OptionAnalyticsEngine.finite(row.premiumMillions)))
            let radius = CGFloat(6.5 + (logPrem / safeMaxLog) * 11.5)
            radiusBySymbol[row.symbol.uppercased()] = radius
            let color = HeatColorScale.quadrantAccent(
                volDeltaPct: row.volDelta20DPct,
                premDeltaPct: row.premDelta20DPct,
                palette: palette
            )
            let approxWidth = CGFloat(max(28, row.symbol.count * 7 + 10))
            let approxHeight: CGFloat = 15.0
            let initialOffsetY: CGFloat = (idx % 2 == 0) ? -(radius + 10.0) : (radius + 10.0)
            preliminaryPoints.append(
                PlottedPoint(
                    row: row,
                    center: CGPoint(x: cx, y: cy),
                    radius: radius,
                    color: color,
                    isInPlotBounds: inBounds,
                    showLabel: false,
                    labelCenter: CGPoint(x: cx, y: cy + initialOffsetY),
                    labelSize: CGSize(width: approxWidth, height: approxHeight)
                )
            )
        }

        // In 1x zoom, cap simultaneous visible ticker pills to top 10 highest-priority/notional tickers (+ currently selected ticker).
        // In 2x core zoom, keep all in-bounds tickers labeled.
        let visibleLabelSymbols: Set<String> = {
            let inBoundsRows = preliminaryPoints.filter(\.isInPlotBounds).map(\.row)
            if isCoreZoomed {
                return Set(inBoundsRows.map { $0.symbol.uppercased() })
            }

            var chosen: [String] = []
            var chosenSet = Set<String>()
            let focusedKey = focusedSymbol.uppercased()
            if inBoundsRows.contains(where: { $0.symbol.uppercased() == focusedKey }) {
                chosen.append(focusedKey)
                chosenSet.insert(focusedKey)
            }

            let rankedRows = inBoundsRows.sorted { lhs, rhs in
                let lPrem = log1p(max(0.0, OptionAnalyticsEngine.finite(lhs.premiumMillions))) / safeMaxLog
                let rPrem = log1p(max(0.0, OptionAnalyticsEngine.finite(rhs.premiumMillions))) / safeMaxLog
                let lVol = abs(OptionAnalyticsEngine.finite(lhs.volDelta20DPct))
                let lPre = abs(OptionAnalyticsEngine.finite(lhs.premDelta20DPct)) * 0.25
                let rVol = abs(OptionAnalyticsEngine.finite(rhs.volDelta20DPct))
                let rPre = abs(OptionAnalyticsEngine.finite(rhs.premDelta20DPct)) * 0.25
                let lMove = min(1.5, (lVol + lPre) / 140.0)
                let rMove = min(1.5, (rVol + rPre) / 140.0)
                let lScore = lPrem * 0.62 + lMove * 0.38
                let rScore = rPrem * 0.62 + rMove * 0.38
                if lScore != rScore { return lScore > rScore }
                return lhs.symbol < rhs.symbol
            }

            for row in rankedRows {
                if chosen.count >= 10 { break }
                let key = row.symbol.uppercased()
                if chosenSet.contains(key) == false {
                    chosen.append(key)
                    chosenSet.insert(key)
                }
            }

            if let sel = selectedSymbol?.uppercased(),
               inBoundsRows.contains(where: { $0.symbol.uppercased() == sel }) {
                chosenSet.insert(sel)
            }
            return chosenSet
        }()

        var points: [PlottedPoint] = preliminaryPoints.map { pt in
            let shouldShow = pt.isInPlotBounds && visibleLabelSymbols.contains(pt.row.symbol.uppercased())
            return PlottedPoint(
                row: pt.row,
                center: pt.center,
                radius: pt.radius,
                color: pt.color,
                isInPlotBounds: pt.isInPlotBounds,
                showLabel: shouldShow,
                labelCenter: pt.labelCenter,
                labelSize: pt.labelSize
            )
        }

        // Map lane centroids before running the coupled repulsion solver so ticker pills actively clear space around them
        var plottedCentroids: [PlottedCentroid] = []
        if showCentroids {
            let isZH = language == .zhHans
            for centroid in centroids where centroid.count > 0 {
                let cx = mapX(symlog(centroid.avgVolDeltaPct, scale: 32.0))
                let cy = mapY(symlog(centroid.avgPremDeltaPct, scale: 42.0))
                guard cx.isFinite && cy.isFinite else { continue }
                guard cx >= minBoundX && cx <= maxBoundX && cy >= minBoundY && cy <= maxBoundY else { continue }

                let fillColor: Color
                let borderColor: Color
                let tagText: String
                let initDX: CGFloat
                let initDY: CGFloat
                switch centroid.lane {
                case .index:
                    fillColor = palette.accentGold
                    borderColor = palette.inkPrimary
                    tagText = isZH ? "◆指数" : "◆Idx"
                    initDX = -14.0
                    initDY = -20.0
                case .etf:
                    fillColor = palette.positiveEmerald
                    borderColor = palette.card
                    tagText = "◆ETF"
                    initDX = 0.0
                    initDY = -22.0
                case .singleStock:
                    fillColor = palette.inkPrimary
                    borderColor = palette.accentGold
                    tagText = isZH ? "◆个股" : "◆Stk"
                    initDX = 16.0
                    initDY = 20.0
                }

                let approxW: CGFloat = isZH && centroid.lane != .etf ? 52.0 : 48.0
                let approxH: CGFloat = 17.0
                plottedCentroids.append(
                    PlottedCentroid(
                        lane: centroid.lane,
                        count: centroid.count,
                        center: CGPoint(x: cx, y: cy),
                        fillColor: fillColor,
                        borderColor: borderColor,
                        tagText: tagText,
                        labelCenter: CGPoint(x: cx + initDX, y: cy + initDY),
                        labelSize: CGSize(width: approxW, height: approxH)
                    )
                )
            }
        }

        let minLabelY: CGFloat = 24.0
        let maxLabelY: CGFloat = max(minLabelY + 4.0, size.height - 24.0)
        let labelIndices = points.indices.filter { points[$0].showLabel }
        let visibleIndices = points.indices.filter { points[$0].isInPlotBounds }

        // Coupled collision-repulsion with expanded exclusion margins around Lane Centroid diamonds & badges.
        // Iterations 0..<26 include gentle anchor springs; final 8 iterations run springless to guarantee crisp zero overlap.
        let totalPasses = 34
        let springCutPass = 26
        for pass in 0..<totalPasses {
            let useSpring = pass < springCutPass

            for i in labelIndices {
                var fx: CGFloat = 0
                var fy: CGFloat = 0
                let pi = points[i]

                // Ticker vs Ticker pill repulsion
                for j in labelIndices where i != j {
                    let pj = points[j]
                    let dx = pi.labelCenter.x - pj.labelCenter.x
                    let dy = pi.labelCenter.y - pj.labelCenter.y
                    let minDX = (pi.labelSize.width + pj.labelSize.width) * 0.5 + 5.0
                    let minDY = (pi.labelSize.height + pj.labelSize.height) * 0.5 + 4.0
                    let overlapX = minDX - abs(dx)
                    let overlapY = minDY - abs(dy)
                    if overlapX > 0 && overlapY > 0 {
                        if overlapY <= overlapX {
                            let dir: CGFloat = (dy == 0) ? (i < j ? -1 : 1) : (dy > 0 ? 1 : -1)
                            fy += dir * (overlapY * 0.58 + 0.7)
                        } else {
                            let dir: CGFloat = (dx == 0) ? (i < j ? -1 : 1) : (dx > 0 ? 1 : -1)
                            fx += dir * (overlapX * 0.58 + 0.7)
                        }
                    }
                }

                // Ticker pill vs Centroid badge & diamond expanded exclusion zone
                for cj in plottedCentroids {
                    let dx = pi.labelCenter.x - cj.labelCenter.x
                    let dy = pi.labelCenter.y - cj.labelCenter.y
                    let minDX = (pi.labelSize.width + cj.labelSize.width) * 0.5 + 11.0
                    let minDY = (pi.labelSize.height + cj.labelSize.height) * 0.5 + 9.0
                    let overlapX = minDX - abs(dx)
                    let overlapY = minDY - abs(dy)
                    if overlapX > 0 && overlapY > 0 {
                        if overlapY <= overlapX {
                            let dir: CGFloat = dy >= 0 ? 1 : -1
                            fy += dir * (overlapY * 0.75 + 1.2)
                        } else {
                            let dir: CGFloat = dx >= 0 ? 1 : -1
                            fx += dir * (overlapX * 0.75 + 1.2)
                        }
                    }

                    let ddx = pi.labelCenter.x - cj.center.x
                    let ddy = pi.labelCenter.y - cj.center.y
                    let dDist = max(1.0, hypot(ddx, ddy))
                    let minDiamondDist: CGFloat = 24.0
                    if dDist < minDiamondDist {
                        let push = (minDiamondDist - dDist) * 0.55
                        fx += (ddx / dDist) * push
                        fy += (ddy / dDist) * push
                    }
                }

                if useSpring {
                    for j in visibleIndices where i != j {
                        let pj = points[j]
                        let bdx = pi.labelCenter.x - pj.center.x
                        let bdy = pi.labelCenter.y - pj.center.y
                        let bDist = max(1.0, hypot(bdx, bdy))
                        let minBubbleDist = pj.radius + 10.0
                        if bDist < minBubbleDist {
                            let push = (minBubbleDist - bDist) * 0.30
                            fx += (bdx / bDist) * push
                            fy += (bdy / bDist) * push
                        }
                    }

                    let anchorX = pi.center.x
                    let anchorY = pi.center.y - pi.radius - 10.0
                    fx += (anchorX - pi.labelCenter.x) * 0.06
                    fy += (anchorY - pi.labelCenter.y) * 0.06
                }

                let nx = pi.labelCenter.x + fx
                let ny = pi.labelCenter.y + fy
                let halfW = pi.labelSize.width * 0.5 + 4.0
                points[i].labelCenter = CGPoint(
                    x: min(max(nx, halfW), max(halfW, size.width - halfW)),
                    y: min(max(ny, minLabelY), maxLabelY)
                )
            }

            // Repel centroid badges against each other and against ticker pills with expanded margins
            for i in 0..<plottedCentroids.count {
                var fx: CGFloat = 0
                var fy: CGFloat = 0
                let ci = plottedCentroids[i]

                for j in 0..<plottedCentroids.count where i != j {
                    let cj = plottedCentroids[j]
                    let dx = ci.labelCenter.x - cj.labelCenter.x
                    let dy = ci.labelCenter.y - cj.labelCenter.y
                    let minDX = (ci.labelSize.width + cj.labelSize.width) * 0.5 + 9.0
                    let minDY = (ci.labelSize.height + cj.labelSize.height) * 0.5 + 7.0
                    let overlapX = minDX - abs(dx)
                    let overlapY = minDY - abs(dy)
                    if overlapX > 0 && overlapY > 0 {
                        if overlapY <= overlapX {
                            let dir: CGFloat = (dy == 0) ? (i < j ? -1 : 1) : (dy > 0 ? 1 : -1)
                            fy += dir * (overlapY * 0.65 + 0.9)
                        } else {
                            let dir: CGFloat = (dx == 0) ? (i < j ? -1 : 1) : (dx > 0 ? 1 : -1)
                            fx += dir * (overlapX * 0.65 + 0.9)
                        }
                    }

                    let ddx = ci.labelCenter.x - cj.center.x
                    let ddy = ci.labelCenter.y - cj.center.y
                    let dDist = max(1.0, hypot(ddx, ddy))
                    if dDist < 22.0 {
                        let push = (22.0 - dDist) * 0.45
                        fx += (ddx / dDist) * push
                        fy += (ddy / dDist) * push
                    }
                }

                for tIdx in labelIndices {
                    let pt = points[tIdx]
                    let dx = ci.labelCenter.x - pt.labelCenter.x
                    let dy = ci.labelCenter.y - pt.labelCenter.y
                    let minDX = (ci.labelSize.width + pt.labelSize.width) * 0.5 + 11.0
                    let minDY = (ci.labelSize.height + pt.labelSize.height) * 0.5 + 9.0
                    let overlapX = minDX - abs(dx)
                    let overlapY = minDY - abs(dy)
                    if overlapX > 0 && overlapY > 0 {
                        if overlapY <= overlapX {
                            let dir: CGFloat = dy >= 0 ? 1 : -1
                            fy += dir * (overlapY * 0.65 + 1.0)
                        } else {
                            let dir: CGFloat = dx >= 0 ? 1 : -1
                            fx += dir * (overlapX * 0.65 + 1.0)
                        }
                    }
                }

                if useSpring {
                    let anchorX = ci.center.x
                    let anchorY = ci.center.y - 20.0
                    fx += (anchorX - ci.labelCenter.x) * 0.05
                    fy += (anchorY - ci.labelCenter.y) * 0.05
                }

                let nx = ci.labelCenter.x + fx
                let ny = ci.labelCenter.y + fy
                let halfW = ci.labelSize.width * 0.5 + 5.0
                plottedCentroids[i].labelCenter = CGPoint(
                    x: min(max(nx, halfW), max(halfW, size.width - halfW)),
                    y: min(max(ny, minLabelY), maxLabelY)
                )
            }
        }

        // Map top-12 velocity trails
        var plottedTrails: [PlottedTrail] = []
        if showTrails {
            plottedTrails.reserveCapacity(trails.count)
            for trail in trails {
                let mapped: [CGPoint] = trail.points.compactMap { pt in
                    let px = mapX(symlog(pt.volDeltaPct, scale: 32.0))
                    let py = mapY(symlog(pt.premDeltaPct, scale: 42.0))
                    guard px.isFinite && py.isFinite else { return nil }
                    return CGPoint(x: px, y: py)
                }
                guard mapped.count >= 2, let lastDataPt = trail.points.last else { continue }
                let key = trail.symbol.uppercased()
                let isHighlighted = (selectedSymbol?.caseInsensitiveCompare(trail.symbol) == .orderedSame)
                    || (focusedSymbol.caseInsensitiveCompare(trail.symbol) == .orderedSame)
                let trailColor = isHighlighted
                    ? palette.accentGold
                    : HeatColorScale.quadrantAccent(
                        volDeltaPct: lastDataPt.volDeltaPct,
                        premDeltaPct: lastDataPt.premDeltaPct,
                        palette: palette
                    )
                let bubbleR = radiusBySymbol[key] ?? 8.0
                plottedTrails.append(
                    PlottedTrail(
                        symbol: trail.symbol,
                        points: mapped,
                        bubbleRadius: bubbleR,
                        color: trailColor,
                        isHighlighted: isHighlighted
                    )
                )
            }
        }

        return ScatterLayout(
            points: points,
            trails: plottedTrails,
            centroids: plottedCentroids,
            zeroPoint: zeroPt,
            zoomGridX: zoomGridX,
            zoomGridY: zoomGridY
        )
    }

    nonisolated private static func drawBackgroundAndCrosshairs(
        context: inout GraphicsContext,
        size: CGSize,
        zeroPoint: CGPoint,
        zoomGridX: [CGFloat],
        zoomGridY: [CGFloat],
        isCoreZoomed: Bool,
        palette: OptionPalette,
        language: AppLanguage
    ) {
        let fullRect = CGRect(origin: .zero, size: size)
        context.fill(Path(fullRect), with: .color(palette.isDark ? palette.terminalSurface : palette.card))

        let urRect = CGRect(x: zeroPoint.x, y: 0, width: max(0, size.width - zeroPoint.x), height: max(0, zeroPoint.y))
        context.fill(Path(urRect), with: .color(palette.bullishTerracotta.opacity(palette.isDark ? 0.07 : 0.045)))

        let llRect = CGRect(x: 0, y: zeroPoint.y, width: max(0, zeroPoint.x), height: max(0, size.height - zeroPoint.y))
        context.fill(Path(llRect), with: .color(palette.bearishCobalt.opacity(palette.isDark ? 0.08 : 0.05)))

        if isCoreZoomed {
            let guideColor = palette.chartGridline
            for gx in zoomGridX where gx > 4 && gx < size.width - 4 {
                var gp = Path()
                gp.move(to: CGPoint(x: gx, y: 0))
                gp.addLine(to: CGPoint(x: gx, y: size.height))
                context.stroke(gp, with: .color(guideColor), style: StrokeStyle(lineWidth: 0.8, dash: [2, 3]))
            }
            for gy in zoomGridY where gy > 4 && gy < size.height - 4 {
                var gp = Path()
                gp.move(to: CGPoint(x: 0, y: gy))
                gp.addLine(to: CGPoint(x: size.width, y: gy))
                context.stroke(gp, with: .color(guideColor), style: StrokeStyle(lineWidth: 0.8, dash: [2, 3]))
            }
        }

        var vAxis = Path()
        vAxis.move(to: CGPoint(x: zeroPoint.x, y: 0))
        vAxis.addLine(to: CGPoint(x: zeroPoint.x, y: size.height))
        context.stroke(vAxis, with: .color(palette.hairlineStrong), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

        var hAxis = Path()
        hAxis.move(to: CGPoint(x: 0, y: zeroPoint.y))
        hAxis.addLine(to: CGPoint(x: size.width, y: zeroPoint.y))
        context.stroke(hAxis, with: .color(palette.hairlineStrong), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

        let labelFont = Font.system(size: 10, weight: .semibold)
        let muted = palette.inkMuted.opacity(0.85)
        let isZH = language == .zhHans

        context.draw(
            Text(isZH ? "量价双升温" : "Volume + Premium").font(labelFont).foregroundStyle(palette.bullishTerracotta.opacity(0.85)),
            at: CGPoint(x: size.width - 8, y: 12),
            anchor: .trailing
        )
        context.draw(
            Text(isZH ? "权利金先行" : "Premium leads").font(labelFont).foregroundStyle(muted),
            at: CGPoint(x: 8, y: 12),
            anchor: .leading
        )
        context.draw(
            Text(isZH ? "成交量先行" : "Volume first").font(labelFont).foregroundStyle(muted),
            at: CGPoint(x: size.width - 8, y: size.height - 10),
            anchor: .trailing
        )
        context.draw(
            Text(isZH ? "同步降温" : "Cooling").font(labelFont).foregroundStyle(palette.bearishCobalt.opacity(0.85)),
            at: CGPoint(x: 8, y: size.height - 10),
            anchor: .leading
        )

        if isCoreZoomed {
            let badgeW: CGFloat = 58
            let badgeH: CGFloat = 15
            let badgeRect = CGRect(x: (size.width - badgeW) * 0.5, y: 4, width: badgeW, height: badgeH)
            let badgePath = Path(roundedRect: badgeRect, cornerRadius: 4)
            context.fill(badgePath, with: .color(palette.accentGold.opacity(palette.isDark ? 0.24 : 0.16)))
            context.stroke(badgePath, with: .color(palette.accentGold.opacity(0.7)), style: StrokeStyle(lineWidth: 0.8))
            context.draw(
                Text("2× ±60%")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft),
                at: CGPoint(x: badgeRect.midX, y: badgeRect.midY),
                anchor: .center
            )
        }
    }

    nonisolated private static func drawVelocityTrails(
        context: inout GraphicsContext,
        trails: [PlottedTrail],
        palette: OptionPalette
    ) {
        let darkBoost: Double = palette.isDark ? 0.10 : 0.0

        for trail in trails where trail.points.count >= 2 {
            let pts = trail.points
            let segCount = pts.count - 1

            // Draw fading segments from oldest -> newest
            for segIdx in 0..<segCount {
                let p0 = pts[segIdx]
                let p1 = pts[segIdx + 1]
                let isFinalSeg = (segIdx == segCount - 1)
                let dx = p1.x - p0.x
                let dy = p1.y - p0.y
                let dist = hypot(dx, dy)
                guard dist > 1.0 else { continue }

                var endPt = p1
                if isFinalSeg && dist > trail.bubbleRadius + 3.0 {
                    let ux = dx / dist
                    let uy = dy / dist
                    let trim = trail.bubbleRadius + 1.5
                    endPt = CGPoint(x: p1.x - ux * trim, y: p1.y - uy * trim)
                }

                var segPath = Path()
                segPath.move(to: p0)
                segPath.addLine(to: endPt)

                let baseAlpha: Double
                let lineW: CGFloat
                if isFinalSeg {
                    baseAlpha = (trail.isHighlighted ? 0.88 : 0.68) + darkBoost
                    lineW = trail.isHighlighted ? 2.3 : 1.85
                } else {
                    baseAlpha = (trail.isHighlighted ? 0.50 : 0.30) + darkBoost
                    lineW = trail.isHighlighted ? 1.5 : 1.15
                }

                context.stroke(
                    segPath,
                    with: .color(trail.color.opacity(min(1.0, baseAlpha))),
                    style: StrokeStyle(lineWidth: lineW, lineCap: .round, lineJoin: .round)
                )

                // Direction vector arrowhead into current bubble
                if isFinalSeg && dist > trail.bubbleRadius + 7.0 {
                    let ux = dx / dist
                    let uy = dy / dist
                    let arrowLen: CGFloat = trail.isHighlighted ? 6.8 : 5.6
                    let wingCos: CGFloat = 0.866 // cos(30 deg)
                    let wingSin: CGFloat = 0.500 // sin(30 deg)

                    let bx = -ux * arrowLen
                    let by = -uy * arrowLen
                    let leftWing = CGPoint(
                        x: endPt.x + bx * wingCos - by * wingSin,
                        y: endPt.y + bx * wingSin + by * wingCos
                    )
                    let rightWing = CGPoint(
                        x: endPt.x + bx * wingCos + by * wingSin,
                        y: endPt.y - bx * wingSin + by * wingCos
                    )

                    var arrowPath = Path()
                    arrowPath.move(to: leftWing)
                    arrowPath.addLine(to: endPt)
                    arrowPath.addLine(to: rightWing)
                    context.stroke(
                        arrowPath,
                        with: .color(trail.color.opacity(min(1.0, baseAlpha + 0.12))),
                        style: StrokeStyle(lineWidth: lineW * 0.9, lineCap: .round, lineJoin: .round)
                    )
                }
            }

            // Draw fading historical tail dots (all points prior to current bubble)
            for idx in 0..<(pts.count - 1) {
                let pt = pts[idx]
                let progress = Double(idx + 1) / Double(pts.count)
                let dotR: CGFloat = CGFloat(1.8 + progress * 1.4)
                let dotAlpha = min(1.0, (0.28 + progress * 0.38) + darkBoost)
                let dotRect = CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)
                context.fill(Path(ellipseIn: dotRect), with: .color(trail.color.opacity(dotAlpha)))
            }
        }
    }

    nonisolated private static func drawBubbles(
        context: inout GraphicsContext,
        points: [PlottedPoint],
        focusedSymbol: String,
        selectedSymbol: String?,
        palette: OptionPalette
    ) {
        let sortedBySize = points.filter(\.isInPlotBounds).sorted { $0.radius > $1.radius }
        for item in sortedBySize {
            let isSelected = selectedSymbol?.caseInsensitiveCompare(item.row.symbol) == .orderedSame
            let isFocused = focusedSymbol.caseInsensitiveCompare(item.row.symbol) == .orderedSame
            let bubbleRect = CGRect(
                x: item.center.x - item.radius,
                y: item.center.y - item.radius,
                width: item.radius * 2,
                height: item.radius * 2
            )
            context.fill(
                Path(ellipseIn: bubbleRect),
                with: .color(item.color.opacity(isSelected || isFocused ? 0.92 : 0.72))
            )

            if isSelected || isFocused {
                let ringRect = bubbleRect.insetBy(dx: -3, dy: -3)
                context.stroke(
                    Path(ellipseIn: ringRect),
                    with: .color(palette.accentGold),
                    style: StrokeStyle(lineWidth: 2.0)
                )
            } else {
                context.stroke(
                    Path(ellipseIn: bubbleRect),
                    with: .color(palette.card.opacity(0.65)),
                    style: StrokeStyle(lineWidth: 0.9)
                )
            }
        }
    }

    nonisolated private static func drawLaneCentroids(
        context: inout GraphicsContext,
        centroids: [PlottedCentroid],
        palette: OptionPalette
    ) {
        for item in centroids {
            let cx = item.center.x
            let cy = item.center.y

            // Subtle outer halo ring
            let haloR: CGFloat = 11.5
            let haloRect = CGRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)
            context.stroke(
                Path(ellipseIn: haloRect),
                with: .color(item.fillColor.opacity(palette.isDark ? 0.45 : 0.34)),
                style: StrokeStyle(lineWidth: 1.0, dash: [2.5, 2.5])
            )

            // Crisp weighted diamond marker
            let halfD: CGFloat = 7.5
            var diamond = Path()
            diamond.move(to: CGPoint(x: cx, y: cy - halfD))
            diamond.addLine(to: CGPoint(x: cx + halfD, y: cy))
            diamond.addLine(to: CGPoint(x: cx, y: cy + halfD))
            diamond.addLine(to: CGPoint(x: cx - halfD, y: cy))
            diamond.closeSubpath()

            context.fill(diamond, with: .color(item.fillColor))
            context.stroke(diamond, with: .color(item.borderColor), style: StrokeStyle(lineWidth: 1.5))

            let pinR: CGFloat = 2.0
            let pinRect = CGRect(x: cx - pinR, y: cy - pinR, width: pinR * 2, height: pinR * 2)
            context.fill(Path(ellipseIn: pinRect), with: .color(palette.card))

            // Leader line if centroid tag was repelled away from diamond
            let dist = hypot(item.labelCenter.x - cx, item.labelCenter.y - cy)
            if dist > 13.0 {
                var leader = Path()
                leader.move(to: item.center)
                leader.addLine(to: item.labelCenter)
                context.stroke(
                    leader,
                    with: .color(item.fillColor.opacity(0.6)),
                    style: StrokeStyle(lineWidth: 0.9, dash: [2, 2])
                )
            }

            // Clean non-overlapping centroid tag pill
            let pillRect = CGRect(
                x: item.labelCenter.x - item.labelSize.width * 0.5,
                y: item.labelCenter.y - item.labelSize.height * 0.5,
                width: item.labelSize.width,
                height: item.labelSize.height
            )
            let pillPath = Path(roundedRect: pillRect, cornerRadius: 4)
            context.fill(
                pillPath,
                with: .color(palette.isDark ? palette.surfaceElevated.opacity(0.95) : palette.card.opacity(0.95))
            )
            context.stroke(
                pillPath,
                with: .color(item.fillColor),
                style: StrokeStyle(lineWidth: 1.1)
            )
            context.draw(
                Text(item.tagText)
                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                    .foregroundStyle(item.lane == .singleStock ? palette.inkPrimary : item.fillColor),
                at: item.labelCenter,
                anchor: .center
            )
        }
    }

    nonisolated private static func drawRepelledLabels(
        context: inout GraphicsContext,
        points: [PlottedPoint],
        focusedSymbol: String,
        selectedSymbol: String?,
        palette: OptionPalette
    ) {
        for item in points where item.showLabel {
            let isHighlighted = (selectedSymbol?.caseInsensitiveCompare(item.row.symbol) == .orderedSame)
                || (focusedSymbol.caseInsensitiveCompare(item.row.symbol) == .orderedSame)

            let dist = hypot(item.labelCenter.x - item.center.x, item.labelCenter.y - item.center.y)
            if dist > item.radius + 11.0 {
                var leader = Path()
                leader.move(to: item.center)
                leader.addLine(to: item.labelCenter)
                context.stroke(
                    leader,
                    with: .color(isHighlighted ? palette.accentGold : palette.inkMuted.opacity(0.45)),
                    style: StrokeStyle(lineWidth: 0.8)
                )
            }

            let pillRect = CGRect(
                x: item.labelCenter.x - item.labelSize.width * 0.5,
                y: item.labelCenter.y - item.labelSize.height * 0.5,
                width: item.labelSize.width,
                height: item.labelSize.height
            )
            let pillPath = Path(roundedRect: pillRect, cornerRadius: 4)
            context.fill(
                pillPath,
                with: .color(isHighlighted ? palette.accentGold : palette.card.opacity(palette.isDark ? 0.88 : 0.92))
            )
            context.stroke(
                pillPath,
                with: .color(isHighlighted ? palette.accentGold : item.color.opacity(0.55)),
                style: StrokeStyle(lineWidth: 0.8)
            )

            let textColor: Color = isHighlighted ? palette.accentGoldInk : palette.inkPrimary
            context.draw(
                Text(item.row.symbol)
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(textColor),
                at: item.labelCenter,
                anchor: .center
            )
        }
    }
}
