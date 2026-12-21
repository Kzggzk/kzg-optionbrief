import Foundation

// MARK: - Massive API Errors

public enum MassiveAPIError: Error, LocalizedError, Equatable, Sendable {
    case invalidConfiguration(String)
    case invalidSymbol(String)
    case missingAPIKey
    case invalidAPIKey
    case rateLimited(retryAfterSeconds: Int?)
    case networkOffline
    case httpError(statusCode: Int, message: String)
    case decodingFailed(String)
    case cancelled

    public var errorDescription: String? {
        localizedMessage(isChinese: false)
    }

    public func localizedMessage(isChinese: Bool) -> String {
        switch self {
        case .invalidConfiguration(let detail):
            return isChinese
                ? "数据源配置无效：\(detail)"
                : "Invalid data source configuration: \(detail)"
        case .invalidSymbol(let raw):
            return isChinese
                ? "标的代码格式无效：\(raw)"
                : "Invalid ticker symbol: \(raw)"
        case .missingAPIKey:
            return isChinese
                ? "尚未配置 Massive.com API Key，请在设置中保存至 iOS 钥匙串或切换至 KZG 云端中继 / 离线基线。"
                : "No Massive.com API key found in Keychain. Add your key in Settings, switch to KZG Proxy, or use the offline archive."
        case .invalidAPIKey:
            return isChinese
                ? "Massive.com API Key 无效或权限不足 (HTTP 401/403)，请检查钥匙串密钥。"
                : "Massive.com rejected the API key (HTTP 401/403). Please verify the key stored in Keychain."
        case .rateLimited(let retryAfter):
            if let seconds = retryAfter, seconds > 0 {
                return isChinese
                    ? "请求触发 Massive.com 频率限制 (HTTP 429)，请约 \(seconds) 秒后重试，当前已回退至内置基线。"
                    : "Massive.com rate limit reached (HTTP 429). Retry in ~\(seconds)s; showing baseline data."
            }
            return isChinese
                ? "请求触发 Massive.com 频率限制 (HTTP 429)，请稍后重试，当前已回退至内置基线。"
                : "Massive.com rate limit reached (HTTP 429). Please retry shortly; showing baseline data."
        case .networkOffline:
            return isChinese
                ? "网络不可达或请求超时，已快速切换至离线内置 576 交易日基线。"
                : "Network unreachable or timed out. Falling back to the embedded 576-session archive."
        case .httpError(let code, let message):
            return isChinese
                ? "上游接口异常 (HTTP \(code))：\(message)"
                : "Upstream service error (HTTP \(code)): \(message)"
        case .decodingFailed(let detail):
            return isChinese
                ? "行情数据解析失败：\(detail)"
                : "Unable to parse market payload: \(detail)"
        case .cancelled:
            return isChinese
                ? "同步请求已取消。"
                : "Sync request was cancelled."
        }
    }
}

// MARK: - Public Service Result Types

public struct StockAggBar: Codable, Hashable, Identifiable, Sendable {
    public var id: Int64 { timestampMs }
    public let timestampMs: Int64
    public let open: Double
    public let high: Double
    public let low: Double
    public let close: Double
    public let volume: Double
    public let vwap: Double
    public let transactions: Int

    public init(
        timestampMs: Int64,
        open: Double,
        high: Double,
        low: Double,
        close: Double,
        volume: Double,
        vwap: Double,
        transactions: Int
    ) {
        self.timestampMs = timestampMs
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
        self.vwap = vwap
        self.transactions = transactions
    }
}

public struct MassiveChainFetchResult: Hashable, Sendable {
    public let symbol: String
    public let contracts: [OptionContractChainItem]
    public let underlyingPrice: Double
    public let totalVolume: Int
    public let callVolume: Int
    public let putVolume: Int
    public let cpRatio: Double
    public let leapCPRatio: Double
    public let estimatedNotionalUSD: Double
    public let farDatedSharePct: Double
    public let topContract: String
    public let topContractDTE: String
    public let topContractSide: OptionContractSide
    public let topContractStrike: Double
    public let sourceMode: DataSourceMode
    public let upstreamHost: String
    public let fetchedAt: Date

    public init(
        symbol: String,
        contracts: [OptionContractChainItem],
        underlyingPrice: Double,
        totalVolume: Int,
        callVolume: Int,
        putVolume: Int,
        cpRatio: Double,
        leapCPRatio: Double,
        estimatedNotionalUSD: Double,
        farDatedSharePct: Double,
        topContract: String,
        topContractDTE: String,
        topContractSide: OptionContractSide,
        topContractStrike: Double,
        sourceMode: DataSourceMode,
        upstreamHost: String,
        fetchedAt: Date
    ) {
        self.symbol = symbol
        self.contracts = contracts
        self.underlyingPrice = underlyingPrice
        self.totalVolume = totalVolume
        self.callVolume = callVolume
        self.putVolume = putVolume
        self.cpRatio = cpRatio
        self.leapCPRatio = leapCPRatio
        self.estimatedNotionalUSD = estimatedNotionalUSD
        self.farDatedSharePct = farDatedSharePct
        self.topContract = topContract
        self.topContractDTE = topContractDTE
        self.topContractSide = topContractSide
        self.topContractStrike = topContractStrike
        self.sourceMode = sourceMode
        self.upstreamHost = upstreamHost
        self.fetchedAt = fetchedAt
    }
}

public struct LiveSnapshotRefreshResult: Sendable {
    public let snapshot: OptionUniverseSnapshot
    public let chains: [String: [OptionContractChainItem]]
    public let spots: [String: Double]
    public let marketStatus: MarketClockStatus
    public let updatedSymbols: [String]
    public let isLiveOverlay: Bool
    public let upstreamHost: String
    public let statusMessageEN: String
    public let statusMessageZH: String
    public let fetchedAt: Date

    public init(
        snapshot: OptionUniverseSnapshot,
        chains: [String: [OptionContractChainItem]],
        spots: [String: Double],
        marketStatus: MarketClockStatus,
        updatedSymbols: [String],
        isLiveOverlay: Bool,
        upstreamHost: String,
        statusMessageEN: String,
        statusMessageZH: String,
        fetchedAt: Date
    ) {
        self.snapshot = snapshot
        self.chains = chains
        self.spots = spots
        self.marketStatus = marketStatus
        self.updatedSymbols = updatedSymbols
        self.isLiveOverlay = isLiveOverlay
        self.upstreamHost = upstreamHost
        self.statusMessageEN = statusMessageEN
        self.statusMessageZH = statusMessageZH
        self.fetchedAt = fetchedAt
    }
}

public struct ConnectionTestResult: Hashable, Sendable {
    public let isSuccess: Bool
    public let mode: DataSourceMode
    public let upstreamHost: String
    public let latencyMs: Int
    public let marketStatus: MarketClockStatus?
    public let messageEN: String
    public let messageZH: String

    public init(
        isSuccess: Bool,
        mode: DataSourceMode,
        upstreamHost: String,
        latencyMs: Int,
        marketStatus: MarketClockStatus?,
        messageEN: String,
        messageZH: String
    ) {
        self.isSuccess = isSuccess
        self.mode = mode
        self.upstreamHost = upstreamHost
        self.latencyMs = latencyMs
        self.marketStatus = marketStatus
        self.messageEN = messageEN
        self.messageZH = messageZH
    }
}

// MARK: - MassiveAPIService Actor

