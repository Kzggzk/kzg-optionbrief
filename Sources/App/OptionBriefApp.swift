import SwiftUI

@main
@MainActor
public struct OptionBriefApp: App {
    @StateObject private var viewModel: OptionBriefViewModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var hasAppliedLaunchSheet: Bool = false

    private let initialLaunchSheet: ActiveOptionSheet?

    public init() {
        let vm = OptionBriefViewModel()
        let parsedSheet = Self.applyLaunchArguments(ProcessInfo.processInfo.arguments, to: vm)
        _viewModel = StateObject(wrappedValue: vm)
        self.initialLaunchSheet = parsedSheet
    }

    public var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .onChange(of: scenePhase) { _, newPhase in
                    viewModel.handleScenePhaseChange(newPhase)
                }
                .onOpenURL { url in
                    _ = viewModel.handleDeepLink(url)
                }
                .task {
                    HapticsManager.shared.warmUpIfSupported()
                    guard hasAppliedLaunchSheet == false, let targetSheet = initialLaunchSheet else {
                        return
                    }
                    hasAppliedLaunchSheet = true
                    try? await Task.sleep(for: .milliseconds(160))
                    guard Task.isCancelled == false else { return }
                    presentLaunchSheet(targetSheet)
                }
        }
        .commands {
            lensCommandMenu(language: viewModel.language)
            workstationCommandMenu(language: viewModel.language)
        }
    }

    // MARK: - iPadOS Hardware Keyboard Commands (Magic Keyboard / External Keyboards)

    private func lensCommandMenu(language: AppLanguage) -> some Commands {
        CommandMenu(L10n.t("镜头视图", "Lenses", language)) {
            Button(L10n.TabsText.overview(language)) {
                viewModel.selectLens(.overview)
            }
            .keyboardShortcut("1", modifiers: .command)

            Button(L10n.TabsText.report(language)) {
                viewModel.selectLens(.report)
            }
            .keyboardShortcut("2", modifiers: .command)

            Button(L10n.TabsText.flow(language)) {
                viewModel.selectLens(.flow)
            }
            .keyboardShortcut("3", modifiers: .command)

            Button(L10n.TabsText.crossDay(language)) {
                viewModel.selectLens(.crossDay)
            }
            .keyboardShortcut("4", modifiers: .command)

            Button(L10n.TabsText.intraday(language)) {
                viewModel.selectLens(.intraday)
            }
            .keyboardShortcut("5", modifiers: .command)

            Button(L10n.TabsText.rotation(language)) {
                viewModel.selectLens(.rotation)
            }
            .keyboardShortcut("6", modifiers: .command)
        }
    }

    private func workstationCommandMenu(language: AppLanguage) -> some Commands {
        CommandMenu(L10n.t("交易日与工作台", "Session & Desk", language)) {
            Button(L10n.CommonText.search(language)) {
                viewModel.openSearch()
            }
            .keyboardShortcut("k", modifiers: .command)

            Button(L10n.OverviewText.exportPNG(language)) {
                viewModel.openExportStudio()
            }
            .keyboardShortcut("e", modifiers: .command)

            Divider()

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

            Divider()

            Button(L10n.t("切换语言 (中/EN)", "Toggle Language (ZH/EN)", language)) {
                viewModel.toggleLanguage()
            }
            .keyboardShortcut("l", modifiers: .command)

            Button(L10n.t("切换浅色 / 暗色主题", "Cycle Light / Dark Theme", language)) {
                viewModel.cycleThemeMode()
            }
            .keyboardShortcut("t", modifiers: .command)
        }
    }

    // MARK: - Deterministic UI Test Launch Arguments

    private func presentLaunchSheet(_ target: ActiveOptionSheet) {
        switch target {
        case .optionChain(let symbol):
            viewModel.openOptionChain(for: symbol)
        case .payoffLab(let symbol):
            viewModel.openPayoffLab(for: symbol)
        default:
            viewModel.presentSheet(target)
        }
    }

    private static func applyLaunchArguments(
        _ arguments: [String],
        to viewModel: OptionBriefViewModel
    ) -> ActiveOptionSheet? {
        var requestedSheetSlug: String? = nil

        for arg in arguments {
            switch arg {
            case "--uitest-light":
                viewModel.themeMode = .light
            case "--uitest-dark":
                viewModel.themeMode = .dark
            case "--uitest-zh":
                viewModel.language = .zhHans
            case "--uitest-en":
                viewModel.language = .en
            default:
                if arg.hasPrefix("--uitest-lens=") {
                    let slug = String(arg.dropFirst("--uitest-lens=".count))
                    if let lens = OptionLensTab.fromDeepLink(slug) {
                        viewModel.selectedLens = lens
                    }
                } else if arg.hasPrefix("--uitest-sheet=") {
                    requestedSheetSlug = String(arg.dropFirst("--uitest-sheet=".count))
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .lowercased()
                } else if arg.hasPrefix("--uitest-symbol=") {
                    let sym = String(arg.dropFirst("--uitest-symbol=".count))
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .uppercased()
                    if sym.isEmpty == false {
                        viewModel.focusedSymbol = sym
                    }
                } else if arg.hasPrefix("--uitest-date=") {
                    let iso = String(arg.dropFirst("--uitest-date=".count))
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if viewModel.allSessionDatesISO.contains(iso) {
                        viewModel.selectDateISO(iso, playHaptic: false)
                    }
                }
            }
        }

        guard let slug = requestedSheetSlug, slug.isEmpty == false else {
            return nil
        }

        let symbol = viewModel.focusedSymbol.isEmpty ? "NVDA" : viewModel.focusedSymbol
        let duelRight = (symbol == "QQQ") ? "SPY" : "QQQ"

        switch slug {
        case "calendar":
            return .calendar
        case "symbol", "symbolfocus", "symbol_focus":
            return .symbolFocus(symbol)
        case "chain", "optionchain", "option_chain":
            return .optionChain(symbol)
        case "payoff", "payofflab", "payoff_lab":
            return .payoffLab(symbol)
        case "settings", "massivesettings", "massive_settings":
            return .massiveSettings
        case "export", "exportstudio", "export_studio":
            return .exportStudio
        case "alerts":
            return .alerts
        case "desks", "watchlists":
            return .desks
        case "duel", "symbolduel", "symbol_duel":
            return .symbolDuel(symbol, duelRight)
        case "search", "universalsearch":
            return .search
        case "changelog":
            return .changelog
        default:
            return nil
        }
    }
}
