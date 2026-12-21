import SwiftUI

@MainActor
public struct TradingCalendarSheet: View {
    private enum DisplayMode: String, CaseIterable, Identifiable {
        case calendar
        case list

        var id: String { rawValue }
    }

    @ObservedObject public var viewModel: OptionBriefViewModel

    @Environment(\.optionPalette) private var palette
    @Environment(\.appLanguage) private var language
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var displayMode: DisplayMode = .calendar
    @State private var displayedYear: Int
    @State private var displayedMonth: Int
    @State private var listMonthOnly: Bool = false

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
        let parsed = Self.parseYearMonthDay(viewModel.selectedDateISO)
        _displayedYear = State(initialValue: parsed.year)
        _displayedMonth = State(initialValue: parsed.month)
    }

    private var isChinese: Bool {
        language == .zhHans
    }

    private var history: [CrossDaySessionPoint] {
        viewModel.snapshot.crossDayHistory
    }

    /// Safe lookup dictionary built via loop (never `Dictionary(uniqueKeysWithValues:)`).
    private var sessionLookup: [String: CrossDaySessionPoint] {
        var map: [String: CrossDaySessionPoint] = [:]
        map.reserveCapacity(history.count)
        for item in history {
            map[item.dateISO] = item
        }
        return map
    }

    private var monthSessions: [CrossDaySessionPoint] {
        let prefix = String(format: "%04d-%02d-", displayedYear, displayedMonth)
        return history.filter { $0.dateISO.hasPrefix(prefix) }
    }

    private var monthTotalVolumeTenK: Double {
        monthSessions.reduce(0.0) { acc, item in
            acc + max(0.0, OptionAnalyticsEngine.finite(item.totalVolumeTenK))
        }
    }

    private var minYearMonth: (year: Int, month: Int) {
        let parsed = Self.parseYearMonthDay(history.first?.dateISO ?? EmbeddedOptionBaseline.earliestDateISO)
        return (parsed.year, parsed.month)
    }

    private var maxYearMonth: (year: Int, month: Int) {
        let parsed = Self.parseYearMonthDay(history.last?.dateISO ?? EmbeddedOptionBaseline.latestDateISO)
        return (parsed.year, parsed.month)
    }

    private var canGoPrevMonth: Bool {
        (displayedYear * 12 + displayedMonth) > (minYearMonth.year * 12 + minYearMonth.month)
    }

    private var canGoNextMonth: Bool {
        (displayedYear * 12 + displayedMonth) < (maxYearMonth.year * 12 + maxYearMonth.month)
    }

    public var body: some View {
        VStack(spacing: 0) {
            headerBar
            HairlineDivider(axis: .horizontal)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    threeCellSummaryCard
                    segmentedModePicker

                    if displayMode == .calendar {
                        monthStepperRow
                        selectedSessionSnapshotCard
                        gregorianCalendarGrid
                        historicalExtremesSection
                    } else {
                        listModeFilterBar
                        chronologicalListView
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
        }
        .background(palette.canvas.ignoresSafeArea())
        .accessibilityIdentifier("trading_calendar_sheet")
    }

    // MARK: - Header Bar (Close / Title / Latest)

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                viewModel.dismissActiveSheet()
            } label: {
                Text(L10n.CommonText.close(language))
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(palette.inkPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                    )
                    .frame(minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("calendar_close_btn")

            Spacer(minLength: 4)

            VStack(spacing: 2) {
                Text(L10n.t("交易日导航", "TRADING-DAY NAVIGATOR", language))
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .tracking(isChinese ? 0.4 : 0.8)
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)

                Text(L10n.t("选择交易日", "Choose Trading Day", language))
                    .font(OptionTypography.sheetTitle)
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }

            Spacer(minLength: 4)

            Button {
                viewModel.jumpToLatestSession()
                let parsed = Self.parseYearMonthDay(viewModel.selectedDateISO)
                withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                    displayedYear = parsed.year
                    displayedMonth = parsed.month
                }
            } label: {
                Text(L10n.OverviewText.backToLatest(language))
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(
                        viewModel.isViewingLatestSession
                            ? palette.inkMuted
                            : (palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    )
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(
                                viewModel.isViewingLatestSession ? palette.hairline : palette.goldHairline,
                                lineWidth: 1
                            )
                    )
                    .frame(minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("calendar_latest_btn")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(palette.card)
    }

    // MARK: - 3-Cell Summary Strip (Selected Date / Month Sessions / Month Volume)

    private var threeCellSummaryCard: some View {
        HStack(spacing: 0) {
            summaryCell(
                label: L10n.t("当前选择", "Selected Date", language),
                value: viewModel.selectedDateISO
            )

            HairlineDivider(axis: .vertical)
                .frame(height: 40)

            summaryCell(
                label: L10n.t("本月交易日", "Month Sessions", language),
                value: "\(monthSessions.count)"
            )

            HairlineDivider(axis: .vertical)
                .frame(height: 40)

            summaryCell(
                label: L10n.t("本月成交", "Month Volume", language),
                value: OptionAnalyticsEngine.safeFormatVolumeTenK(monthTotalVolumeTenK, isChinese: isChinese)
            )
        }
        .editorialCard(accent: .none, padding: 12)
        .accessibilityIdentifier("calendar_summary_strip")
    }

    private func summaryCell(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.84)

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.80)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Segmented Calendar / List Picker

    private var segmentedModePicker: some View {
        HStack(spacing: 4) {
            modeSegmentButton(
                mode: .calendar,
                title: L10n.t("月历", "Calendar", language),
                systemImage: "calendar",
                identifier: "calendar_mode_calendar"
            )
            modeSegmentButton(
                mode: .list,
                title: L10n.t("列表", "List", language),
                systemImage: "list.bullet",
                identifier: "calendar_mode_list"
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

    private func modeSegmentButton(
        mode: DisplayMode,
        title: String,
        systemImage: String,
        identifier: String
    ) -> some View {
        let isSelected = (displayMode == mode)
        return Button {
            HapticsManager.shared.playFilterToggle()
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
                displayMode = mode
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 13.5, weight: isSelected ? .bold : .medium, design: .default))
            }
            .foregroundStyle(isSelected ? palette.inkPrimary : palette.inkSecondary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? palette.card : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isSelected ? palette.hairlineStrong : Color.clear, lineWidth: 0.9)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Month Prev / Next Controls

    private var monthStepperRow: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                    Text(L10n.t("上一月", "Prev", language))
                        .font(OptionTypography.bodyMedium)
                }
                .foregroundStyle(canGoPrevMonth ? palette.inkPrimary : palette.inkMuted.opacity(0.4))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )
                .frame(minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
            .disabled(canGoPrevMonth == false)
            .accessibilityIdentifier("calendar_prev_month_btn")

            Spacer()

            Text(Self.monthTitle(year: displayedYear, month: displayedMonth, isChinese: isChinese))
                .font(OptionTypography.sectionTitle)
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .accessibilityIdentifier("calendar_month_title")

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                HStack(spacing: 4) {
                    Text(L10n.t("下一月", "Next", language))
                        .font(OptionTypography.bodyMedium)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(canGoNextMonth ? palette.inkPrimary : palette.inkMuted.opacity(0.4))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )
                .frame(minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
            .disabled(canGoNextMonth == false)
            .accessibilityIdentifier("calendar_next_month_btn")
        }
    }

    // MARK: - Selected Session Snapshot Strip

    private var selectedSessionSnapshotCard: some View {
        let dates = viewModel.allSessionDatesISO
        let idx = viewModel.selectedDateIndex
        let prevPoint: CrossDaySessionPoint? = (idx > 0 && idx - 1 < history.count) ? history[idx - 1] : nil
        let nextPoint: CrossDaySessionPoint? = (idx + 1 < history.count) ? history[idx + 1] : nil
        let snap = viewModel.snapshot

        let isRegular = (horizontalSizeClass == .regular)
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 10),
            count: isRegular ? 4 : 2
        )

        return VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(
                columns: columns,
                spacing: 10
            ) {
                snapshotStripCell(
                    label: L10n.t("交易日快照", "Snapshot", language),
                    value: snap.dateISO,
                    footnote: "\(idx + 1)/\(max(1, dates.count))",
                    footnoteColor: palette.inkMuted
                )

                snapshotStripCell(
                    label: L10n.OverviewText.volumeMetric(language),
                    value: OptionAnalyticsEngine.safeFormatVolumeTenK(snap.totalVolumeTenK, isChinese: isChinese),
                    footnote: "\(L10n.CommonText.vsPrev(language)) \(OptionAnalyticsEngine.safeFormatPct(snap.volumeVsPrevPct))",
                    footnoteColor: snap.volumeVsPrevPct >= 0 ? palette.positiveEmerald : palette.bearishCobalt
                )

                snapshotStripCell(
                    label: L10n.OverviewText.premiumMetric(language),
                    value: OptionAnalyticsEngine.safeFormatPremium(billions: snap.totalPremiumBillions),
                    footnote: L10n.t("全市场", "Market", language),
                    footnoteColor: palette.inkMuted
                )

                snapshotStripCell(
                    label: "Call / Put",
                    value: OptionAnalyticsEngine.safeFormatCP(snap.overallCPRatio),
                    footnote: L10n.t("成交结构", "Structure", language),
                    footnoteColor: HeatColorScale.cpRatioAccent(cpRatio: snap.overallCPRatio, palette: palette)
                )
            }

            HairlineDivider(axis: .horizontal)

            HStack {
                if let prevPoint {
                    Button {
                        selectAndSyncMonth(prevPoint.dateISO)
                    } label: {
                        Text(
                            "\(L10n.t("前一日", "Prev", language)) \(Self.mmdd(prevPoint.dateISO)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(prevPoint.totalVolumeTenK, isChinese: isChinese))"
                        )
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkSecondary)
                        .monospacedDigit()
                        .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(L10n.t("已至最早交易日", "Earliest archive day", language))
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkMuted)
                }

                Spacer(minLength: 6)

                if let nextPoint {
                    Button {
                        selectAndSyncMonth(nextPoint.dateISO)
                    } label: {
                        Text(
                            "\(L10n.t("后一日", "Next", language)) \(Self.mmdd(nextPoint.dateISO)) · \(OptionAnalyticsEngine.safeFormatVolumeTenK(nextPoint.totalVolumeTenK, isChinese: isChinese))"
                        )
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkSecondary)
                        .monospacedDigit()
                        .lineLimit(1)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(L10n.t("后一日 最新完整日", "Latest complete session", language))
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .lineLimit(1)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 12)
        .accessibilityIdentifier("calendar_selected_snapshot_card")
    }

    private func snapshotStripCell(
        label: String,
        value: String,
        footnote: String,
        footnoteColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10.5, weight: .semibold, design: .default))
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(value)
                .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.inkPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(footnote)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(footnoteColor)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 7-Column Monday-First Gregorian Calendar Grid

    private var gregorianCalendarGrid: some View {
        let weekdays = isChinese
            ? ["一", "二", "三", "四", "五", "六", "日"]
            : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let leadingBlanks = Self.mondayFirstLeadingOffset(year: displayedYear, month: displayedMonth)
        let daysInMonth = Self.numberOfDaysInMonth(year: displayedYear, month: displayedMonth)
        let lookup = sessionLookup
        let totalCells = leadingBlanks + daysInMonth
        let gridColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

        return VStack(spacing: 10) {
            // Weekday Headers
            LazyVGrid(columns: gridColumns, spacing: 6) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { idx, label in
                    Text(label)
                        .font(.system(size: 11.5, weight: .semibold, design: .default))
                        .foregroundStyle(idx >= 5 ? palette.inkMuted : palette.inkSecondary)
                        .frame(maxWidth: .infinity)
                }
            }

            // Day Cells
            LazyVGrid(columns: gridColumns, spacing: 6) {
                ForEach(0..<totalCells, id: \.self) { slot in
                    if slot < leadingBlanks {
                        Color.clear
                            .frame(height: 48)
                    } else {
                        let day = slot - leadingBlanks + 1
                        let iso = String(format: "%04d-%02d-%02d", displayedYear, displayedMonth, day)
                        let session = lookup[iso]
                        calendarDayCell(day: day, dateISO: iso, session: session)
                    }
                }
            }

            // Legend + Open Session Action
            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(palette.positiveEmerald)
                        .frame(width: 6, height: 6)
                    Text(L10n.t("已选日", "Selected", language))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }

                HStack(spacing: 5) {
                    Circle()
                        .fill(palette.accentGold)
                        .frame(width: 6, height: 6)
                    Text(L10n.OverviewText.dataLanded(language))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }

                Spacer()

                Button {
                    viewModel.dismissActiveSheet()
                } label: {
                    Text(L10n.t("确认查看", "Open Session", language))
                        .font(.system(size: 12.5, weight: .bold, design: .default))
                        .foregroundStyle(palette.accentGoldInk)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.accentGold)
                        )
                        .frame(minHeight: OptionTheme.minHitTarget)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("calendar_confirm_btn")
            }
            .padding(.top, 4)
        }
        .editorialCard(accent: .none, padding: 12)
    }

    @ViewBuilder
    private func calendarDayCell(
        day: Int,
        dateISO: String,
        session: CrossDaySessionPoint?
    ) -> some View {
        let isSelected = (dateISO == viewModel.selectedDateISO)

        if let session {
            let isHeavyVolume = session.totalVolumeTenK >= 7_400.0
            let dotColor: Color = isSelected
                ? palette.positiveEmerald
                : (isHeavyVolume ? palette.accentGold : palette.bearishCobalt.opacity(0.80))

            Button {
                viewModel.selectDateISO(dateISO, playHaptic: true)
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(
                            isSelected
                                ? palette.accentGold.opacity(palette.isDark ? 0.24 : 0.16)
                                : palette.card
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(
                                    isSelected ? palette.accentGold : palette.hairlineStrong,
                                    lineWidth: isSelected ? 1.5 : 0.9
                                )
                        )

                    Text("\(day)")
                        .font(.system(size: 14, weight: isSelected ? .bold : .semibold, design: .monospaced))
                        .foregroundStyle(
                            isSelected
                                ? (palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                                : palette.inkPrimary
                        )
                        .monospacedDigit()

                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Circle()
                                .fill(dotColor)
                                .frame(width: 5.5, height: 5.5)
                                .padding(5)
                        }
                    }
                }
                .frame(height: 48)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("calendar_day_\(dateISO)")
            .accessibilityLabel("\(dateISO), \(OptionAnalyticsEngine.safeFormatVolumeTenK(session.totalVolumeTenK, isChinese: isChinese))")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        } else {
            Text("\(day)")
                .font(.system(size: 13.5, weight: .regular, design: .monospaced))
                .foregroundStyle(palette.inkMuted.opacity(0.45))
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .accessibilityHidden(true)
        }
    }

    // MARK: - Historical Extremes Quick Jump

    private var historicalExtremesSection: some View {
        let peakVol = history.max { $0.totalVolumeTenK < $1.totalVolumeTenK }
        let peakPrem = history.max { $0.premiumBillions < $1.premiumBillions }
        let peakCP = history.max { $0.cpRatio < $1.cpRatio }

        return VStack(alignment: .leading, spacing: 8) {
            Text(L10n.TradingCalendarText.historicExtremes(language))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let peakVol {
                        extremeJumpPill(
                            label: L10n.t("量能峰值", "Peak Vol", language),
                            dateISO: peakVol.dateISO,
                            detail: OptionAnalyticsEngine.safeFormatVolumeTenK(peakVol.totalVolumeTenK, isChinese: isChinese),
                            tone: .bullish
                        )
                    }
                    if let peakPrem {
                        extremeJumpPill(
                            label: L10n.t("权利金峰值", "Peak Prem", language),
                            dateISO: peakPrem.dateISO,
                            detail: OptionAnalyticsEngine.safeFormatPremium(billions: peakPrem.premiumBillions),
                            tone: .gold
                        )
                    }
                    if let peakCP {
                        extremeJumpPill(
                            label: L10n.t("最高 CP", "Peak CP", language),
                            dateISO: peakCP.dateISO,
                            detail: "CP \(OptionAnalyticsEngine.safeFormatCP(peakCP.cpRatio))",
                            tone: .bearish
                        )
                    }
                }
            }
        }
    }

    private func extremeJumpPill(
        label: String,
        dateISO: String,
        detail: String,
        tone: EditorialBadge.BadgeTone
    ) -> some View {
        Button {
            selectAndSyncMonth(dateISO)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                EditorialBadge(label, tone: tone)
                Text(dateISO)
                    .font(OptionTypography.monoTableBold)
                    .foregroundStyle(palette.inkPrimary)
                    .monospacedDigit()
                Text(detail)
                    .font(OptionTypography.monoMicro)
                    .foregroundStyle(palette.inkMuted)
                    .monospacedDigit()
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(
                        dateISO == viewModel.selectedDateISO ? palette.accentGold : palette.hairline,
                        lineWidth: dateISO == viewModel.selectedDateISO ? 1.25 : 0.9
                    )
            )
            .frame(minHeight: OptionTheme.minHitTarget)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Chronological List Mode

    private var listModeFilterBar: some View {
        HStack {
            Text(L10n.TradingCalendarText.subtitle(language))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Spacer(minLength: 6)

            Button {
                HapticsManager.shared.playFilterToggle()
                listMonthOnly.toggle()
            } label: {
                EditorialBadge(
                    listMonthOnly
                        ? Self.monthTitle(year: displayedYear, month: displayedMonth, isChinese: isChinese)
                        : L10n.t("全部 \(history.count) 日", "All \(history.count)d", language),
                    tone: listMonthOnly ? .gold : .neutral,
                    isMonospaced: true
                )
                .frame(minHeight: OptionTheme.minHitTarget)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("calendar_list_scope_btn")
        }
    }

    private var chronologicalListView: some View {
        let source = listMonthOnly ? monthSessions : history
        let rows = Array(source.reversed())

        return LazyVStack(spacing: 8) {
            ForEach(rows) { point in
                let isSelected = (point.dateISO == viewModel.selectedDateISO)
                let accent: EditorialAccentBarStyle = isSelected
                    ? .gold
                    : (point.totalVolumeTenK >= 7_400.0 ? .terracotta : .cobalt)

                Button {
                    selectAndSyncMonth(point.dateISO)
                    viewModel.dismissActiveSheet()
                } label: {
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(point.dateISO)
                                    .font(OptionTypography.monoMetric)
                                    .foregroundStyle(palette.inkPrimary)
                                    .monospacedDigit()

                                EditorialBadge(point.topLeaderSymbol, tone: isSelected ? .gold : .neutral, isMonospaced: true)
                            }

                            Text(
                                isChinese
                                    ? "个股 \(String(format: "%.1f%%", point.stockSharePct)) · 指数 \(String(format: "%.1f%%", point.indexSharePct))"
                                    : "Stock \(String(format: "%.1f%%", point.stockSharePct)) · Index \(String(format: "%.1f%%", point.indexSharePct))"
                            )
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.inkMuted)
                            .monospacedDigit()
                        }

                        Spacer(minLength: 4)

                        VStack(alignment: .trailing, spacing: 3) {
                            Text(OptionAnalyticsEngine.safeFormatVolumeTenK(point.totalVolumeTenK, isChinese: isChinese))
                                .font(OptionTypography.monoTableBold)
                                .foregroundStyle(palette.inkPrimary)
                                .monospacedDigit()

                            Text(
                                "\(OptionAnalyticsEngine.safeFormatPremium(billions: point.premiumBillions)) · CP \(OptionAnalyticsEngine.safeFormatCP(point.cpRatio))"
                            )
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(HeatColorScale.cpRatioAccent(cpRatio: point.cpRatio, palette: palette))
                            .monospacedDigit()
                        }
                    }
                    .editorialCard(accent: accent, padding: 11, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("calendar_list_row_\(point.dateISO)")
            }
        }
    }

    // MARK: - Actions & Pure Gregorian Helpers

    private func shiftMonth(by delta: Int) {
        let total = displayedYear * 12 + (displayedMonth - 1) + delta
        let minTotal = minYearMonth.year * 12 + (minYearMonth.month - 1)
        let maxTotal = maxYearMonth.year * 12 + (maxYearMonth.month - 1)
        let clamped = min(max(total, minTotal), maxTotal)
        let nextYear = clamped / 12
        let nextMonth = (clamped % 12) + 1
        guard nextYear != displayedYear || nextMonth != displayedMonth else { return }
        HapticsManager.shared.playSelection()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
            displayedYear = nextYear
            displayedMonth = nextMonth
        }
    }

    private func selectAndSyncMonth(_ dateISO: String) {
        viewModel.selectDateISO(dateISO, playHaptic: true)
        let parsed = Self.parseYearMonthDay(dateISO)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring) {
            displayedYear = parsed.year
            displayedMonth = parsed.month
        }
    }

    private static func parseYearMonthDay(_ iso: String) -> (year: Int, month: Int, day: Int) {
        let parts = iso.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]),
              (1...12).contains(m),
              (1...31).contains(d) else {
            return (2026, 12, 18)
        }
        return (y, m, d)
    }

    private static func mmdd(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[1])/\(parts[2])"
    }

    private static func monthTitle(year: Int, month: Int, isChinese: Bool) -> String {
        let safeMonth = min(max(month, 1), 12)
        if isChinese {
            return "\(year)年\(safeMonth)月"
        }
        let names = [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ]
        return "\(names[safeMonth - 1]) \(year)"
    }

    private static func gregorianUTCCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    /// Returns zero-based leading empty cells for Monday-first calendar layout (`Mon = 0 ... Sun = 6`).
    private static func mondayFirstLeadingOffset(year: Int, month: Int) -> Int {
        let calendar = gregorianUTCCalendar()
        let comps = DateComponents(year: year, month: month, day: 1)
        guard let firstDay = calendar.date(from: comps) else { return 0 }
        let weekday = calendar.component(.weekday, from: firstDay)
        return (weekday + 5) % 7
    }

    private static func numberOfDaysInMonth(year: Int, month: Int) -> Int {
        let calendar = gregorianUTCCalendar()
        let comps = DateComponents(year: year, month: month, day: 1)
        guard let firstDay = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: firstDay) else {
            return 30
        }
        return range.count
    }
}