public actor MassiveAPIService {
    public static let shared = MassiveAPIService()

    public static let primaryBaseURL: String = "https://api.massive.com"
    public static let fallbackBaseURL: String = "https://api.polygon.io"
    public static let defaultOverlaySymbols: [String] = [
        "SPY", "QQQ", "IWM", "NVDA", "TSLA", "AAPL",
        "MU", "AMD", "AMZN", "MSFT", "XLE", "RIOT"
    ]

    private let session: URLSession
    private let keychainService: String
    private var inflightRefreshTask: Task<LiveSnapshotRefreshResult, Error>?
    private var inflightChainTasks: [String: Task<MassiveChainFetchResult, Error>] = [:]
    private var stockSpotCache: [String: (price: Double, expiresAt: Date)] = [:]

    public init(
        session: URLSession? = nil,
        keychainService: String = OptionKeychainStore.defaultService
    ) {
        if let provided = session {
            self.session = provided
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 15.0
            config.timeoutIntervalForResource = 25.0
            config.waitsForConnectivity = false
            config.requestCachePolicy = .reloadIgnoringLocalCacheData
            config.urlCache = nil
            config.httpMaximumConnectionsPerHost = 6
            self.session = URLSession(configuration: config)
        }
        self.keychainService = keychainService
    }

    // MARK: - Task Lifecycle

    public func cancelAllInFlight() {
        inflightRefreshTask?.cancel()
        inflightRefreshTask = nil
        for (_, task) in inflightChainTasks {
            task.cancel()
        }
        inflightChainTasks.removeAll()
    }

    public func cancelInFlightRefresh() {
        inflightRefreshTask?.cancel()
        inflightRefreshTask = nil
    }

    // MARK: - Strict Ticker Sanitizer (Matches Proxy Anti-SSRF Guard)

    public static func sanitizedSymbol(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard trimmed.isEmpty == false, trimmed.count <= 10 else { return nil }
        guard trimmed.contains("..") == false else { return nil }
        for scalar in trimmed.unicodeScalars {
            let v = scalar.value
            let isUpper = (v >= 65 && v <= 90)
            let isDigit = (v >= 48 && v <= 57)
            let isPunct = (v == 46 || v == 45) // '.' or '-'
            if isUpper == false && isDigit == false && isPunct == false {
                return nil
            }
        }
        return trimmed
    }

    // MARK: - Public Endpoints

    public func fetchMarketStatus(
        mode: DataSourceMode? = nil,
        apiKeyOverride: String? = nil,
        proxyURLOverride: String? = nil
    ) async throws -> MarketClockStatus {
        let resolvedMode = mode ?? OptionUserStore.loadDataSourceMode()
        switch resolvedMode {
        case .embeddedBaseline:
            return MarketClockStatus.offline

        case .kzgProxy:
            let base = try resolveProxyBaseURL(override: proxyURLOverride)
            guard let url = URL(string: "\(base)/v1/market-status") else {
                throw MassiveAPIError.invalidConfiguration("Malformed proxy market-status URL.")
            }
            let data = try await performGET(url: url, bearerToken: nil)
            return try Self.parseMarketStatusResponse(data: data)

        case .massiveDirect:
            let apiKey = try resolveAPIKey(override: apiKeyOverride)
            let (data, _) = try await performDirectGETWithFallback(
                path: "/v1/marketstatus/now",
                queryItems: [],
                apiKey: apiKey
            )
            return try Self.parseMarketStatusResponse(data: data)
        }
    }

    public func fetchOptionChain(
        symbol: String,
        limit: Int = 250,
        mode: DataSourceMode? = nil,
        apiKeyOverride: String? = nil,
        proxyURLOverride: String? = nil
    ) async throws -> MassiveChainFetchResult {
        guard let cleanSymbol = Self.sanitizedSymbol(symbol) else {
            throw MassiveAPIError.invalidSymbol(symbol)
        }
        let resolvedMode = mode ?? OptionUserStore.loadDataSourceMode()
        let clampedLimit = min(max(limit, 10), 250)

        inflightChainTasks[cleanSymbol]?.cancel()

        let task = Task<MassiveChainFetchResult, Error> {
            try await self.executeFetchOptionChain(
                symbol: cleanSymbol,
                limit: clampedLimit,
                mode: resolvedMode,
                apiKeyOverride: apiKeyOverride,
                proxyURLOverride: proxyURLOverride
            )
        }
        inflightChainTasks[cleanSymbol] = task
        defer {
            inflightChainTasks.removeValue(forKey: cleanSymbol)
        }
        return try await task.value
    }

    public func fetchStockAggs(
        symbol: String,
        fromISO: String? = nil,
        toISO: String? = nil,
        timespan: String = "day",
        limit: Int = 90,
        mode: DataSourceMode? = nil,
        apiKeyOverride: String? = nil,
        proxyURLOverride: String? = nil
    ) async throws -> [StockAggBar] {
        guard let cleanSymbol = Self.sanitizedSymbol(symbol) else {
            throw MassiveAPIError.invalidSymbol(symbol)
        }
        let resolvedMode = mode ?? OptionUserStore.loadDataSourceMode()
        let clampedLimit = min(max(limit, 5), 500)
        let allowedTimespans: Set<String> = ["minute", "hour", "day", "week", "month"]
        let safeTimespan = allowedTimespans.contains(timespan.lowercased()) ? timespan.lowercased() : "day"

        let now = Date()
        let defaultTo = Self.formatISODate(now)
        let defaultFrom = Self.formatISODate(now.addingTimeInterval(-90.0 * 86_400.0))
        let startISO = (fromISO?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? (fromISO ?? defaultFrom)
            : defaultFrom
        let endISO = (toISO?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? (toISO ?? defaultTo)
            : defaultTo

        switch resolvedMode {
        case .embeddedBaseline:
            return Self.synthesizedBaselineAggBars(symbol: cleanSymbol, count: min(clampedLimit, 60))

        case .kzgProxy:
            let base = try resolveProxyBaseURL(override: proxyURLOverride)
            guard var components = URLComponents(string: "\(base)/v1/stocks/aggs/\(cleanSymbol)") else {
                throw MassiveAPIError.invalidConfiguration("Malformed proxy stock aggs URL.")
            }
            components.queryItems = [
                URLQueryItem(name: "from", value: startISO),
                URLQueryItem(name: "to", value: endISO),
                URLQueryItem(name: "timespan", value: safeTimespan),
                URLQueryItem(name: "limit", value: "\(clampedLimit)")
            ]
            guard let url = components.url else {
                throw MassiveAPIError.invalidConfiguration("Could not construct proxy stock aggs URL.")
            }
            let data = try await performGET(url: url, bearerToken: nil)
            return try Self.parseStockAggsResponse(data: data)

        case .massiveDirect:
            let apiKey = try resolveAPIKey(override: apiKeyOverride)
            let path = "/v2/aggs/ticker/\(cleanSymbol)/range/1/\(safeTimespan)/\(startISO)/\(endISO)"
            let queryItems = [
                URLQueryItem(name: "adjusted", value: "true"),
                URLQueryItem(name: "sort", value: "asc"),
                URLQueryItem(name: "limit", value: "\(clampedLimit)")
            ]
            let (data, _) = try await performDirectGETWithFallback(
                path: path,
                queryItems: queryItems,
                apiKey: apiKey
            )
            return try Self.parseStockAggsResponse(data: data)
        }
    }

    public func testConnection(
        mode: DataSourceMode,
        apiKeyOverride: String? = nil,
        proxyURLOverride: String? = nil
    ) async -> ConnectionTestResult {
        let startTime = Date()
        switch mode {
        case .embeddedBaseline:
            return ConnectionTestResult(
                isSuccess: true,
                mode: .embeddedBaseline,
                upstreamHost: "embedded-baseline",
                latencyMs: 0,
                marketStatus: .offline,
                messageEN: "Embedded 576-session historical archive is active offline.",
                messageZH: "已启用离线内置 576 交易日历史归档，零网络依赖。"
            )

        case .kzgProxy:
            do {
                let base = try resolveProxyBaseURL(override: proxyURLOverride)
                let host = URL(string: base)?.host ?? base
                guard let healthURL = URL(string: "\(base)/health") else {
                    throw MassiveAPIError.invalidConfiguration("Invalid proxy URL.")
                }
                let healthData = try await performGET(url: healthURL, bearerToken: nil)
                let health = try JSONDecoder().decode(ProxyHealthDTO.self, from: healthData)
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))

                if health.upstreamConfigured == false {
                    return ConnectionTestResult(
                        isSuccess: false,
                        mode: .kzgProxy,
                        upstreamHost: host,
                        latencyMs: elapsed,
                        marketStatus: nil,
                        messageEN: "Proxy reachable (\(elapsed)ms), but server MASSIVE_API_KEY is not configured.",
                        messageZH: "代理已连通 (\(elapsed)ms)，但服务端尚未配置 MASSIVE_API_KEY。"
                    )
                }

                let status = try await fetchMarketStatus(mode: .kzgProxy, proxyURLOverride: base)
                let finalElapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: true,
                    mode: .kzgProxy,
                    upstreamHost: host,
                    latencyMs: finalElapsed,
                    marketStatus: status,
                    messageEN: "KZG Proxy connected (\(finalElapsed)ms) · Market: \(status.market.uppercased())",
                    messageZH: "KZG 云端中继连接成功 (\(finalElapsed)ms) · 市场状态：\(status.market.uppercased())"
                )
            } catch let apiError as MassiveAPIError {
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: false,
                    mode: .kzgProxy,
                    upstreamHost: proxyURLOverride ?? "",
                    latencyMs: elapsed,
                    marketStatus: nil,
                    messageEN: apiError.localizedMessage(isChinese: false),
                    messageZH: apiError.localizedMessage(isChinese: true)
                )
            } catch {
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: false,
                    mode: .kzgProxy,
                    upstreamHost: proxyURLOverride ?? "",
                    latencyMs: elapsed,
                    marketStatus: nil,
                    messageEN: "Proxy connection failed: \(error.localizedDescription)",
                    messageZH: "代理连接失败：\(error.localizedDescription)"
                )
            }

        case .massiveDirect:
            do {
                let apiKey = try resolveAPIKey(override: apiKeyOverride)
                let (data, host) = try await performDirectGETWithFallback(
                    path: "/v1/marketstatus/now",
                    queryItems: [],
                    apiKey: apiKey
                )
                let status = try Self.parseMarketStatusResponse(data: data)
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: true,
                    mode: .massiveDirect,
                    upstreamHost: host,
                    latencyMs: elapsed,
                    marketStatus: status,
                    messageEN: "Connected to \(host) (\(elapsed)ms) · Market: \(status.market.uppercased())",
                    messageZH: "已直连 \(host) (\(elapsed)ms) · 市场状态：\(status.market.uppercased())"
                )
            } catch let apiError as MassiveAPIError {
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: false,
                    mode: .massiveDirect,
                    upstreamHost: "api.massive.com",
                    latencyMs: elapsed,
                    marketStatus: nil,
                    messageEN: apiError.localizedMessage(isChinese: false),
                    messageZH: apiError.localizedMessage(isChinese: true)
                )
            } catch {
                let elapsed = max(1, OptionAnalyticsEngine.safeInt(Date().timeIntervalSince(startTime) * 1000.0))
                return ConnectionTestResult(
                    isSuccess: false,
                    mode: .massiveDirect,
                    upstreamHost: "api.massive.com",
                    latencyMs: elapsed,
                    marketStatus: nil,
                    messageEN: "Direct connection failed: \(error.localizedDescription)",
                    messageZH: "直连失败：\(error.localizedDescription)"
                )
            }
        }
    }

    /// Overlays live Massive.com option chain metrics (volume, notional, C/P ratio, LEAP ratio,
    /// top contract, live chain & Greeks) onto the 576-session universe while preserving full historical series.
    public func refreshLiveSnapshot(
        base: OptionUniverseSnapshot,
        symbols: [String]? = nil,
        mode: DataSourceMode? = nil,
        apiKeyOverride: String? = nil,
        proxyURLOverride: String? = nil
    ) async throws -> LiveSnapshotRefreshResult {
        inflightRefreshTask?.cancel()

        let resolvedMode = mode ?? OptionUserStore.loadDataSourceMode()
        let requestedSymbols = Self.normalizedSymbolList(symbols ?? Self.defaultOverlaySymbols, maxCount: 16)

        let task = Task<LiveSnapshotRefreshResult, Error> {
            try await self.executeRefreshLiveSnapshot(
                base: base,
                symbols: requestedSymbols,
                mode: resolvedMode,
                apiKeyOverride: apiKeyOverride,
                proxyURLOverride: proxyURLOverride
            )
        }
        inflightRefreshTask = task
        defer {
            inflightRefreshTask = nil
        }
        return try await task.value
    }

    // MARK: - Internal Execution Paths

    private func executeFetchOptionChain(
        symbol: String,
        limit: Int,
        mode: DataSourceMode,
        apiKeyOverride: String?,
        proxyURLOverride: String?
    ) async throws -> MassiveChainFetchResult {
        switch mode {
        case .embeddedBaseline:
            let contracts = EmbeddedOptionBaseline.sampleOptionChain(for: symbol)
            return Self.buildChainResult(
                symbol: symbol,
                contracts: contracts,
                underlyingPriceOverride: EmbeddedOptionBaseline.referenceSpotPrice(for: symbol),
                sourceMode: .embeddedBaseline,
                upstreamHost: "embedded-baseline",
                now: Date()
            )

        case .kzgProxy:
            let base = try resolveProxyBaseURL(override: proxyURLOverride)
            guard var components = URLComponents(string: "\(base)/v1/options/chain/\(symbol)") else {
                throw MassiveAPIError.invalidConfiguration("Malformed proxy chain URL.")
            }
            components.queryItems = [URLQueryItem(name: "limit", value: "\(limit)")]
            guard let url = components.url else {
                throw MassiveAPIError.invalidConfiguration("Could not construct proxy chain URL.")
            }
            let data = try await performGET(url: url, bearerToken: nil)
            let host = URL(string: base)?.host ?? "kzg-proxy"
            return try Self.parseProxyOptionChainResponse(
                symbol: symbol,
                data: data,
                upstreamHost: host,
                now: Date()
            )

        case .massiveDirect:
            let apiKey = try resolveAPIKey(override: apiKeyOverride)
            let (data, host) = try await performDirectGETWithFallback(
                path: "/v3/snapshot/options/\(symbol)",
                queryItems: [URLQueryItem(name: "limit", value: "\(limit)")],
                apiKey: apiKey
            )
            let envelope = try Self.decodeMassiveChainEnvelope(data: data)
            let spotOverride: Double?
            if Self.massiveEnvelopeHasPositiveSpot(envelope) {
                spotOverride = nil
            } else {
                spotOverride = await fetchDirectStockSnapshotSpot(symbol: symbol, apiKey: apiKey)
            }
            return Self.buildMassiveOptionChainResult(
                symbol: symbol,
                envelope: envelope,
                sourceMode: .massiveDirect,
                upstreamHost: host,
                spotOverride: spotOverride,
                now: Date()
            )
        }
    }

    private func fetchDirectStockSnapshotSpot(symbol: String, apiKey: String) async -> Double? {
        guard Task.isCancelled == false else { return nil }
        let now = Date()
        if let cached = stockSpotCache[symbol],
           cached.expiresAt > now,
           cached.price.isFinite,
           cached.price > 0.0 {
            return cached.price
        }
        guard let (data, _) = try? await performDirectGETWithFallback(
            path: "/v2/snapshot/locale/us/markets/stocks/tickers/\(symbol)",
            queryItems: [],
            apiKey: apiKey
        ) else {
            return nil
        }
        guard let spot = Self.parseStockSnapshotSpotResponse(data: data),
              spot.isFinite,
              spot > 0.0 else {
            return nil
        }
        stockSpotCache[symbol] = (price: spot, expiresAt: Date().addingTimeInterval(30.0))
        return spot
    }

    private func executeRefreshLiveSnapshot(
        base: OptionUniverseSnapshot,
        symbols: [String],
        mode: DataSourceMode,
        apiKeyOverride: String?,
        proxyURLOverride: String?
    ) async throws -> LiveSnapshotRefreshResult {
        let now = Date()
        let cleanBase = OptionSnapshotCache.sanitize(base)

        switch mode {
        case .embeddedBaseline:
            return LiveSnapshotRefreshResult(
                snapshot: cleanBase,
                chains: [:],
                spots: [:],
                marketStatus: .offline,
                updatedSymbols: [],
                isLiveOverlay: false,
                upstreamHost: "embedded-baseline",
                statusMessageEN: "Verified 576-session embedded archive loaded.",
                statusMessageZH: "已载入经校验的 576 交易日内置基线归档。",
                fetchedAt: now
            )

        case .kzgProxy:
            let proxyBase = try resolveProxyBaseURL(override: proxyURLOverride)
            let proxyHost = URL(string: proxyBase)?.host ?? "kzg-proxy"

            let marketStatus = (try? await fetchMarketStatus(
                mode: .kzgProxy,
                proxyURLOverride: proxyBase
            )) ?? .offline

            guard var summaryComps = URLComponents(string: "\(proxyBase)/v1/options/session-summary") else {
                throw MassiveAPIError.invalidConfiguration("Invalid proxy session-summary URL.")
            }
            summaryComps.queryItems = [URLQueryItem(name: "symbols", value: symbols.joined(separator: ","))]
            guard let summaryURL = summaryComps.url else {
                throw MassiveAPIError.invalidConfiguration("Could not construct session-summary URL.")
            }
            let summaryData = try await performGET(url: summaryURL, bearerToken: nil)
            let summaryResponse = try JSONDecoder().decode(ProxySessionSummaryDTO.self, from: summaryData)

            // Fetch full live chains for top 4 focus symbols so Option Chain sheet is warm immediately.
            let chainTargets = Array(symbols.prefix(4))
            var chainsMap: [String: [OptionContractChainItem]] = [:]
            var spotsMap: [String: Double] = [:]
            var chainResultsBySymbol: [String: MassiveChainFetchResult] = [:]

            for sym in chainTargets {
                try Task.checkCancellation()
                if let chainResult = try? await executeFetchOptionChain(
                    symbol: sym,
                    limit: 250,
                    mode: .kzgProxy,
                    apiKeyOverride: nil,
                    proxyURLOverride: proxyBase
                ) {
                    chainsMap[sym] = chainResult.contracts
                    if chainResult.underlyingPrice.isFinite, chainResult.underlyingPrice > 0.0 {
                        spotsMap[sym] = chainResult.underlyingPrice
                    }
                    chainResultsBySymbol[sym] = chainResult
                }
            }

            var metricsBySymbol: [String: LiveSymbolOverlayMetric] = [:]
            for item in summaryResponse.symbols ?? [] {
                guard let rawSym = item.symbol,
                      let cleanSym = Self.sanitizedSymbol(rawSym) else { continue }
                if let p = item.underlyingPrice, p.isFinite, p > 0.0 {
                    spotsMap[cleanSym] = p
                }
                let sideRaw = (item.topContractSide ?? "call").lowercased()
                let side: OptionContractSide = (sideRaw == "put" || sideRaw == "p") ? .put : .call
                metricsBySymbol[cleanSym] = LiveSymbolOverlayMetric(
                    symbol: cleanSym,
                    totalVolume: max(0, item.totalVolume ?? 0),
                    cpRatio: OptionAnalyticsEngine.clamped(item.cpRatio ?? 1.0, min: 0.05, max: 99.9, fallback: 1.0),
                    leapCPRatio: OptionAnalyticsEngine.clamped(item.leapCPRatio ?? 1.0, min: 0.05, max: 99.9, fallback: 1.0),
                    estimatedNotionalUSD: max(0.0, OptionAnalyticsEngine.finite(item.estimatedNotionalUSD ?? 0.0)),
                    farDatedSharePct: OptionAnalyticsEngine.clamped(item.farDatedSharePct ?? 0.0, min: 0.0, max: 100.0),
                    topContract: item.topContract ?? "",
                    topContractDTE: item.topContractDTE ?? "0DTE",
                    topContractSide: side,
                    topContractStrike: max(0.0, OptionAnalyticsEngine.finite(item.topContractStrike ?? 0.0))
                )
            }
            for (sym, chain) in chainResultsBySymbol where metricsBySymbol[sym] == nil {
                metricsBySymbol[sym] = LiveSymbolOverlayMetric(from: chain)
            }

            let overlaid = Self.overlayLiveMetrics(
                onto: cleanBase,
                metricsBySymbol: metricsBySymbol,
                mode: .kzgProxy,
                now: now
            )
            let updatedSymbols = metricsBySymbol.keys.sorted()
            return LiveSnapshotRefreshResult(
                snapshot: overlaid,
                chains: chainsMap,
                spots: spotsMap,
                marketStatus: marketStatus,
                updatedSymbols: updatedSymbols,
                isLiveOverlay: updatedSymbols.isEmpty == false,
                upstreamHost: proxyHost,
                statusMessageEN: "Synced \(updatedSymbols.count) live option chains via KZG Proxy (\(proxyHost)).",
                statusMessageZH: "已通过 KZG 云端中继同步 \(updatedSymbols.count) 个标的实时期权快照。",
                fetchedAt: now
            )

        case .massiveDirect:
            let apiKey = try resolveAPIKey(override: apiKeyOverride)
            let marketStatus = try await fetchMarketStatus(
                mode: .massiveDirect,
                apiKeyOverride: apiKey
            )

            var metricsBySymbol: [String: LiveSymbolOverlayMetric] = [:]
            var chainsMap: [String: [OptionContractChainItem]] = [:]
            var spotsMap: [String: Double] = [:]
            var observedHost = "api.massive.com"
            var fatalError: MassiveAPIError?

            // Bounded concurrency (batch size 4) to respect Massive rate limits cleanly.
            let batchSize = 4
            var offset = 0
            while offset < symbols.count {
                try Task.checkCancellation()
                let end = min(offset + batchSize, symbols.count)
                let batch = Array(symbols[offset..<end])
                offset = end

                let batchResults: [(String, Result<MassiveChainFetchResult, Error>)] = await withTaskGroup(
                    of: (String, Result<MassiveChainFetchResult, Error>).self
                ) { group in
                    for sym in batch {
                        group.addTask {
                            do {
                                let res = try await self.executeFetchOptionChain(
                                    symbol: sym,
                                    limit: 250,
                                    mode: .massiveDirect,
                                    apiKeyOverride: apiKey,
                                    proxyURLOverride: nil
                                )
                                return (sym, .success(res))
                            } catch {
                                return (sym, .failure(error))
                            }
                        }
                    }
                    var collected: [(String, Result<MassiveChainFetchResult, Error>)] = []
                    for await pair in group {
                        collected.append(pair)
                    }
                    return collected
                }

                for (sym, outcome) in batchResults {
                    switch outcome {
                    case .success(let chain):
                        observedHost = chain.upstreamHost
                        chainsMap[sym] = chain.contracts
                        if chain.underlyingPrice.isFinite, chain.underlyingPrice > 0.0 {
                            spotsMap[sym] = chain.underlyingPrice
                        }
                        metricsBySymbol[sym] = LiveSymbolOverlayMetric(from: chain)
                    case .failure(let err):
                        if let apiErr = err as? MassiveAPIError {
                            switch apiErr {
                            case .invalidAPIKey, .rateLimited:
                                fatalError = apiErr
                            default:
                                break
                            }
                        }
                    }
                }

                if let fatalError {
                    if metricsBySymbol.isEmpty {
                        throw fatalError
                    }
                    break
                }
            }

            if metricsBySymbol.isEmpty {
                throw fatalError ?? MassiveAPIError.networkOffline
            }

            let overlaid = Self.overlayLiveMetrics(
                onto: cleanBase,
                metricsBySymbol: metricsBySymbol,
                mode: .massiveDirect,
                now: now
            )
            let updatedSymbols = metricsBySymbol.keys.sorted()
            return LiveSnapshotRefreshResult(
                snapshot: overlaid,
                chains: chainsMap,
                spots: spotsMap,
                marketStatus: marketStatus,
                updatedSymbols: updatedSymbols,
                isLiveOverlay: true,
                upstreamHost: observedHost,
                statusMessageEN: "Synced \(updatedSymbols.count) live option chains from \(observedHost).",
                statusMessageZH: "已从 \(observedHost) 直连同步 \(updatedSymbols.count) 个标的实时期权链。",
                fetchedAt: now
            )
        }
    }

    // MARK: - HTTP Transport & Dual-Origin Failover

    private func resolveAPIKey(override: String?) throws -> String {
        let candidate = (override ?? OptionKeychainStore.loadMassiveAPIKey(service: keychainService) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard candidate.isEmpty == false else {
            throw MassiveAPIError.missingAPIKey
        }
        return candidate
    }

    private func resolveProxyBaseURL(override: String?) throws -> String {
        let raw = (override ?? OptionKeychainStore.loadProxyURL(service: keychainService) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.isEmpty == false else {
            throw MassiveAPIError.invalidConfiguration("KZG Proxy URL is not configured.")
        }
        let cleaned = raw.hasSuffix("/") ? String(raw.dropLast()) : raw
        let lowered = cleaned.lowercased()
        guard (lowered.hasPrefix("https://") || lowered.hasPrefix("http://")),
              URL(string: cleaned)?.host != nil else {
            throw MassiveAPIError.invalidConfiguration("Proxy URL must start with https:// or http://.")
        }
        return cleaned
    }

    private func performDirectGETWithFallback(
        path: String,
        queryItems: [URLQueryItem],
        apiKey: String
    ) async throws -> (Data, String) {
        let bases = [Self.primaryBaseURL, Self.fallbackBaseURL]
        var lastError: MassiveAPIError = .networkOffline

        for (index, base) in bases.enumerated() {
            try Task.checkCancellation()
            guard var components = URLComponents(string: "\(base)\(path)") else {
                lastError = .invalidConfiguration("Invalid Massive URL path.")
                continue
            }
            if queryItems.isEmpty == false {
                components.queryItems = queryItems
            }
            guard let url = components.url else {
                lastError = .invalidConfiguration("Malformed Massive request URL.")
                continue
            }
            let host = components.host ?? base

            do {
                let data = try await performGET(url: url, bearerToken: apiKey)
                return (data, host)
            } catch let apiError as MassiveAPIError {
                lastError = apiError
                switch apiError {
                case .cancelled:
                    throw apiError
                case .rateLimited:
                    // Do not amplify 429 against fallback host
                    throw apiError
                case .invalidAPIKey:
                    // Allow one fallback check in case user has a legacy polygon-scoped key
                    if index + 1 < bases.count {
                        continue
                    }
                    throw apiError
                case .networkOffline, .httpError, .decodingFailed, .invalidConfiguration, .invalidSymbol, .missingAPIKey:
                    if index + 1 < bases.count {
                        continue
                    }
                    throw apiError
                }
            }
        }

        throw lastError
    }

    private func performGET(
        url: URL,
        bearerToken: String?
    ) async throws -> Data {
        try Task.checkCancellation()
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15.0
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("OptionBrief-iOS/1.10", forHTTPHeaderField: "User-Agent")
        if let token = bearerToken, token.isEmpty == false {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            switch urlError.code {
            case .cancelled:
                throw MassiveAPIError.cancelled
            case .notConnectedToInternet,
                 .networkConnectionLost,
                 .cannotFindHost,
                 .cannotConnectToHost,
                 .dnsLookupFailed,
                 .timedOut,
                 .dataNotAllowed,
                 .internationalRoamingOff:
                throw MassiveAPIError.networkOffline
            default:
                throw MassiveAPIError.httpError(statusCode: 0, message: urlError.localizedDescription)
            }
        } catch is CancellationError {
            throw MassiveAPIError.cancelled
        } catch {
            throw MassiveAPIError.networkOffline
        }

        guard let http = response as? HTTPURLResponse else {
            throw MassiveAPIError.decodingFailed("Non-HTTP response received.")
        }

        switch http.statusCode {
        case 200...299:
            return data
        case 401, 403:
            throw MassiveAPIError.invalidAPIKey
        case 429:
            let retryHeader = http.value(forHTTPHeaderField: "Retry-After")
            let retrySec = retryHeader.flatMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
            throw MassiveAPIError.rateLimited(retryAfterSeconds: retrySec)
        default:
            let serverMsg = Self.extractErrorMessage(from: data) ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
            throw MassiveAPIError.httpError(statusCode: http.statusCode, message: serverMsg)
        }
    }

    // MARK: - Public Pure Response Parsers (Testable Offline)

    public static func parseMarketStatusResponse(data: Data) throws -> MarketClockStatus {
        let dto: MarketStatusDTO
        do {
            dto = try JSONDecoder().decode(MarketStatusDTO.self, from: data)
        } catch {
            throw MassiveAPIError.decodingFailed("Market status payload decode error.")
        }
        let rawMarket = (dto.market ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let isOvernight = dto.overnight ?? false
        let resolvedMarket: String
        if isOvernight {
            let lowered = rawMarket.lowercased()
            if rawMarket.isEmpty || lowered == "unknown" || lowered == "closed" {
                resolvedMarket = "overnight"
            } else if lowered == "extended-hours" {
                resolvedMarket = "extended-hours (overnight)"
            } else {
                resolvedMarket = rawMarket
            }
        } else {
            resolvedMarket = rawMarket.isEmpty ? "unknown" : rawMarket
        }
        let serverTime = (dto.serverTime ?? formatISOTimestamp(Date())).trimmingCharacters(in: .whitespacesAndNewlines)
        return MarketClockStatus(
            market: resolvedMarket,
            serverTimeISO: serverTime,
            afterHours: (dto.afterHours ?? false) || isOvernight,
            earlyHours: dto.earlyHours ?? false,
            isLiveConnected: true
        )
    }

    public static func parseStockSnapshotSpotResponse(data: Data) -> Double? {
        guard let dto = try? JSONDecoder().decode(MassiveStockSnapshotEnvelopeDTO.self, from: data),
              let ticker = dto.ticker else {
            return nil
        }
        return firstPositiveFinite(
            ticker.lastTrade?.p,
            ticker.min?.c,
            ticker.day?.c,
            ticker.prevDay?.c
        )
    }

    public static func parseMassiveOptionChainResponse(
        symbol: String,
        data: Data,
        sourceMode: DataSourceMode = .massiveDirect,
        upstreamHost: String = "api.massive.com",
        spotOverride: Double? = nil,
        now: Date = Date()
    ) throws -> MassiveChainFetchResult {
        let dto = try decodeMassiveChainEnvelope(data: data)
        return buildMassiveOptionChainResult(
            symbol: symbol,
            envelope: dto,
            sourceMode: sourceMode,
            upstreamHost: upstreamHost,
            spotOverride: spotOverride,
            now: now
        )
    }

    private static func decodeMassiveChainEnvelope(data: Data) throws -> MassiveChainEnvelopeDTO {
        do {
            return try JSONDecoder().decode(MassiveChainEnvelopeDTO.self, from: data)
        } catch {
            throw MassiveAPIError.decodingFailed("Massive v3 option chain decode error.")
        }
    }

    private static func massiveEnvelopeHasPositiveSpot(_ envelope: MassiveChainEnvelopeDTO) -> Bool {
        for item in envelope.results ?? [] {
            if let p = item.underlyingAsset?.price, p.isFinite, p > 0.0 {
                return true
            }
        }
        return false
    }

    private static func firstPositiveFinite(_ candidates: Double?...) -> Double? {
        for raw in candidates {
            if let value = raw, value.isFinite, value > 0.0 {
                return value
            }
        }
        return nil
    }

    private static func resolveGreeksWithBlackScholesFallback(
        rawDelta: Double?,
        rawGamma: Double?,
        rawTheta: Double?,
        rawVega: Double?,
        fallbackBS: BlackScholesResult
    ) -> (delta: Double, gamma: Double, theta: Double, vega: Double) {
        let candidates = [rawDelta, rawGamma, rawTheta, rawVega]
        let hasLiveGreeks = candidates.contains { value in
            guard let v = value, v.isFinite else { return false }
            return abs(v) > 1e-9
        }
        guard hasLiveGreeks else {
            return (
                delta: OptionAnalyticsEngine.clamped(fallbackBS.delta, min: -1.0, max: 1.0, fallback: 0.0),
                gamma: max(0.0, OptionAnalyticsEngine.finite(fallbackBS.gamma)),
                theta: OptionAnalyticsEngine.finite(fallbackBS.thetaDaily),
                vega: max(0.0, OptionAnalyticsEngine.finite(fallbackBS.vegaPer1PctIV))
            )
        }
        let delta: Double
        if let d = rawDelta, d.isFinite {
            delta = OptionAnalyticsEngine.clamped(d, min: -1.0, max: 1.0, fallback: fallbackBS.delta)
        } else {
            delta = OptionAnalyticsEngine.clamped(fallbackBS.delta, min: -1.0, max: 1.0, fallback: 0.0)
        }
        let gamma: Double
        if let g = rawGamma, g.isFinite {
            gamma = max(0.0, g)
        } else {
            gamma = max(0.0, OptionAnalyticsEngine.finite(fallbackBS.gamma))
        }
        let theta: Double
        if let t = rawTheta, t.isFinite {
            theta = t
        } else {
            theta = OptionAnalyticsEngine.finite(fallbackBS.thetaDaily)
        }
        let vega: Double
        if let v = rawVega, v.isFinite {
            vega = max(0.0, v)
        } else {
            vega = max(0.0, OptionAnalyticsEngine.finite(fallbackBS.vegaPer1PctIV))
        }
        return (delta: delta, gamma: gamma, theta: theta, vega: vega)
    }

    private static func buildMassiveOptionChainResult(
        symbol: String,
        envelope dto: MassiveChainEnvelopeDTO,
        sourceMode: DataSourceMode,
        upstreamHost: String,
        spotOverride: Double?,
        now: Date
    ) -> MassiveChainFetchResult {
        let cleanSym = sanitizedSymbol(symbol) ?? symbol.uppercased()
        let rawResults = dto.results ?? []
        var contracts: [OptionContractChainItem] = []
        contracts.reserveCapacity(rawResults.count)

        var detectedSpot: Double? = nil
        for item in rawResults {
            if let p = item.underlyingAsset?.price, p.isFinite, p > 0.0 {
                detectedSpot = p
                break
            }
        }
        let referenceSpot = firstPositiveFinite(
            EmbeddedOptionBaseline.referenceSpotPrice(for: cleanSym),
            100.0
        ) ?? 100.0
        let chainSpot = firstPositiveFinite(detectedSpot, spotOverride, referenceSpot) ?? 100.0

        for item in rawResults {
            let ticker = (item.details?.ticker ?? item.ticker ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let expISO = (item.details?.expirationDate ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let strike = OptionAnalyticsEngine.finite(item.details?.strikePrice ?? 0.0)
            guard ticker.isEmpty == false, strike > 0.0 else { continue }

            let typeRaw = (item.details?.contractType ?? "").lowercased()
            let isCall: Bool
            if typeRaw == "put" {
                isCall = false
            } else if typeRaw == "call" {
                isCall = true
            } else {
                isCall = ticker.contains("P0") == false
            }

            let contractSpot: Double
            if let p = item.underlyingAsset?.price, p.isFinite, p > 0.0 {
                contractSpot = p
            } else {
                contractSpot = chainSpot
            }

            let bid = max(0.0, OptionAnalyticsEngine.finite(item.lastQuote?.bid ?? 0.0))
            let ask = max(0.0, OptionAnalyticsEngine.finite(item.lastQuote?.ask ?? 0.0))
            let quoteMid = firstPositiveFinite(
                item.lastQuote?.midpoint,
                (bid > 0.0 && ask > 0.0) ? (bid + ask) * 0.5 : nil
            )
            let prevClose = firstPositiveFinite(item.day?.previousClose)
            let mid = firstPositiveFinite(quoteMid, prevClose) ?? 0.0
            let marketLast = firstPositiveFinite(
                item.lastTrade?.price,
                item.day?.close,
                prevClose,
                quoteMid
            )
            let volume = max(0, item.day?.volume ?? 0)
            let oi = max(0, item.openInterest ?? 0)
            let rawIV = OptionAnalyticsEngine.finite(item.impliedVolatility ?? 0.0)
            let effectiveIV = rawIV > 0.005 ? rawIV : EmbeddedOptionBaseline.referenceImpliedVol(for: cleanSym)

            let bsTimeDays = max(0.5, Double(max(0, daysToExpiry(expirationISO: expISO, now: now))))
            let fallbackBS = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                spot: contractSpot,
                strike: strike,
                timeYears: bsTimeDays / 365.0,
                iv: effectiveIV,
                isCall: isCall
            )

            let resolvedLast = marketLast ?? max(0.0, OptionAnalyticsEngine.finite(fallbackBS.price))
            let greeks = resolveGreeksWithBlackScholesFallback(
                rawDelta: item.greeks?.delta,
                rawGamma: item.greeks?.gamma,
                rawTheta: item.greeks?.theta,
                rawVega: item.greeks?.vega,
                fallbackBS: fallbackBS
            )

            let refPx = firstPositiveFinite(resolvedLast, mid, fallbackBS.price) ?? 0.0
            let computedBE = isCall ? (strike + refPx) : max(0.0, strike - refPx)
            let breakEven = firstPositiveFinite(item.breakEvenPrice) ?? computedBE

            contracts.append(
                OptionContractChainItem(
                    contractTicker: ticker,
                    underlying: cleanSym,
                    expirationISO: expISO.isEmpty ? formatISODate(now) : expISO,
                    strike: strike,
                    isCall: isCall,
                    bid: bid,
                    ask: ask,
                    last: resolvedLast,
                    volume: volume,
                    openInterest: oi,
                    impliedVol: effectiveIV,
                    delta: greeks.delta,
                    gamma: greeks.gamma,
                    theta: greeks.theta,
                    vega: greeks.vega,
                    breakEven: breakEven,
                    underlyingPrice: contractSpot
                )
            )
        }

        return buildChainResult(
            symbol: cleanSym,
            contracts: contracts,
            underlyingPriceOverride: chainSpot,
            sourceMode: sourceMode,
            upstreamHost: upstreamHost,
            now: now
        )
    }

    public static func parseProxyOptionChainResponse(
        symbol: String,
        data: Data,
        upstreamHost: String = "kzg-proxy",
        now: Date = Date()
    ) throws -> MassiveChainFetchResult {
        let dto: ProxyChainEnvelopeDTO
        do {
            dto = try JSONDecoder().decode(ProxyChainEnvelopeDTO.self, from: data)
        } catch {
            throw MassiveAPIError.decodingFailed("KZG Proxy option chain decode error.")
        }

        let cleanSym = sanitizedSymbol(dto.symbol ?? symbol) ?? symbol.uppercased()
        let rawContracts = dto.contracts ?? []
        let referenceSpot = firstPositiveFinite(
            EmbeddedOptionBaseline.referenceSpotPrice(for: cleanSym),
            100.0
        ) ?? 100.0

        var detectedContractSpot: Double? = nil
        for item in rawContracts {
            if let p = item.underlyingPrice, p.isFinite, p > 0.0 {
                detectedContractSpot = p
                break
            }
        }
        let fallbackSpot: Double
        if let p = dto.underlyingPrice, p.isFinite, p > 0.0 {
            fallbackSpot = p
        } else if let p = detectedContractSpot, p.isFinite, p > 0.0 {
            fallbackSpot = p
        } else {
            fallbackSpot = referenceSpot
        }

        var contracts: [OptionContractChainItem] = []
        contracts.reserveCapacity(rawContracts.count)
        for item in rawContracts {
            let ticker = (item.contractTicker ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let strike = max(0.0, OptionAnalyticsEngine.finite(item.strikePrice ?? 0.0))
            guard ticker.isEmpty == false, strike > 0.0 else { continue }

            let typeRaw = (item.contractType ?? "call").lowercased()
            let isCall = (typeRaw != "put" && typeRaw != "p")
            let uPrice: Double
            if let p = item.underlyingPrice, p.isFinite, p > 0.0 {
                uPrice = p
            } else {
                uPrice = fallbackSpot
            }
            let expISO = (item.expirationDate ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let bid = max(0.0, OptionAnalyticsEngine.finite(item.bid ?? 0.0))
            let ask = max(0.0, OptionAnalyticsEngine.finite(item.ask ?? 0.0))
            let quoteMid = firstPositiveFinite(
                item.midpoint,
                (bid > 0.0 && ask > 0.0) ? (bid + ask) * 0.5 : nil
            )
            let marketLast = firstPositiveFinite(item.last, quoteMid)
            let rawIV = OptionAnalyticsEngine.finite(item.impliedVolatility ?? 0.0)
            let effectiveIV = rawIV > 0.005 ? rawIV : EmbeddedOptionBaseline.referenceImpliedVol(for: cleanSym)

            let bsTimeDays = max(0.5, Double(max(0, daysToExpiry(expirationISO: expISO, now: now))))
            let fallbackBS = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                spot: uPrice,
                strike: strike,
                timeYears: bsTimeDays / 365.0,
                iv: effectiveIV,
                isCall: isCall
            )

            let resolvedLast = marketLast ?? max(0.0, OptionAnalyticsEngine.finite(fallbackBS.price))
            let greeks = resolveGreeksWithBlackScholesFallback(
                rawDelta: item.greeks?.delta,
                rawGamma: item.greeks?.gamma,
                rawTheta: item.greeks?.theta,
                rawVega: item.greeks?.vega,
                fallbackBS: fallbackBS
            )

            let refPx = firstPositiveFinite(resolvedLast, quoteMid, fallbackBS.price) ?? 0.0
            let computedBE = isCall ? (strike + refPx) : max(0.0, strike - refPx)
            let breakEven: Double
            if let rawBE = item.breakEvenPrice,
               rawBE.isFinite,
               rawBE > 0.0,
               (marketLast != nil || abs(rawBE - strike) > 1e-6) {
                breakEven = rawBE
            } else {
                breakEven = computedBE
            }

            contracts.append(
                OptionContractChainItem(
                    contractTicker: ticker,
                    underlying: cleanSym,
                    expirationISO: expISO.isEmpty ? formatISODate(now) : expISO,
                    strike: strike,
                    isCall: isCall,
                    bid: bid,
                    ask: ask,
                    last: resolvedLast,
                    volume: max(0, item.volume ?? 0),
                    openInterest: max(0, item.openInterest ?? 0),
                    impliedVol: effectiveIV,
                    delta: greeks.delta,
                    gamma: greeks.gamma,
                    theta: greeks.theta,
                    vega: greeks.vega,
                    breakEven: max(0.0, OptionAnalyticsEngine.finite(breakEven, fallback: computedBE)),
                    underlyingPrice: uPrice
                )
            )
        }

        return buildChainResult(
            symbol: cleanSym,
            contracts: contracts,
            underlyingPriceOverride: fallbackSpot,
            sourceMode: .kzgProxy,
            upstreamHost: dto.upstream ?? upstreamHost,
            now: now
        )
    }

    public static func parseStockAggsResponse(data: Data) throws -> [StockAggBar] {
        // Supports both Massive `/v2/aggs` (`results`) and Proxy `/v1/stocks/aggs` (`bars`).
        let dto: StockAggsEnvelopeDTO
        do {
            dto = try JSONDecoder().decode(StockAggsEnvelopeDTO.self, from: data)
        } catch {
            throw MassiveAPIError.decodingFailed("Stock aggregates payload decode error.")
        }
        let rawBars = dto.bars ?? dto.results ?? []
        return rawBars.compactMap { bar in
            guard let t = bar.t, t > 0 else { return nil }
            let close = OptionAnalyticsEngine.finite(bar.c ?? 0.0)
            guard close > 0 else { return nil }
            return StockAggBar(
                timestampMs: t,
                open: OptionAnalyticsEngine.finite(bar.o ?? close, fallback: close),
                high: OptionAnalyticsEngine.finite(bar.h ?? close, fallback: close),
                low: OptionAnalyticsEngine.finite(bar.l ?? close, fallback: close),
                close: close,
                volume: max(0.0, OptionAnalyticsEngine.finite(bar.v ?? 0.0)),
                vwap: OptionAnalyticsEngine.finite(bar.vw ?? close, fallback: close),
                transactions: max(0, bar.n ?? 0)
            )
        }
    }

    // MARK: - Live Snapshot Overlay Engine (Preserves 576-Session History)

    public static func overlayLiveMetrics(
        onto base: OptionUniverseSnapshot,
        metricsBySymbol: [String: LiveSymbolOverlayMetric],
        mode: DataSourceMode,
        now: Date = Date()
    ) -> OptionUniverseSnapshot {
        guard metricsBySymbol.isEmpty == false else {
            return OptionSnapshotCache.sanitize(base)
        }

        func adaptRow(_ row: DailyOptionTickerRow) -> DailyOptionTickerRow {
            guard let live = metricsBySymbol[row.symbol.uppercased()], live.totalVolume > 0 else {
                return row
            }

            let liveVolTenK = max(0.1, Double(live.totalVolume) / 10_000.0)
            let livePremMillions = live.estimatedNotionalUSD > 100.0
                ? max(0.1, live.estimatedNotionalUSD / 1_000_000.0)
                : row.premiumMillions

            // Compute implied 20D baseline from existing row to derive coherent live deltas
            let impliedVol20D = row.volumeTenK / max(0.15, 1.0 + (row.volDelta20DPct / 100.0))
            let impliedPrem20D = row.premiumMillions / max(0.15, 1.0 + (row.premDelta20DPct / 100.0))

            let newVolDelta = impliedVol20D > 1e-4
                ? OptionAnalyticsEngine.clamped(((liveVolTenK - impliedVol20D) / impliedVol20D) * 100.0, min: -95.0, max: 999.0)
                : row.volDelta20DPct
            let newPremDelta = impliedPrem20D > 1e-4
                ? OptionAnalyticsEngine.clamped(((livePremMillions - impliedPrem20D) / impliedPrem20D) * 100.0, min: -95.0, max: 2500.0)
                : row.premDelta20DPct

            let scaleFactor = row.volumeTenK > 1e-4
                ? OptionAnalyticsEngine.clamped(liveVolTenK / row.volumeTenK, min: 0.15, max: 6.0, fallback: 1.0)
                : 1.0
            let scaledSlots = row.intraday13Slots.map { max(0.0, OptionAnalyticsEngine.finite($0 * scaleFactor)) }

            var updatedSpark = row.sparkline60D
            if updatedSpark.isEmpty == false {
                updatedSpark[updatedSpark.count - 1] = liveVolTenK
            } else {
                updatedSpark = [row.volumeTenK, liveVolTenK]
            }

            let liveTrades = max(0.1, liveVolTenK / Double(max(1, row.avgLotSize)))
            let resolvedTopContract = live.topContract.isEmpty ? row.topContract : live.topContract
            let resolvedTopDTE = live.topContractDTE.isEmpty ? row.topContractDTE : live.topContractDTE
            let resolvedTopStrike = live.topContractStrike > 0 ? live.topContractStrike : row.topContractStrike

            return DailyOptionTickerRow(
                rank: row.rank,
                symbol: row.symbol,
                lane: row.lane,
                volumeTenK: (liveVolTenK * 10.0).rounded() / 10.0,
                premiumMillions: (livePremMillions * 10.0).rounded() / 10.0,
                cpRatio: (live.cpRatio * 100.0).rounded() / 100.0,
                leapCPRatio: (live.leapCPRatio * 100.0).rounded() / 100.0,
                avgLotSize: row.avgLotSize,
                tradeCountTenK: (liveTrades * 10.0).rounded() / 10.0,
                topContract: resolvedTopContract,
                topContractDTE: resolvedTopDTE,
                topContractSide: live.topContractSide,
                topContractStrike: resolvedTopStrike,
                volDelta20DPct: (newVolDelta * 10.0).rounded() / 10.0,
                premDelta20DPct: (newPremDelta * 10.0).rounded() / 10.0,
                cpAvg90D: row.cpAvg90D,
                percentile90D: OptionAnalyticsEngine.clamped(50.0 + newVolDelta * 0.45, min: 1.0, max: 99.9, fallback: row.percentile90D),
                farDatedSharePct: live.farDatedSharePct > 0 ? live.farDatedSharePct : row.farDatedSharePct,
                lotSizePercentile: row.lotSizePercentile,
                sparkline60D: updatedSpark,
                intraday13Slots: scaledSlots
            )
        }

        let updatedIndex = base.indexRows
            .map(adaptRow)
            .sorted { $0.volumeTenK > $1.volumeTenK }
            .enumerated()
            .map { idx, row in OptionSnapshotCache.sanitizeRow(row, rankOverride: idx + 1) }

        let updatedETF = base.etfRows
            .map(adaptRow)
            .sorted { $0.volumeTenK > $1.volumeTenK }
            .enumerated()
            .map { idx, row in OptionSnapshotCache.sanitizeRow(row, rankOverride: idx + 1) }

        let updatedStock = base.stockRows
            .map(adaptRow)
            .sorted { $0.volumeTenK > $1.volumeTenK }
            .enumerated()
            .map { idx, row in OptionSnapshotCache.sanitizeRow(row, rankOverride: idx + 1) }

        let updatedExtra = base.extraHeatmapRows.map(adaptRow)

        func rebuildLane(
            _ lane: OptionAssetLane,
            baseLane: LaneSummaryMetrics,
            oldRows: [DailyOptionTickerRow],
            newRows: [DailyOptionTickerRow]
        ) -> LaneSummaryMetrics {
            let oldVol = max(1.0, oldRows.reduce(0.0) { $0 + $1.volumeTenK })
            let newVol = max(1.0, newRows.reduce(0.0) { $0 + $1.volumeTenK })
            let volRatio = OptionAnalyticsEngine.clamped(newVol / oldVol, min: 0.35, max: 3.5, fallback: 1.0)

            let oldPrem = max(1.0, oldRows.reduce(0.0) { $0 + $1.premiumMillions })
            let newPrem = max(1.0, newRows.reduce(0.0) { $0 + $1.premiumMillions })
            let premRatio = OptionAnalyticsEngine.clamped(newPrem / oldPrem, min: 0.35, max: 3.5, fallback: 1.0)

            let weightedCPDen = newRows.reduce(0.0) { $0 + max(0.0, $1.volumeTenK) }
            let weightedCP = weightedCPDen > 1e-4
                ? newRows.reduce(0.0) { $0 + ($1.volumeTenK * $1.cpRatio) } / weightedCPDen
                : baseLane.cpRatio

            return LaneSummaryMetrics(
                lane: lane,
                sharePct: baseLane.sharePct,
                cpRatio: OptionAnalyticsEngine.clamped((weightedCP * 100.0).rounded() / 100.0, min: 0.05, max: 50.0, fallback: baseLane.cpRatio),
                premiumBillions: ((baseLane.premiumBillions * premRatio) * 10.0).rounded() / 10.0,
                volumeTenK: ((baseLane.volumeTenK * volRatio) * 10.0).rounded() / 10.0
            )
        }

        let rawIdxLane = rebuildLane(.index, baseLane: base.indexLane, oldRows: base.indexRows, newRows: updatedIndex)
        let rawETFLane = rebuildLane(.etf, baseLane: base.etfLane, oldRows: base.etfRows, newRows: updatedETF)
        let rawStkLane = rebuildLane(.singleStock, baseLane: base.stockLane, oldRows: base.stockRows, newRows: updatedStock)

        let totalLaneVol = max(1.0, rawIdxLane.volumeTenK + rawETFLane.volumeTenK + rawStkLane.volumeTenK)
        let finalIdxLane = LaneSummaryMetrics(
            lane: .index,
            sharePct: (((rawIdxLane.volumeTenK / totalLaneVol) * 100.0) * 10.0).rounded() / 10.0,
            cpRatio: rawIdxLane.cpRatio,
            premiumBillions: rawIdxLane.premiumBillions,
            volumeTenK: rawIdxLane.volumeTenK
        )
        let finalETFLane = LaneSummaryMetrics(
            lane: .etf,
            sharePct: (((rawETFLane.volumeTenK / totalLaneVol) * 100.0) * 10.0).rounded() / 10.0,
            cpRatio: rawETFLane.cpRatio,
            premiumBillions: rawETFLane.premiumBillions,
            volumeTenK: rawETFLane.volumeTenK
        )
        let finalStkLane = LaneSummaryMetrics(
            lane: .singleStock,
            sharePct: max(0.0, (100.0 - finalIdxLane.sharePct - finalETFLane.sharePct) * 10.0).rounded() / 10.0,
            cpRatio: rawStkLane.cpRatio,
            premiumBillions: rawStkLane.premiumBillions,
            volumeTenK: rawStkLane.volumeTenK
        )

        let totalPremB = max(0.1, ((finalIdxLane.premiumBillions + finalETFLane.premiumBillions + finalStkLane.premiumBillions) * 10.0).rounded() / 10.0)
        let blendedCP = (
            finalIdxLane.volumeTenK * finalIdxLane.cpRatio
            + finalETFLane.volumeTenK * finalETFLane.cpRatio
            + finalStkLane.volumeTenK * finalStkLane.cpRatio
        ) / totalLaneVol
        let roundedCP = OptionAnalyticsEngine.clamped((blendedCP * 100.0).rounded() / 100.0, min: 0.05, max: 50.0, fallback: base.overallCPRatio)

        // Preserve full 576-session history cleanly
        var updatedHistory = base.crossDayHistory
        if let lastIndex = updatedHistory.indices.last {
            let lastPt = updatedHistory[lastIndex]
            let prevVol = updatedHistory.count >= 2 ? updatedHistory[updatedHistory.count - 2].totalVolumeTenK : lastPt.totalVolumeTenK
            let topLeader = (updatedIndex + updatedStock).max { $0.volumeTenK < $1.volumeTenK }?.symbol ?? lastPt.topLeaderSymbol
            updatedHistory[lastIndex] = CrossDaySessionPoint(
                dateISO: lastPt.dateISO,
                totalVolumeTenK: (totalLaneVol * 10.0).rounded() / 10.0,
                premiumBillions: totalPremB,
                cpRatio: roundedCP,
                indexSharePct: finalIdxLane.sharePct,
                etfSharePct: finalETFLane.sharePct,
                stockSharePct: finalStkLane.sharePct,
                openHourPct: lastPt.openHourPct,
                middayPct: lastPt.middayPct,
                closeHourPct: lastPt.closeHourPct,
                validRowsCount: lastPt.validRowsCount,
                topLeaderSymbol: topLeader
            )
            let volVsPrev = prevVol > 1e-4 ? (((totalLaneVol - prevVol) / prevVol) * 100.0) : base.volumeVsPrevPct
            let prior20 = Array(updatedHistory.dropLast().suffix(20))
            let avg20 = prior20.isEmpty ? totalLaneVol : (prior20.reduce(0.0) { $0 + $1.totalVolumeTenK } / Double(prior20.count))
            let volVs20 = avg20 > 1e-4 ? (((totalLaneVol - avg20) / avg20) * 100.0) : base.volumeVs20DPct

            let versionLabel = mode == .kzgProxy ? "LIVE_KZG_Proxy_Overlay" : "LIVE_Massive_v3_Overlay"
            let overlaid = OptionUniverseSnapshot(
                dateISO: base.dateISO,
                generatedAt: now,
                dataSource: mode,
                dataVersionLabel: versionLabel,
                validRowsCount: base.validRowsCount,
                totalVolumeTenK: (totalLaneVol * 10.0).rounded() / 10.0,
                totalTradesTenK: base.totalTradesTenK,
                volumeVsPrevPct: (volVsPrev * 10.0).rounded() / 10.0,
                volumeVs20DPct: (volVs20 * 10.0).rounded() / 10.0,
                totalPremiumBillions: totalPremB,
                overallCPRatio: roundedCP,
                indexLane: finalIdxLane,
                etfLane: finalETFLane,
                stockLane: finalStkLane,
                indexRows: updatedIndex,
                etfRows: updatedETF,
                stockRows: updatedStock,
                extraHeatmapRows: updatedExtra,
                intradayBuckets: base.intradayBuckets,
                flowEntries: base.flowEntries,
                crossDayHistory: updatedHistory,
                digest: base.digest,
                triggeredAlertIDs: base.triggeredAlertIDs
            )
            return OptionSnapshotCache.sanitize(overlaid)
        }

        return OptionSnapshotCache.sanitize(base)
    }

    // MARK: - Private Aggregation & Formatting Helpers

    private static func buildChainResult(
        symbol: String,
        contracts: [OptionContractChainItem],
        underlyingPriceOverride: Double,
        sourceMode: DataSourceMode,
        upstreamHost: String,
        now: Date
    ) -> MassiveChainFetchResult {
        let sorted = contracts.sorted { lhs, rhs in
            if lhs.volume != rhs.volume {
                return lhs.volume > rhs.volume
            }
            return lhs.openInterest > rhs.openInterest
        }

        var totalVol = 0
        var callVol = 0
        var putVol = 0
        var leapCallVol = 0
        var leapPutVol = 0
        var farDatedVol = 0
        var notionalUSD = 0.0

        for item in sorted {
            let vol = max(0, item.volume)
            let dte = daysToExpiry(expirationISO: item.expirationISO, now: now)
            totalVol += vol
            notionalUSD += item.notionalDollars
            if item.isCall {
                callVol += vol
                if dte >= 84 { leapCallVol += vol }
            } else {
                putVol += vol
                if dte >= 84 { leapPutVol += vol }
            }
            if dte >= 28 {
                farDatedVol += vol
            }
        }

        let cpRatio: Double
        if putVol > 0 {
            cpRatio = OptionAnalyticsEngine.clamped(Double(callVol) / Double(putVol), min: 0.05, max: 99.9, fallback: 1.0)
        } else if callVol > 0 {
            cpRatio = OptionAnalyticsEngine.clamped(Double(callVol), min: 1.0, max: 99.9, fallback: 1.0)
        } else {
            cpRatio = 1.0
        }

        let leapCPRatio: Double
        if leapPutVol > 0 {
            leapCPRatio = OptionAnalyticsEngine.clamped(Double(leapCallVol) / Double(leapPutVol), min: 0.05, max: 99.9, fallback: cpRatio)
        } else if leapCallVol > 0 {
            leapCPRatio = OptionAnalyticsEngine.clamped(Double(leapCallVol), min: 1.0, max: 99.9, fallback: cpRatio)
        } else {
            leapCPRatio = cpRatio
        }

        let farShare = totalVol > 0
            ? OptionAnalyticsEngine.clamped((Double(farDatedVol) / Double(totalVol)) * 100.0, min: 0.0, max: 100.0)
            : 0.0

        var topLabel = ""
        var topDTE = "0DTE"
        var topSide: OptionContractSide = .call
        var topStrike = 0.0

        if let leader = sorted.first {
            let dte = daysToExpiry(expirationISO: leader.expirationISO, now: now)
            topLabel = formatTopContractLabel(
                expirationISO: leader.expirationISO,
                isCall: leader.isCall,
                strike: leader.strike
            )
            topDTE = dte <= 0 ? "0DTE" : "\(dte)D out"
            topSide = leader.side
            topStrike = leader.strike
        }

        let firstContractSpot = sorted.first(where: {
            $0.underlyingPrice.isFinite && $0.underlyingPrice > 0.0
        })?.underlyingPrice
        let spot = firstPositiveFinite(
            underlyingPriceOverride,
            firstContractSpot,
            EmbeddedOptionBaseline.referenceSpotPrice(for: symbol),
            100.0
        ) ?? 100.0

        return MassiveChainFetchResult(
            symbol: symbol,
            contracts: sorted,
            underlyingPrice: spot,
            totalVolume: totalVol,
            callVolume: callVol,
            putVolume: putVol,
            cpRatio: (cpRatio * 100.0).rounded() / 100.0,
            leapCPRatio: (leapCPRatio * 100.0).rounded() / 100.0,
            estimatedNotionalUSD: OptionAnalyticsEngine.finite(notionalUSD),
            farDatedSharePct: (farShare * 10.0).rounded() / 10.0,
            topContract: topLabel,
            topContractDTE: topDTE,
            topContractSide: topSide,
            topContractStrike: topStrike,
            sourceMode: sourceMode,
            upstreamHost: upstreamHost,
            fetchedAt: now
        )
    }

    private static func normalizedSymbolList(_ raw: [String], maxCount: Int) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        result.reserveCapacity(min(raw.count, maxCount))
        for item in raw {
            guard let clean = sanitizedSymbol(item), seen.insert(clean).inserted else { continue }
            result.append(clean)
            if result.count >= maxCount { break }
        }
        return result.isEmpty ? Array(defaultOverlaySymbols.prefix(maxCount)) : result
    }

    private static func formatTopContractLabel(expirationISO: String, isCall: Bool, strike: Double) -> String {
        let parts = expirationISO.split(separator: "-")
        let mmdd: String
        if parts.count == 3 {
            mmdd = "\(parts[1])\(parts[2])"
        } else {
            mmdd = "0000"
        }
        let side = isCall ? "C" : "P"
        let rounded = strike.rounded()
        let strikeStr = abs(strike - rounded) < 0.005
            ? "\(OptionAnalyticsEngine.safeInt(rounded))"
            : String(format: "%.1f", strike)
        return "\(mmdd).\(side).\(strikeStr)"
    }

    private static func daysToExpiry(expirationISO: String, now: Date) -> Int {
        let parts = expirationISO.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return 0
        }
        var cal = Calendar(identifier: .gregorian)
        if let utc = TimeZone(secondsFromGMT: 0) {
            cal.timeZone = utc
        }
        let comps = DateComponents(year: year, month: month, day: day)
        guard let expDate = cal.date(from: comps) else { return 0 }
        let todayStart = cal.startOfDay(for: now)
        let diff = cal.dateComponents([.day], from: todayStart, to: expDate).day ?? 0
        return max(0, diff)
    }

    private static func formatISODate(_ date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        if let utc = TimeZone(secondsFromGMT: 0) {
            cal.timeZone = utc
        }
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 2026, c.month ?? 12, c.day ?? 18)
    }

    private static func formatISOTimestamp(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }

    private static func extractErrorMessage(from data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        for key in ["message", "error", "detail"] {
            if let str = obj[key] as? String, str.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                return str
            }
        }
        return nil
    }

    private static func synthesizedBaselineAggBars(symbol: String, count: Int) -> [StockAggBar] {
        let anchorSpot = max(1.0, EmbeddedOptionBaseline.referenceSpotPrice(for: symbol))
        let total = max(5, min(60, count))
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
        let dayMs: Int64 = 86_400_000
        var bars: [StockAggBar] = []
        bars.reserveCapacity(total)

        var seed: UInt64 = 14_695_981_039_346_656_037
        for byte in symbol.utf8 {
            seed ^= UInt64(byte)
            seed = seed &* 1_099_511_628_211
        }

        var px = anchorSpot * 0.94
        for idx in 0..<total {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let unit = Double((seed >> 11) & 0xFFFF) / 65_535.0
            let drift = (unit - 0.47) * 0.028
            let open = max(0.5, px)
            let close = idx == total - 1 ? anchorSpot : max(0.5, open * (1.0 + drift))
            let high = max(open, close) * (1.0 + 0.008 + unit * 0.01)
            let low = min(open, close) * (1.0 - 0.008 - (1.0 - unit) * 0.01)
            let vol = 1_500_000.0 + unit * 9_500_000.0
            let ts = nowMs - Int64(total - 1 - idx) * dayMs
            bars.append(
                StockAggBar(
                    timestampMs: ts,
                    open: (open * 100.0).rounded() / 100.0,
                    high: (high * 100.0).rounded() / 100.0,
                    low: (low * 100.0).rounded() / 100.0,
                    close: (close * 100.0).rounded() / 100.0,
                    volume: vol.rounded(),
                    vwap: (((open + high + low + close) / 4.0) * 100.0).rounded() / 100.0,
                    transactions: OptionAnalyticsEngine.safeInt(vol / 180.0, fallback: 5000)
                )
            )
            px = close
        }
        return bars
    }
}

