import SwiftUI

@MainActor
public struct ContentView: View {
    @ObservedObject public var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var language: AppLanguage {
        viewModel.language
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private var lensAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.editorialSpring
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            palette.canvas
                .ignoresSafeArea()

            VStack(spacing: 0) {
                editorialMasthead
                lensNavigationBar
                mainWorkspaceContent

                if isRegularWidth {
                    ipadShortcutHintBar
                }
            }

            if let banner = viewModel.transientBannerMessage, banner.isEmpty == false {
                transientBannerPill(banner)
                    .padding(.horizontal, 16)
                    .padding(.bottom, isRegularWidth ? 44 : 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background {
            sessionKeyboardShortcutBridge
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : OptionTheme.snappySpring, value: viewModel.transientBannerMessage)
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .appLanguage(viewModel.language)
        .preferredColorScheme(viewModel.themeMode.preferredColorScheme)
        .sheet(
            item: $viewModel.activeSheet,
            onDismiss: {
                viewModel.handleActiveSheetDismissed()
            }
        ) { sheet in
            sheetDestination(for: sheet)
                .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
                .appLanguage(viewModel.language)
                .preferredColorScheme(viewModel.themeMode.preferredColorScheme)
        }
        .onAppear {
            viewModel.isSheetHostMounted = true
        }
        .onDisappear {
            viewModel.isSheetHostMounted = false
        }
    }

    // MARK: - Editorial Dark-Ink Masthead (Strictly Below Safe Area for 15:1 Status Bar Contrast)

    private var editorialMasthead: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let outerInset: CGFloat = isRegularWidth
            ? OptionTheme.horizontalPadding
            : OptionTheme.compactHorizontalPadding

        return VStack(spacing: 0) {
            if isRegularWidth {
                regularMastheadContent
            } else {
                compactMastheadContent
            }
        }
        .background(
            ZStack(alignment: .bottom) {
                palette.mastheadBackground
                Rectangle()
                    .fill(
                        palette.isDark
                            ? palette.accentGold.opacity(0.32)
                            : Color(hex: 0xD8A84E, alpha: 0.30)
                    )
                    .frame(height: 1.5)
            }
            .clipShape(shape)
        )
        .overlay(
            shape.strokeBorder(
                palette.isDark
                    ? Color(hex: 0xD8A84E, alpha: 0.28)
                    : Color(hex: 0xD8A84E, alpha: 0.34),
                lineWidth: 1
            )
        )
        .shadow(
            color: palette.isDark ? Color.black.opacity(0.28) : Color(hex: 0x131820, alpha: 0.14),
            radius: 10,
            x: 0,
            y: 4
        )
        .padding(.horizontal, outerInset)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }

    private var regularMastheadContent: some View {
        HStack(alignment: .center, spacing: 14) {
            brandIdentityBlock(sealSize: 36, titleSize: 19)

            Spacer(minLength: 8)

            Button {
                viewModel.openCalendar()
            } label: {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Self.formattedTradingDate(viewModel.selectedDateISO, language: language))
                        .font(.system(size: 14, weight: .semibold, design: .serif))
                        .foregroundStyle(palette.mastheadForeground)
                        .monospacedDigit()
                        .lineLimit(1)
                    Text(Self.formattedGeneratedTimestamp(viewModel.snapshot.generatedAt, language: language))
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.mastheadMuted)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .contentShape(Rectangle())
                .frame(minHeight: OptionTheme.minHitTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("masthead_date_btn")

            HStack(spacing: 7) {
                if viewModel.isViewingLatestSession == false {
                    mastheadPillButton(
                        title: L10n.OverviewText.backToLatest(language),
                        systemImage: "arrow.uturn.right",
                        identifier: "masthead_latest_btn",
                        action: { viewModel.jumpToLatestSession() }
                    )
                }

                liveStatusPill

                mastheadPillButton(
                    title: "⌘K",
                    systemImage: "magnifyingglass",
                    identifier: "masthead_search_btn",
                    isMonospaced: true,
                    action: { viewModel.openSearch() }
                )
                .keyboardShortcut("k", modifiers: .command)

                mastheadPillButton(
                    title: viewModel.themeMode.title(for: language),
                    systemImage: viewModel.themeMode.symbolName,
                    identifier: "masthead_theme_btn",
                    action: { viewModel.cycleThemeMode() }
                )
                .keyboardShortcut("t", modifiers: .command)

                mastheadPillButton(
                    title: language.toggleButtonTitle,
                    systemImage: "globe",
                    identifier: "masthead_lang_btn",
                    action: { viewModel.toggleLanguage() }
                )
                .keyboardShortcut("l", modifiers: .command)

                exportPrimaryButton(compact: false)
            }
            .layoutPriority(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var compactMastheadContent: some View {
        VStack(spacing: 4) {
            HStack(alignment: .center, spacing: 6) {
                brandIdentityBlock(sealSize: 30, titleSize: 15.0)

                Spacer(minLength: 4)

                HStack(spacing: 6) {
                    liveStatusPill
                    exportPrimaryButton(compact: true)
                }
                .layoutPriority(1)
            }

            HStack(alignment: .center, spacing: 6) {
                Button {
                    viewModel.openCalendar()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xD8A84E))
                        Text(Self.formattedTradingDate(viewModel.selectedDateISO, language: language))
                            .font(.system(size: 12, weight: .semibold, design: .serif))
                            .foregroundStyle(palette.mastheadForeground)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.84)
                    }
                    .padding(.vertical, 6)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("masthead_date_btn")

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    if viewModel.isViewingLatestSession == false {
                        mastheadPillButton(
                            title: L10n.OverviewText.backToLatest(language),
                            systemImage: "arrow.uturn.right",
                            identifier: "masthead_latest_btn",
                            compact: true,
                            action: { viewModel.jumpToLatestSession() }
                        )
                    }

                    mastheadIconButton(
                        systemImage: "magnifyingglass",
                        accessibilityLabel: L10n.CommonText.search(language),
                        identifier: "masthead_search_btn",
                        action: { viewModel.openSearch() }
                    )
                    .keyboardShortcut("k", modifiers: .command)

                    mastheadIconButton(
                        systemImage: viewModel.themeMode.symbolName,
                        accessibilityLabel: viewModel.themeMode.title(for: language),
                        identifier: "masthead_theme_btn",
                        action: { viewModel.cycleThemeMode() }
                    )
                    .keyboardShortcut("t", modifiers: .command)

                    mastheadPillButton(
                        title: language.toggleButtonTitle,
                        systemImage: nil,
                        identifier: "masthead_lang_btn",
                        compact: true,
                        action: { viewModel.toggleLanguage() }
                    )
                    .keyboardShortcut("l", modifiers: .command)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func brandIdentityBlock(sealSize: CGFloat, titleSize: CGFloat) -> some View {
        Button {
            viewModel.selectLens(.overview)
        } label: {
            HStack(spacing: 8) {
                KZGMonogramSeal(style: .masthead, size: sealSize)

                VStack(alignment: .leading, spacing: 1.5) {
                    Text(L10n.BrandText.mastheadTitle)
                        .font(.system(size: titleSize, weight: .bold, design: .serif))
                        .tracking(0.45)
                        .foregroundStyle(palette.mastheadForeground)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)

                    ViewThatFits(in: .horizontal) {
                        Text(L10n.BrandText.mastheadSubtitle)
                            .font(.system(size: 9.0, weight: .semibold, design: .default))
                            .tracking(0.55)
                            .foregroundStyle(Color(hex: 0xD8A84E))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Text("MINUTE OPTION REPORT")
                            .font(.system(size: 9.2, weight: .semibold, design: .default))
                            .tracking(0.60)
                            .foregroundStyle(Color(hex: 0xD8A84E))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)

                        Text("MINUTE OPTION REPORT")
                            .font(.system(size: 9.0, weight: .semibold, design: .default))
                            .tracking(0.40)
                            .foregroundStyle(Color(hex: 0xD8A84E))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                }
            }
            .frame(minHeight: OptionTheme.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("masthead_brand_btn")
    }

    private var liveStatusPill: some View {
        let dotColor: Color = {
            switch viewModel.liveStatus {
            case .live:
                return Color(hex: 0x3FB07E)
            case .syncing:
                return Color(hex: 0xD8A84E)
            case .idle, .fallback:
                return Color(hex: 0x8C95A6)
            }
        }()

        let statusText: String = {
            if viewModel.liveStatus.isLive {
                return L10n.t("实时", "Live", language)
            }
            if viewModel.liveStatus.isSyncing {
                return L10n.t("同步", "Sync", language)
            }
            return L10n.t("基线", "Baseline", language)
        }()

        return Button {
            viewModel.openMassiveSettings()
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 6.5, height: 6.5)

                Text(statusText)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.mastheadForeground)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, 8.5)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(
                        viewModel.liveStatus.isLive
                            ? Color(hex: 0x3FB07E, alpha: 0.55)
                            : Color.white.opacity(0.16),
                        lineWidth: 1
                    )
            )
            .frame(minHeight: OptionTheme.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("masthead_live_status_btn")
        .accessibilityLabel(viewModel.liveStatus.detailText(language: language))
    }

    private func exportPrimaryButton(compact: Bool) -> some View {
        let fillHex: UInt = palette.isDark ? 0xF4F0E8 : 0xD8A84E
        return Button {
            viewModel.openExportStudio()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.down.to.line")
                    .font(.system(size: 11, weight: .bold))
                Text(compact ? L10n.t("导出", "PNG", language) : L10n.OverviewText.exportPNG(language))
                    .font(.system(size: 11.5, weight: .bold, design: .default))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(Color(hex: 0x131820))
            .padding(.horizontal, compact ? 8.5 : 11)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color(hex: fillHex))
            )
            .frame(minHeight: OptionTheme.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("e", modifiers: .command)
        .accessibilityIdentifier("masthead_export_btn")
        .accessibilityLabel(L10n.OverviewText.exportPNG(language))
    }

    private func mastheadPillButton(
        title: String,
        systemImage: String?,
        identifier: String,
        compact: Bool = false,
        isMonospaced: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 11, weight: .semibold))
                }
                Text(title)
                    .font(
                        isMonospaced
                            ? .system(size: 11, weight: .semibold, design: .monospaced)
                            : .system(size: 11.5, weight: .semibold, design: .default)
                    )
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(palette.mastheadForeground)
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.white.opacity(0.07))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .frame(minHeight: OptionTheme.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func mastheadIconButton(
        systemImage: String,
        accessibilityLabel: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(palette.mastheadForeground)
                .frame(width: 34, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                )
                .frame(minWidth: OptionTheme.minHitTarget, minHeight: OptionTheme.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - 6-Lens Navigation Bar + Focused Symbol Pill

    private var lensNavigationBar: some View {
        VStack(spacing: 0) {
            HairlineDivider(axis: .horizontal)

            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(OptionLensTab.allCases) { lens in
                            lensTabButton(lens)
                        }
                    }
                    .padding(.leading, isRegularWidth ? 18 : 12)
                    .padding(.trailing, 8)
                }

                HairlineDivider(axis: .vertical)
                    .frame(height: 24)
                    .padding(.horizontal, 4)

                focusedSymbolPill
                    .padding(.trailing, isRegularWidth ? 18 : 12)
            }
            .frame(height: 48)
            .background(palette.card)

            HairlineDivider(axis: .horizontal)
        }
    }

