import Foundation

// MARK: - Asset Lanes & Navigation Lenses

public enum OptionAssetLane: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case index = "index"
    case etf = "etf"
    case singleStock = "single_stock"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .index: return "Index"
        case .etf: return "ETF"
        case .singleStock: return "Single Stock"
        }
    }

    public var titleZH: String {
        switch self {
        case .index: return "指数"
        case .etf: return "ETF"
        case .singleStock: return "个股"
        }
    }
}

public enum OptionLensTab: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case overview = "overview"
    case report = "report"
    case flow = "flow"
    case crossDay = "cross_day"
    case intraday = "intraday"
    case rotation = "rotation"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .overview: return "Overview"
        case .report: return "Report"
        case .flow: return "Flow"
        case .crossDay: return "Cross-day"
        case .intraday: return "Intraday"
        case .rotation: return "Rotation"
        }
    }

    public var titleZH: String {
        switch self {
        case .overview: return "总览"
        case .report: return "日报"
        case .flow: return "资金流"
        case .crossDay: return "跨日"
        case .intraday: return "日内"
        case .rotation: return "轮动"
        }
    }

    public var systemImage: String {
        switch self {
        case .overview: return "rectangle.grid.2x2"
        case .report: return "doc.text.magnifyingglass"
        case .flow: return "waveform.path.ecg"
        case .crossDay: return "chart.xyaxis.line"
        case .intraday: return "clock.arrow.2.circlepath"
        case .rotation: return "dial.medium"
        }
    }

    public static func fromDeepLink(_ slug: String) -> OptionLensTab? {
        let normalized = slug.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "overview": return .overview
        case "report", "sheet": return .report
        case "flow", "tape": return .flow
        case "crossday", "cross-day", "cross_day", "history": return .crossDay
        case "intraday", "heatmap": return .intraday
        case "rotation", "quadrant": return .rotation
        default: return nil
        }
    }
}

public enum OptionContractSide: String, Codable, Hashable, Sendable, CaseIterable {
    case call = "C"
    case put = "P"

    public var titleEN: String {
        switch self {
        case .call: return "Call"
        case .put: return "Put"
        }
    }

    public var titleZH: String {
        switch self {
        case .call: return "看涨 Call"
        case .put: return "看跌 Put"
        }
    }
}

// MARK: - Strategy Taxonomy & Flow Classifications

public enum OptionStrategyCategory: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case directional = "directional"
    case income = "income"
    case spreads = "spreads"
    case volatility = "volatility"
    case advanced = "advanced"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .directional: return "Directional"
        case .income: return "Income"
        case .spreads: return "Spreads"
        case .volatility: return "Volatility"
        case .advanced: return "Advanced"
        }
    }

    public var titleZH: String {
        switch self {
        case .directional: return "方向"
        case .income: return "收入"
        case .spreads: return "价差"
        case .volatility: return "波动"
        case .advanced: return "高级"
        }
    }

    public var tags: [OptionStrategyTag] {
        switch self {
        case .directional: return [.longCall, .longPut, .synthetic]
        case .income: return [.coveredCall, .cashPut, .shortVol]
        case .spreads: return [.bullCall, .bearPut, .calendar]
        case .volatility: return [.straddle, .strangle, .condor]
        case .advanced: return [.ratio, .brokenWing, .ladder]
        }
    }
}

