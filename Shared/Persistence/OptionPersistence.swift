import Foundation
import Security

// MARK: - Secure Keychain Store (API Keys & Proxy URL Only — Never UserDefaults)

public enum OptionKeychainStore: Sendable {
    public static let defaultService: String = "com.kzg.optionbrief.secrets"
    public static let massiveAPIKeyAccount: String = "MASSIVE_API_KEY"
    public static let proxyURLAccount: String = "KZG_PROXY_URL"

    @discardableResult
    public static func saveMassiveAPIKey(
        _ apiKey: String,
        service: String = defaultService
    ) -> Bool {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return deleteMassiveAPIKey(service: service)
        }
        return saveSecret(trimmed, account: massiveAPIKeyAccount, service: service)
    }

    public static func loadMassiveAPIKey(service: String = defaultService) -> String? {
        loadSecret(account: massiveAPIKeyAccount, service: service)
    }

    @discardableResult
    public static func deleteMassiveAPIKey(service: String = defaultService) -> Bool {
        deleteSecret(account: massiveAPIKeyAccount, service: service)
    }

    public static func hasMassiveAPIKey(service: String = defaultService) -> Bool {
        guard let key = loadMassiveAPIKey(service: service) else { return false }
        return key.isEmpty == false
    }

    @discardableResult
    public static func saveProxyURL(
        _ urlString: String,
        service: String = defaultService
    ) -> Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return deleteProxyURL(service: service)
        }
        let lowered = trimmed.lowercased()
        guard lowered.hasPrefix("https://") || lowered.hasPrefix("http://"),
              URL(string: trimmed) != nil else {
            return false
        }
        return saveSecret(trimmed, account: proxyURLAccount, service: service)
    }

    public static func loadProxyURL(service: String = defaultService) -> String? {
        loadSecret(account: proxyURLAccount, service: service)
    }

    @discardableResult
    public static func deleteProxyURL(service: String = defaultService) -> Bool {
        deleteSecret(account: proxyURLAccount, service: service)
    }

    @discardableResult
    public static func saveSecret(
        _ value: String,
        account: String,
        service: String = defaultService
    ) -> Bool {
        guard let data = value.data(using: .utf8),
              account.isEmpty == false,
              service.isEmpty == false else {
            return false
        }

        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let updateAttributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(baseQuery as CFDictionary, updateAttributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            return addStatus == errSecSuccess
        }

        // Fallback: delete potentially conflicting item and re-add cleanly
        _ = SecItemDelete(baseQuery as CFDictionary)
        var retryQuery = baseQuery
        retryQuery[kSecValueData as String] = data
        retryQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let retryStatus = SecItemAdd(retryQuery as CFDictionary, nil)
        return retryStatus == errSecSuccess
    }

    public static func loadSecret(
        account: String,
        service: String = defaultService
    ) -> String? {
        guard account.isEmpty == false, service.isEmpty == false else { return nil }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let decoded = String(data: data, encoding: .utf8) else {
            return nil
        }
        let trimmed = decoded.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    @discardableResult
    public static func deleteSecret(
        account: String,
        service: String = defaultService
    ) -> Bool {
        guard account.isEmpty == false, service.isEmpty == false else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

// MARK: - Atomic File-Based Snapshot Cache & Sanitizer

public enum OptionSnapshotCache: Sendable {
    public static let appGroupIdentifier: String = "group.com.kzg.optionbrief"
    private static let cacheFolderName: String = "OptionBrief"
    private static let snapshotFileName: String = "optionbrief_snapshot_v1.json"

    private final class WidgetContainerBox: @unchecked Sendable {
        let directoryURL: URL?

        init() {
            // Only query App Group container when explicitly opted in by build Info.plist
            // so standard single-container builds emit zero containermanagerd IPC warnings.
            let enabled = (Bundle.main.object(forInfoDictionaryKey: "OptionBriefAppGroupEnabled") as? Bool) ?? false
            if enabled {
                self.directoryURL = FileManager.default.containerURL(
                    forSecurityApplicationGroupIdentifier: OptionSnapshotCache.appGroupIdentifier
                )
            } else {
                self.directoryURL = nil
            }
        }
    }

    private static let widgetContainerBox = WidgetContainerBox()

    /// Atomic JSON write to the local Caches directory (or injectable directory for unit tests).
    /// Never loops or polls App Group containers; set `syncWidgetContainer: true` only on explicit WidgetKit refresh.
    @discardableResult
    public static func save(
        _ snapshot: OptionUniverseSnapshot,
        to directory: URL? = nil,
        syncWidgetContainer: Bool = false
    ) -> Bool {
        let cleaned = sanitize(snapshot)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(cleaned) else { return false }

        var wrotePrimary = false
        if let targetURL = snapshotFileURL(in: directory) {
            wrotePrimary = writeAtomically(data: data, to: targetURL)
        }

        var wroteShared = false
        if syncWidgetContainer,
           directory == nil,
           let sharedFile = sharedWidgetSnapshotURL() {
            wroteShared = writeAtomically(data: data, to: sharedFile)
        }

        return wrotePrimary || wroteShared
    }

    /// Explicit single-shot atomic sanitized write for WidgetKit timeline refresh.
    /// Zero polling and zero IPC storms; App Group mirror is touched only once when explicitly opted in via Info.plist.
    @discardableResult
    public static func writeWidgetSnapshot(
        _ snapshot: OptionUniverseSnapshot,
        to directory: URL? = nil
    ) -> Bool {
        save(snapshot, to: directory, syncWidgetContainer: directory == nil)
    }

    /// Read-only cache loader (zero launch-time disk writes).
    public static func loadCached(from directory: URL? = nil) -> OptionUniverseSnapshot? {
        if let targetURL = snapshotFileURL(in: directory),
           let decoded = loadDecodedSnapshot(at: targetURL) {
            return decoded
        }

        if directory == nil,
           let sharedFile = sharedWidgetSnapshotURL(),
           let decoded = loadDecodedSnapshot(at: sharedFile) {
            return decoded
        }

        return nil
    }

    /// Loads cached snapshot if available, otherwise returns embedded 2026-12-18 baseline with zero disk writes.
    public static func loadInitialSnapshot(from directory: URL? = nil) -> OptionUniverseSnapshot {
        if let cached = loadCached(from: directory) {
            return cached
        }
        return EmbeddedOptionBaseline.defaultSnapshot()
    }

    /// Read-only WidgetKit snapshot loader (strictly zero writes on cold read).
    /// Prefers the freshest valid sanitized snapshot across the opted-in App Group container and local Caches,
    /// falling back safely to the embedded 2026-12-18 baseline when cold.
    public static func loadLatestWidgetSnapshot(from directory: URL? = nil) -> OptionUniverseSnapshot {
        if let directory {
            if let targetURL = snapshotFileURL(in: directory),
               let decoded = loadDecodedSnapshot(at: targetURL) {
                return decoded
            }
            return EmbeddedOptionBaseline.defaultSnapshot()
        }

        let sharedSnapshot = sharedWidgetSnapshotURL().flatMap { loadDecodedSnapshot(at: $0) }
        let localSnapshot = snapshotFileURL(in: nil).flatMap { loadDecodedSnapshot(at: $0) }

        if let shared = sharedSnapshot, let local = localSnapshot {
            return shared.generatedAt >= local.generatedAt ? shared : local
        }
        if let shared = sharedSnapshot {
            return shared
        }
        if let local = localSnapshot {
            return local
        }
        return EmbeddedOptionBaseline.defaultSnapshot()
    }

    public static func clearCache(in directory: URL? = nil) {
        if let targetURL = snapshotFileURL(in: directory) {
            try? FileManager.default.removeItem(at: targetURL)
        }
        if directory == nil,
           let sharedFile = sharedWidgetSnapshotURL() {
            try? FileManager.default.removeItem(at: sharedFile)
        }
    }

    /// Deduplicates ticker rows & cross-day sessions and clamps/repairs all non-finite numbers
    /// so malformed payloads can never trigger NaN crashes or duplicate SwiftUI ForEach IDs.
    public static func sanitize(_ snapshot: OptionUniverseSnapshot) -> OptionUniverseSnapshot {
        let fallback = EmbeddedOptionBaseline.defaultSnapshot()

        let cleanIndex = deduplicateAndSanitizeRows(snapshot.indexRows)
        let cleanETF = deduplicateAndSanitizeRows(snapshot.etfRows)
        let cleanStock = deduplicateAndSanitizeRows(snapshot.stockRows)

        var existingSymbols = Set<String>()
        for row in cleanIndex + cleanETF + cleanStock {
            existingSymbols.insert(row.symbol.uppercased())
        }
        let cleanExtra = deduplicateAndSanitizeRows(snapshot.extraHeatmapRows)
            .filter { existingSymbols.contains($0.symbol.uppercased()) == false }

        let finalIndex = cleanIndex.isEmpty ? fallback.indexRows : cleanIndex
        let finalETF = cleanETF.isEmpty ? fallback.etfRows : cleanETF
        let finalStock = cleanStock.isEmpty ? fallback.stockRows : cleanStock

        let cleanBuckets = sanitizeBuckets(snapshot.intradayBuckets, fallback: fallback.intradayBuckets)
        let cleanFlows = sanitizeFlows(snapshot.flowEntries)
        let cleanHistory = sanitizeHistory(snapshot.crossDayHistory, fallback: fallback.crossDayHistory)

        let safeDateISO = snapshot.dateISO.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? fallback.dateISO
            : snapshot.dateISO.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeGeneratedAt = snapshot.generatedAt.timeIntervalSince1970.isFinite ? snapshot.generatedAt : Date()

        let safeTotalVol = max(0.1, OptionAnalyticsEngine.finite(snapshot.totalVolumeTenK, fallback: fallback.totalVolumeTenK))
        let safeTotalTrades = max(0.1, OptionAnalyticsEngine.finite(snapshot.totalTradesTenK, fallback: fallback.totalTradesTenK))
        let safePremB = max(0.01, OptionAnalyticsEngine.finite(snapshot.totalPremiumBillions, fallback: fallback.totalPremiumBillions))
        let safeCP = OptionAnalyticsEngine.clamped(snapshot.overallCPRatio, min: 0.05, max: 50.0, fallback: fallback.overallCPRatio)
        let safeVsPrev = OptionAnalyticsEngine.clamped(snapshot.volumeVsPrevPct, min: -99.9, max: 5000.0, fallback: 0.0)
        let safeVs20D = OptionAnalyticsEngine.clamped(snapshot.volumeVs20DPct, min: -99.9, max: 5000.0, fallback: 0.0)
        let safeValidRows = max(0, snapshot.validRowsCount)

        func sanitizeLane(_ lane: LaneSummaryMetrics, defaultMetrics: LaneSummaryMetrics) -> LaneSummaryMetrics {
            LaneSummaryMetrics(
                lane: lane.lane,
                sharePct: OptionAnalyticsEngine.clamped(lane.sharePct, min: 0.0, max: 100.0, fallback: defaultMetrics.sharePct),
                cpRatio: OptionAnalyticsEngine.clamped(lane.cpRatio, min: 0.05, max: 50.0, fallback: defaultMetrics.cpRatio),
                premiumBillions: max(0.0, OptionAnalyticsEngine.finite(lane.premiumBillions, fallback: defaultMetrics.premiumBillions)),
                volumeTenK: max(0.0, OptionAnalyticsEngine.finite(lane.volumeTenK, fallback: defaultMetrics.volumeTenK))
            )
        }

        var seenAlertIDs = Set<String>()
        let uniqueAlerts = snapshot.triggeredAlertIDs.filter {
            $0.isEmpty == false && seenAlertIDs.insert($0).inserted
        }

        return OptionUniverseSnapshot(
            dateISO: safeDateISO,
            generatedAt: safeGeneratedAt,
            dataSource: snapshot.dataSource,
            dataVersionLabel: snapshot.dataVersionLabel.isEmpty ? fallback.dataVersionLabel : snapshot.dataVersionLabel,
            validRowsCount: safeValidRows,
            totalVolumeTenK: safeTotalVol,
            totalTradesTenK: safeTotalTrades,
            volumeVsPrevPct: safeVsPrev,
            volumeVs20DPct: safeVs20D,
            totalPremiumBillions: safePremB,
            overallCPRatio: safeCP,
            indexLane: sanitizeLane(snapshot.indexLane, defaultMetrics: fallback.indexLane),
            etfLane: sanitizeLane(snapshot.etfLane, defaultMetrics: fallback.etfLane),
            stockLane: sanitizeLane(snapshot.stockLane, defaultMetrics: fallback.stockLane),
            indexRows: finalIndex,
            etfRows: finalETF,
            stockRows: finalStock,
            extraHeatmapRows: cleanExtra,
            intradayBuckets: cleanBuckets,
            flowEntries: cleanFlows,
            crossDayHistory: cleanHistory,
            digest: snapshot.digest,
            triggeredAlertIDs: uniqueAlerts
        )
    }

    public static func sanitizeRow(_ row: DailyOptionTickerRow, rankOverride: Int? = nil) -> DailyOptionTickerRow {
        let sym = row.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let safeSym = sym.isEmpty ? "UNKNOWN" : sym
        let safeVol = max(0.0, OptionAnalyticsEngine.finite(row.volumeTenK, fallback: 0.0))
        let safePrem = max(0.0, OptionAnalyticsEngine.finite(row.premiumMillions, fallback: 0.0))
        let safeCP = OptionAnalyticsEngine.clamped(row.cpRatio, min: 0.01, max: 99.9, fallback: 1.0)
        let safeLeap = OptionAnalyticsEngine.clamped(row.leapCPRatio, min: 0.01, max: 99.9, fallback: 1.0)
        let safeAvgLot = max(1, row.avgLotSize)
        let safeTrades = max(0.0, OptionAnalyticsEngine.finite(row.tradeCountTenK, fallback: safeVol / Double(safeAvgLot)))
        let safeStrike = max(0.0, OptionAnalyticsEngine.finite(row.topContractStrike, fallback: 0.0))
        let safeVolDelta = OptionAnalyticsEngine.clamped(row.volDelta20DPct, min: -99.9, max: 9999.0, fallback: 0.0)
        let safePremDelta = OptionAnalyticsEngine.clamped(row.premDelta20DPct, min: -99.9, max: 9999.0, fallback: 0.0)
        let safeCPAvg90 = OptionAnalyticsEngine.clamped(row.cpAvg90D, min: 0.01, max: 99.9, fallback: 1.0)
        let safePct90 = OptionAnalyticsEngine.clamped(row.percentile90D, min: 0.0, max: 100.0, fallback: 50.0)
        let safeFarShare = OptionAnalyticsEngine.clamped(row.farDatedSharePct, min: 0.0, max: 100.0, fallback: 20.0)
        let safeLotPct = OptionAnalyticsEngine.clamped(row.lotSizePercentile, min: 0.0, max: 100.0, fallback: 50.0)

        let cleanSpark = row.sparkline60D.map { max(0.0, OptionAnalyticsEngine.finite($0, fallback: safeVol)) }
        let finalSpark = cleanSpark.count >= 2 ? cleanSpark : [safeVol, safeVol]

        var cleanSlots = row.intraday13Slots.prefix(13).map { max(0.0, OptionAnalyticsEngine.finite($0, fallback: 0.0)) }
        if cleanSlots.count < 13 {
            let fill = safeVol / 13.0
            while cleanSlots.count < 13 {
                cleanSlots.append(fill)
            }
        }

        return DailyOptionTickerRow(
            rank: max(1, rankOverride ?? row.rank),
            symbol: safeSym,
            lane: row.lane,
            volumeTenK: safeVol,
            premiumMillions: safePrem,
            cpRatio: safeCP,
            leapCPRatio: safeLeap,
            avgLotSize: safeAvgLot,
            tradeCountTenK: safeTrades,
            topContract: row.topContract.isEmpty ? "1218.C.0" : row.topContract,
            topContractDTE: row.topContractDTE.isEmpty ? "0DTE" : row.topContractDTE,
            topContractSide: row.topContractSide,
            topContractStrike: safeStrike,
            volDelta20DPct: safeVolDelta,
            premDelta20DPct: safePremDelta,
            cpAvg90D: safeCPAvg90,
            percentile90D: safePct90,
            farDatedSharePct: safeFarShare,
            lotSizePercentile: safeLotPct,
            sparkline60D: finalSpark,
            intraday13Slots: cleanSlots
        )
    }

    // MARK: - Private Cache Helpers

    private static func snapshotFileURL(in directory: URL?) -> URL? {
        if let directory {
            return directory.appendingPathComponent(snapshotFileName, isDirectory: false)
        }
        guard let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        return cachesDir
            .appendingPathComponent(cacheFolderName, isDirectory: true)
            .appendingPathComponent(snapshotFileName, isDirectory: false)
    }

    private static func sharedWidgetSnapshotURL() -> URL? {
        guard let sharedDir = widgetContainerBox.directoryURL else {
            return nil
        }
        return sharedDir
            .appendingPathComponent(cacheFolderName, isDirectory: true)
            .appendingPathComponent(snapshotFileName, isDirectory: false)
    }

    private static func loadDecodedSnapshot(at fileURL: URL) -> OptionUniverseSnapshot? {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL) else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(OptionUniverseSnapshot.self, from: data),
              decoded.allRankedRows.isEmpty == false else {
            return nil
        }
        return sanitize(decoded)
    }

    private static func writeAtomically(data: Data, to fileURL: URL) -> Bool {
        let parentDir = fileURL.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)
            try data.write(to: fileURL, options: [.atomic])
            return true
        } catch {
            return false
        }
    }

    private static func deduplicateAndSanitizeRows(
        _ rows: [DailyOptionTickerRow]
    ) -> [DailyOptionTickerRow] {
        var result: [DailyOptionTickerRow] = []
        result.reserveCapacity(rows.count)
        var indexBySymbol: [String: Int] = [:]

        for row in rows {
            let trimmed = row.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard trimmed.isEmpty == false else { continue }
            let sanitized = sanitizeRow(row)
            if let existingIdx = indexBySymbol[trimmed] {
                result[existingIdx] = sanitized
            } else {
                indexBySymbol[trimmed] = result.count
                result.append(sanitized)
            }
        }
        // Re-assign clean sequential ranks 1...N
        return result.enumerated().map { idx, row in
            sanitizeRow(row, rankOverride: idx + 1)
        }
    }

    private static func sanitizeBuckets(
        _ buckets: [IntradayBucketMetric],
        fallback: [IntradayBucketMetric]
    ) -> [IntradayBucketMetric] {
        guard buckets.isEmpty == false else { return fallback }
        var seen = Set<String>()
        var cleaned: [IntradayBucketMetric] = []
        cleaned.reserveCapacity(buckets.count)

        for bucket in buckets {
            let slot = bucket.slot.trimmingCharacters(in: .whitespacesAndNewlines)
            guard slot.isEmpty == false, seen.insert(slot).inserted else { continue }
            let vol = max(0.0, OptionAnalyticsEngine.finite(bucket.volumeTenK))
            let avg = max(0.0, OptionAnalyticsEngine.finite(bucket.avg20DVolumeTenK))
            let delta = OptionAnalyticsEngine.clamped(bucket.deltaVs20DPct, min: -99.9, max: 5000.0)
            let cp = OptionAnalyticsEngine.clamped(bucket.cpRatio, min: 0.05, max: 50.0, fallback: 1.0)
            cleaned.append(
                IntradayBucketMetric(
                    slot: slot,
                    volumeTenK: vol,
                    avg20DVolumeTenK: avg,
                    deltaVs20DPct: delta,
                    cpRatio: cp,
                    isHot: bucket.isHot,
                    isCool: bucket.isCool
                )
            )
        }
        return cleaned.isEmpty ? fallback : cleaned
    }

    private static func sanitizeFlows(_ flows: [OptionFlowEntry]) -> [OptionFlowEntry] {
        var seen = Set<String>()
        var cleaned: [OptionFlowEntry] = []
        cleaned.reserveCapacity(flows.count)
        for flow in flows {
            let cleanID = flow.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard cleanID.isEmpty == false, seen.insert(cleanID).inserted else { continue }
            let sym = flow.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard sym.isEmpty == false else { continue }
            cleaned.append(
                OptionFlowEntry(
                    id: cleanID,
                    time: flow.time.isEmpty ? "09:30" : flow.time,
                    symbol: sym,
                    lane: flow.lane,
                    strategyText: flow.strategyText,
                    expiryBucket: flow.expiryBucket,
                    premiumMillions: max(0.0, OptionAnalyticsEngine.finite(flow.premiumMillions)),
                    orderType: flow.orderType,
                    strategyTag: flow.strategyTag,
                    isBullish: flow.isBullish,
                    hits: max(1, flow.hits),
                    contractTicker: flow.contractTicker,
                    deltaPct: OptionAnalyticsEngine.clamped(flow.deltaPct, min: -99.9, max: 9999.0)
                )
            )
        }
        return cleaned
    }

    private static func sanitizeHistory(
        _ history: [CrossDaySessionPoint],
        fallback: [CrossDaySessionPoint]
    ) -> [CrossDaySessionPoint] {
        guard history.isEmpty == false else { return fallback }
        var byDate: [String: CrossDaySessionPoint] = [:]
        byDate.reserveCapacity(history.count)
        for point in history {
            let date = point.dateISO.trimmingCharacters(in: .whitespacesAndNewlines)
            guard date.isEmpty == false else { continue }
            byDate[date] = CrossDaySessionPoint(
                dateISO: date,
                totalVolumeTenK: max(0.1, OptionAnalyticsEngine.finite(point.totalVolumeTenK, fallback: 5000.0)),
                premiumBillions: max(0.01, OptionAnalyticsEngine.finite(point.premiumBillions, fallback: 30.0)),
                cpRatio: OptionAnalyticsEngine.clamped(point.cpRatio, min: 0.05, max: 50.0, fallback: 1.2),
                indexSharePct: OptionAnalyticsEngine.clamped(point.indexSharePct, min: 0.0, max: 100.0, fallback: 40.0),
                etfSharePct: OptionAnalyticsEngine.clamped(point.etfSharePct, min: 0.0, max: 100.0, fallback: 10.0),
                stockSharePct: OptionAnalyticsEngine.clamped(point.stockSharePct, min: 0.0, max: 100.0, fallback: 50.0),
                openHourPct: OptionAnalyticsEngine.clamped(point.openHourPct, min: 0.0, max: 100.0, fallback: 22.0),
                middayPct: OptionAnalyticsEngine.clamped(point.middayPct, min: 0.0, max: 100.0, fallback: 19.0),
                closeHourPct: OptionAnalyticsEngine.clamped(point.closeHourPct, min: 0.0, max: 100.0, fallback: 16.0),
                validRowsCount: max(0, point.validRowsCount),
                topLeaderSymbol: point.topLeaderSymbol.isEmpty ? "SPY" : point.topLeaderSymbol.uppercased()
            )
        }
        let sorted = byDate.values.sorted { $0.dateISO < $1.dateISO }
        return sorted.isEmpty ? fallback : sorted
    }
}