    private func lensTabButton(_ lens: OptionLensTab) -> some View {
        let isSelected = (viewModel.selectedLens == lens)
        let label = (language == .zhHans) ? lens.titleZH : lens.titleEN

        let pillFill: Color = {
            if isSelected {
                return palette.isDark ? palette.accentGold.opacity(0.16) : palette.heroInkSurface
            }
            return palette.surfaceElevated.opacity(0.72)
        }()

        let pillForeground: Color = {
            if isSelected {
                return palette.isDark ? palette.accentGold : palette.heroInkText
            }
            return palette.inkSecondary
        }()

        let pillBorder: Color = {
            if isSelected {
                return palette.accentGold
            }
            return palette.hairline
        }()

        return Button {
            withAnimation(lensAnimation) {
                viewModel.selectLens(lens)
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: lens.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(label)
                    .font(.system(size: 12.5, weight: isSelected ? .bold : .semibold, design: .default))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(pillForeground)
            .padding(.horizontal, 11)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(pillFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(pillBorder, lineWidth: isSelected ? 1.25 : 0.9)
            )
            .frame(minHeight: OptionTheme.minHitTarget)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(Self.lensShortcutKey(for: lens), modifiers: .command)
        .accessibilityIdentifier(Self.lensAccessibilityIdentifier(for: lens))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private var focusedSymbolPill: some View {
        Button {
            viewModel.openSymbolFocus(viewModel.focusedSymbol)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(palette.accentGold)
                    .frame(width: 6, height: 6)

                Text(viewModel.focusedSymbol)
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)

                Text("· \(L10n.TabsText.focusSuffix(language))")
                    .font(.system(size: 11, weight: .medium, design: .default))
                    .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.accentGold.opacity(palette.isDark ? 0.14 : 0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(palette.goldHairline, lineWidth: 1)
            )
            .frame(minHeight: OptionTheme.minHitTarget)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("focused_symbol_pill")
    }

    // MARK: - Main Workspace (iPhone Single-Pane vs iPad Dual-Pane Workstation)

    @ViewBuilder
    private var mainWorkspaceContent: some View {
        if isRegularWidth {
            GeometryReader { proxy in
                let inspectorWidth = min(420.0, max(320.0, proxy.size.width * 0.36))
                HStack(spacing: 0) {
                    activeLensContainer
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    HairlineDivider(axis: .vertical)

                    SymbolQuickInspectorPane(viewModel: viewModel)
                        .frame(width: inspectorWidth)
                        .frame(maxHeight: .infinity)
                        .background(palette.canvas)
                }
            }
        } else {
            activeLensContainer
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var activeLensContainer: some View {
        switch viewModel.selectedLens {
        case .overview:
            OverviewView(viewModel: viewModel)
        case .report:
            DailyReportView(viewModel: viewModel)
        case .flow:
            OptionsFlowView(viewModel: viewModel)
        case .crossDay:
            CrossDayView(viewModel: viewModel)
        case .intraday:
            IntradayView(viewModel: viewModel)
        case .rotation:
            RotationView(viewModel: viewModel)
        }
    }

    // MARK: - Single Unified Sheet Destination Router (All 11 Cases)

    @ViewBuilder
    private func sheetDestination(for sheet: ActiveOptionSheet) -> some View {
        switch sheet {
        case .calendar:
            TradingCalendarSheet(viewModel: viewModel)
        case .symbolFocus(let symbol):
            SymbolFocusSheet(viewModel: viewModel, symbol: symbol)
        case .optionChain(let symbol):
            OptionChainSheet(viewModel: viewModel, symbol: symbol)
        case .payoffLab(let symbol):
            PayoffLabSheet(viewModel: viewModel, symbol: symbol)
        case .massiveSettings:
            MassiveSettingsSheet(viewModel: viewModel)
        case .exportStudio:
            ExportStudioSheet(viewModel: viewModel)
        case .alerts:
            AlertsSheet(viewModel: viewModel)
        case .desks:
            WatchlistDesksSheet(viewModel: viewModel)
        case .symbolDuel(let leftSymbol, let rightSymbol):
            SymbolDuelSheet(viewModel: viewModel, leftSymbol: leftSymbol, rightSymbol: rightSymbol)
        case .search:
            UniversalSearchSheet(viewModel: viewModel)
        case .changelog:
            ChangelogSheet(viewModel: viewModel)
        }
    }

    // MARK: - Transient Banner Overlay

    private func transientBannerPill(_ message: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(palette.accentGold)
                .frame(width: 7, height: 7)

            Text(message)
                .font(OptionTypography.bodyMedium)
                .foregroundStyle(palette.heroInkText)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.heroInkSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(palette.goldHairline, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 4)
        .accessibilityIdentifier("transient_banner_toast")
    }

    // MARK: - iPadOS Hardware Keyboard Session Bridge & Regular-Width Hint Bar

    private var sessionKeyboardShortcutBridge: some View {
        ZStack {
            Button(L10n.t("上一交易日", "Previous Session", language)) {
                viewModel.stepSession(by: -1)
            }
            .keyboardShortcut("[", modifiers: .command)

            Button(L10n.t("下一交易日", "Next Session", language)) {
                viewModel.stepSession(by: 1)
            }
            .keyboardShortcut("]", modifiers: .command)

            Button(L10n.TradingCalendarText.jumpLatest(language)) {
                viewModel.jumpToLatestSession()
            }
            .keyboardShortcut("0", modifiers: .command)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var ipadShortcutHintBar: some View {
        VStack(spacing: 0) {
            HairlineDivider(axis: .horizontal)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    ipadShortcutPrimaryGroup
                    Spacer(minLength: 12)
                    ipadShortcutSecondaryGroup
                }

                HStack(spacing: 10) {
                    ipadShortcutPrimaryGroup
                    Spacer(minLength: 4)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 7)
            .padding(.bottom, 5)
            .background(palette.card.ignoresSafeArea(edges: .bottom))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ipad_keyboard_shortcut_hint_bar")
    }

    private var ipadShortcutPrimaryGroup: some View {
        HStack(spacing: 7) {
            Image(systemName: "keyboard")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(palette.inkMuted)

            shortcutHintItem("⌘1-6", L10n.t("切换镜头", "Lenses", language))
            shortcutHintDot
            shortcutHintItem("⌘K", L10n.t("搜索", "Search", language))
            shortcutHintDot
            shortcutHintItem("⌘[/]", L10n.t("切日", "Session", language))
            shortcutHintDot
            shortcutHintItem("⌘E", L10n.t("导出", "Export", language))
        }
    }

    private var ipadShortcutSecondaryGroup: some View {
        HStack(spacing: 7) {
            shortcutHintItem("⌘0", L10n.t("最新", "Latest", language))
            shortcutHintDot
            shortcutHintItem("⌘L", L10n.t("语言", "Language", language))
            shortcutHintDot
            shortcutHintItem("⌘T", L10n.t("主题", "Theme", language))
        }
    }

    private func shortcutHintItem(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.75)
                )
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            Text(label)
                .font(.system(size: 10.5, weight: .medium, design: .default))
                .foregroundStyle(palette.inkSecondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var shortcutHintDot: some View {
        Text("·")
            .font(.system(size: 10.5, weight: .semibold, design: .default))
            .foregroundStyle(palette.inkMuted.opacity(0.65))
    }

    // MARK: - Static Pure Formatters & Identifiers

    private static func lensShortcutKey(for lens: OptionLensTab) -> KeyEquivalent {
        switch lens {
        case .overview: return "1"
        case .report: return "2"
        case .flow: return "3"
        case .crossDay: return "4"
        case .intraday: return "5"
        case .rotation: return "6"
        }
    }

    private static func lensAccessibilityIdentifier(for lens: OptionLensTab) -> String {
        switch lens {
        case .overview: return "lens_tab_overview"
        case .report: return "lens_tab_report"
        case .flow: return "lens_tab_flow"
        case .crossDay: return "lens_tab_crossDay"
        case .intraday: return "lens_tab_intraday"
        case .rotation: return "lens_tab_rotation"
        }
    }

    private static func formattedTradingDate(_ dateISO: String, language: AppLanguage) -> String {
        let parts = dateISO.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              (1...12).contains(month),
              (1...31).contains(day) else {
            return dateISO
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let components = DateComponents(year: year, month: month, day: day)
        let weekdayIndex: Int
        if let date = calendar.date(from: components) {
            weekdayIndex = max(0, min(6, calendar.component(.weekday, from: date) - 1))
        } else {
            weekdayIndex = 0
        }

        if language == .zhHans {
            let zhWeekdays = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
            return String(format: "%04d年%d月%d日 %@", year, month, day, zhWeekdays[weekdayIndex])
        } else {
            let enWeekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            let enMonths = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
            return "\(enWeekdays[weekdayIndex]), \(enMonths[month - 1]) \(day), \(year)"
        }
    }

    private static func formattedGeneratedTimestamp(_ date: Date, language: AppLanguage) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let y = comps.year ?? 2026
        let m = comps.month ?? 12
        let d = comps.day ?? 20
        let hh = comps.hour ?? 12
        let mm = comps.minute ?? 0

        if language == .zhHans {
            return String(format: "%@ %04d/%02d/%02d %02d:%02d", L10n.OverviewText.generatedAt(language), y, m, d, hh, mm)
        } else {
            return String(format: "%@ %02d/%02d/%04d, %02d:%02d", L10n.OverviewText.generatedAt(language), m, d, y, hh, mm)
        }
    }
}