public enum OptionStrategyTag: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case longCall = "long_call"
    case longPut = "long_put"
    case synthetic = "synthetic"
    case coveredCall = "covered_call"
    case cashPut = "cash_put"
    case shortVol = "short_vol"
    case bullCall = "bull_call"
    case bearPut = "bear_put"
    case calendar = "calendar"
    case straddle = "straddle"
    case strangle = "strangle"
    case condor = "condor"
    case ratio = "ratio"
    case brokenWing = "broken_wing"
    case ladder = "ladder"

    public var id: String { rawValue }

    public var category: OptionStrategyCategory {
        switch self {
        case .longCall, .longPut, .synthetic: return .directional
        case .coveredCall, .cashPut, .shortVol: return .income
        case .bullCall, .bearPut, .calendar: return .spreads
        case .straddle, .strangle, .condor: return .volatility
        case .ratio, .brokenWing, .ladder: return .advanced
        }
    }

    public var titleEN: String {
        switch self {
        case .longCall: return "Long Call"
        case .longPut: return "Long Put"
        case .synthetic: return "Synthetic"
        case .coveredCall: return "Covered Call"
        case .cashPut: return "Cash Put"
        case .shortVol: return "Short Vol"
        case .bullCall: return "Bull Call"
        case .bearPut: return "Bear Put"
        case .calendar: return "Calendar"
        case .straddle: return "Straddle"
        case .strangle: return "Strangle"
        case .condor: return "Condor"
        case .ratio: return "Ratio"
        case .brokenWing: return "Broken Wing"
        case .ladder: return "Ladder"
        }
    }

    public var titleZH: String {
        switch self {
        case .longCall: return "买入看涨"
        case .longPut: return "买入看跌"
        case .synthetic: return "合成头寸"
        case .coveredCall: return "备兑看涨"
        case .cashPut: return "现金担保沽"
        case .shortVol: return "做空波动率"
        case .bullCall: return "牛市看涨价差"
        case .bearPut: return "熊市看跌价差"
        case .calendar: return "日历价差"
        case .straddle: return "跨式组合"
        case .strangle: return "宽跨式"
        case .condor: return "铁鹰组合"
        case .ratio: return "比率价差"
        case .brokenWing: return "断翼蝶式"
        case .ladder: return "阶梯策略"
        }
    }
}

public enum FlowOrderType: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case sweep = "sweep"
    case spread = "spread"
    case straddle = "straddle"
    case calendar = "calendar"
    case defense = "defense"
    case momentum = "momentum"
    case income = "income"
    case volatility = "volatility"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .sweep: return "Sweep"
        case .spread: return "Spread"
        case .straddle: return "Straddle"
        case .calendar: return "Calendar"
        case .defense: return "Defense"
        case .momentum: return "Momentum"
        case .income: return "Income"
        case .volatility: return "Volatility"
        }
    }

    public var titleZH: String {
        switch self {
        case .sweep: return "扫单"
        case .spread: return "价差"
        case .straddle: return "跨式"
        case .calendar: return "日历"
        case .defense: return "防守"
        case .momentum: return "动量"
        case .income: return "收入"
        case .volatility: return "波动"
        }
    }
}

public enum ExpiryBucket: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case dte0 = "0DTE"
    case w1 = "1W"
    case w2 = "2W"
    case monthly = "Monthly"
    case leap = "LEAP"

    public var id: String { rawValue }

    public var titleEN: String { rawValue }

    public var titleZH: String {
        switch self {
        case .dte0: return "0DTE"
        case .w1: return "1周"
        case .w2: return "2周"
        case .monthly: return "月度"
        case .leap: return "远期LEAP"
        }
    }
}

public enum FlowBiasFilter: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case all = "all"
    case bullish = "bullish"
    case bearish = "bearish"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .all: return "All Flow"
        case .bullish: return "Bullish"
        case .bearish: return "Bearish"
        }
    }

    public var titleZH: String {
        switch self {
        case .all: return "全部资金流"
        case .bullish: return "偏多资金"
        case .bearish: return "偏空对冲"
        }
    }
}

public enum CrossDayRange: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case d30 = "30D"
    case d90 = "90D"
    case y1 = "1Y"
    case all = "ALL"

    public var id: String { rawValue }

    public var sessionLimit: Int? {
        switch self {
        case .d30: return 30
        case .d90: return 90
        case .y1: return 252
        case .all: return nil
        }
    }
}

public enum RotationQuadrant: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case bothWarming = "both_warming"
    case premiumFirst = "premium_first"
    case volumeFirst = "volume_first"
    case bothCooling = "both_cooling"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .bothWarming: return "Both warming"
        case .premiumFirst: return "Premium first"
        case .volumeFirst: return "Volume first"
        case .bothCooling: return "Both cooling"
        }
    }

    public var titleZH: String {
        switch self {
        case .bothWarming: return "量价齐升"
        case .premiumFirst: return "权利金先行"
        case .volumeFirst: return "量能先行"
        case .bothCooling: return "量价齐冷"
        }
    }
}

public enum ReportSortKey: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case rank = "rank"
    case volume = "volume"
    case premium = "premium"
    case cpRatio = "cp_ratio"
    case leapCPRatio = "leap_cp_ratio"
    case avgLotSize = "avg_lot_size"
    case volDelta20D = "vol_delta_20d"
    case premDelta20D = "prem_delta_20d"

    public var id: String { rawValue }
}