// MARK: - Live Overlay Metric Struct

public struct LiveSymbolOverlayMetric: Hashable, Sendable {
    public let symbol: String
    public let totalVolume: Int
    public let cpRatio: Double
    public let leapCPRatio: Double
    public let estimatedNotionalUSD: Double
    public let farDatedSharePct: Double
    public let topContract: String
    public let topContractDTE: String
    public let topContractSide: OptionContractSide
    public let topContractStrike: Double

    public init(
        symbol: String,
        totalVolume: Int,
        cpRatio: Double,
        leapCPRatio: Double,
        estimatedNotionalUSD: Double,
        farDatedSharePct: Double,
        topContract: String,
        topContractDTE: String,
        topContractSide: OptionContractSide,
        topContractStrike: Double
    ) {
        self.symbol = symbol
        self.totalVolume = totalVolume
        self.cpRatio = cpRatio
        self.leapCPRatio = leapCPRatio
        self.estimatedNotionalUSD = estimatedNotionalUSD
        self.farDatedSharePct = farDatedSharePct
        self.topContract = topContract
        self.topContractDTE = topContractDTE
        self.topContractSide = topContractSide
        self.topContractStrike = topContractStrike
    }

    public init(from chain: MassiveChainFetchResult) {
        self.symbol = chain.symbol
        self.totalVolume = chain.totalVolume
        self.cpRatio = chain.cpRatio
        self.leapCPRatio = chain.leapCPRatio
        self.estimatedNotionalUSD = chain.estimatedNotionalUSD
        self.farDatedSharePct = chain.farDatedSharePct
        self.topContract = chain.topContract
        self.topContractDTE = chain.topContractDTE
        self.topContractSide = chain.topContractSide
        self.topContractStrike = chain.topContractStrike
    }
}