// MARK: - User Preferences, Desks, Alerts & Notes Store (Lossy & Bounded)

public enum OptionUserStore: Sendable {
    public static let maxDesks: Int = 12
    public static let maxDeskNameLength: Int = 32
    public static let maxSymbolsPerDesk: Int = 24
    public static let maxAlerts: Int = 40
    public static let maxNoteLength: Int = 280
    public static let maxNotes: Int = 100

    private static let desksKey = "com.kzg.optionbrief.desks.v1"
    private static let alertsKey = "com.kzg.optionbrief.alerts.v1"
    private static let notesKey = "com.kzg.optionbrief.notes.v1"
    private static let themeModeKey = "com.kzg.optionbrief.themeMode.v1"
    private static let languageKey = "com.kzg.optionbrief.language.v1"
    private static let dataSourceModeKey = "com.kzg.optionbrief.dataSourceMode.v1"
    private static let hapticsEnabledKey = "com.kzg.optionbrief.hapticsEnabled.v1"
    private static let focusedSymbolKey = "com.kzg.optionbrief.focusedSymbol.v1"
    private static let kzgWatermarkKey = "com.kzg.optionbrief.kzgWatermark.v1"

    public static let availableDeskIcons: [String] = [
        "star.fill",
        "bolt.fill",
        "flame.fill",
        "crown.fill",
        "chart.line.uptrend.xyaxis",
        "scope",
        "shield.fill",
        "diamond.fill",
        "cpu",
        "globe"
    ]