// MARK: - Core Market & Session Models

public struct DailyOptionTickerRow: Codable, Hashable, Identifiable, Sendable {
    public var id: String { symbol }
    public let rank: Int
    public let symbol: String
    public let lane: OptionAssetLane
    /// Total option contracts in 10k units (e.g., 1630.5 = 16.305M contracts).
    public let volumeTenK: Double
    /// Option premium notional in millions of USD (e.g., 3000.0 = $3.0B, 420.2 = $420.2M).
    public let premiumMillions: Double
    /// Call / Put contract volume ratio.
    public let cpRatio: Double
    /// Call / Put contract volume ratio for expirations beyond 12 weeks.
    public let leapCPRatio: Double
    /// Average contracts per trade.
    public let avgLotSize: Int
    /// Number of trades in 10k units.
    public let tradeCountTenK: Double
    /// Most active single contract label (e.g., "1218.C.140").
    public let topContract: String
    /// Days-to-expiration tag (e.g., "0DTE", "6D out", "28D out").
    public let topContractDTE: String
    public let topContractSide: OptionContractSide
    public let topContractStrike: Double
    /// Percentage change in daily contract volume vs trailing 20-session average.
    public let volDelta20DPct: Double
    /// Percentage change in daily premium notional vs trailing 20-session average.
    public let premDelta20DPct: Double
    /// Trailing 90-session average Call/Put ratio.
    public let cpAvg90D: Double
    /// Trailing 90-session volume percentile (0...100).
    public let percentile90D: Double
    /// Share of volume in far-dated contracts (>12w) as percentage (0...100).
    public let farDatedSharePct: Double
    /// Lot size percentile (0...100).
    public let lotSizePercentile: Double
    /// Trailing 60-session daily contract volume sparkline (in 10k units).
    public let sparkline60D: [Double]
    /// 13 half-hour intraday contract volume buckets from 09:30 to 15:30 (in 10k units).
    public let intraday13Slots: [Double]

    public init(
        rank: Int,
        symbol: String,
        lane: OptionAssetLane,
        volumeTenK: Double,
        premiumMillions: Double,
        cpRatio: Double,
        leapCPRatio: Double,
        avgLotSize: Int,
        tradeCountTenK: Double,
        topContract: String,
        topContractDTE: String,
        topContractSide: OptionContractSide,
        topContractStrike: Double,
        volDelta20DPct: Double,
        premDelta20DPct: Double,
        cpAvg90D: Double,
        percentile90D: Double,
        farDatedSharePct: Double,
        lotSizePercentile: Double,
        sparkline60D: [Double],
        intraday13Slots: [Double]
    ) {
        self.rank = rank
        self.symbol = symbol
        self.lane = lane
        self.volumeTenK = volumeTenK
        self.premiumMillions = premiumMillions
        self.cpRatio = cpRatio
        self.leapCPRatio = leapCPRatio
        self.avgLotSize = avgLotSize
        self.tradeCountTenK = tradeCountTenK
        self.topContract = topContract
        self.topContractDTE = topContractDTE
        self.topContractSide = topContractSide
        self.topContractStrike = topContractStrike
        self.volDelta20DPct = volDelta20DPct
        self.premDelta20DPct = premDelta20DPct
        self.cpAvg90D = cpAvg90D
        self.percentile90D = percentile90D
        self.farDatedSharePct = farDatedSharePct
        self.lotSizePercentile = lotSizePercentile
        self.sparkline60D = sparkline60D
        self.intraday13Slots = intraday13Slots
    }

    public var premiumBillions: Double {
        premiumMillions.isFinite ? (premiumMillions / 1000.0) : 0.0
    }

    public var isWarming: Bool {
        volDelta20DPct.isFinite && volDelta20DPct > 0.0
    }

    public var quadrant: RotationQuadrant {
        let volUp = volDelta20DPct.isFinite && volDelta20DPct > 0.0
        let premUp = premDelta20DPct.isFinite && premDelta20DPct > 0.0
        if volUp && premUp { return .bothWarming }
        if volUp == false && premUp { return .premiumFirst }
        if volUp && premUp == false { return .volumeFirst }
        return .bothCooling
    }

