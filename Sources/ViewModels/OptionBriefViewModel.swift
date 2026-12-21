import Foundation
import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif

// MARK: - Unified Modal Sheet Router Enum

/// Single canonical modal sheet identifier bound to ContentView's sole `.sheet(item:onDismiss:)` modifier.
/// Prevents sibling `.sheet` collisions and dropped transitions across tabs and iPad dual-pane layouts.
public enum ActiveOptionSheet: Identifiable, Equatable, Hashable, Sendable {
    case calendar
    case symbolFocus(String)
    case optionChain(String)
    case payoffLab(String)
    case massiveSettings
    case exportStudio
    case alerts
    case desks
    case symbolDuel(String, String)
    case search
    case changelog

    public var id: String {
        switch self {
        case .calendar:
            return "calendar"
        case .symbolFocus(let symbol):
            return "symbolFocus_\(symbol.uppercased())"
        case .optionChain(let symbol):
            return "optionChain_\(symbol.uppercased())"
        case .payoffLab(let symbol):
            return "payoffLab_\(symbol.uppercased())"
        case .massiveSettings:
            return "massiveSettings"
        case .exportStudio:
            return "exportStudio"
        case .alerts:
            return "alerts"
        case .desks:
            return "desks"
        case .symbolDuel(let left, let right):
            return "symbolDuel_\(left.uppercased())_\(right.uppercased())"
        case .search:
            return "search"
        case .changelog:
            return "changelog"
        }
    }
}

// MARK: - Flow Filter State

public struct FlowFilterState: Equatable, Hashable, Sendable {
    public var includeSymbols: Set<String>
    public var excludeSymbols: Set<String>
    public var minPremiumMillions: Double
    public var selectedExpiry: ExpiryBucket?
    public var selectedStrategyTag: OptionStrategyTag?
    public var selectedOrderType: FlowOrderType?
    public var bias: FlowBiasFilter
    public var searchQuery: String
    public var sortByPremiumDescending: Bool

    public init(
        includeSymbols: Set<String> = [],
        excludeSymbols: Set<String> = [],
        minPremiumMillions: Double = 0.0,
        selectedExpiry: ExpiryBucket? = nil,
        selectedStrategyTag: OptionStrategyTag? = nil,
        selectedOrderType: FlowOrderType? = nil,
        bias: FlowBiasFilter = .all,
        searchQuery: String = "",
        sortByPremiumDescending: Bool = false
    ) {
        self.includeSymbols = includeSymbols
        self.excludeSymbols = excludeSymbols
        self.minPremiumMillions = minPremiumMillions
        self.selectedExpiry = selectedExpiry
        self.selectedStrategyTag = selectedStrategyTag
        self.selectedOrderType = selectedOrderType
        self.bias = bias
        self.searchQuery = searchQuery
        self.sortByPremiumDescending = sortByPremiumDescending
    }

    public var activeFilterCount: Int {
        var count = 0
        if includeSymbols.isEmpty == false { count += 1 }
        if excludeSymbols.isEmpty == false { count += 1 }
        if minPremiumMillions > 0.0 { count += 1 }
        if selectedExpiry != nil { count += 1 }
        if selectedStrategyTag != nil { count += 1 }
        if selectedOrderType != nil { count += 1 }
        if bias != .all { count += 1 }
        if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false { count += 1 }
        return count
    }

    public var isActive: Bool {
        activeFilterCount > 0
    }
}

// MARK: - Live Sync Status

public enum LiveSyncStatus: Equatable, Sendable {
    case idle
    case syncing
    case live(updatedCount: Int, syncedAt: Date, upstreamHost: String)
    case fallback(reasonEN: String, reasonZH: String)

    public var isLive: Bool {
        if case .live = self { return true }
        return false
    }

    public var isSyncing: Bool {
        if case .syncing = self { return true }
        return false
    }

    public func badgeText(language: AppLanguage) -> String {
        switch self {
        case .idle:
            return L10n.CommonText.baselineBadge(language)
        case .syncing:
            return L10n.t("同步中", "SYNCING", language)
        case .live:
            return L10n.CommonText.liveBadge(language)
        case .fallback:
            return L10n.CommonText.baselineBadge(language)
        }
    }

    public func detailText(language: AppLanguage) -> String {
        switch self {
        case .idle:
            return L10n.MassiveAPIText.statusBaselineFallback(language)
        case .syncing:
            return L10n.t("正在同步 Massive.com 实时期权链...", "Syncing live Massive.com option chains...", language)
        case .live(let count, _, let host):
            return L10n.t(
                "已同步 \(count) 个标的实时快照 (\(host))",
                "Synced \(count) live option chains (\(host))",
                language
            )
        case .fallback(let reasonEN, let reasonZH):
            return language == .zhHans ? reasonZH : reasonEN
        }
    }
}

// MARK: - Payoff Strategy Presets

public enum PayoffStrategyPreset: String, CaseIterable, Identifiable, Sendable {
    case longCall = "long_call"
    case longPut = "long_put"
    case bullCallSpread = "bull_call_spread"
    case bearPutSpread = "bear_put_spread"
    case longStraddle = "long_straddle"
    case ironCondor = "iron_condor"

    public var id: String { rawValue }

    public func title(for language: AppLanguage) -> String {
        switch self {
        case .longCall: return L10n.t("买入看涨", "Long Call", language)
        case .longPut: return L10n.t("买入看跌", "Long Put", language)
        case .bullCallSpread: return L10n.t("牛市看涨价差", "Bull Call Spread", language)
        case .bearPutSpread: return L10n.t("熊市看跌价差", "Bear Put Spread", language)
        case .longStraddle: return L10n.t("买入跨式", "Long Straddle", language)
        case .ironCondor: return L10n.t("铁鹰组合", "Iron Condor", language)
        }
    }
}

// MARK: - OptionBriefViewModel

@MainActor
public final class OptionBriefViewModel: ObservableObject {

    // MARK: - Core Snapshot & Navigation State

    @Published public var snapshot: OptionUniverseSnapshot {
        didSet {
            recomputeTriggeredAlerts()
        }
    }

    @Published public var selectedLens: OptionLensTab = .overview
    @Published public var selectedDateISO: String
    @Published public var focusedSymbol: String {
        didSet {
            guard isBatchResetting == false else { return }
            let clean = focusedSymbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            if clean.isEmpty == false && clean != focusedSymbol {
                focusedSymbol = clean
                return
            }
            OptionUserStore.saveFocusedSymbol(clean, defaults: userDefaults)
        }
    }

    @Published public var language: AppLanguage {
        didSet {
            guard isBatchResetting == false else { return }
            OptionUserStore.saveLanguageRaw(language.rawValue, defaults: userDefaults)
            reloadWidgetTimelines()
        }
    }

    @Published public var themeMode: OptionThemeMode {
        didSet {
            guard isBatchResetting == false else { return }
            OptionUserStore.saveThemeModeRaw(themeMode.rawValue, defaults: userDefaults)
            reloadWidgetTimelines()
        }
    }