    private struct LossyElement<T: Decodable>: Decodable {
        let value: T?

        init(from decoder: Decoder) {
            self.value = try? T(from: decoder)
        }
    }

    // MARK: - Watchlist Desks

    public static func defaultDesks() -> [WatchlistDesk] {
        let anchorDate = Date(timeIntervalSince1970: 1_797_552_000)
        return [
            WatchlistDesk(
                id: "desk-core-indices",
                name: "Core Indices",
                iconName: "crown.fill",
                symbols: ["SPY", "QQQ", "IWM", "SPXW", "VIX"],
                createdAt: anchorDate
            ),
            WatchlistDesk(
                id: "desk-ai-semis",
                name: "AI & Semis",
                iconName: "cpu",
                symbols: ["NVDA", "MU", "AMD", "AVGO", "SMH", "SOXL", "PLTR", "SMCI"],
                createdAt: anchorDate
            ),
            WatchlistDesk(
                id: "desk-high-beta",
                name: "High-Beta Flow",
                iconName: "flame.fill",
                symbols: ["TSLA", "RIOT", "MARA", "MSTR", "IBIT", "ANT", "SPCX"],
                createdAt: anchorDate
            ),
            WatchlistDesk(
                id: "desk-macro-commodities",
                name: "Macro & Rates",
                iconName: "shield.fill",
                symbols: ["XLE", "TLT", "HYG", "GLD", "SLV", "GDX"],
                createdAt: anchorDate
            )
        ]
    }