    public var premiumPerContract: Double {
        guard volumeTenK.isFinite, volumeTenK > 1e-6, premiumMillions.isFinite else { return 0.0 }
        // (premiumMillions * 1_000_000) / (volumeTenK * 10_000) = premiumMillions * 100 / volumeTenK
        return max(0.0, (premiumMillions * 100.0) / volumeTenK)
    }

    public var intradayTotalTenK: Double {
        intraday13Slots.reduce(0.0) { acc, val in
            acc + (val.isFinite && val > 0 ? val : 0.0)
        }
    }

    public var openHourSharePct: Double {
        let total = intradayTotalTenK
        guard total > 1e-6, intraday13Slots.count >= 2 else { return 0.0 }
        let openSum = max(0.0, intraday13Slots[0]) + max(0.0, intraday13Slots[1])
        return (openSum / total) * 100.0
    }

    public var middaySharePct: Double {
        let total = intradayTotalTenK
        guard total > 1e-6, intraday13Slots.count >= 8 else { return 0.0 }
        let midSum = max(0.0, intraday13Slots[5]) + max(0.0, intraday13Slots[6]) + max(0.0, intraday13Slots[7])
        return (midSum / total) * 100.0
    }

    public var closeHourSharePct: Double {
        let total = intradayTotalTenK
        guard total > 1e-6, intraday13Slots.count >= 13 else { return 0.0 }
        let closeSum = max(0.0, intraday13Slots[11]) + max(0.0, intraday13Slots[12])
        return (closeSum / total) * 100.0
    }

    public var peakSlotIndex: Int {
        guard intraday13Slots.isEmpty == false else { return 0 }
        var bestIdx = 0
        var bestVal = -Double.greatestFiniteMagnitude
        for (idx, val) in intraday13Slots.enumerated() where val.isFinite {
            if val > bestVal {
                bestVal = val
                bestIdx = idx
            }
        }
        return bestIdx
    }

    public var peakSlotLabel: String {
        let slots = IntradayBucketMetric.allSlots
        let idx = min(max(peakSlotIndex, 0), slots.count - 1)
        return slots[idx]
    }
}

public struct IntradayBucketMetric: Codable, Hashable, Identifiable, Sendable {
    public static let allSlots: [String] = [
        "09:30", "10:00", "10:30", "11:00", "11:30", "12:00",
        "12:30", "13:00", "13:30", "14:00", "14:30", "15:00", "15:30"
    ]

    public var id: String { slot }
    public let slot: String
    public let volumeTenK: Double
    public let avg20DVolumeTenK: Double
    public let deltaVs20DPct: Double
    public let cpRatio: Double
    public let isHot: Bool
    public let isCool: Bool

    public init(
        slot: String,
        volumeTenK: Double,
        avg20DVolumeTenK: Double,
        deltaVs20DPct: Double,
        cpRatio: Double,
        isHot: Bool,
        isCool: Bool
    ) {
        self.slot = slot
        self.volumeTenK = volumeTenK
        self.avg20DVolumeTenK = avg20DVolumeTenK
        self.deltaVs20DPct = deltaVs20DPct
        self.cpRatio = cpRatio
        self.isHot = isHot
        self.isCool = isCool
    }
}

public struct OptionFlowEntry: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let time: String
    public let symbol: String
    public let lane: OptionAssetLane
    public let strategyText: String
    public let expiryBucket: ExpiryBucket
    public let premiumMillions: Double
    public let orderType: FlowOrderType
    public let strategyTag: OptionStrategyTag
    public let isBullish: Bool
    public let hits: Int
    public let contractTicker: String
    public let deltaPct: Double

    public init(
        id: String,
        time: String,
        symbol: String,
        lane: OptionAssetLane,
        strategyText: String,
        expiryBucket: ExpiryBucket,
        premiumMillions: Double,
        orderType: FlowOrderType,
        strategyTag: OptionStrategyTag,
        isBullish: Bool,
        hits: Int,
        contractTicker: String,
        deltaPct: Double
    ) {
        self.id = id
        self.time = time
        self.symbol = symbol
        self.lane = lane
        self.strategyText = strategyText
        self.expiryBucket = expiryBucket
        self.premiumMillions = premiumMillions
        self.orderType = orderType
        self.strategyTag = strategyTag
        self.isBullish = isBullish
        self.hits = hits
        self.contractTicker = contractTicker
        self.deltaPct = deltaPct
    }
}