// MARK: - Private Decodable DTOs (Strict Sendable)

private struct MarketStatusDTO: Decodable, Sendable {
    let market: String?
    let serverTime: String?
    let afterHours: Bool?
    let earlyHours: Bool?
    let overnight: Bool?
}

private struct ProxyHealthDTO: Decodable, Sendable {
    let status: String?
    let upstreamConfigured: Bool?

    enum CodingKeys: String, CodingKey {
        case status
        case upstreamConfigured = "upstream_configured"
    }
}

private struct MassiveChainEnvelopeDTO: Decodable, Sendable {
    let results: [MassiveOptionContractDTO]?
}

private struct MassiveOptionContractDTO: Decodable, Sendable {
    let ticker: String?
    let breakEvenPrice: Double?
    let impliedVolatility: Double?
    let openInterest: Int?
    let details: DetailsDTO?
    let day: DayDTO?
    let lastQuote: LastQuoteDTO?
    let lastTrade: LastTradeDTO?
    let greeks: GreeksDTO?
    let underlyingAsset: UnderlyingDTO?

    enum CodingKeys: String, CodingKey {
        case ticker
        case breakEvenPrice = "break_even_price"
        case impliedVolatility = "implied_volatility"
        case openInterest = "open_interest"
        case details
        case day
        case lastQuote = "last_quote"
        case lastTrade = "last_trade"
        case greeks
        case underlyingAsset = "underlying_asset"
    }