    public static func loadDesks(defaults: UserDefaults = .standard) -> [WatchlistDesk] {
        guard let data = defaults.data(forKey: desksKey) else {
            return defaultDesks()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([WatchlistDesk].self, from: data) {
            return normalizeDesks(decoded)
        }
        if let lossy = try? decoder.decode([LossyElement<WatchlistDesk>].self, from: data) {
            return normalizeDesks(lossy.compactMap(\.value))
        }
        return defaultDesks()
    }

    public static func saveDesks(_ desks: [WatchlistDesk], defaults: UserDefaults = .standard) {
        let normalized = normalizeDesks(desks)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(normalized) else { return }
        defaults.set(data, forKey: desksKey)
    }

    public static func upsertDesk(
        _ desk: WatchlistDesk,
        existing: [WatchlistDesk],
        defaults: UserDefaults = .standard
    ) -> [WatchlistDesk] {
        guard let sanitized = sanitizeDesk(desk) else { return existing }
        var updated = existing
        if let idx = updated.firstIndex(where: { $0.id == sanitized.id }) {
            updated[idx] = sanitized
        } else {
            updated.append(sanitized)
        }
        let normalized = normalizeDesks(updated)
        saveDesks(normalized, defaults: defaults)
        return normalized
    }

    public static func deleteDesk(
        id: String,
        existing: [WatchlistDesk],
        defaults: UserDefaults = .standard
    ) -> [WatchlistDesk] {
        let updated = normalizeDesks(existing.filter { $0.id != id })
        saveDesks(updated, defaults: defaults)
        return updated
    }

    // MARK: - Option Alert Rules

    public static func defaultAlertRules() -> [OptionAlertRule] {
        let anchorDate = Date(timeIntervalSince1970: 1_797_552_000)
        return [
            OptionAlertRule(
                id: "alert-xle-surge",
                symbol: "XLE",
                metric: .volDelta20DPct,
                comparator: .greaterThanOrEqual,
                threshold: 100.0,
                isEnabled: true,
                note: "Energy call surge vs 20D baseline",
                createdAt: anchorDate
            ),
            OptionAlertRule(
                id: "alert-riot-cp",
                symbol: "RIOT",
                metric: .cpRatio,
                comparator: .greaterThanOrEqual,
                threshold: 5.0,
                isEnabled: true,
                note: "Extreme call chase alert",
                createdAt: anchorDate
            ),
            OptionAlertRule(
                id: "alert-hyg-defense",
                symbol: "HYG",
                metric: .cpRatio,
                comparator: .lessThanOrEqual,
                threshold: 0.30,
                isEnabled: true,
                note: "Credit put-hedging defense trigger",
                createdAt: anchorDate
            )
        ]
    }

    public static func loadAlertRules(defaults: UserDefaults = .standard) -> [OptionAlertRule] {
        guard let data = defaults.data(forKey: alertsKey) else {
            return defaultAlertRules()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([OptionAlertRule].self, from: data) {
            return normalizeAlerts(decoded)
        }
        if let lossy = try? decoder.decode([LossyElement<OptionAlertRule>].self, from: data) {
            return normalizeAlerts(lossy.compactMap(\.value))
        }
        return defaultAlertRules()
    }

    public static func saveAlertRules(_ rules: [OptionAlertRule], defaults: UserDefaults = .standard) {
        let normalized = normalizeAlerts(rules)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(normalized) else { return }
        defaults.set(data, forKey: alertsKey)
    }

    public static func upsertAlertRule(
        _ rule: OptionAlertRule,
        existing: [OptionAlertRule],
        defaults: UserDefaults = .standard
    ) -> [OptionAlertRule] {
        guard let sanitized = sanitizeAlert(rule) else { return existing }
        var updated = existing
        if let idx = updated.firstIndex(where: { $0.id == sanitized.id }) {
            updated[idx] = sanitized
        } else {
            updated.append(sanitized)
        }
        let normalized = normalizeAlerts(updated)
        saveAlertRules(normalized, defaults: defaults)
        return normalized
    }

    public static func deleteAlertRule(
        id: String,
        existing: [OptionAlertRule],
        defaults: UserDefaults = .standard
    ) -> [OptionAlertRule] {
        let updated = normalizeAlerts(existing.filter { $0.id != id })
        saveAlertRules(updated, defaults: defaults)
        return updated
    }

    // MARK: - Symbol Notes

    public static func loadNotes(defaults: UserDefaults = .standard) -> [SymbolNote] {
        guard let data = defaults.data(forKey: notesKey) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([SymbolNote].self, from: data) {
            return normalizeNotes(decoded)
        }
        if let lossy = try? decoder.decode([LossyElement<SymbolNote>].self, from: data) {
            return normalizeNotes(lossy.compactMap(\.value))
        }
        return []
    }

    public static func saveNotes(_ notes: [SymbolNote], defaults: UserDefaults = .standard) {
        let normalized = normalizeNotes(notes)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(normalized) else { return }
        defaults.set(data, forKey: notesKey)
    }

    public static func upsertNote(
        symbol: String,
        text: String,
        existing: [SymbolNote],
        defaults: UserDefaults = .standard
    ) -> [SymbolNote] {
        let cleanSym = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard cleanSym.isEmpty == false else { return existing }
        let trimmedText = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNoteLength))

        var updated = existing.filter { $0.symbol.uppercased() != cleanSym }
        if trimmedText.isEmpty == false {
            updated.append(SymbolNote(symbol: cleanSym, text: trimmedText, updatedAt: Date()))
        }
        let normalized = normalizeNotes(updated)
        saveNotes(normalized, defaults: defaults)
        return normalized
    }