    @Published public var hapticsEnabled: Bool {
        didSet {
            guard isBatchResetting == false else { return }
            OptionUserStore.saveHapticsEnabled(hapticsEnabled, defaults: userDefaults)
            HapticsManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published public var kzgWatermarkEnabled: Bool {
        didSet {
            guard isBatchResetting == false else { return }
            OptionUserStore.saveKzgWatermarkEnabled(kzgWatermarkEnabled, defaults: userDefaults)
        }
    }

    @Published public var dataSourceMode: DataSourceMode {
        didSet {
            guard isBatchResetting == false else { return }
            OptionUserStore.saveDataSourceMode(dataSourceMode, defaults: userDefaults)
        }
    }

    @Published public private(set) var hasMassiveAPIKey: Bool
    @Published public private(set) var configuredProxyURL: String

    // MARK: - Single Unified Sheet Router State

    /// Single canonical sheet binding for ContentView's sole `.sheet(item:onDismiss:)`.
    @Published public var activeSheet: ActiveOptionSheet? = nil

    /// Set to `true` while `ContentView` mounts the canonical `.sheet(item:onDismiss:)` host so
    /// queued modal handoffs wait for UIKit's real `onDismiss` callback instead of racing a timer.
    public var isSheetHostMounted: Bool = false

    private var isAwaitingSheetDismissal: Bool = false
    private var pendingSheetTransition: (@MainActor () -> Void)? = nil
    private var sheetTransitionTask: Task<Void, Never>? = nil

    // MARK: - 6-Lens Interactive State

    // Cross-Day Lens
    @Published public var crossDayRange: CrossDayRange = .d90
    @Published public var selectedCrossDayDateISO: String? = nil
    @Published public var compareDateISO: String? = nil

    // Report / Daily Sheet Lens
    @Published public var reportSortKey: ReportSortKey = .rank
    @Published public var reportSortAscending: Bool = false
    @Published public var reportSearchQuery: String = ""
    @Published public var reportLaneFilter: OptionAssetLane? = nil
    @Published public var activeDeskFilterID: String? = nil

    // Flow Tape Lens
    @Published public var flowFilter: FlowFilterState = FlowFilterState()

    // Intraday Lens
    @Published public var selectedIntradaySlot: String? = nil

    // Rotation Lens
    @Published public var rotationQuadrantFilter: RotationQuadrant? = nil
    @Published public var rotationLaneFilter: OptionAssetLane? = nil

    // MARK: - Live Massive.com & Chain State

    @Published public var liveStatus: LiveSyncStatus = .idle
    @Published public var isRefreshing: Bool = false
    @Published public var marketStatus: MarketClockStatus = .offline
    @Published public var liveChains: [String: [OptionContractChainItem]] = [:]
    @Published public var liveChainSpots: [String: Double] = [:]
    @Published public var loadingChainSymbol: String? = nil
    @Published public var lastChainError: String? = nil
    @Published public var lastConnectionTest: ConnectionTestResult? = nil
    @Published public var isTestingConnection: Bool = false
    @Published public var recentAggBars: [String: [StockAggBar]] = [:]

    // MARK: - Strategy Payoff Lab State

    @Published public var payoffSymbol: String = "NVDA"
    @Published public var payoffLegs: [OptionPayoffLeg] = []
    @Published public var payoffSpotOverride: Double? = nil

    // MARK: - Workspace, Alerts, Notes & Changelog

    @Published public var watchlists: [WatchlistDesk]
    @Published public var alerts: [OptionAlertRule]
    @Published public var notes: [SymbolNote]
    @Published public var changelog: [OptionChangelogEntry]
    @Published public private(set) var triggeredAlertRules: [OptionAlertRule] = []
    @Published public var globalSearchQuery: String = ""
    @Published public var transientBannerMessage: String? = nil

    // MARK: - Dependencies & Guards

    private let apiService: MassiveAPIService
    private let userDefaults: UserDefaults
    private let keychainService: String
    private var isBatchResetting: Bool = true
    private var liveRefreshTask: Task<Void, Never>? = nil
    private var chainFetchTask: Task<Void, Never>? = nil
    private var bannerClearTask: Task<Void, Never>? = nil
    private var widgetSyncTask: Task<Void, Never>? = nil
    private var lastSyncedWidgetSignature: String? = nil

    // MARK: - Initializer (ZERO disk writes in init!)

    public init(
        apiService: MassiveAPIService = .shared,
        defaults: UserDefaults = .standard,
        keychainService: String = OptionKeychainStore.defaultService,
        initialSnapshot: OptionUniverseSnapshot? = nil
    ) {
        self.apiService = apiService
        self.userDefaults = defaults
        self.keychainService = keychainService

        let loadedSnapshot = initialSnapshot.map { OptionSnapshotCache.sanitize($0) }
            ?? OptionSnapshotCache.loadInitialSnapshot()
        self.snapshot = loadedSnapshot
        self.selectedDateISO = loadedSnapshot.dateISO

        let savedFocused = OptionUserStore.loadFocusedSymbol(defaults: defaults)
        self.focusedSymbol = (savedFocused?.isEmpty == false) ? (savedFocused ?? "NVDA") : "NVDA"

        if let rawLang = OptionUserStore.loadLanguageRaw(defaults: defaults),
           let parsedLang = AppLanguage(rawValue: rawLang) {
            self.language = parsedLang
        } else {
            self.language = AppLanguage.systemDefault
        }

        if let rawTheme = OptionUserStore.loadThemeModeRaw(defaults: defaults),
           let parsedTheme = OptionThemeMode(rawValue: rawTheme) {
            self.themeMode = parsedTheme
        } else {
            self.themeMode = .system
        }

        self.hapticsEnabled = OptionUserStore.loadHapticsEnabled(defaults: defaults)
        self.kzgWatermarkEnabled = OptionUserStore.loadKzgWatermarkEnabled(defaults: defaults)
        self.dataSourceMode = OptionUserStore.loadDataSourceMode(defaults: defaults)
        self.hasMassiveAPIKey = OptionKeychainStore.hasMassiveAPIKey(service: keychainService)
        self.configuredProxyURL = OptionKeychainStore.loadProxyURL(service: keychainService) ?? ""

        self.watchlists = OptionUserStore.loadDesks(defaults: defaults)
        self.alerts = OptionUserStore.loadAlertRules(defaults: defaults)
        self.notes = OptionUserStore.loadNotes(defaults: defaults)
        self.changelog = EmbeddedOptionBaseline.defaultChangelog()

        self.payoffSymbol = self.focusedSymbol
        self.payoffLegs = Self.makePresetLegs(
            preset: .bullCallSpread,
            symbol: self.focusedSymbol,
            spot: EmbeddedOptionBaseline.referenceSpotPrice(for: self.focusedSymbol),
            iv: EmbeddedOptionBaseline.referenceImpliedVol(for: self.focusedSymbol)
        )

        self.isBatchResetting = false
        self.recomputeTriggeredAlerts()
    }

    // MARK: - Single Unified Sheet Router (Queued Handoff)

    /// Presents any modal sheet through the single unified `.sheet(item:onDismiss:)` router.
    /// If another sheet is currently active or dismissing, cleanly dismisses it first and queues
    /// the next presentation to avoid UIKit dropped-sheet collisions.
    public func presentSheet(_ target: ActiveOptionSheet) {
        if activeSheet == target && isAwaitingSheetDismissal == false {
            return
        }

        let hasActiveOrPending = (activeSheet != nil) || isAwaitingSheetDismissal
        if hasActiveOrPending {
            scheduleSheetTransition { [weak self] in
                self?.activeSheet = target
            }
            return
        }

        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        activeSheet = target
    }

    /// Dismisses the active sheet and cancels any pending queued transition.
    public func dismissActiveSheet() {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        isAwaitingSheetDismissal = false
        activeSheet = nil
    }

    /// Invoked by ContentView's sole `.sheet(item:onDismiss:)` modifier when UIKit finishes dismissing.
    /// Executes any queued sheet presentation after a 120ms UIKit settle delay.
    public func handleActiveSheetDismissed() {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil

        guard let pending = pendingSheetTransition else {
            isAwaitingSheetDismissal = false
            return
        }
        pendingSheetTransition = nil
        isAwaitingSheetDismissal = true
        sheetTransitionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard Task.isCancelled == false, let self else { return }
            self.sheetTransitionTask = nil
            self.isAwaitingSheetDismissal = false
            pending()
        }
    }

    private func scheduleSheetTransition(
        _ action: @escaping @MainActor () -> Void
    ) {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil

        let hadActive = (activeSheet != nil) || isAwaitingSheetDismissal
        if activeSheet != nil {
            activeSheet = nil
        }

        guard hadActive else {
            isAwaitingSheetDismissal = false
            pendingSheetTransition = nil
            action()
            return
        }

        isAwaitingSheetDismissal = true
        pendingSheetTransition = action

        // On live UI hosts (`isSheetHostMounted == true`), `handleActiveSheetDismissed()` fires deterministically
        // once UIKit finishes dismissal and cancels this 900ms safety net. In headless unit tests without a mounted
        // SwiftUI sheet host, the 420ms fallback completes the transition deterministically.
        let fallbackDelayMs = isSheetHostMounted ? 900 : 420
        sheetTransitionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(fallbackDelayMs))
            guard Task.isCancelled == false, let self else { return }
            self.sheetTransitionTask = nil
            self.isAwaitingSheetDismissal = false
            let pending = self.pendingSheetTransition
            self.pendingSheetTransition = nil
            pending?()
        }
    }

    // MARK: - Ergonomic Sheet Launchers

    public func openCalendar() {
        HapticsManager.shared.playSelection()
        presentSheet(.calendar)
    }

    public func openSymbolFocus(_ symbol: String) {
        let clean = normalizeSymbol(symbol)
        focusedSymbol = clean
        HapticsManager.shared.playTickerFocus()
        presentSheet(.symbolFocus(clean))
    }

    public func openOptionChain(for symbol: String? = nil) {
        let clean = normalizeSymbol(symbol ?? focusedSymbol)
        focusedSymbol = clean
        HapticsManager.shared.playTickerFocus()
        presentSheet(.optionChain(clean))
        Task { @MainActor [weak self] in
            await self?.loadOptionChain(for: clean, forceRefresh: false)
        }
    }

    public func openPayoffLab(for symbol: String? = nil) {
        let clean = normalizeSymbol(symbol ?? focusedSymbol)
        focusedSymbol = clean
        if payoffSymbol != clean || payoffLegs.isEmpty {
            loadDefaultPayoffStrategy(for: clean)
        }
        HapticsManager.shared.playSelection()
        presentSheet(.payoffLab(clean))
    }

    public func openMassiveSettings() {
        HapticsManager.shared.playSelection()
        presentSheet(.massiveSettings)
    }

    public func openExportStudio() {
        HapticsManager.shared.playSelection()
        presentSheet(.exportStudio)
    }

    public func openAlerts() {
        HapticsManager.shared.playSelection()
        presentSheet(.alerts)
    }

    public func openDesks() {
        HapticsManager.shared.playSelection()
        presentSheet(.desks)
    }

    public func openSymbolDuel(_ symbolA: String, _ symbolB: String? = nil) {
        let left = normalizeSymbol(symbolA)
        let right = normalizeSymbol(symbolB ?? defaultDuelOpponent(for: left))
        HapticsManager.shared.playSelection()
        presentSheet(.symbolDuel(left, right))
    }

    public func openSearch() {
        HapticsManager.shared.playSelection()
        presentSheet(.search)
    }

    public func openChangelog() {
        HapticsManager.shared.playSelection()
        presentSheet(.changelog)
    }

    // MARK: - Navigation, Timeline & Session Controls

    public var allSessionDatesISO: [String] {
        let dates = snapshot.crossDayHistory.map(\.dateISO)
        return dates.isEmpty ? EmbeddedOptionBaseline.allSessionDatesISO : dates
    }

    public var selectedDateIndex: Int {
        get {
            let dates = allSessionDatesISO
            guard dates.isEmpty == false else { return 0 }
            if let idx = dates.firstIndex(of: selectedDateISO) {
                return idx
            }
            return dates.count - 1
        }
        set {
            let dates = allSessionDatesISO
            guard dates.isEmpty == false else { return }
            let clamped = min(max(newValue, 0), dates.count - 1)
            let targetDate = dates[clamped]
            if targetDate != selectedDateISO {
                selectDateISO(targetDate, playHaptic: true)
            }
        }
    }

    public var isViewingLatestSession: Bool {
        selectedDateISO == (allSessionDatesISO.last ?? EmbeddedOptionBaseline.latestDateISO)
    }

    public func selectLens(_ lens: OptionLensTab) {
        guard selectedLens != lens else { return }
        HapticsManager.shared.playLensSwitch()
        selectedLens = lens
    }

    public func selectDateISO(_ dateISO: String, playHaptic: Bool = true) {
        let trimmed = dateISO.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }
        guard allSessionDatesISO.contains(trimmed) else { return }
        guard trimmed != selectedDateISO || snapshot.dateISO != trimmed else { return }

        if playHaptic {
            HapticsManager.shared.playTimelineScrubTick()
        }
        selectedDateISO = trimmed
        selectedIntradaySlot = nil
        selectedCrossDayDateISO = nil

        let loaded = EmbeddedOptionBaseline.snapshot(forDateISO: trimmed)
        snapshot = OptionSnapshotCache.sanitize(loaded)
        if trimmed != EmbeddedOptionBaseline.latestDateISO {
            liveStatus = .idle
        }
        scheduleWidgetSnapshotSync(for: snapshot, debounceMilliseconds: 300, force: false)
    }

    public func stepSession(by delta: Int) {
        let dates = allSessionDatesISO
        guard dates.isEmpty == false else { return }
        let nextIndex = min(max(selectedDateIndex + delta, 0), dates.count - 1)
        selectDateISO(dates[nextIndex], playHaptic: true)
    }

    public func jumpToLatestSession() {
        let latest = allSessionDatesISO.last ?? EmbeddedOptionBaseline.latestDateISO
        selectDateISO(latest, playHaptic: true)
    }

    public func focusSymbol(_ symbol: String, openSheet: Bool = false) {
        let clean = normalizeSymbol(symbol)
        focusedSymbol = clean
        if openSheet {
            openSymbolFocus(clean)
        } else {
            HapticsManager.shared.playTickerFocus()
        }
    }

    public func toggleLanguage() {
        HapticsManager.shared.playLensSwitch()
        language = language.toggled
    }

    public func cycleThemeMode() {
        HapticsManager.shared.playLensSwitch()
        switch themeMode {
        case .system: themeMode = .light
        case .light: themeMode = .dark
        case .dark: themeMode = .system
        }
    }

    public func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            HapticsManager.shared.warmUpIfSupported()
        case .inactive, .background:
            HapticsManager.shared.pauseForBackground()
        @unknown default:
            break
        }
    }

    // MARK: - Deep Link Handling

    /// Handles `optionbrief://` deep links cleanly:
    /// - `optionbrief://lens/<name>`
    /// - `optionbrief://symbol/<SYM>`
    /// - `optionbrief://date/<YYYY-MM-DD>`
    /// - `optionbrief://chain/<SYM>`
    /// - `optionbrief://payoff/<SYM>`
    /// - `optionbrief://duel/<SYM_A>/<SYM_B>`
    /// - `optionbrief://calendar | settings | export | alerts | desks | search | changelog`
    @discardableResult
    public func handleDeepLink(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "optionbrief" else { return false }
        let host = (url.host ?? "").lowercased()
        let pathSegments = url.pathComponents.filter { $0 != "/" && $0.isEmpty == false }

        switch host {
        case "lens":
            guard let rawSlug = pathSegments.first,
                  let tab = OptionLensTab.fromDeepLink(rawSlug) else {
                return false
            }
            selectedLens = tab
            return true

        case "symbol":
            guard let rawSymbol = pathSegments.first,
                  let valid = MassiveAPIService.sanitizedSymbol(rawSymbol) else {
                return false
            }
            focusedSymbol = valid
            presentSheet(.symbolFocus(valid))
            return true

        case "date":
            guard let rawDate = pathSegments.first else { return false }
            let cleanDate = rawDate.trimmingCharacters(in: .whitespacesAndNewlines)
            guard allSessionDatesISO.contains(cleanDate) else {
                return false
            }
            selectDateISO(cleanDate, playHaptic: false)
            return true

        case "chain":
            let rawSymbol = pathSegments.first ?? focusedSymbol
            guard let valid = MassiveAPIService.sanitizedSymbol(rawSymbol) else { return false }
            openOptionChain(for: valid)
            return true

        case "payoff":
            let rawSymbol = pathSegments.first ?? focusedSymbol
            guard let valid = MassiveAPIService.sanitizedSymbol(rawSymbol) else { return false }
            openPayoffLab(for: valid)
            return true

        case "duel":
            guard let firstRaw = pathSegments.first,
                  let left = MassiveAPIService.sanitizedSymbol(firstRaw) else {
                return false
            }
            let right: String
            if pathSegments.count >= 2 {
                guard let second = MassiveAPIService.sanitizedSymbol(pathSegments[1]) else {
                    return false
                }
                right = second
            } else {
                right = defaultDuelOpponent(for: left)
            }
            presentSheet(.symbolDuel(left, right))
            return true

        case "calendar":
            presentSheet(.calendar)
            return true

        case "settings":
            presentSheet(.massiveSettings)
            return true

        case "export":
            presentSheet(.exportStudio)
            return true

        case "alerts":
            presentSheet(.alerts)
            return true

        case "desks", "watchlists":
            presentSheet(.desks)
            return true

        case "search":
            presentSheet(.search)
            return true

        case "changelog":
            presentSheet(.changelog)
            return true

        default:
            if let tab = OptionLensTab.fromDeepLink(host) {
                selectedLens = tab
                return true
            }
            return false
        }
    }

    // MARK: - Live Massive.com Sync, Option Chain & Credentials

    public func refreshLiveData(symbols: [String]? = nil) async {
        liveRefreshTask?.cancel()

        if dataSourceMode == .embeddedBaseline {
            isRefreshing = false
            marketStatus = .offline
            liveStatus = .idle
            let baseline = EmbeddedOptionBaseline.snapshot(forDateISO: selectedDateISO)
            snapshot = OptionSnapshotCache.sanitize(baseline)
            scheduleWidgetSnapshotSync(for: snapshot, debounceMilliseconds: 0, force: false)
            HapticsManager.shared.playRefreshComplete(isLive: false)
            return
        }

        isRefreshing = true
        liveStatus = .syncing

        let targetBase: OptionUniverseSnapshot
        if isViewingLatestSession {
            targetBase = snapshot
        } else {
            let latest = allSessionDatesISO.last ?? EmbeddedOptionBaseline.latestDateISO
            selectedDateISO = latest
            targetBase = EmbeddedOptionBaseline.defaultSnapshot()
        }

        let focusOverlay = symbols ?? buildRefreshSymbolBatch()
        let modeSnapshot = dataSourceMode
        let service = apiService

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let result = try await service.refreshLiveSnapshot(
                    base: targetBase,
                    symbols: focusOverlay,
                    mode: modeSnapshot
                )
                guard Task.isCancelled == false else { return }
                self.snapshot = OptionSnapshotCache.sanitize(result.snapshot)
                self.selectedDateISO = self.snapshot.dateISO
                self.marketStatus = result.marketStatus
                for (sym, chain) in result.chains {
                    self.liveChains[sym] = chain
                }
                for (sym, spot) in result.spots {
                    self.liveChainSpots[sym] = spot
                }
                if result.isLiveOverlay {
                    self.liveStatus = .live(
                        updatedCount: result.updatedSymbols.count,
                        syncedAt: result.fetchedAt,
                        upstreamHost: result.upstreamHost
                    )
                    self.scheduleWidgetSnapshotSync(for: self.snapshot, debounceMilliseconds: 0, force: true)
                    HapticsManager.shared.playRefreshComplete(isLive: true)
                } else {
                    self.liveStatus = .fallback(
                        reasonEN: result.statusMessageEN,
                        reasonZH: result.statusMessageZH
                    )
                    self.scheduleWidgetSnapshotSync(for: self.snapshot, debounceMilliseconds: 0, force: false)
                    HapticsManager.shared.playRefreshComplete(isLive: false)
                }
                self.isRefreshing = false
            } catch let apiError as MassiveAPIError {
                guard Task.isCancelled == false else { return }
                if apiError != .cancelled {
                    self.liveStatus = .fallback(
                        reasonEN: apiError.localizedMessage(isChinese: false),
                        reasonZH: apiError.localizedMessage(isChinese: true)
                    )
                    HapticsManager.shared.playRefreshComplete(isLive: false)
                }
                self.isRefreshing = false
            } catch {
                guard Task.isCancelled == false else { return }
                self.liveStatus = .fallback(
                    reasonEN: "Live refresh failed; displaying embedded baseline.",
                    reasonZH: "实时同步失败，当前展示内置基线快照。"
                )
                HapticsManager.shared.playRefreshComplete(isLive: false)
                self.isRefreshing = false
            }
        }

        liveRefreshTask = task
        await task.value
    }

    public func loadOptionChain(for symbol: String, forceRefresh: Bool = false) async {
        let clean = normalizeSymbol(symbol)
        if forceRefresh == false, let existing = liveChains[clean], existing.isEmpty == false {
            return
        }

        chainFetchTask?.cancel()
        loadingChainSymbol = clean
        lastChainError = nil

        let modeSnapshot = dataSourceMode
        let service = apiService
        let dateSnapshot = selectedDateISO

        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let result = try await service.fetchOptionChain(
                    symbol: clean,
                    limit: 250,
                    mode: modeSnapshot
                )
                guard Task.isCancelled == false else { return }
                if result.contracts.isEmpty {
                    self.liveChains[clean] = EmbeddedOptionBaseline.sampleOptionChain(
                        for: clean,
                        asOfDateISO: dateSnapshot
                    )
                } else {
                    self.liveChains[clean] = result.contracts
                }
                if result.underlyingPrice > 0 {
                    self.liveChainSpots[clean] = result.underlyingPrice
                }
                self.loadingChainSymbol = nil
            } catch let apiError as MassiveAPIError {
                guard Task.isCancelled == false else { return }
                if apiError != .cancelled {
                    self.lastChainError = apiError.localizedMessage(isChinese: self.language == .zhHans)
                    if self.liveChains[clean] == nil {
                        self.liveChains[clean] = EmbeddedOptionBaseline.sampleOptionChain(
                            for: clean,
                            asOfDateISO: dateSnapshot
                        )
                    }
                }
                self.loadingChainSymbol = nil
            } catch {
                guard Task.isCancelled == false else { return }
                self.lastChainError = L10n.t(
                    "实时期权链获取失败，已切换至 Black-Scholes 离线模型链。",
                    "Live chain unavailable; displaying offline Black-Scholes chain.",
                    self.language
                )
                if self.liveChains[clean] == nil {
                    self.liveChains[clean] = EmbeddedOptionBaseline.sampleOptionChain(
                        for: clean,
                        asOfDateISO: dateSnapshot
                    )
                }
                self.loadingChainSymbol = nil
            }
        }

        chainFetchTask = task
        await task.value
    }

    public func loadStockAggs(for symbol: String) async {
        let clean = normalizeSymbol(symbol)
        do {
            let bars = try await apiService.fetchStockAggs(
                symbol: clean,
                timespan: "day",
                limit: 60,
                mode: dataSourceMode
            )
            recentAggBars[clean] = bars
        } catch {
            // Keep existing sparkline/bars silently on transient failure
        }
    }

    public func testLiveConnection(
        mode: DataSourceMode,
        apiKeyInput: String? = nil,
        proxyURLInput: String? = nil
    ) async -> ConnectionTestResult {
        isTestingConnection = true
        defer { isTestingConnection = false }

        let cleanedKey = apiKeyInput?.trimmingCharacters(in: .whitespacesAndNewlines)
        let keyOverride = (cleanedKey?.isEmpty == false) ? cleanedKey : nil

        let cleanedProxy = proxyURLInput?.trimmingCharacters(in: .whitespacesAndNewlines)
        let proxyOverride = (cleanedProxy?.isEmpty == false) ? cleanedProxy : nil

        let result = await apiService.testConnection(
            mode: mode,
            apiKeyOverride: keyOverride,
            proxyURLOverride: proxyOverride
        )
        lastConnectionTest = result
        if let status = result.marketStatus {
            marketStatus = status
        }
        if result.isSuccess {
            HapticsManager.shared.playRefreshComplete(isLive: mode.isLive)
        } else {
            HapticsManager.shared.playWarning()
        }
        return result
    }

    @discardableResult
    public func saveMassiveAPIKey(_ rawKey: String) -> Bool {
        let trimmed = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let ok = OptionKeychainStore.saveMassiveAPIKey(trimmed, service: keychainService)
        hasMassiveAPIKey = OptionKeychainStore.hasMassiveAPIKey(service: keychainService)
        if ok && hasMassiveAPIKey {
            HapticsManager.shared.playExportSuccess()
            showTransientBanner(
                L10n.t("API Key 已加密保存至 iOS 钥匙串", "API key saved securely to Keychain", language)
            )
        } else if ok == false {
            HapticsManager.shared.playError()
        }
        return ok
    }

    @discardableResult
    public func clearMassiveAPIKey() -> Bool {
        let ok = OptionKeychainStore.deleteMassiveAPIKey(service: keychainService)
        hasMassiveAPIKey = OptionKeychainStore.hasMassiveAPIKey(service: keychainService)
        if dataSourceMode == .massiveDirect && hasMassiveAPIKey == false {
            dataSourceMode = .embeddedBaseline
        }
        lastConnectionTest = nil
        HapticsManager.shared.playSelection()
        showTransientBanner(
            L10n.t("已从钥匙串清除 Massive API Key", "Massive API key removed from Keychain", language)
        )
        return ok
    }

    @discardableResult
    public func saveProxyURL(_ rawURL: String) -> Bool {
        let trimmed = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let ok = OptionKeychainStore.saveProxyURL(trimmed, service: keychainService)
        configuredProxyURL = OptionKeychainStore.loadProxyURL(service: keychainService) ?? ""
        if ok {
            HapticsManager.shared.playExportSuccess()
            showTransientBanner(
                L10n.t("KZG 代理地址已保存", "KZG Proxy URL saved", language)
            )
        } else {
            HapticsManager.shared.playWarning()
        }
        return ok
    }

    @discardableResult
    public func clearProxyURL() -> Bool {
        let ok = OptionKeychainStore.deleteProxyURL(service: keychainService)
        configuredProxyURL = ""
        if dataSourceMode == .kzgProxy {
            dataSourceMode = .embeddedBaseline
        }
        lastConnectionTest = nil
        HapticsManager.shared.playSelection()
        showTransientBanner(
            L10n.t("已清除 KZG 代理地址", "KZG Proxy URL cleared", language)
        )
        return ok
    }

    // MARK: - Flow Filter Actions

    public func toggleFlowStrategyTag(_ tag: OptionStrategyTag) {
        HapticsManager.shared.playFilterToggle()
        flowFilter.selectedStrategyTag = (flowFilter.selectedStrategyTag == tag) ? nil : tag
    }

    public func toggleFlowExpiry(_ bucket: ExpiryBucket) {
        HapticsManager.shared.playFilterToggle()
        flowFilter.selectedExpiry = (flowFilter.selectedExpiry == bucket) ? nil : bucket
    }

    public func toggleFlowOrderType(_ type: FlowOrderType) {
        HapticsManager.shared.playFilterToggle()
        flowFilter.selectedOrderType = (flowFilter.selectedOrderType == type) ? nil : type
    }

    public func setFlowBias(_ bias: FlowBiasFilter) {
        HapticsManager.shared.playFilterToggle()
        flowFilter.bias = bias
    }

    public func toggleIncludeFlowSymbol(_ symbol: String) {
        let clean = normalizeSymbol(symbol)
        HapticsManager.shared.playFilterToggle()
        if flowFilter.includeSymbols.contains(clean) {
            flowFilter.includeSymbols.remove(clean)
        } else {
            flowFilter.excludeSymbols.remove(clean)
            flowFilter.includeSymbols.insert(clean)
        }
    }

    public func toggleExcludeFlowSymbol(_ symbol: String) {
        let clean = normalizeSymbol(symbol)
        HapticsManager.shared.playFilterToggle()
        if flowFilter.excludeSymbols.contains(clean) {
            flowFilter.excludeSymbols.remove(clean)
        } else {
            flowFilter.includeSymbols.remove(clean)
            flowFilter.excludeSymbols.insert(clean)
        }
    }

    public func resetFlowFilters() {
        HapticsManager.shared.playFilterToggle()
        flowFilter = FlowFilterState()
    }

    // MARK: - Report & Rotation Filter Actions

    public func toggleReportSort(_ key: ReportSortKey) {
        HapticsManager.shared.playFilterToggle()
        if reportSortKey == key {
            reportSortAscending.toggle()
        } else {
            reportSortKey = key
            reportSortAscending = false
        }
    }

    public func toggleRotationQuadrant(_ quadrant: RotationQuadrant) {
        HapticsManager.shared.playFilterToggle()
        rotationQuadrantFilter = (rotationQuadrantFilter == quadrant) ? nil : quadrant
    }

    // MARK: - Strategy Payoff Lab Actions

    public func loadDefaultPayoffStrategy(for symbol: String) {
        let clean = normalizeSymbol(symbol)
        payoffSymbol = clean
        payoffSpotOverride = nil
        let spot = spotPrice(for: clean)
        let iv = EmbeddedOptionBaseline.referenceImpliedVol(for: clean)
        payoffLegs = Self.makePresetLegs(preset: .bullCallSpread, symbol: clean, spot: spot, iv: iv)
    }

    public func applyPayoffPreset(_ preset: PayoffStrategyPreset, for symbol: String? = nil) {
        let clean = normalizeSymbol(symbol ?? payoffSymbol)
        payoffSymbol = clean
        let spot = payoffSpotOverride ?? spotPrice(for: clean)
        let iv = EmbeddedOptionBaseline.referenceImpliedVol(for: clean)
        payoffLegs = Self.makePresetLegs(preset: preset, symbol: clean, spot: spot, iv: iv)
        HapticsManager.shared.playFilterToggle()
    }

    public func addPayoffLeg(_ leg: OptionPayoffLeg) {
        guard payoffLegs.count < 6 else { return }
        payoffLegs.append(leg)
        HapticsManager.shared.playSelection()
    }

    public func addPayoffLeg(from contract: OptionContractChainItem, isLong: Bool = true) {
        let clean = normalizeSymbol(contract.underlying)
        if payoffSymbol != clean {
            payoffSymbol = clean
            payoffLegs = []
        }
        let refPrice = contract.last > 0 ? contract.last : contract.midPrice
        let leg = OptionPayoffLeg(
            isCall: contract.isCall,
            isLong: isLong,
            strike: contract.strike,
            premium: max(0.05, refPrice),
            contracts: 1,
            impliedVol: contract.impliedVol > 0.01 ? contract.impliedVol : EmbeddedOptionBaseline.referenceImpliedVol(for: clean),
            dteDays: 14.0
        )
        addPayoffLeg(leg)
        openPayoffLab(for: clean)
    }

    public func updatePayoffLeg(_ leg: OptionPayoffLeg) {
        guard let idx = payoffLegs.firstIndex(where: { $0.id == leg.id }) else { return }
        payoffLegs[idx] = leg
    }

    public func removePayoffLeg(id: String) {
        payoffLegs.removeAll { $0.id == id }
        HapticsManager.shared.playSelection()
    }

    public func currentPayoffResult(steps: Int = 81) -> PayoffCurveResult {
        let spot = payoffSpotOverride ?? spotPrice(for: payoffSymbol)
        return OptionAnalyticsEngine.payoffCurve(legs: payoffLegs, spot: spot, steps: steps)
    }

    // MARK: - Watchlist Desks, Alerts & Notes CRUD

    public func upsertWatchlistDesk(_ desk: WatchlistDesk) {
        watchlists = OptionUserStore.upsertDesk(desk, existing: watchlists, defaults: userDefaults)
        HapticsManager.shared.playExportSuccess()
    }

    public func deleteWatchlistDesk(id: String) {
        watchlists = OptionUserStore.deleteDesk(id: id, existing: watchlists, defaults: userDefaults)
        if activeDeskFilterID == id {
            activeDeskFilterID = nil
        }
        HapticsManager.shared.playSelection()
    }

    public func toggleSymbol(_ symbol: String, inDesk deskID: String) {
        let clean = normalizeSymbol(symbol)
        guard var desk = watchlists.first(where: { $0.id == deskID }) else { return }
        if desk.symbols.contains(clean) {
            desk.symbols.removeAll { $0 == clean }
        } else {
            desk.symbols.append(clean)
        }
        watchlists = OptionUserStore.upsertDesk(desk, existing: watchlists, defaults: userDefaults)
        HapticsManager.shared.playFilterToggle()
    }

    public func upsertAlertRule(_ rule: OptionAlertRule) {
        alerts = OptionUserStore.upsertAlertRule(rule, existing: alerts, defaults: userDefaults)
        recomputeTriggeredAlerts()
        HapticsManager.shared.playExportSuccess()
    }

    public func toggleAlertRule(id: String) {
        guard var rule = alerts.first(where: { $0.id == id }) else { return }
        rule.isEnabled.toggle()
        alerts = OptionUserStore.upsertAlertRule(rule, existing: alerts, defaults: userDefaults)
        recomputeTriggeredAlerts()
        HapticsManager.shared.playFilterToggle()
    }

    public func deleteAlertRule(id: String) {
        alerts = OptionUserStore.deleteAlertRule(id: id, existing: alerts, defaults: userDefaults)
        recomputeTriggeredAlerts()
        HapticsManager.shared.playSelection()
    }

    public func saveSymbolNote(symbol: String, text: String) {
        let clean = normalizeSymbol(symbol)
        notes = OptionUserStore.upsertNote(symbol: clean, text: text, existing: notes, defaults: userDefaults)
        HapticsManager.shared.playSelection()
    }

    public func noteText(for symbol: String) -> String {
        OptionUserStore.note(for: symbol, in: notes)
    }

    public func resetAllLocalPreferences() {
        isBatchResetting = true
        OptionUserStore.resetAllLocalPreferences(defaults: userDefaults)
        OptionSnapshotCache.clearCache()

        language = AppLanguage.systemDefault
        themeMode = .system
        hapticsEnabled = true
        kzgWatermarkEnabled = true
        dataSourceMode = .embeddedBaseline
        focusedSymbol = "NVDA"
        watchlists = OptionUserStore.defaultDesks()
        alerts = OptionUserStore.defaultAlertRules()
        notes = []
        activeDeskFilterID = nil
        flowFilter = FlowFilterState()
        rotationQuadrantFilter = nil
        rotationLaneFilter = nil
        reportSearchQuery = ""
        reportLaneFilter = nil
        reportSortKey = .rank
        reportSortAscending = false
        liveChains.removeAll()
        liveChainSpots.removeAll()
        liveStatus = .idle
        marketStatus = .offline

        let fresh = EmbeddedOptionBaseline.defaultSnapshot()
        snapshot = fresh
        selectedDateISO = fresh.dateISO

        isBatchResetting = false
        widgetSyncTask?.cancel()
        widgetSyncTask = nil
        lastSyncedWidgetSignature = nil
        HapticsManager.shared.isEnabled = true
        recomputeTriggeredAlerts()
        reloadWidgetTimelines()
        showTransientBanner(
            L10n.t("本地偏好已重置", "Local preferences reset", language)
        )
    }

    // MARK: - Computed Analytics & Derived Views

    public var sessionPercentiles: SessionPercentilesResult {
        OptionAnalyticsEngine.sessionPercentiles(snapshot: snapshot)
    }

    public var historyUpToSelectedDate: [CrossDaySessionPoint] {
        let all = snapshot.crossDayHistory
        if let idx = all.firstIndex(where: { $0.dateISO == selectedDateISO }) {
            return Array(all[0...idx])
        }
        return all
    }

    public var crossDaySeries: [CrossDaySessionPoint] {
        OptionAnalyticsEngine.crossDayWindow(historyUpToSelectedDate, range: crossDayRange)
    }

    public var fiveDayStage: FiveDayStageSummary {
        OptionAnalyticsEngine.fiveDayStageSummary(historyUpToSelectedDate)
    }

    public var rhythm5_20_60: ShortMidLongRhythm {
        OptionAnalyticsEngine.shortMidLongRhythm(historyUpToSelectedDate)
    }

    public var closingConfirmation: ClosingDayConfirmation {
        OptionAnalyticsEngine.closingDayConfirmation(historyUpToSelectedDate)
    }

    public var rangePosition: RangePositionSummary {
        OptionAnalyticsEngine.rangePosition20D60D(historyUpToSelectedDate)
    }

    public var intradayRiskRadar: IntradayRiskRadarResult {
        OptionAnalyticsEngine.intradayRiskRadar(
            buckets: snapshot.intradayBuckets,
            top15: snapshot.intradayHeatmapTop15
        )
    }

    public var rotationAnalytics: RotationAnalyticsResult {
        let baseRows = filteredRotationSourceRows
        return OptionAnalyticsEngine.rotationAnalytics(rows: baseRows)
    }

    public var filteredRotationRows: [DailyOptionTickerRow] {
        let analytics = rotationAnalytics
        guard let quadrant = rotationQuadrantFilter else {
            return filteredRotationSourceRows
        }
        switch quadrant {
        case .bothWarming: return analytics.bothWarming
        case .premiumFirst: return analytics.premiumFirst
        case .volumeFirst: return analytics.volumeFirst
        case .bothCooling: return analytics.bothCooling
        }
    }

    public var filteredFlowEntries: [OptionFlowEntry] {
        var effectiveInclude = flowFilter.includeSymbols
        if let deskID = activeDeskFilterID,
           let desk = watchlists.first(where: { $0.id == deskID }) {
            let deskSet = Set(desk.symbols.map { $0.uppercased() })
            if effectiveInclude.isEmpty {
                effectiveInclude = deskSet
            } else {
                effectiveInclude = effectiveInclude.intersection(deskSet)
            }
        }

        let filtered = OptionAnalyticsEngine.filterFlow(
            snapshot.flowEntries,
            includeSymbols: effectiveInclude,
            excludeSymbols: flowFilter.excludeSymbols,
            minPremiumM: flowFilter.minPremiumMillions,
            expiry: flowFilter.selectedExpiry,
            strategyTag: flowFilter.selectedStrategyTag,
            orderType: flowFilter.selectedOrderType,
            bias: flowFilter.bias,
            searchQuery: flowFilter.searchQuery
        )

        if flowFilter.sortByPremiumDescending {
            return filtered.sorted { lhs, rhs in
                if lhs.premiumMillions != rhs.premiumMillions {
                    return lhs.premiumMillions > rhs.premiumMillions
                }
                return lhs.time > rhs.time
            }
        }
        return filtered
    }

    public var sortedIndexRows: [DailyOptionTickerRow] {
        applyReportFiltersAndSort(snapshot.indexRows)
    }

    public var sortedETFRows: [DailyOptionTickerRow] {
        applyReportFiltersAndSort(snapshot.etfRows)
    }

    public var sortedStockRows: [DailyOptionTickerRow] {
        applyReportFiltersAndSort(snapshot.stockRows)
    }

    public var filteredAllRankedRows: [DailyOptionTickerRow] {
        let laneFiltered: [DailyOptionTickerRow]
        if let lane = reportLaneFilter {
            laneFiltered = snapshot.allRankedRows.filter { $0.lane == lane }
        } else {
            laneFiltered = snapshot.allRankedRows
        }
        return applyReportFiltersAndSort(laneFiltered)
    }

    public var focusedTickerRow: DailyOptionTickerRow? {
        snapshot.row(for: focusedSymbol) ?? snapshot.stockRows.first ?? snapshot.indexRows.first
    }

    public func optionChain(for symbol: String) -> [OptionContractChainItem] {
        let clean = normalizeSymbol(symbol)
        if let live = liveChains[clean], live.isEmpty == false {
            return live
        }
        return EmbeddedOptionBaseline.sampleOptionChain(for: clean, asOfDateISO: selectedDateISO)
    }

    public func spotPrice(for symbol: String) -> Double {
        let clean = normalizeSymbol(symbol)
        if let liveSpot = liveChainSpots[clean], liveSpot.isFinite, liveSpot > 0 {
            return liveSpot
        }
        if let liveItem = liveChains[clean]?.first, liveItem.underlyingPrice.isFinite, liveItem.underlyingPrice > 0 {
            return liveItem.underlyingPrice
        }
        return EmbeddedOptionBaseline.referenceSpotPrice(for: clean)
    }

    public func searchResults(for query: String) -> [DailyOptionTickerRow] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if trimmed.isEmpty {
            return Array(snapshot.allKnownRows.prefix(20))
        }
        return snapshot.allKnownRows.filter { row in
            row.symbol.uppercased().contains(trimmed)
                || row.topContract.uppercased().contains(trimmed)
                || row.lane.titleEN.uppercased().contains(trimmed)
                || row.lane.titleZH.contains(trimmed)
        }
    }

    public func textDigest(language overrideLang: AppLanguage? = nil) -> String {
        let lang = overrideLang ?? language
        let vol = OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: lang == .zhHans)
        let prem = OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions)
        let cp = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)
        let vsPrev = OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVsPrevPct)
        let pct = sessionPercentiles
        let topNames = snapshot.allRankedRows.prefix(5).map { "\($0.symbol) (\($0.topContract))" }.joined(separator: ", ")

        if lang == .zhHans {
            return """
            【KZG 期权屋 · 美股期权简报 \(snapshot.dateISO)】
            总成交量：\(vol)（较前日 \(vsPrev) · 576日高位 #\(pct.volume.highRank)）
            权利金成交额：\(prem) · 总体 C/P：\(cp)
            通道分布：指数 \(String(format: "%.1f", snapshot.indexLane.sharePct))% (CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio))) | ETF \(String(format: "%.1f", snapshot.etfLane.sharePct))% | 个股 \(String(format: "%.1f", snapshot.stockLane.sharePct))% (CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio)))
            核心摘要：\(snapshot.digest.headlineZH)
            活跃合约：\(topNames)
            *仅供市场微观结构与历史统计研究参考，不构成投资建议。
            """
        } else {
            return """
            [KZG Option House · OptionBrief \(snapshot.dateISO)]
            Total Volume: \(vol) (\(vsPrev) vs prev · 576-session rank #\(pct.volume.highRank))
            Premium Notional: \(prem) · Overall C/P: \(cp)
            Lane Split: Index \(String(format: "%.1f", snapshot.indexLane.sharePct))% (CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.indexLane.cpRatio))) | ETF \(String(format: "%.1f", snapshot.etfLane.sharePct))% | Stocks \(String(format: "%.1f", snapshot.stockLane.sharePct))% (CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio)))
            Session Takeaway: \(snapshot.digest.headlineEN)
            Leading Contracts: \(topNames)
            *For market microstructure research only. Not financial advice.
            """
        }
    }

    public var activeDesk: WatchlistDesk? {
        guard let deskID = activeDeskFilterID else { return nil }
        return watchlists.first { $0.id == deskID }
    }

    public func deskAggregateMetrics(for desk: WatchlistDesk) -> DeskAggregateMetrics {
        OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: snapshot.allRankedRows)
    }

    public func tradingJournalMarkdown(language overrideLang: AppLanguage? = nil) -> String {
        OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snapshot,
            notes: notes,
            desks: watchlists,
            languageIsChinese: (overrideLang ?? self.language) == .zhHans
        )
    }

    public func desksContaining(symbol: String) -> [WatchlistDesk] {
        let clean = normalizeSymbol(symbol)
        return watchlists.filter { desk in
            desk.symbols.contains { $0.uppercased() == clean }
        }
    }

    public func isSymbolInAnyDesk(_ symbol: String) -> Bool {
        desksContaining(symbol: symbol).isEmpty == false
    }

    public var filteredFlowBullishPremiumMillions: Double {
        filteredFlowEntries
            .filter { $0.isBullish }
            .reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1.premiumMillions)) }
    }

    public var filteredFlowBearishPremiumMillions: Double {
        filteredFlowEntries
            .filter { $0.isBullish == false }
            .reduce(0.0) { $0 + max(0.0, OptionAnalyticsEngine.finite($1.premiumMillions)) }
    }

    public var filteredFlowBullishSharePct: Double {
        let bull = filteredFlowBullishPremiumMillions
        let bear = filteredFlowBearishPremiumMillions
        let total = bull + bear
        guard total > 1e-6 else { return 50.0 }
        return OptionAnalyticsEngine.clamped((bull / total) * 100.0, min: 0.0, max: 100.0)
    }

    public func flowCount(for tag: OptionStrategyTag) -> Int {
        snapshot.flowEntries.filter { $0.strategyTag == tag }.count
    }

    public func flowCount(for orderType: FlowOrderType) -> Int {
        snapshot.flowEntries.filter { $0.orderType == orderType }.count
    }

    public func flowCount(for expiry: ExpiryBucket) -> Int {
        snapshot.flowEntries.filter { $0.expiryBucket == expiry }.count
    }

    public func sessionPoint(for dateISO: String) -> CrossDaySessionPoint? {
        snapshot.crossDayHistory.first { $0.dateISO == dateISO }
    }

    public func snapshot(for dateISO: String) -> OptionUniverseSnapshot {
        if dateISO == snapshot.dateISO {
            return snapshot
        }
        return EmbeddedOptionBaseline.snapshot(forDateISO: dateISO)
    }

    // MARK: - Private Helpers

    private func reloadWidgetTimelines() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    private func widgetSyncSignature(for target: OptionUniverseSnapshot) -> String {
        let volTenth = OptionAnalyticsEngine.safeInt(target.totalVolumeTenK * 10.0)
        let premTenth = OptionAnalyticsEngine.safeInt(target.totalPremiumBillions * 10.0)
        let cpHundredth = OptionAnalyticsEngine.safeInt(target.overallCPRatio * 100.0)
        return "\(target.dateISO)|\(target.dataSource.rawValue)|\(volTenth)|\(premTenth)|\(cpHundredth)"
    }

    /// Performs a single guarded atomic widget snapshot write + WidgetKit timeline reload.
    /// Rapid date scrubs coalesce into a single debounced write; never invoked during `init()`.
    private func scheduleWidgetSnapshotSync(
        for target: OptionUniverseSnapshot,
        debounceMilliseconds: Int,
        force: Bool
    ) {
        guard isBatchResetting == false else { return }
        widgetSyncTask?.cancel()
        widgetSyncTask = nil

        if debounceMilliseconds <= 0 {
            let signature = widgetSyncSignature(for: target)
            guard force || signature != lastSyncedWidgetSignature else { return }
            lastSyncedWidgetSignature = signature
            _ = OptionSnapshotCache.writeWidgetSnapshot(target)
            reloadWidgetTimelines()
            return
        }

        let delayMs = max(50, debounceMilliseconds)
        widgetSyncTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(delayMs))
            guard Task.isCancelled == false, let self else { return }
            self.widgetSyncTask = nil
            guard self.isBatchResetting == false else { return }
            let latestSignature = self.widgetSyncSignature(for: self.snapshot)
            guard force || latestSignature != self.lastSyncedWidgetSignature else { return }
            self.lastSyncedWidgetSignature = latestSignature
            _ = OptionSnapshotCache.writeWidgetSnapshot(self.snapshot)
            self.reloadWidgetTimelines()
        }
    }

    private var filteredRotationSourceRows: [DailyOptionTickerRow] {
        var rows = snapshot.allRankedRows
        if let lane = rotationLaneFilter {
            rows = rows.filter { $0.lane == lane }
        }
        if let deskID = activeDeskFilterID,
           let desk = watchlists.first(where: { $0.id == deskID }) {
            let deskSet = Set(desk.symbols.map { $0.uppercased() })
            rows = rows.filter { deskSet.contains($0.symbol.uppercased()) }
        }
        return rows
    }

    private func applyReportFiltersAndSort(_ rows: [DailyOptionTickerRow]) -> [DailyOptionTickerRow] {
        var filtered = rows
        if let deskID = activeDeskFilterID,
           let desk = watchlists.first(where: { $0.id == deskID }) {
            let deskSet = Set(desk.symbols.map { $0.uppercased() })
            filtered = filtered.filter { deskSet.contains($0.symbol.uppercased()) }
        }
        let query = reportSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if query.isEmpty == false {
            filtered = filtered.filter { row in
                row.symbol.uppercased().contains(query) || row.topContract.uppercased().contains(query)
            }
        }
        return OptionAnalyticsEngine.sortRows(filtered, by: reportSortKey, ascending: reportSortAscending)
    }

    private func buildRefreshSymbolBatch() -> [String] {
        var list: [String] = [focusedSymbol]
        list.append(contentsOf: MassiveAPIService.defaultOverlaySymbols)
        if let deskID = activeDeskFilterID,
           let desk = watchlists.first(where: { $0.id == deskID }) {
            list.append(contentsOf: desk.symbols)
        }
        return list
    }

    private func recomputeTriggeredAlerts() {
        var triggered: [OptionAlertRule] = []
        for rule in alerts where rule.isEnabled {
            if let row = snapshot.row(for: rule.symbol), rule.isTriggered(by: row) {
                triggered.append(rule)
            }
        }
        triggeredAlertRules = triggered
    }

    private func normalizeSymbol(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return trimmed.isEmpty ? "NVDA" : trimmed
    }

    private func defaultDuelOpponent(for symbol: String) -> String {
        let upper = symbol.uppercased()
        switch upper {
        case "SPY": return "QQQ"
        case "QQQ": return "SPY"
        case "IWM": return "SPY"
        case "NVDA": return "AMD"
        case "AMD": return "NVDA"
        case "TSLA": return "NVDA"
        case "MU": return "NVDA"
        case "AAPL": return "MSFT"
        case "MSFT": return "AAPL"
        case "XLE": return "SMH"
        case "RIOT": return "MARA"
        case "MARA": return "RIOT"
        default:
            return snapshot.allRankedRows.first(where: { $0.symbol.uppercased() != upper })?.symbol ?? "SPY"
        }
    }

    private func showTransientBanner(_ message: String) {
        bannerClearTask?.cancel()
        transientBannerMessage = message
        bannerClearTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard Task.isCancelled == false, let self else { return }
            self.transientBannerMessage = nil
        }
    }

    private static func makePresetLegs(
        preset: PayoffStrategyPreset,
        symbol: String,
        spot: Double,
        iv: Double
    ) -> [OptionPayoffLeg] {
        let safeSpot = max(1.0, OptionAnalyticsEngine.finite(spot, fallback: 100.0))
        let safeIV = OptionAnalyticsEngine.clamped(iv, min: 0.10, max: 2.0, fallback: 0.38)
        let step: Double = safeSpot >= 500 ? 10.0 : (safeSpot >= 100 ? 5.0 : 2.0)
        let atm = (safeSpot / step).rounded() * step
        let dte = 21.0
        let tYears = dte / 365.0

        func leg(isCall: Bool, isLong: Bool, strike: Double) -> OptionPayoffLeg {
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
            return [leg(isCall: true, isLong: true, strike: atm)]
        case .longPut:
            return [leg(isCall: false, isLong: true, strike: atm)]
        case .bullCallSpread:
            return [
                leg(isCall: true, isLong: true, strike: atm),
                leg(isCall: true, isLong: false, strike: atm + step * 2.0)
            ]
        case .bearPutSpread:
            return [
                leg(isCall: false, isLong: true, strike: atm),
                leg(isCall: false, isLong: false, strike: max(step, atm - step * 2.0))
            ]
        case .longStraddle:
            return [
                leg(isCall: true, isLong: true, strike: atm),
                leg(isCall: false, isLong: true, strike: atm)
            ]
        case .ironCondor:
            return [
                leg(isCall: false, isLong: true, strike: max(step, atm - step * 3.0)),
                leg(isCall: false, isLong: false, strike: max(step, atm - step)),
                leg(isCall: true, isLong: false, strike: atm + step),
                leg(isCall: true, isLong: true, strike: atm + step * 3.0)
            ]
        }
    }
}