public struct CrossDaySessionPoint: Codable, Hashable, Identifiable, Sendable {
    public var id: String { dateISO }
    public let dateISO: String
    public let totalVolumeTenK: Double
    public let premiumBillions: Double
    public let cpRatio: Double
    public let indexSharePct: Double
    public let etfSharePct: Double
    public let stockSharePct: Double
    public let openHourPct: Double
    public let middayPct: Double
    public let closeHourPct: Double
    public let validRowsCount: Int
    public let topLeaderSymbol: String

    public init(
        dateISO: String,
        totalVolumeTenK: Double,
        premiumBillions: Double,
        cpRatio: Double,
        indexSharePct: Double,
        etfSharePct: Double,
        stockSharePct: Double,
        openHourPct: Double,
        middayPct: Double,
        closeHourPct: Double,
        validRowsCount: Int,
        topLeaderSymbol: String
    ) {
        self.dateISO = dateISO
        self.totalVolumeTenK = totalVolumeTenK
        self.premiumBillions = premiumBillions
        self.cpRatio = cpRatio
        self.indexSharePct = indexSharePct
        self.etfSharePct = etfSharePct
        self.stockSharePct = stockSharePct
        self.openHourPct = openHourPct
        self.middayPct = middayPct
        self.closeHourPct = closeHourPct
        self.validRowsCount = validRowsCount
        self.topLeaderSymbol = topLeaderSymbol
    }

    public var premiumPerContract: Double {
        guard totalVolumeTenK.isFinite, totalVolumeTenK > 1e-6, premiumBillions.isFinite else { return 0.0 }
        // (premiumBillions * 1e9) / (totalVolumeTenK * 1e4) = premiumBillions * 100_000 / totalVolumeTenK
        return max(0.0, (premiumBillions * 100_000.0) / totalVolumeTenK)
    }
}

// MARK: - Option Chain, Greeks & Payoff Lab Models

public struct OptionContractChainItem: Codable, Hashable, Identifiable, Sendable {
    public var id: String { contractTicker }
    public let contractTicker: String
    public let underlying: String
    public let expirationISO: String
    public let strike: Double
    public let isCall: Bool
    public let bid: Double
    public let ask: Double
    public let last: Double
    public let volume: Int
    public let openInterest: Int
    /// Annualized implied volatility as decimal (e.g., 0.38 = 38%).
    public let impliedVol: Double
    public let delta: Double
    public let gamma: Double
    public let theta: Double
    public let vega: Double
    public let breakEven: Double
    public let underlyingPrice: Double

    public init(
        contractTicker: String,
        underlying: String,
        expirationISO: String,
        strike: Double,
        isCall: Bool,
        bid: Double,
        ask: Double,
        last: Double,
        volume: Int,
        openInterest: Int,
        impliedVol: Double,
        delta: Double,
        gamma: Double,
        theta: Double,
        vega: Double,
        breakEven: Double,
        underlyingPrice: Double
    ) {
        self.contractTicker = contractTicker
        self.underlying = underlying
        self.expirationISO = expirationISO
        self.strike = strike
        self.isCall = isCall
        self.bid = bid
        self.ask = ask
        self.last = last
        self.volume = volume
        self.openInterest = openInterest
        self.impliedVol = impliedVol
        self.delta = delta
        self.gamma = gamma
        self.theta = theta
        self.vega = vega
        self.breakEven = breakEven
        self.underlyingPrice = underlyingPrice
    }

    public var side: OptionContractSide {
        isCall ? .call : .put
    }

    public var midPrice: Double {
        let safeBid = bid.isFinite && bid >= 0 ? bid : 0.0
        let safeAsk = ask.isFinite && ask >= 0 ? ask : safeBid
        if safeBid > 0 && safeAsk > 0 {
            return (safeBid + safeAsk) * 0.5
        }
        return last.isFinite && last >= 0 ? last : safeAsk
    }

    public var spreadPct: Double {
        let mid = midPrice
        guard mid > 1e-6, bid.isFinite, ask.isFinite else { return 0.0 }
        return max(0.0, ((ask - bid) / mid) * 100.0)
    }

    public var notionalDollars: Double {
        let refPrice = last > 0 ? last : midPrice
        guard refPrice.isFinite, volume > 0 else { return 0.0 }
        return refPrice * Double(volume) * 100.0
    }
}