    struct DetailsDTO: Decodable, Sendable {
        let ticker: String?
        let contractType: String?
        let expirationDate: String?
        let strikePrice: Double?

        enum CodingKeys: String, CodingKey {
            case ticker
            case contractType = "contract_type"
            case expirationDate = "expiration_date"
            case strikePrice = "strike_price"
        }
    }

    struct DayDTO: Decodable, Sendable {
        let close: Double?
        let previousClose: Double?
        let volume: Int?
        let vwap: Double?

        enum CodingKeys: String, CodingKey {
            case close
            case previousClose = "previous_close"
            case volume
            case vwap
        }
    }

    struct LastQuoteDTO: Decodable, Sendable {
        let bid: Double?
        let ask: Double?
        let midpoint: Double?
    }

    struct LastTradeDTO: Decodable, Sendable {
        let price: Double?
    }

    struct GreeksDTO: Decodable, Sendable {
        let delta: Double?
        let gamma: Double?
        let theta: Double?
        let vega: Double?
    }

    struct UnderlyingDTO: Decodable, Sendable {
        let price: Double?
    }
}

private struct ProxyChainEnvelopeDTO: Decodable, Sendable {
    let symbol: String?
    let underlyingPrice: Double?
    let upstream: String?
    let contracts: [ProxyContractDTO]?