    public static func note(for symbol: String, in notes: [SymbolNote]) -> String {
        let target = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return notes.first { $0.symbol.uppercased() == target }?.text ?? ""
    }

    // MARK: - Scalar Preferences

    public static func saveThemeModeRaw(_ rawValue: String, defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: themeModeKey)
    }

    public static func loadThemeModeRaw(defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: themeModeKey)
    }

    public static func saveLanguageRaw(_ rawValue: String, defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: languageKey)
    }

    public static func loadLanguageRaw(defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: languageKey)
    }

    public static func saveDataSourceMode(_ mode: DataSourceMode, defaults: UserDefaults = .standard) {
        defaults.set(mode.rawValue, forKey: dataSourceModeKey)
    }

    public static func loadDataSourceMode(defaults: UserDefaults = .standard) -> DataSourceMode {
        guard let raw = defaults.string(forKey: dataSourceModeKey),
              let mode = DataSourceMode(rawValue: raw) else {
            return .embeddedBaseline
        }
        return mode
    }

    public static func saveHapticsEnabled(_ enabled: Bool, defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: hapticsEnabledKey)
    }

    public static func loadHapticsEnabled(defaults: UserDefaults = .standard) -> Bool {
        if defaults.object(forKey: hapticsEnabledKey) != nil {
            return defaults.bool(forKey: hapticsEnabledKey)
        }
        return true
    }

    public static func saveFocusedSymbol(_ symbol: String, defaults: UserDefaults = .standard) {
        let clean = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard clean.isEmpty == false else { return }
        defaults.set(clean, forKey: focusedSymbolKey)
    }

    public static func loadFocusedSymbol(defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: focusedSymbolKey)
    }

    public static func saveKzgWatermarkEnabled(_ enabled: Bool, defaults: UserDefaults = .standard) {
        defaults.set(enabled, forKey: kzgWatermarkKey)
    }

    public static func loadKzgWatermarkEnabled(defaults: UserDefaults = .standard) -> Bool {
        if defaults.object(forKey: kzgWatermarkKey) != nil {
            return defaults.bool(forKey: kzgWatermarkKey)
        }
        return true
    }

    /// Resets all local UserDefaults preferences, custom desks, alert rules, and symbol notes.
    /// Does not modify Keychain credentials (use OptionKeychainStore explicitly to wipe secrets).
    public static func resetAllLocalPreferences(defaults: UserDefaults = .standard) {
        let keys = [
            desksKey,
            alertsKey,
            notesKey,
            themeModeKey,
            languageKey,
            dataSourceModeKey,
            hapticsEnabledKey,
            focusedSymbolKey,
            kzgWatermarkKey
        ]
        for key in keys {
            defaults.removeObject(forKey: key)
        }
    }

    // MARK: - Private Normalization Helpers

    private static func sanitizeDesk(_ desk: WatchlistDesk) -> WatchlistDesk? {
        let trimmedID = desk.id.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = String(desk.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxDeskNameLength))
        guard trimmedID.isEmpty == false, trimmedName.isEmpty == false else { return nil }
        let trimmedIcon = desk.iconName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeIcon = trimmedIcon.isEmpty ? "star.fill" : trimmedIcon

        var seen = Set<String>()
        var cleanSymbols: [String] = []
        cleanSymbols.reserveCapacity(min(desk.symbols.count, maxSymbolsPerDesk))
        for rawSym in desk.symbols {
            let sym = rawSym.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard sym.isEmpty == false, seen.insert(sym).inserted else { continue }
            cleanSymbols.append(sym)
            if cleanSymbols.count >= maxSymbolsPerDesk { break }
        }

        return WatchlistDesk(
            id: trimmedID,
            name: trimmedName,
            iconName: safeIcon,
            symbols: cleanSymbols,
            createdAt: desk.createdAt.timeIntervalSince1970.isFinite ? desk.createdAt : Date()
        )
    }

    private static func normalizeDesks(_ desks: [WatchlistDesk]) -> [WatchlistDesk] {
        var result: [WatchlistDesk] = []
        var indexByID: [String: Int] = [:]
        for desk in desks {
            guard let clean = sanitizeDesk(desk) else { continue }
            if let existingIdx = indexByID[clean.id] {
                result[existingIdx] = clean
            } else {
                indexByID[clean.id] = result.count
                result.append(clean)
            }
        }
        if result.count > maxDesks {
            result = Array(result.suffix(maxDesks))
        }
        return result
    }

    private static func sanitizeAlert(_ rule: OptionAlertRule) -> OptionAlertRule? {
        let trimmedID = rule.id.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSym = rule.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard trimmedID.isEmpty == false,
              trimmedSym.isEmpty == false,
              rule.threshold.isFinite else {
            return nil
        }
        return OptionAlertRule(
            id: trimmedID,
            symbol: trimmedSym,
            metric: rule.metric,
            comparator: rule.comparator,
            threshold: rule.threshold,
            isEnabled: rule.isEnabled,
            note: String(rule.note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)),
            createdAt: rule.createdAt.timeIntervalSince1970.isFinite ? rule.createdAt : Date()
        )
    }

    private static func normalizeAlerts(_ rules: [OptionAlertRule]) -> [OptionAlertRule] {
        var result: [OptionAlertRule] = []
        var indexByID: [String: Int] = [:]
        for rule in rules {
            guard let clean = sanitizeAlert(rule) else { continue }
            if let existingIdx = indexByID[clean.id] {
                result[existingIdx] = clean
            } else {
                indexByID[clean.id] = result.count
                result.append(clean)
            }
        }
        if result.count > maxAlerts {
            result = Array(result.suffix(maxAlerts))
        }
        return result
    }

    private static func normalizeNotes(_ notes: [SymbolNote]) -> [SymbolNote] {
        var result: [SymbolNote] = []
        var indexBySym: [String: Int] = [:]
        for note in notes {
            let sym = note.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            let text = String(note.text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNoteLength))
            guard sym.isEmpty == false, text.isEmpty == false else { continue }
            let clean = SymbolNote(
                symbol: sym,
                text: text,
                updatedAt: note.updatedAt.timeIntervalSince1970.isFinite ? note.updatedAt : Date()
            )
            if let existingIdx = indexBySym[sym] {
                result[existingIdx] = clean
            } else {
                indexBySym[sym] = result.count
                result.append(clean)
            }
        }
        if result.count > maxNotes {
            result = Array(result.sorted { $0.updatedAt > $1.updatedAt }.prefix(maxNotes))
        }
        return result
    }
}