public struct OptionPayoffLeg: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public var isCall: Bool
    public var isLong: Bool
    public var strike: Double
    /// Option price per share (standard multiplier = 100 shares per contract).
    public var premium: Double
    public var contracts: Int
    public var impliedVol: Double
    public var dteDays: Double

    public init(
        id: String = UUID().uuidString,
        isCall: Bool,
        isLong: Bool,
        strike: Double,
        premium: Double,
        contracts: Int = 1,
        impliedVol: Double = 0.35,
        dteDays: Double = 14.0
    ) {
        self.id = id
        self.isCall = isCall
        self.isLong = isLong
        self.strike = strike
        self.premium = premium
        self.contracts = max(1, contracts)
        self.impliedVol = impliedVol
        self.dteDays = dteDays
    }
}

// MARK: - User Workspace, Alerts, Notes & Changelog Models

public enum OptionAlertMetric: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case volumeTenK = "volume_ten_k"
    case cpRatio = "cp_ratio"
    case premiumMillions = "premium_millions"
    case volDelta20DPct = "vol_delta_20d_pct"
    case leapCPRatio = "leap_cp_ratio"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .volumeTenK: return "Volume (x10k)"
        case .cpRatio: return "C/P Ratio"
        case .premiumMillions: return "Premium ($M)"
        case .volDelta20DPct: return "Vol vs 20D (%)"
        case .leapCPRatio: return "LEAP C/P"
        }
    }

    public var titleZH: String {
        switch self {
        case .volumeTenK: return "成交量 (万张)"
        case .cpRatio: return "C/P 比率"
        case .premiumMillions: return "权利金 ($M)"
        case .volDelta20DPct: return "量能较20日 (%)"
        case .leapCPRatio: return "远期 LEAP C/P"
        }
    }
}

public enum OptionAlertOperator: String, Codable, Hashable, Sendable, CaseIterable {
    case greaterThanOrEqual = "gte"
    case lessThanOrEqual = "lte"

    public var symbol: String {
        switch self {
        case .greaterThanOrEqual: return "≥"
        case .lessThanOrEqual: return "≤"
        }
    }
}

public struct OptionAlertRule: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public var symbol: String
    public var metric: OptionAlertMetric
    public var comparator: OptionAlertOperator
    public var threshold: Double
    public var isEnabled: Bool
    public var note: String
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        symbol: String,
        metric: OptionAlertMetric,
        comparator: OptionAlertOperator,
        threshold: Double,
        isEnabled: Bool = true,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.symbol = symbol.uppercased()
        self.metric = metric
        self.comparator = comparator
        self.threshold = threshold
        self.isEnabled = isEnabled
        self.note = note
        self.createdAt = createdAt
    }

    public func isTriggered(by row: DailyOptionTickerRow) -> Bool {
        guard isEnabled, threshold.isFinite else { return false }
        guard row.symbol.caseInsensitiveCompare(symbol) == .orderedSame else { return false }
        let value: Double
        switch metric {
        case .volumeTenK: value = row.volumeTenK
        case .cpRatio: value = row.cpRatio
        case .premiumMillions: value = row.premiumMillions
        case .volDelta20DPct: value = row.volDelta20DPct
        case .leapCPRatio: value = row.leapCPRatio
        }
        guard value.isFinite else { return false }
        switch comparator {
        case .greaterThanOrEqual: return value >= threshold
        case .lessThanOrEqual: return value <= threshold
        }
    }
}

public struct WatchlistDesk: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public var name: String
    public var iconName: String
    public var symbols: [String]
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        iconName: String = "star.fill",
        symbols: [String],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.symbols = symbols
        self.createdAt = createdAt
    }
}

public struct SymbolNote: Codable, Hashable, Identifiable, Sendable {
    public var id: String { symbol }
    public let symbol: String
    public var text: String
    public var updatedAt: Date

    public init(symbol: String, text: String, updatedAt: Date = Date()) {
        self.symbol = symbol.uppercased()
        self.text = text
        self.updatedAt = updatedAt
    }
}

public struct OptionChangelogEntry: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let version: String
    public let dateISO: String
    public let titleEN: String
    public let titleZH: String
    public let highlightsEN: [String]
    public let highlightsZH: [String]

    public init(
        id: String,
        version: String,
        dateISO: String,
        titleEN: String,
        titleZH: String,
        highlightsEN: [String],
        highlightsZH: [String]
    ) {
        self.id = id
        self.version = version
        self.dateISO = dateISO
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.highlightsEN = highlightsEN
        self.highlightsZH = highlightsZH
    }
}

