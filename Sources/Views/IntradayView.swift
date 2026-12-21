import Foundation
import SwiftUI

/// Intraday Minute Heatmap, 20D Baseline Matrix & Risk Radar Lens for OptionBrief (KZG Option House · 期权简报).
/// Pure SwiftUI + `Canvas` 13-slot timeline strips, grouped actual-vs-baseline bar chart,
/// pressure tape, architectural risk score gauge, deviation tape, and non-truncating sub-cards.
@MainActor
public struct IntradayView: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var lastScrubbedSlot: String? = nil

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

    private var buckets: [IntradayBucketMetric] {
        snapshot.intradayBuckets
    }

    private var top15: [DailyOptionTickerRow] {
        snapshot.intradayHeatmapTop15
    }

    private var top6: [DailyOptionTickerRow] {
        Array(top15.prefix(6))
    }

    private var radar: IntradayRiskRadarResult {
        viewModel.intradayRiskRadar
    }

    private var rotation: RotationAnalyticsResult {
        viewModel.rotationAnalytics
    }

    private var hottestRow: DailyOptionTickerRow? {
        top15.first
    }

    /// Top-volume relay partner: highest close-minus-open shift among the remaining top-6 volume anchors (e.g. SPXW).
    private var relayPartnerRow: DailyOptionTickerRow? {
        let candidates = Array(top6.dropFirst())
        guard candidates.isEmpty == false else { return top15.dropFirst().first }
        return candidates.max { lhs, rhs in
            let lShift = OptionAnalyticsEngine.finite(lhs.closeHourSharePct - lhs.openHourSharePct)
            let rShift = OptionAnalyticsEngine.finite(rhs.closeHourSharePct - rhs.openHourSharePct)
            return lShift < rShift
        }
    }

    /// Peak half-hour slot summed across the Top-15 heatmap universe.
    private var top15PeakSlotInfo: (slot: String, volumeTenK: Double) {
        let slotLabels = IntradayBucketMetric.allSlots
        guard top15.isEmpty == false else {
            return (radar.peakVolumeSlot, radar.peakVolumeTenK)
        }
        var bestSlot = slotLabels.first ?? "09:30"
        var bestVol = -1.0
        for (idx, label) in slotLabels.enumerated() {
            var sum = 0.0
            for row in top15 where idx < row.intraday13Slots.count {
                let v = OptionAnalyticsEngine.finite(row.intraday13Slots[idx])
                if v > 0 { sum += v }
            }
            if sum > bestVol {
                bestVol = sum
                bestSlot = label
            }
        }
        return (bestSlot, max(0.0, bestVol))
    }

    private var activeBucket: IntradayBucketMetric? {
        if let selected = viewModel.selectedIntradaySlot,
           let match = buckets.first(where: { $0.slot == selected }) {
            return match
        }
        return buckets.first(where: { $0.slot == radar.peakShockSlot }) ?? buckets.first
    }

    private var openingLeadContractsTenK: Double {
        guard let row = top15.first(where: { $0.symbol == radar.openingLeadSymbol }),
              row.intraday13Slots.count >= 2 else { return 0.0 }
        return max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[0]))
            + max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[1]))
    }

    private var middayHoldContractsTenK: Double {
        guard let row = top15.first(where: { $0.symbol == radar.middayHoldSymbol }),
              row.intraday13Slots.count >= 8 else { return 0.0 }
        return max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[5]))
            + max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[6]))
            + max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[7]))
    }

    private var closingLiftPairTenK: (closeTenK: Double, openTenK: Double) {
        guard let row = top15.first(where: { $0.symbol == radar.closingLiftSymbol }),
              row.intraday13Slots.count >= 13 else { return (0.0, 0.0) }
        let openVol = max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[0]))
            + max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[1]))
        let closeVol = max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[11]))
            + max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[12]))
        return (closeVol, openVol)
    }

    private var segmentCPExtremes: (callTiltLabel: String, callTiltCP: Double, defTiltLabel: String, defTiltCP: Double) {
        func avgCP(_ indices: [Int]) -> Double {
            var sum = 0.0
            var count = 0
            for idx in indices where idx >= 0 && idx < buckets.count {
                let cp = OptionAnalyticsEngine.finite(buckets[idx].cpRatio, fallback: 1.0)
                sum += cp
                count += 1
            }
            return count > 0 ? sum / Double(count) : 1.0
        }

        let openCP = avgCP([0, 1])
        let midCP = avgCP([5, 6, 7])
        let closeCP = avgCP([11, 12])
        let items: [(zh: String, en: String, cp: Double)] = [
            ("开盘", "Open", openCP),
            ("午盘", "Midday", midCP),
            ("尾盘", "Close", closeCP)
        ]
        let callItem = items.max { $0.cp < $1.cp } ?? items[0]
        let defItem = items.min { $0.cp < $1.cp } ?? items[2]
        return (
            isZH ? callItem.zh : callItem.en,
            callItem.cp,
            isZH ? defItem.zh : defItem.en,
            defItem.cp
        )
    }

    // MARK: - Body

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 14) {
                symbolMinuteHeatmapSection
                intradayVs20DSection
                pressureTapeAndFingerprintSection
                intradayRiskRadarSection
            }
            .padding(.horizontal, isRegularWidth ? OptionTheme.horizontalPadding : OptionTheme.compactHorizontalPadding)
            .padding(.vertical, 12)
        }
        .background(palette.canvas.ignoresSafeArea())
        .refreshable {
            await viewModel.refreshLiveData()
        }
        .accessibilityIdentifier("intraday_root_scroll")
        .onChange(of: viewModel.selectedDateISO) { _, _ in
            lastScrubbedSlot = nil
        }
    }

    // MARK: - 1. Symbol Minute Heatmap Section

    private var symbolMinuteHeatmapSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section Title
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.IntradayText.minuteHeatmapTitle(lang))
                        .font(OptionTypography.sectionTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Text(L10n.IntradayText.minuteHeatmapSubtitle(lang))
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    isZH ? "15 × 13 桶" : "15 × 13 slots",
                    tone: .outlined,
                    isMonospaced: true
                )
            }

            // 6 Summary KPIs
            heatmapSixKPIGrid

            // Intraday Relay Path Card + Top-6 Stacked O/M/C Pills
            relayAndTop6Section

            // Interactive Top-15 Ticker 13-Slot Timeline Strips
            top15TimelineStripsBlock
        }
        .editorialCard(accent: .gold, padding: 14)
        .accessibilityIdentifier("intraday_heatmap_card")
    }

    private var heatmapSixKPIGrid: some View {
        let peakInfo = top15PeakSlotInfo
        let closeLiftPair = closingLiftPairTenK
        let columns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 145), spacing: 8),
                GridItem(.flexible(minimum: 145), spacing: 8),
                GridItem(.flexible(minimum: 145), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 140), spacing: 8),
                GridItem(.flexible(minimum: 140), spacing: 8)
            ]

        return LazyVGrid(columns: columns, spacing: 8) {
            Button {
                if let sym = hottestRow?.symbol {
                    viewModel.focusSymbol(sym, openSheet: true)
                }
            } label: {
                heatmapKPITile(
                    eyebrow: L10n.IntradayText.hottestSymbol(lang),
                    primary: hottestRow?.symbol ?? "SPY",
                    secondaryBadge: nil,
                    footnote: OptionAnalyticsEngine.safeFormatVolumeTenK(hottestRow?.intradayTotalTenK ?? 0.0, isChinese: isZH),
                    accent: .terracotta
                )
            }
            .buttonStyle(.plain)

            Button {
                selectSlot(peakInfo.slot)
            } label: {
                heatmapKPITile(
                    eyebrow: L10n.IntradayText.peakSlot(lang),
                    primary: peakInfo.slot,
                    secondaryBadge: nil,
                    footnote: OptionAnalyticsEngine.safeFormatVolumeTenK(peakInfo.volumeTenK, isChinese: isZH),
                    accent: .gold
                )
            }
            .buttonStyle(.plain)

            heatmapKPITile(
                eyebrow: L10n.IntradayText.top3Focus(lang),
                primary: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.top3SymbolConcentrationPct)),
                secondaryBadge: nil,
                footnote: radar.top3Symbols.joined(separator: " / "),
                accent: .terracotta
            )

            Button {
                viewModel.focusSymbol(radar.openingLeadSymbol, openSheet: true)
            } label: {
                heatmapKPITile(
                    eyebrow: L10n.IntradayText.openingLead(lang),
                    primary: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.openingLeadPct)),
                    secondaryBadge: radar.openingLeadSymbol,
                    footnote: OptionAnalyticsEngine.safeFormatVolumeTenK(openingLeadContractsTenK, isChinese: isZH),
                    accent: .cobalt
                )
            }
            .buttonStyle(.plain)

            Button {
                viewModel.focusSymbol(radar.middayHoldSymbol, openSheet: true)
            } label: {
                heatmapKPITile(
                    eyebrow: L10n.IntradayText.middayHold(lang),
                    primary: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.middayHoldPct)),
                    secondaryBadge: radar.middayHoldSymbol,
                    footnote: OptionAnalyticsEngine.safeFormatVolumeTenK(middayHoldContractsTenK, isChinese: isZH),
                    accent: .cobalt
                )
            }
            .buttonStyle(.plain)

            Button {
                viewModel.focusSymbol(radar.closingLiftSymbol, openSheet: true)
            } label: {
                heatmapKPITile(
                    eyebrow: L10n.IntradayText.closingLift(lang),
                    primary: String(format: "%@%.1fpt", radar.closingLiftPt >= 0 ? "+" : "", OptionAnalyticsEngine.finite(radar.closingLiftPt)),
                    secondaryBadge: radar.closingLiftSymbol,
                    footnote: "\(OptionAnalyticsEngine.safeFormatVolumeTenK(closeLiftPair.closeTenK, isChinese: isZH)) / \(OptionAnalyticsEngine.safeFormatVolumeTenK(closeLiftPair.openTenK, isChinese: isZH))",
                    accent: .terracotta
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func heatmapKPITile(
        eyebrow: String,
        primary: String,
        secondaryBadge: String?,
        footnote: String,
        accent: EditorialAccentBarStyle
    ) -> some View {
        let rail = accent.color(in: palette) ?? palette.hairlineStrong
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 6) {
                Text(eyebrow)
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                if let secondaryBadge {
                    Text(secondaryBadge)
                        .font(OptionTypography.monoTableBold)
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                }
            }

            Text(primary)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text(footnote)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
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

    private var relayAndTop6Section: some View {
        let anchorSym = hottestRow?.symbol ?? "SPY"
        let partner = relayPartnerRow
        let partnerSym = partner?.symbol ?? "SPXW"
        let partnerShift = partner.map { OptionAnalyticsEngine.finite($0.closeHourSharePct - $0.openHourSharePct) } ?? 0.0

        let pillColumns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 170), spacing: 8),
                GridItem(.flexible(minimum: 170), spacing: 8),
                GridItem(.flexible(minimum: 170), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 145), spacing: 8),
                GridItem(.flexible(minimum: 145), spacing: 8)
            ]

        return VStack(alignment: .leading, spacing: 10) {
            // Intraday Relay Path Card (SPY -> SPXW)
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.IntradayText.relayPath(lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)

                    Text("\(anchorSym) → \(partnerSym)")
                        .font(OptionTypography.symbolHero)
                        .foregroundStyle(palette.inkPrimary)

                    Text(
                        isZH
                            ? "总量锚点 \(anchorSym)，尾盘承接 \(partnerSym) \(String(format: "%@%.1fpt", partnerShift >= 0 ? "+" : "", partnerShift))。"
                            : "Volume anchor \(anchorSym); closing lift \(partnerSym) \(String(format: "%@%.1fpt", partnerShift >= 0 ? "+" : "", partnerShift))."
                    )
                    .font(OptionTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Button {
                    viewModel.openSymbolDuel(anchorSym, partnerSym)
                } label: {
                    EditorialBadge(
                        L10n.t("对比", "Duel", lang),
                        tone: .gold,
                        systemImage: "arrow.left.arrow.right"
                    )
                }
                .buttonStyle(.plain)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityIdentifier("intraday_relay_duel_btn")
            }
            .padding(.vertical, 11)
            .padding(.trailing, 12)
            .padding(.leading, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack(alignment: .leading) {
                    palette.surfaceElevated
                    Rectangle()
                        .fill(palette.bearishCobalt)
                        .frame(width: 3)
                }
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 0.9)
            )

            // Top-6 Stacked O/M/C Ratio Pills
            LazyVGrid(columns: pillColumns, spacing: 8) {
                ForEach(top6) { row in
                    top6OMCRatioPill(row)
                }
            }
        }
    }

    private func top6OMCRatioPill(_ row: DailyOptionTickerRow) -> some View {
        let isFocused = (row.symbol.uppercased() == viewModel.focusedSymbol.uppercased())
        let openP = OptionAnalyticsEngine.clamped(row.openHourSharePct, min: 0.0, max: 100.0)
        let midP = OptionAnalyticsEngine.clamped(row.middaySharePct, min: 0.0, max: 100.0)
        let closeP = OptionAnalyticsEngine.clamped(row.closeHourSharePct, min: 0.0, max: 100.0)
        let segSum = max(1e-6, openP + midP + closeP)

        return Button {
            focusHeatmapRow(row)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(row.symbol)
                        .font(OptionTypography.monoMetric)
                        .foregroundStyle(palette.inkPrimary)

                    // Compact 3-segment O / M / C bar
                    GeometryReader { geo in
                        let w = max(1.0, geo.size.width)
                        let wO = w * CGFloat(openP / segSum)
                        let wM = w * CGFloat(midP / segSum)
                        let wC = max(0.0, w - wO - wM)
                        HStack(spacing: 1) {
                            Rectangle()
                                .fill(palette.bearishCobalt)
                                .frame(width: max(2.0, wO))
                            Rectangle()
                                .fill(palette.positiveEmerald)
                                .frame(width: max(2.0, wM))
                            Rectangle()
                                .fill(palette.bullishTerracotta)
                                .frame(width: max(2.0, wC))
                        }
                        .clipShape(Capsule())
                    }
                    .frame(height: 5)

                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(row.intradayTotalTenK, isChinese: isZH))
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                HStack(spacing: 4) {
                    Text(
                        isZH
                            ? "开\(String(format: "%.0f%%", openP)) · 中\(String(format: "%.0f%%", midP)) · 尾\(String(format: "%.0f%%", closeP))"
                            : "O \(String(format: "%.0f%%", openP)) · M \(String(format: "%.0f%%", midP)) · C \(String(format: "%.0f%%", closeP))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                    Spacer(minLength: 2)

                    Text(row.peakSlotLabel)
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isFocused ? palette.card : palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isFocused ? palette.accentGold : palette.hairline, lineWidth: isFocused ? 1.4 : 0.9)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("intraday_omc_pill_\(row.symbol)")
    }

    private var top15TimelineStripsBlock: some View {
        let selectedSlotIndex: Int? = viewModel.selectedIntradaySlot.flatMap { IntradayBucketMetric.allSlots.firstIndex(of: $0) }

        return VStack(alignment: .leading, spacing: 6) {
            // Column time ruler aligned above the 13 segments
            HStack(spacing: 8) {
                Text(L10n.t("标的", "SYM", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                    .frame(width: 52, alignment: .leading)

                HStack(spacing: 0) {
                    Text("09:30")
                    Spacer()
                    Text("11:00")
                    Spacer()
                    Text("12:30")
                    Spacer()
                    Text("14:00")
                    Spacer()
                    Text("15:30")
                }
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)

                Text(L10n.t("日内量", "VOL", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                    .frame(width: 78, alignment: .trailing)
            }
            .padding(.horizontal, 10)
            .padding(.top, 2)

            VStack(spacing: 6) {
                ForEach(top15) { row in
                    let isFocused = (row.symbol.uppercased() == viewModel.focusedSymbol.uppercased())
                    heatmapTickerRow(row: row, isFocused: isFocused, selectedSlotIndex: selectedSlotIndex)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.surfaceElevated.opacity(palette.isDark ? 0.55 : 0.65))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
        .accessibilityIdentifier("intraday_top15_strips")
    }

    private func heatmapTickerRow(
        row: DailyOptionTickerRow,
        isFocused: Bool,
        selectedSlotIndex: Int?
    ) -> some View {
        let slots = row.intraday13Slots
        let maxSlotVal = max(1e-6, slots.filter { $0.isFinite && $0 > 0 }.max() ?? 1.0)
        let peakIdx = row.peakSlotIndex
        let closeShift = OptionAnalyticsEngine.finite(row.closeHourSharePct - row.openHourSharePct)
        let localPalette = palette
        let focusedFlag = isFocused

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                focusHeatmapRow(row)
            } label: {
                HStack(spacing: 8) {
                    // Leading Ticker Column
                    HStack(spacing: 4) {
                        if isFocused {
                            Circle()
                                .fill(palette.accentGold)
                                .frame(width: 5, height: 5)
                        }
                        Text(row.symbol)
                            .font(OptionTypography.monoMetric)
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(width: 52, alignment: .leading)

                    // Pure Canvas 13-Slot Intensity Segments
                    Canvas { context, size in
                        guard size.width > 12, size.height > 6 else { return }
                        let count = 13
                        let gap: CGFloat = 2.5
                        let segW = max(2.0, (size.width - gap * CGFloat(count - 1)) / CGFloat(count))
                        let baseH: CGFloat = focusedFlag ? 9.0 : 7.0
                        let midY = size.height * 0.5

                        for idx in 0..<count {
                            let val = idx < slots.count ? max(0.0, OptionAnalyticsEngine.finite(slots[idx])) : 0.0
                            let ratio = OptionAnalyticsEngine.clamped(val / maxSlotVal, min: 0.0, max: 1.0)
                            let x = CGFloat(idx) * (segW + gap)
                            let isPeak = (idx == peakIdx)
                            let isActiveSlot = (selectedSlotIndex == idx)

                            let segH = (focusedFlag && isPeak) ? baseH + 4.0 : (isActiveSlot ? baseH + 2.0 : baseH)
                            let rect = CGRect(x: x, y: midY - segH * 0.5, width: segW, height: segH)
                            let fill = HeatColorScale.intradaySlotFill(ratio: ratio, palette: localPalette)
                            let segPath = Path(roundedRect: rect, cornerRadius: segH * 0.35)
                            context.fill(segPath, with: .color(fill))

                            if focusedFlag && isPeak {
                                context.stroke(segPath, with: .color(localPalette.accentGold), lineWidth: 1.5)
                            } else if isActiveSlot {
                                context.stroke(segPath, with: .color(localPalette.inkPrimary.opacity(0.65)), lineWidth: 1.0)
                            }
                        }
                    }
                    .frame(height: 24)

                    // Trailing Volume & Peak Slot Metadata
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(OptionAnalyticsEngine.safeFormatVolumeTenK(row.intradayTotalTenK, isChinese: isZH))
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text("\(row.peakSlotLabel) · \(String(format: "%@%.1fpt", closeShift >= 0 ? "+" : "", closeShift))")
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .frame(width: 78, alignment: .trailing)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(minHeight: OptionTheme.minHitTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Inline Focused Ticker Peak Inspection Drawer
            if isFocused {
                HairlineDivider(isGold: true)
                    .padding(.horizontal, 10)

                let peakVal = (peakIdx >= 0 && peakIdx < slots.count) ? slots[peakIdx] : 0.0
                HStack(spacing: 8) {
                    EditorialBadge(
                        isZH ? "峰值 \(row.peakSlotLabel)" : "Peak \(row.peakSlotLabel)",
                        tone: .gold,
                        isMonospaced: true
                    )
                    Text(OptionAnalyticsEngine.safeFormatVolumeTenK(peakVal, isChinese: isZH))
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                    Text("CP \(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))")
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(HeatColorScale.cpRatioAccent(cpRatio: row.cpRatio, palette: palette))
                    Spacer(minLength: 4)
                    Button {
                        viewModel.openSymbolFocus(row.symbol)
                    } label: {
                        HStack(spacing: 4) {
                            Text(L10n.t("详情", "Inspect", lang))
                                .font(OptionTypography.eyebrow)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(palette.accentGold.opacity(0.14))
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("intraday_inspect_\(row.symbol)")
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isFocused ? palette.card : palette.card.opacity(palette.isDark ? 0.65 : 0.88))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(isFocused ? palette.accentGold : palette.hairline, lineWidth: isFocused ? 1.4 : 0.8)
        )
        .accessibilityIdentifier("intraday_heatmap_row_\(row.symbol)")
    }

    private func focusHeatmapRow(_ row: DailyOptionTickerRow) {
        let anim: Animation = reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
        withAnimation(anim) {
            viewModel.focusSymbol(row.symbol, openSheet: false)
            viewModel.selectedIntradaySlot = row.peakSlotLabel
        }
    }

    // MARK: - 2. Intraday vs 20D Average Matrix

    private var intradayVs20DSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.IntradayText.vs20DTitle(lang))
                    .font(OptionTypography.sectionTitle)
                    .foregroundStyle(palette.inkPrimary)
                Text(L10n.IntradayText.vs20DSubtitle(lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // 4 Summary KPIs
            vs20DFourKPIGrid

            // 13 Half-Hour Bucket Cards (09:30–15:30)
            thirteenBucketCardsGrid

            HairlineDivider()

            // Pure Canvas Actual vs 20D Baseline Grouped Bar Chart
            actualVsBaselineGroupedChart
        }
        .editorialCard(accent: .terracotta, padding: 14)
        .accessibilityIdentifier("intraday_vs20d_card")
    }

    private var vs20DFourKPIGrid: some View {
        let columns: [GridItem] = isRegularWidth
            ? [
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8),
                GridItem(.flexible(minimum: 130), spacing: 8)
            ]
            : [
                GridItem(.flexible(minimum: 140), spacing: 8),
                GridItem(.flexible(minimum: 140), spacing: 8)
            ]

        return LazyVGrid(columns: columns, spacing: 8) {
            vs20DKPITile(
                title: L10n.IntradayText.openingHour(lang),
                value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.openHourPct)),
                detail: "\(OptionAnalyticsEngine.safeFormatPct(radar.openVs20DPct)) vs 20D",
                accent: HeatColorScale.deltaVs20DAccent(deltaPct: radar.openVs20DPct, palette: palette)
            )

            vs20DKPITile(
                title: L10n.IntradayText.middayAbsorb(lang),
                value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.middayPct)),
                detail: "\(OptionAnalyticsEngine.safeFormatPct(radar.middayVs20DPct)) vs 20D",
                accent: HeatColorScale.deltaVs20DAccent(deltaPct: radar.middayVs20DPct, palette: palette)
            )

            vs20DKPITile(
                title: L10n.IntradayText.closingHour(lang),
                value: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.closeHourPct)),
                detail: "\(OptionAnalyticsEngine.safeFormatPct(radar.closeVs20DPct)) vs 20D",
                accent: HeatColorScale.deltaVs20DAccent(deltaPct: radar.closeVs20DPct, palette: palette)
            )

            Button {
                selectSlot(radar.peakShockSlot)
            } label: {
                vs20DKPITile(
                    title: L10n.IntradayText.outlierBucket(lang),
                    value: "\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct))",
                    detail: OptionAnalyticsEngine.safeFormatVolumeTenK(radar.peakShockVolumeTenK, isChinese: isZH),
                    accent: palette.bullishTerracotta
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func vs20DKPITile(title: String, value: String, detail: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
            Text(value)
                .font(OptionTypography.kpiCompact)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(detail)
                .font(OptionTypography.monoMicro)
                .monospacedDigit()
                .foregroundStyle(accent)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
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

    private var thirteenBucketCardsGrid: some View {
        let maxAbsDelta = max(
            20.0,
            buckets.map { abs(OptionAnalyticsEngine.finite($0.deltaVs20DPct)) }.max() ?? 60.0
        )

        let columns: [GridItem] = isRegularWidth
            ? [GridItem(.adaptive(minimum: 102, maximum: 140), spacing: 7)]
            : [
                GridItem(.flexible(minimum: 90), spacing: 7),
                GridItem(.flexible(minimum: 90), spacing: 7),
                GridItem(.flexible(minimum: 90), spacing: 7)
            ]

        return LazyVGrid(columns: columns, spacing: 7) {
            ForEach(buckets) { bucket in
                let isSelected = (viewModel.selectedIntradaySlot == bucket.slot)
                let deltaColor = HeatColorScale.deltaVs20DAccent(deltaPct: bucket.deltaVs20DPct, palette: palette)
                let fillTint = HeatColorScale.deltaVs20DFill(deltaPct: bucket.deltaVs20DPct, palette: palette)
                let barRatio = OptionAnalyticsEngine.clamped(abs(OptionAnalyticsEngine.finite(bucket.deltaVs20DPct)) / maxAbsDelta, min: 0.14, max: 1.0)
                let slotKey = bucket.slot.replacingOccurrences(of: ":", with: "")

                Button {
                    toggleSlot(bucket.slot)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(bucket.slot)
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkSecondary)
                            Spacer(minLength: 2)
                            if bucket.slot == radar.peakShockSlot {
                                Circle()
                                    .fill(palette.bullishTerracotta)
                                    .frame(width: 5, height: 5)
                            }
                        }

                        Text(OptionAnalyticsEngine.safeFormatPct(bucket.deltaVs20DPct, decimals: 0))
                            .font(OptionTypography.kpiCompact)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)

                        Text("CP \(OptionAnalyticsEngine.safeFormatCP(bucket.cpRatio))")
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)

                        GeometryReader { geo in
                            let w = max(1.0, geo.size.width)
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(palette.surfaceSubtle)
                                Capsule()
                                    .fill(deltaColor)
                                    .frame(width: min(w, max(6.0, w * CGFloat(barRatio))))
                            }
                        }
                        .frame(height: 3.5)
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(fillTint)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(
                                isSelected ? palette.accentGold : deltaColor.opacity(0.35),
                                lineWidth: isSelected ? 1.6 : 0.9
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("intraday_bucket_\(slotKey)")
            }
        }
    }

    private var actualVsBaselineGroupedChart: some View {
        let localBuckets = buckets
        let localPalette = palette
        let activeSlot = activeBucket?.slot
        let maxVal = max(
            10.0,
            localBuckets
                .flatMap { [OptionAnalyticsEngine.finite($0.volumeTenK), OptionAnalyticsEngine.finite($0.avg20DVolumeTenK)] }
                .max() ?? 1000.0
        ) * 1.12

        return VStack(alignment: .leading, spacing: 10) {
            // Header + Legend
            HStack(alignment: .center, spacing: 8) {
                Text(L10n.t("当日实际 vs 20日基准（13 时段）", "Actual vs 20D Baseline (13 Slots)", lang))
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer(minLength: 4)
                HStack(spacing: 10) {
                    chartLegendDot(color: palette.bullishTerracotta, label: L10n.t("实际", "Actual", lang))
                    chartLegendDot(color: palette.inkMuted.opacity(0.5), label: L10n.t("20日均", "20D Avg", lang))
                }
            }

            // Live Touch Inspection Readout Strip
            if let inspected = activeBucket {
                HStack(spacing: 8) {
                    EditorialBadge(inspected.slot, tone: .gold, isMonospaced: true)
                    Text(
                        isZH
                            ? "实际 \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspected.volumeTenK, isChinese: true))"
                            : "Actual \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspected.volumeTenK, isChinese: false))"
                    )
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkPrimary)

                    Text(
                        isZH
                            ? "均值 \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspected.avg20DVolumeTenK, isChinese: true))"
                            : "Avg \(OptionAnalyticsEngine.safeFormatVolumeTenK(inspected.avg20DVolumeTenK, isChinese: false))"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)

                    Spacer(minLength: 2)

                    Text(OptionAnalyticsEngine.safeFormatPct(inspected.deltaVs20DPct))
                        .font(OptionTypography.monoTableBold)
                        .monospacedDigit()
                        .foregroundStyle(HeatColorScale.deltaVs20DAccent(deltaPct: inspected.deltaVs20DPct, palette: palette))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(palette.goldHairline, lineWidth: 1)
                )
            }

            // Pure Canvas Grouped Bar Chart with Interactive Drag/Tap Inspection
            GeometryReader { geo in
                let totalW = max(1.0, geo.size.width)
                let padL: CGFloat = 6
                let padR: CGFloat = 6
                let plotW = max(1.0, totalW - padL - padR)

                Canvas { context, size in
                    guard size.width > 16, size.height > 40, localBuckets.isEmpty == false else { return }
                    let pLeft: CGFloat = 6
                    let pRight: CGFloat = 6
                    let pTop: CGFloat = 10
                    let pBottom: CGFloat = 22
                    let w = max(1.0, size.width - pLeft - pRight)
                    let h = max(1.0, size.height - pTop - pBottom)
                    let count = localBuckets.count
                    let groupStep = w / CGFloat(count)

                    // Horizontal Gridlines
                    for i in 0...3 {
                        let y = pTop + (CGFloat(i) / 3.0) * h
                        var grid = Path()
                        grid.move(to: CGPoint(x: pLeft, y: y))
                        grid.addLine(to: CGPoint(x: pLeft + w, y: y))
                        context.stroke(grid, with: .color(localPalette.chartGridline), lineWidth: 1)
                    }

                    for idx in 0..<count {
                        let bucket = localBuckets[idx]
                        let groupX = pLeft + CGFloat(idx) * groupStep
                        let isSelected = (bucket.slot == activeSlot)

                        // Subtle active column spotlight
                        if isSelected {
                            let colRect = CGRect(x: groupX + 1, y: pTop, width: max(4.0, groupStep - 2), height: h)
                            context.fill(
                                Path(roundedRect: colRect, cornerRadius: 4),
                                with: .color(localPalette.accentGold.opacity(localPalette.isDark ? 0.14 : 0.11))
                            )
                        }

                        let innerPad = max(2.0, groupStep * 0.12)
                        let pairGap: CGFloat = 2.0
                        let barW = max(2.5, (groupStep - innerPad * 2.0 - pairGap) * 0.5)

                        let avgNorm = OptionAnalyticsEngine.clamped(bucket.avg20DVolumeTenK / maxVal, min: 0.02, max: 1.0)
                        let actNorm = OptionAnalyticsEngine.clamped(bucket.volumeTenK / maxVal, min: 0.02, max: 1.0)
                        let avgH = max(3.0, CGFloat(avgNorm) * h)
                        let actH = max(3.0, CGFloat(actNorm) * h)

                        // Baseline 20D Bar (left of pair)
                        let avgRect = CGRect(
                            x: groupX + innerPad,
                            y: pTop + h - avgH,
                            width: barW,
                            height: avgH
                        )
                        let avgPath = Path(roundedRect: avgRect, cornerRadius: 2)
                        context.fill(avgPath, with: .color(localPalette.inkMuted.opacity(localPalette.isDark ? 0.42 : 0.28)))

                        // Selected Day Actual Bar (right of pair)
                        let actRect = CGRect(
                            x: groupX + innerPad + barW + pairGap,
                            y: pTop + h - actH,
                            width: barW,
                            height: actH
                        )
                        let actPath = Path(roundedRect: actRect, cornerRadius: 2)
                        let actColor = HeatColorScale.deltaVs20DAccent(deltaPct: bucket.deltaVs20DPct, palette: localPalette)
                        context.fill(actPath, with: .color(isSelected ? actColor : actColor.opacity(0.86)))
                        if isSelected {
                            context.stroke(actPath, with: .color(localPalette.inkPrimary), lineWidth: 1.1)
                        }

                        // X-axis slot ticks (09:30, 11:00, 12:30, 14:00, 15:30)
                        if idx == 0 || idx == 3 || idx == 6 || idx == 9 || idx == 12 {
                            let label = context.resolve(
                                Text(bucket.slot)
                                    .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(isSelected ? localPalette.inkPrimary : localPalette.inkMuted)
                            )
                            let cx = min(max(groupX + groupStep * 0.5, pLeft + 18), size.width - pRight - 18)
                            context.draw(label, at: CGPoint(x: cx, y: size.height - 9), anchor: .center)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            scrubBucket(atX: value.location.x, padL: padL, plotW: plotW, localBuckets: localBuckets)
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            if abs(value.translation.width) >= abs(value.translation.height) * 0.55 {
                                scrubBucket(atX: value.location.x, padL: padL, plotW: plotW, localBuckets: localBuckets)
                            }
                        }
                )
            }
            .frame(height: isRegularWidth ? 195 : 172)
            .accessibilityIdentifier("intraday_grouped_bar_canvas")
        }
    }

    private func scrubBucket(
        atX x: CGFloat,
        padL: CGFloat,
        plotW: CGFloat,
        localBuckets: [IntradayBucketMetric]
    ) {
        guard localBuckets.isEmpty == false, plotW > 0 else { return }
        let localX = min(max(x - padL, 0.0), plotW)
        let frac = Double(localX / plotW)
        let rawIdx = Int((frac * Double(localBuckets.count)).rounded(.down))
        let idx = min(max(rawIdx, 0), localBuckets.count - 1)
        let slot = localBuckets[idx].slot
        if lastScrubbedSlot != slot {
            lastScrubbedSlot = slot
            HapticsManager.shared.playChartScrubTick()
        }
        viewModel.selectedIntradaySlot = slot
    }

    private func chartLegendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkSecondary)
        }
    }

    // MARK: - 3. Bucket Pressure Tape & Session Fingerprint

    private var pressureTapeAndFingerprintSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            bucketPressureTapeCard
            sessionFingerprintCard
        }
    }

    private var bucketPressureTapeCard: some View {
        let localBuckets = buckets
        let localPalette = palette
        let shockSlot = radar.peakShockSlot
        let activeSlot = viewModel.selectedIntradaySlot ?? shockSlot
        let maxAbsDelta = max(
            20.0,
            localBuckets.map { abs(OptionAnalyticsEngine.finite($0.deltaVs20DPct)) }.max() ?? 60.0
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.IntradayText.bucketPressureTape(lang).uppercased())
                        .font(OptionTypography.eyebrow)
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                    Text(shockSlot)
                        .font(OptionTypography.kpiHero)
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                    Text(
                        isZH
                            ? "\(shockSlot) 是最强压力点，\(L10n.IntradayText.hotCoolCount(hot: radar.hotBucketCount, cool: radar.coolBucketCount, lang))。"
                            : "\(shockSlot) is the strongest pressure point; \(L10n.IntradayText.hotCoolCount(hot: radar.hotBucketCount, cool: radar.coolBucketCount, lang))."
                    )
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                EditorialBadge(
                    "\(radar.hotBucketCount) / \(radar.coolBucketCount)",
                    tone: radar.hotBucketCount >= radar.coolBucketCount ? .bullish : .bearish,
                    isMonospaced: true
                )
            }

            // Pure Canvas 13-Slot Horizontal Pressure Tape
            GeometryReader { geo in
                let totalW = max(1.0, geo.size.width)
                Canvas { context, size in
                    guard size.width > 16, size.height > 20, localBuckets.isEmpty == false else { return }
                    let n = localBuckets.count
                    let step = size.width / CGFloat(n)
                    let baseY = size.height - 20

                    for idx in 0..<n {
                        let b = localBuckets[idx]
                        let xCenter = (CGFloat(idx) + 0.5) * step
                        let mag = OptionAnalyticsEngine.clamped(abs(OptionAnalyticsEngine.finite(b.deltaVs20DPct)) / maxAbsDelta, min: 0.22, max: 1.0)
                        let padW = max(6.0, min(step * 0.72, step * (0.42 + 0.36 * CGFloat(mag))))
                        let padH: CGFloat = (b.slot == shockSlot) ? 10.0 : 6.0
                        let rect = CGRect(
                            x: xCenter - padW * 0.5,
                            y: baseY - padH,
                            width: padW,
                            height: padH
                        )
                        let color = HeatColorScale.deltaVs20DAccent(deltaPct: b.deltaVs20DPct, palette: localPalette)
                        let path = Path(roundedRect: rect, cornerRadius: 2)
                        context.fill(path, with: .color(color))

                        if b.slot == activeSlot {
                            let ring = rect.insetBy(dx: -2, dy: -2)
                            context.stroke(Path(roundedRect: ring, cornerRadius: 3), with: .color(localPalette.accentGold), lineWidth: 1.4)
                        }

                        // Compact hour tick ("09", "10", ..., "15")
                        let hourPrefix = String(b.slot.prefix(2))
                        let label = context.resolve(
                            Text(hourPrefix)
                                .font(.system(size: 9.5, weight: b.slot == activeSlot ? .bold : .regular, design: .monospaced))
                                .foregroundStyle(b.slot == activeSlot ? localPalette.inkPrimary : localPalette.inkMuted)
                        )
                        context.draw(label, at: CGPoint(x: xCenter, y: size.height - 7), anchor: .center)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            guard localBuckets.isEmpty == false else { return }
                            let frac = Double(min(max(value.location.x / totalW, 0.0), 1.0))
                            let rawIdx = Int((frac * Double(localBuckets.count)).rounded(.down))
                            let idx = min(max(rawIdx, 0), localBuckets.count - 1)
                            selectSlot(localBuckets[idx].slot)
                        }
                )
            }
            .frame(height: 44)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.hairline, lineWidth: 0.9)
            )
        }
        .editorialCard(accent: .terracotta, padding: 14)
        .accessibilityIdentifier("intraday_pressure_tape_card")
    }

    private struct IntradayPhaseItem: Identifiable, Sendable {
        let id: String
        let zh: String
        let en: String
        let sharePct: Double
        let vs20DPct: Double
    }

    private var sessionFingerprintCard: some View {
        let phases: [IntradayPhaseItem] = [
            IntradayPhaseItem(id: "open", zh: "开盘", en: "Open", sharePct: radar.openHourPct, vs20DPct: radar.openVs20DPct),
            IntradayPhaseItem(id: "midday", zh: "午盘", en: "Midday", sharePct: radar.middayPct, vs20DPct: radar.middayVs20DPct),
            IntradayPhaseItem(id: "close", zh: "尾盘", en: "Close", sharePct: radar.closeHourPct, vs20DPct: radar.closeVs20DPct)
        ]
        let standout = phases.max { abs($0.vs20DPct) < abs($1.vs20DPct) } ?? phases[2]
        let cpExt = segmentCPExtremes

        let columns: [GridItem] = [
            GridItem(.flexible(minimum: 95), spacing: 8),
            GridItem(.flexible(minimum: 95), spacing: 8),
            GridItem(.flexible(minimum: 95), spacing: 8)
        ]

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.IntradayText.sessionFingerprint(lang).uppercased())
                    .font(OptionTypography.eyebrow)
                    .tracking(0.6)
                    .foregroundStyle(palette.inkMuted)

                Text(
                    "\(isZH ? standout.zh : standout.en) \(OptionAnalyticsEngine.safeFormatPct(standout.vs20DPct)) vs 20D"
                )
                .font(OptionTypography.sectionTitle)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)

                Text(
                    isZH
                        ? "Call 偏向 \(cpExt.callTiltLabel) CP \(OptionAnalyticsEngine.safeFormatCP(cpExt.callTiltCP)) · 防守偏向 \(cpExt.defTiltLabel) CP \(OptionAnalyticsEngine.safeFormatCP(cpExt.defTiltCP))"
                        : "Call tilt \(cpExt.callTiltLabel) CP \(OptionAnalyticsEngine.safeFormatCP(cpExt.callTiltCP)) · Defensive tilt \(cpExt.defTiltLabel) CP \(OptionAnalyticsEngine.safeFormatCP(cpExt.defTiltCP))"
                )
                .font(OptionTypography.caption)
                .monospacedDigit()
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(phases) { phase in
                    let accent = HeatColorScale.deltaVs20DAccent(deltaPct: phase.vs20DPct, palette: palette)
                    let barRatio = OptionAnalyticsEngine.clamped(abs(OptionAnalyticsEngine.finite(phase.vs20DPct)) / 65.0, min: 0.14, max: 1.0)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(isZH ? phase.zh : phase.en)
                            .font(OptionTypography.micro)
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)

                        Text(String(format: "%.1f%%", OptionAnalyticsEngine.finite(phase.sharePct)))
                            .font(OptionTypography.kpiCompact)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)

                        Text("\(OptionAnalyticsEngine.safeFormatPct(phase.vs20DPct))")
                            .font(OptionTypography.monoMicro)
                            .monospacedDigit()
                            .foregroundStyle(accent)
                            .lineLimit(1)

                        GeometryReader { geo in
                            let w = max(1.0, geo.size.width)
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(palette.surfaceSubtle)
                                Capsule()
                                    .fill(accent)
                                    .frame(width: min(w, max(6.0, w * CGFloat(barRatio))))
                            }
                        }
                        .frame(height: 3.5)
                    }
                    .padding(10)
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
            }
        }
        .editorialCard(accent: .gold, padding: 14)
        .accessibilityIdentifier("intraday_fingerprint_card")
    }

    // MARK: - 4. Intraday Risk Radar (66/100) + Deviation Tape + Minute Pressure Handoff

    private var intradayRiskRadarSection: some View {
        let score = min(100, max(0, radar.riskScore))
        let scoreAccent = HeatColorScale.riskScoreAccent(score: Double(score), palette: palette)
        let regimeLabel: String = {
            if score >= 65 {
                return L10n.t("高热冲击", "Elevated Heat", lang)
            } else if score >= 40 {
                return L10n.t("中枢活跃", "Active Tape", lang)
            } else {
                return L10n.t("温和低波", "Calm Tape", lang)
            }
        }()

        let subCardColumns: [GridItem] = [
            GridItem(.flexible(minimum: 145), spacing: 8),
            GridItem(.flexible(minimum: 145), spacing: 8)
        ]

        return VStack(alignment: .leading, spacing: 14) {
            // Risk Score Hero + Semantic Gauge Bar
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.IntradayText.riskRadar(lang).uppercased())
                            .font(OptionTypography.eyebrow)
                            .tracking(0.6)
                            .foregroundStyle(palette.inkMuted)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(score)")
                                .font(.system(size: 38, weight: .bold, design: .serif))
                                .monospacedDigit()
                                .foregroundStyle(palette.inkPrimary)
                            Text("/ 100")
                                .font(OptionTypography.monoMetric)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkMuted)
                        }
                    }

                    Spacer(minLength: 8)

                    EditorialBadge(
                        regimeLabel,
                        tone: score >= 65 ? .bullish : (score >= 40 ? .gold : .bearish)
                    )
                }

                // Pure Canvas Semantic Gauge Bar (0...100)
                riskScoreGaugeCanvas(score: score)
                    .frame(height: 18)

                Text(
                    isZH
                        ? "\(radar.peakShockSlot) 是最大成交冲击，\(radar.defensiveCPSlot) 防守 CP 最低，\(radar.callChaseSlot) Call 追击最强。"
                        : "\(radar.peakShockSlot) is the largest volume shock, \(radar.defensiveCPSlot) holds the lowest defensive CP, and \(radar.callChaseSlot) leads call chase."
                )
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            // 4 Clean Non-Truncating Sub-Cards (strictly 2x2 grid for zero clipping)
            LazyVGrid(columns: subCardColumns, spacing: 8) {
                Button {
                    selectSlot(radar.peakShockSlot)
                } label: {
                    riskRadarSubCard(
                        title: L10n.t("成交冲击", "Volume Shock", lang),
                        hero: radar.peakShockSlot,
                        badge: OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct),
                        detail: isZH
                            ? "\(OptionAnalyticsEngine.safeFormatVolumeTenK(radar.peakShockVolumeTenK, isChinese: true)) · 占全日 \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.peakShockSharePct)))"
                            : "\(OptionAnalyticsEngine.safeFormatVolumeTenK(radar.peakShockVolumeTenK, isChinese: false)) · \(String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.peakShockSharePct))) share",
                        topBarColor: palette.bullishTerracotta
                    )
                }
                .buttonStyle(.plain)

                Button {
                    selectSlot(radar.defensiveCPSlot)
                } label: {
                    riskRadarSubCard(
                        title: L10n.t("防守 CP", "Defensive CP", lang),
                        hero: radar.defensiveCPSlot,
                        badge: "CP \(OptionAnalyticsEngine.safeFormatCP(radar.defensiveCPRatio))",
                        detail: L10n.t("全天最低防御偏向时段", "Lowest Call/Put defensive tilt", lang),
                        topBarColor: palette.bearishCobalt
                    )
                }
                .buttonStyle(.plain)

                Button {
                    selectSlot(radar.callChaseSlot)
                } label: {
                    riskRadarSubCard(
                        title: L10n.t("Call 追击", "Call Chase", lang),
                        hero: radar.callChaseSlot,
                        badge: "CP \(OptionAnalyticsEngine.safeFormatCP(radar.callChaseCPRatio))",
                        detail: L10n.t("全天最高看涨追击时段", "Peak Call-chase momentum slot", lang),
                        topBarColor: palette.bullishTerracotta
                    )
                }
                .buttonStyle(.plain)

                riskRadarSubCard(
                    title: L10n.t("三桶集中", "Top-3 Buckets", lang),
                    hero: String(format: "%.1f%%", OptionAnalyticsEngine.finite(radar.top3BucketConcentrationPct)),
                    badge: nil,
                    detail: radar.top3BucketSlots.joined(separator: " / "),
                    topBarColor: palette.accentGold
                )
            }

            HairlineDivider()

            // Pure Canvas Deviation Tape Chart
            deviationTapeCard

            // Minute Pressure Handoff Editorial Reading Card
            minutePressureHandoffCard(scoreAccent: scoreAccent)
        }
        .editorialCard(accent: score >= 65 ? .terracotta : .gold, padding: 14)
        .accessibilityIdentifier("intraday_risk_radar_card")
    }

    private func riskScoreGaugeCanvas(score: Int) -> some View {
        let clampedScore = Double(min(100, max(0, score)))
        let localPalette = palette
        return Canvas { context, size in
            guard size.width > 20, size.height > 8 else { return }
            let barH: CGFloat = 8
            let y = (size.height - barH) * 0.5
            let w = size.width

            // 3 semantic architectural zones: 0-40 Cobalt, 40-65 Gold, 65-100 Terracotta
            let z1W = w * 0.40
            let z2W = w * 0.25
            let z3W = max(0.0, w - z1W - z2W)
            let gap: CGFloat = 2.0

            let r1 = CGRect(x: 0, y: y, width: max(2.0, z1W - gap), height: barH)
            let r2 = CGRect(x: z1W, y: y, width: max(2.0, z2W - gap), height: barH)
            let r3 = CGRect(x: z1W + z2W, y: y, width: max(2.0, z3W), height: barH)

            context.fill(Path(roundedRect: r1, cornerRadius: 3), with: .color(localPalette.bearishCobalt.opacity(0.65)))
            context.fill(Path(roundedRect: r2, cornerRadius: 3), with: .color(localPalette.accentGold.opacity(0.75)))
            context.fill(Path(roundedRect: r3, cornerRadius: 3), with: .color(localPalette.bullishTerracotta.opacity(0.85)))

            // Score marker needle
            let markerX = min(max(w * CGFloat(clampedScore / 100.0), 6.0), w - 6.0)
            let markerRect = CGRect(x: markerX - 4.5, y: (size.height - 14.0) * 0.5, width: 9.0, height: 14.0)
            let markerPath = Path(roundedRect: markerRect, cornerRadius: 3)
            context.fill(markerPath, with: .color(localPalette.card))
            context.stroke(markerPath, with: .color(localPalette.inkPrimary), lineWidth: 2.0)
        }
    }

    private func riskRadarSubCard(
        title: String,
        hero: String,
        badge: String?,
        detail: String,
        topBarColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 6) {
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if let badge {
                    Text(badge)
                        .font(OptionTypography.monoMicro)
                        .monospacedDigit()
                        .foregroundStyle(topBarColor)
                        .lineLimit(1)
                }
            }

            Text(hero)
                .font(OptionTypography.kpiFigure)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Text(detail)
                .font(OptionTypography.caption)
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 10)
        .padding(.bottom, 10)
        .padding(.horizontal, 11)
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

    private var deviationTapeCard: some View {
        let localBuckets = buckets
        let localPalette = palette
        let activeSlot = viewModel.selectedIntradaySlot ?? radar.peakShockSlot
        let maxAbs = max(
            20.0,
            localBuckets.map { abs(OptionAnalyticsEngine.finite($0.deltaVs20DPct)) }.max() ?? 60.0
        )

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.IntradayText.deviationTape(lang))
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer(minLength: 4)
                EditorialBadge(
                    "\(radar.hotBucketCount)/\(radar.coolBucketCount)",
                    tone: .bullish,
                    isMonospaced: true
                )
            }

            GeometryReader { geo in
                let totalW = max(1.0, geo.size.width)
                Canvas { context, size in
                    guard size.width > 16, size.height > 28, localBuckets.isEmpty == false else { return }
                    let n = localBuckets.count
                    let gap: CGFloat = 4.0
                    let barW = max(4.0, (size.width - gap * CGFloat(max(0, n - 1))) / CGFloat(n))
                    let hasNegatives = localBuckets.contains { OptionAnalyticsEngine.finite($0.deltaVs20DPct) < 0.0 }
                    let plotBottom = size.height - 16
                    let zeroY: CGFloat = hasNegatives ? (plotBottom * 0.62) : (plotBottom - 2)

                    // Zero baseline hairline
                    var zeroRule = Path()
                    zeroRule.move(to: CGPoint(x: 0, y: zeroY))
                    zeroRule.addLine(to: CGPoint(x: size.width, y: zeroY))
                    context.stroke(zeroRule, with: .color(localPalette.hairlineStrong), lineWidth: 1)

                    for idx in 0..<n {
                        let b = localBuckets[idx]
                        let d = OptionAnalyticsEngine.finite(b.deltaVs20DPct)
                        let frac = OptionAnalyticsEngine.clamped(abs(d) / maxAbs, min: 0.08, max: 1.0)
                        let x = CGFloat(idx) * (barW + gap)

                        // Subtle background track well
                        let wellRect = CGRect(x: x, y: 2, width: barW, height: max(4.0, plotBottom - 4))
                        context.fill(
                            Path(roundedRect: wellRect, cornerRadius: 2),
                            with: .color(localPalette.surfaceSubtle.opacity(0.65))
                        )

                        let maxPosH = max(6.0, zeroY - 4)
                        let maxNegH = max(6.0, plotBottom - zeroY - 2)
                        let barRect: CGRect
                        if d >= 0 {
                            let h = max(4.0, CGFloat(frac) * maxPosH)
                            barRect = CGRect(x: x, y: zeroY - h, width: barW, height: h)
                        } else {
                            let h = max(4.0, CGFloat(frac) * maxNegH)
                            barRect = CGRect(x: x, y: zeroY, width: barW, height: h)
                        }

                        let fill = HeatColorScale.deltaVs20DAccent(deltaPct: d, palette: localPalette)
                        let barPath = Path(roundedRect: barRect, cornerRadius: 2)
                        context.fill(barPath, with: .color(fill))

                        if b.slot == activeSlot {
                            context.stroke(barPath, with: .color(localPalette.inkPrimary), lineWidth: 1.4)
                        }

                        if idx == 0 || idx == 6 || idx == 12 {
                            let tick = context.resolve(
                                Text(b.slot)
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(localPalette.inkMuted)
                            )
                            let tx = min(max(x + barW * 0.5, 16), size.width - 16)
                            context.draw(tick, at: CGPoint(x: tx, y: size.height - 6), anchor: .center)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            scrubBucket(atX: value.location.x, padL: 0, plotW: totalW, localBuckets: localBuckets)
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            if abs(value.translation.width) >= abs(value.translation.height) * 0.55 {
                                scrubBucket(atX: value.location.x, padL: 0, plotW: totalW, localBuckets: localBuckets)
                            }
                        }
                )
            }
            .frame(height: 92)
            .accessibilityIdentifier("intraday_deviation_tape_canvas")
        }
        .padding(11)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    private func minutePressureHandoffCard(scoreAccent: Color) -> some View {
        let leadSym = hottestRow?.symbol ?? "SPY"
        return VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("分钟压力接力", "MINUTE PRESSURE HANDOFF", lang))
                .font(OptionTypography.eyebrow)
                .tracking(0.7)
                .foregroundStyle(scoreAccent)

            Text(
                isZH
                    ? "从 \(radar.peakShockSlot) 冲击读到 \(leadSym) 扩散"
                    : "From \(radar.peakShockSlot) shock to \(leadSym) breadth"
            )
            .font(OptionTypography.sectionTitle)
            .foregroundStyle(palette.inkPrimary)
            .fixedSize(horizontal: false, vertical: true)

            Text(
                isZH
                    ? "先把日内最大偏离（\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct))）和 CP 极值（防守 \(radar.defensiveCPSlot) / 追击 \(radar.callChaseSlot)）定位，再进入标的轮动象限，确认热度是全面扩散还是只集中在少数标的。"
                    : "Anchor the peak intraday shock (\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct))) and CP extremes (defense \(radar.defensiveCPSlot) / chase \(radar.callChaseSlot)), then cross-check the Rotation Quadrant to verify whether heat is broad or concentrated."
            )
            .font(OptionTypography.body)
            .foregroundStyle(palette.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                handoffTag(
                    label: L10n.t("压力极点", "Shock Peak", lang),
                    value: "\(radar.peakShockSlot) \(OptionAnalyticsEngine.safeFormatPct(radar.peakShockDeltaPct))"
                )
                handoffTag(
                    label: L10n.t("轮动广度", "Breadth", lang),
                    value: "\(rotation.warmCount)/\(rotation.coolCount) · \(String(format: "%.0f%%", rotation.breadthPct))"
                )
            }

            Button {
                viewModel.selectLens(.rotation)
            } label: {
                HStack(spacing: 6) {
                    Text(L10n.t("进入轮动象限验证扩散", "Open Rotation Quadrant", lang))
                        .font(OptionTypography.cardTitle)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(palette.accentGoldInk)
                .padding(.horizontal, 14)
                .frame(minHeight: OptionTheme.minHitTarget)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.accentGold)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("intraday_open_rotation_btn")
        }
        .padding(.vertical, 12)
        .padding(.trailing, 12)
        .padding(.leading, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack(alignment: .leading) {
                palette.surfaceElevated
                Rectangle()
                    .fill(palette.bullishTerracotta)
                    .frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(palette.hairline, lineWidth: 0.9)
        )
    }

    private func handoffTag(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 10)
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

    // MARK: - Selection Helpers

    private func selectSlot(_ slot: String) {
        HapticsManager.shared.playFilterToggle()
        let anim: Animation = reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
        withAnimation(anim) {
            viewModel.selectedIntradaySlot = slot
        }
    }

    private func toggleSlot(_ slot: String) {
        HapticsManager.shared.playFilterToggle()
        let anim: Animation = reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring
        withAnimation(anim) {
            viewModel.selectedIntradaySlot = (viewModel.selectedIntradaySlot == slot) ? nil : slot
        }
    }
}