    enum CodingKeys: String, CodingKey {
        case symbol
        case underlyingPrice = "underlying_price"
        case upstream
        case contracts
    }

    struct ProxyContractDTO: Decodable, Sendable {
        let contractTicker: String?
        let expirationDate: String?
        let contractType: String?
        let strikePrice: Double?
        let bid: Double?
        let ask: Double?
        let last: Double?
        let midpoint: Double?
        let volume: Int?
        let openInterest: Int?
        let impliedVolatility: Double?
        let breakEvenPrice: Double?
        let underlyingPrice: Double?
        let greeks: ProxyGreeksDTO?

        enum CodingKeys: String, CodingKey {
            case contractTicker = "contract_ticker"
            case expirationDate = "expiration_date"
            case contractType = "contract_type"
            case strikePrice = "strike_price"
            case bid
            case ask
            case last
            case midpoint
            case volume
            case openInterest = "open_interest"
            case impliedVolatility = "implied_volatility"
            case breakEvenPrice = "break_even_price"
            case underlyingPrice = "underlying_price"
            case greeks
        }
    }

    struct ProxyGreeksDTO: Decodable, Sendable {
        let delta: Double?
        let gamma: Double?
        let theta: Double?
        let vega: Double?
    }
}

private struct ProxySessionSummaryDTO: Decodable, Sendable {
    let symbols: [ProxySummaryRowDTO]?