// MARK: - Data Source, Clock & Complete Snapshot

public enum DataSourceMode: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case embeddedBaseline = "embedded_baseline"
    case massiveDirect = "massive_direct"
    case kzgProxy = "kzg_proxy"

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .embeddedBaseline: return "Embedded Archive"
        case .massiveDirect: return "Massive Direct"
        case .kzgProxy: return "KZG Cloud Proxy"
        }
    }

    public var titleZH: String {
        switch self {
        case .embeddedBaseline: return "内置历史归档"
        case .massiveDirect: return "Massive 直连"
        case .kzgProxy: return "KZG 云端中继"
        }
    }

    public var isLive: Bool {
        self != .embeddedBaseline
    }
}

public struct MarketClockStatus: Codable, Hashable, Sendable {
    public let market: String
    public let serverTimeISO: String
    public let afterHours: Bool
    public let earlyHours: Bool
    public let isLiveConnected: Bool

    public init(
        market: String,
        serverTimeISO: String,
        afterHours: Bool,
        earlyHours: Bool,
        isLiveConnected: Bool
    ) {
        self.market = market
        self.serverTimeISO = serverTimeISO
        self.afterHours = afterHours
        self.earlyHours = earlyHours
        self.isLiveConnected = isLiveConnected
    }

    public static let offline = MarketClockStatus(
        market: "closed",
        serverTimeISO: "2026-12-18T21:00:00Z",
        afterHours: false,
        earlyHours: false,
        isLiveConnected: false
    )
}

public struct LaneSummaryMetrics: Codable, Hashable, Sendable {
    public let lane: OptionAssetLane
    public let sharePct: Double
    public let cpRatio: Double
    public let premiumBillions: Double
    public let volumeTenK: Double

    public init(
        lane: OptionAssetLane,
        sharePct: Double,
        cpRatio: Double,
        premiumBillions: Double,
        volumeTenK: Double
    ) {
        self.lane = lane
        self.sharePct = sharePct
        self.cpRatio = cpRatio
        self.premiumBillions = premiumBillions
        self.volumeTenK = volumeTenK
    }
}

public struct OptionMarketDigest: Codable, Hashable, Sendable {
    public let headlineEN: String
    public let headlineZH: String
    public let subtitleEN: String
    public let subtitleZH: String
    public let bulletsEN: [String]
    public let bulletsZH: [String]

    public init(
        headlineEN: String,
        headlineZH: String,
        subtitleEN: String,
        subtitleZH: String,
        bulletsEN: [String],
        bulletsZH: [String]
    ) {
        self.headlineEN = headlineEN
        self.headlineZH = headlineZH
        self.subtitleEN = subtitleEN
        self.subtitleZH = subtitleZH
        self.bulletsEN = bulletsEN
        self.bulletsZH = bulletsZH
    }
}

public struct OptionUniverseSnapshot: Codable, Hashable, Sendable {
    public let dateISO: String
    public let generatedAt: Date
    public let dataSource: DataSourceMode
    public let dataVersionLabel: String
    public let validRowsCount: Int
    public let totalVolumeTenK: Double
    public let totalTradesTenK: Double
    public let volumeVsPrevPct: Double
    public let volumeVs20DPct: Double
    public let totalPremiumBillions: Double
    public let overallCPRatio: Double
    public let indexLane: LaneSummaryMetrics
    public let etfLane: LaneSummaryMetrics
    public let stockLane: LaneSummaryMetrics
    public let indexRows: [DailyOptionTickerRow]
    public let etfRows: [DailyOptionTickerRow]
    public let stockRows: [DailyOptionTickerRow]
    public let extraHeatmapRows: [DailyOptionTickerRow]
    public let intradayBuckets: [IntradayBucketMetric]
    public let flowEntries: [OptionFlowEntry]
    public let crossDayHistory: [CrossDaySessionPoint]
    public let digest: OptionMarketDigest
    public let triggeredAlertIDs: [String]