    struct ProxySummaryRowDTO: Decodable, Sendable {
        let symbol: String?
        let underlyingPrice: Double?
        let totalVolume: Int?
        let cpRatio: Double?
        let leapCPRatio: Double?
        let estimatedNotionalUSD: Double?
        let farDatedSharePct: Double?
        let topContract: String?
        let topContractDTE: String?
        let topContractSide: String?
        let topContractStrike: Double?

        enum CodingKeys: String, CodingKey {
            case symbol
            case underlyingPrice = "underlying_price"
            case totalVolume = "total_volume"
            case cpRatio = "cp_ratio"
            case leapCPRatio = "leap_cp_ratio"
            case estimatedNotionalUSD = "estimated_notional_usd"
            case farDatedSharePct = "far_dated_share_pct"
            case topContract = "top_contract"
            case topContractDTE = "top_contract_dte"
            case topContractSide = "top_contract_side"
            case topContractStrike = "top_contract_strike"
        }
    }
}

private struct MassiveStockSnapshotEnvelopeDTO: Decodable, Sendable {
    let ticker: StockTickerSnapshotDTO?

    struct StockTickerSnapshotDTO: Decodable, Sendable {
        let lastTrade: LastTradePriceDTO?
        let min: BarCloseDTO?
        let day: BarCloseDTO?
        let prevDay: BarCloseDTO?
    }

    struct LastTradePriceDTO: Decodable, Sendable {
        let p: Double?
    }

    struct BarCloseDTO: Decodable, Sendable {
        let c: Double?
    }
}

private struct StockAggsEnvelopeDTO: Decodable, Sendable {
    let results: [AggBarDTO]?
    let bars: [AggBarDTO]?

    struct AggBarDTO: Decodable, Sendable {
        let t: Int64?
        let o: Double?
        let h: Double?
        let l: Double?
        let c: Double?
        let v: Double?
        let vw: Double?
        let n: Int?
    }
}