    public init(
        dateISO: String,
        generatedAt: Date,
        dataSource: DataSourceMode,
        dataVersionLabel: String,
        validRowsCount: Int,
        totalVolumeTenK: Double,
        totalTradesTenK: Double,
        volumeVsPrevPct: Double,
        volumeVs20DPct: Double,
        totalPremiumBillions: Double,
        overallCPRatio: Double,
        indexLane: LaneSummaryMetrics,
        etfLane: LaneSummaryMetrics,
        stockLane: LaneSummaryMetrics,
        indexRows: [DailyOptionTickerRow],
        etfRows: [DailyOptionTickerRow],
        stockRows: [DailyOptionTickerRow],
        extraHeatmapRows: [DailyOptionTickerRow],
        intradayBuckets: [IntradayBucketMetric],
        flowEntries: [OptionFlowEntry],
        crossDayHistory: [CrossDaySessionPoint],
        digest: OptionMarketDigest,
        triggeredAlertIDs: [String] = []
    ) {
        self.dateISO = dateISO
        self.generatedAt = generatedAt
        self.dataSource = dataSource
        self.dataVersionLabel = dataVersionLabel
        self.validRowsCount = validRowsCount
        self.totalVolumeTenK = totalVolumeTenK
        self.totalTradesTenK = totalTradesTenK
        self.volumeVsPrevPct = volumeVsPrevPct
        self.volumeVs20DPct = volumeVs20DPct
        self.totalPremiumBillions = totalPremiumBillions
        self.overallCPRatio = overallCPRatio
        self.indexLane = indexLane
        self.etfLane = etfLane
        self.stockLane = stockLane
        self.indexRows = indexRows
        self.etfRows = etfRows
        self.stockRows = stockRows
        self.extraHeatmapRows = extraHeatmapRows
        self.intradayBuckets = intradayBuckets
        self.flowEntries = flowEntries
        self.crossDayHistory = crossDayHistory
        self.digest = digest
        self.triggeredAlertIDs = triggeredAlertIDs
    }

    /// Standard 38 ranked symbols across Index (3), ETF (10), and Single Stock (25).
    public var allRankedRows: [DailyOptionTickerRow] {
        indexRows + etfRows + stockRows
    }

    /// All known rows including extra index heatmap instruments (e.g., SPXW, VIX).
    public var allKnownRows: [DailyOptionTickerRow] {
        indexRows + etfRows + stockRows + extraHeatmapRows
    }

    /// Top 15 tickers sorted by intraday slot volume total (includes SPXW and VIX).
    public var intradayHeatmapTop15: [DailyOptionTickerRow] {
        let sorted = allKnownRows.sorted { lhs, rhs in
            if lhs.intradayTotalTenK != rhs.intradayTotalTenK {
                return lhs.intradayTotalTenK > rhs.intradayTotalTenK
            }
            if lhs.volumeTenK != rhs.volumeTenK {
                return lhs.volumeTenK > rhs.volumeTenK
            }
            return lhs.symbol < rhs.symbol
        }
        return Array(sorted.prefix(15))
    }

    public func row(for symbol: String) -> DailyOptionTickerRow? {
        let target = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return allKnownRows.first { $0.symbol.uppercased() == target }
    }

    public var premiumPerContract: Double {
        guard totalVolumeTenK.isFinite, totalVolumeTenK > 1e-6, totalPremiumBillions.isFinite else { return 0.0 }
        return max(0.0, (totalPremiumBillions * 100_000.0) / totalVolumeTenK)
    }

    public var premiumAnchorRow: DailyOptionTickerRow? {
        allRankedRows.max { $0.premiumMillions < $1.premiumMillions }
    }

    public var cpExtremeRow: DailyOptionTickerRow? {
        allRankedRows.max { $0.cpRatio < $1.cpRatio }
    }

    public var dominantLane: LaneSummaryMetrics {
        [indexLane, etfLane, stockLane].max { $0.sharePct < $1.sharePct } ?? stockLane
    }

    public var hedgeLaneCPRatio: Double {
        let idxVol = max(0.0, indexLane.volumeTenK)
        let etfVol = max(0.0, etfLane.volumeTenK)
        let total = idxVol + etfVol
        guard total > 1e-6 else { return indexLane.cpRatio }
        return ((idxVol * indexLane.cpRatio) + (etfVol * etfLane.cpRatio)) / total
    }

    public var stockPremiumSharePct: Double {
        guard totalPremiumBillions > 1e-6 else { return 0.0 }
        return min(100.0, max(0.0, (stockLane.premiumBillions / totalPremiumBillions) * 100.0))
    }

    public var hedgePremiumSharePct: Double {
        max(0.0, 100.0 - stockPremiumSharePct)
    }
}
