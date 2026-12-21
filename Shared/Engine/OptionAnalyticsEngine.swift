import Foundation

// MARK: - Analytics Result Types

public struct SessionPercentileMetric: Codable, Hashable, Sendable {
    public let value: Double
    public let percentile: Double
    public let highRank: Int
    public let totalSessions: Int

    public init(value: Double, percentile: Double, highRank: Int, totalSessions: Int) {
        self.value = value
        self.percentile = percentile
        self.highRank = highRank
        self.totalSessions = totalSessions
    }
}

public struct SessionPercentilesResult: Codable, Hashable, Sendable {
    public let totalSessions: Int
    public let volume: SessionPercentileMetric
    public let premium: SessionPercentileMetric
    public let premiumPerContract: SessionPercentileMetric
    public let cpRatio: SessionPercentileMetric
    public let stockShare: SessionPercentileMetric

    public init(
        totalSessions: Int,
        volume: SessionPercentileMetric,
        premium: SessionPercentileMetric,
        premiumPerContract: SessionPercentileMetric,
        cpRatio: SessionPercentileMetric,
        stockShare: SessionPercentileMetric
    ) {
        self.totalSessions = totalSessions
        self.volume = volume
        self.premium = premium
        self.premiumPerContract = premiumPerContract
        self.cpRatio = cpRatio
        self.stockShare = stockShare
    }
}

public struct FiveDayStageSummary: Codable, Hashable, Sendable {
    public let startDateISO: String
    public let endDateISO: String
    public let currentAvgVolTenK: Double
    public let priorAvgVolTenK: Double
    public let volChangePct: Double
    public let currentAvgPremB: Double
    public let priorAvgPremB: Double
    public let premChangePct: Double
    public let currentAvgCP: Double
    public let priorAvgCP: Double
    public let cpDelta: Double
    public let currentStockSharePct: Double
    public let priorStockSharePct: Double
    public let stockShareDeltaPt: Double
    public let upSteps: Int
    public let totalSteps: Int
    public let stageHighDateISO: String
    public let stageHighVolTenK: Double
    public let stageLowDateISO: String
    public let stageLowVolTenK: Double
    public let closingRankInStage: Int
    public let verdictEN: String
    public let verdictZH: String

    public init(
        startDateISO: String,
        endDateISO: String,
        currentAvgVolTenK: Double,
        priorAvgVolTenK: Double,
        volChangePct: Double,
        currentAvgPremB: Double,
        priorAvgPremB: Double,
        premChangePct: Double,
        currentAvgCP: Double,
        priorAvgCP: Double,
        cpDelta: Double,
        currentStockSharePct: Double,
        priorStockSharePct: Double,
        stockShareDeltaPt: Double,
        upSteps: Int,
        totalSteps: Int,
        stageHighDateISO: String,
        stageHighVolTenK: Double,
        stageLowDateISO: String,
        stageLowVolTenK: Double,
        closingRankInStage: Int,
        verdictEN: String,
        verdictZH: String
    ) {
        self.startDateISO = startDateISO
        self.endDateISO = endDateISO
        self.currentAvgVolTenK = currentAvgVolTenK
        self.priorAvgVolTenK = priorAvgVolTenK
        self.volChangePct = volChangePct
        self.currentAvgPremB = currentAvgPremB
        self.priorAvgPremB = priorAvgPremB
        self.premChangePct = premChangePct
        self.currentAvgCP = currentAvgCP
        self.priorAvgCP = priorAvgCP
        self.cpDelta = cpDelta
        self.currentStockSharePct = currentStockSharePct
        self.priorStockSharePct = priorStockSharePct
        self.stockShareDeltaPt = stockShareDeltaPt
        self.upSteps = upSteps
        self.totalSteps = totalSteps
        self.stageHighDateISO = stageHighDateISO
        self.stageHighVolTenK = stageHighVolTenK
        self.stageLowDateISO = stageLowDateISO
        self.stageLowVolTenK = stageLowVolTenK
        self.closingRankInStage = closingRankInStage
        self.verdictEN = verdictEN
        self.verdictZH = verdictZH
    }
}

public struct RhythmBandMetric: Codable, Hashable, Sendable {
    public let label: String
    public let volDeltaPct: Double
    public let premDeltaPct: Double
    public let cpDelta: Double

    public init(label: String, volDeltaPct: Double, premDeltaPct: Double, cpDelta: Double) {
        self.label = label
        self.volDeltaPct = volDeltaPct
        self.premDeltaPct = premDeltaPct
        self.cpDelta = cpDelta
    }
}

public struct ShortMidLongRhythm: Codable, Hashable, Sendable {
    public let compositeDeltaPct: Double
    public let band5D: RhythmBandMetric
    public let band20D: RhythmBandMetric
    public let band60D: RhythmBandMetric

    public init(
        compositeDeltaPct: Double,
        band5D: RhythmBandMetric,
        band20D: RhythmBandMetric,
        band60D: RhythmBandMetric
    ) {
        self.compositeDeltaPct = compositeDeltaPct
        self.band5D = band5D
        self.band20D = band20D
        self.band60D = band60D
    }
}

public struct ClosingDayConfirmation: Codable, Hashable, Sendable {
    public let prevDateISO: String
    public let currentDateISO: String
    public let volDeltaPct: Double
    public let premDeltaPct: Double
    public let cpDelta: Double
    public let prevCP: Double
    public let currentCP: Double
    public let stockShareDeltaPt: Double
    public let prevStockSharePct: Double
    public let currentStockSharePct: Double
    public let premPerContractDeltaPct: Double
    public let prevPremPerContract: Double
    public let currentPremPerContract: Double
    public let confirmedCount: Int
    public let verdictEN: String
    public let verdictZH: String

    public init(
        prevDateISO: String,
        currentDateISO: String,
        volDeltaPct: Double,
        premDeltaPct: Double,
        cpDelta: Double,
        prevCP: Double,
        currentCP: Double,
        stockShareDeltaPt: Double,
        prevStockSharePct: Double,
        currentStockSharePct: Double,
        premPerContractDeltaPct: Double,
        prevPremPerContract: Double,
        currentPremPerContract: Double,
        confirmedCount: Int,
        verdictEN: String,
        verdictZH: String
    ) {
        self.prevDateISO = prevDateISO
        self.currentDateISO = currentDateISO
        self.volDeltaPct = volDeltaPct
        self.premDeltaPct = premDeltaPct
        self.cpDelta = cpDelta
        self.prevCP = prevCP
        self.currentCP = currentCP
        self.stockShareDeltaPt = stockShareDeltaPt
        self.prevStockSharePct = prevStockSharePct
        self.currentStockSharePct = currentStockSharePct
        self.premPerContractDeltaPct = premPerContractDeltaPct
        self.prevPremPerContract = prevPremPerContract
        self.currentPremPerContract = currentPremPerContract
        self.confirmedCount = confirmedCount
        self.verdictEN = verdictEN
        self.verdictZH = verdictZH
    }
}

public struct RangePositionSummary: Codable, Hashable, Sendable {
    public let rankIn20D: Int
    public let count20D: Int
    public let position20DPct: Double
    public let rankIn60D: Int
    public let count60D: Int
    public let position60DPct: Double
    public let high20DDateISO: String
    public let high20DVolTenK: Double
    public let low20DDateISO: String
    public let low20DVolTenK: Double

    public init(
        rankIn20D: Int,
        count20D: Int,
        position20DPct: Double,
        rankIn60D: Int,
        count60D: Int,
        position60DPct: Double,
        high20DDateISO: String,
        high20DVolTenK: Double,
        low20DDateISO: String,
        low20DVolTenK: Double
    ) {
        self.rankIn20D = rankIn20D
        self.count20D = count20D
        self.position20DPct = position20DPct
        self.rankIn60D = rankIn60D
        self.count60D = count60D
        self.position60DPct = position60DPct
        self.high20DDateISO = high20DDateISO
        self.high20DVolTenK = high20DVolTenK
        self.low20DDateISO = low20DDateISO
        self.low20DVolTenK = low20DVolTenK
    }
}

public struct IntradayRiskRadarResult: Codable, Hashable, Sendable {
    public let riskScore: Int
    public let peakShockSlot: String
    public let peakShockDeltaPct: Double
    public let peakShockVolumeTenK: Double
    public let peakShockSharePct: Double
    public let peakVolumeSlot: String
    public let peakVolumeTenK: Double
    public let defensiveCPSlot: String
    public let defensiveCPRatio: Double
    public let callChaseSlot: String
    public let callChaseCPRatio: Double
    public let top3BucketConcentrationPct: Double
    public let top3BucketSlots: [String]
    public let top3SymbolConcentrationPct: Double
    public let top3Symbols: [String]
    public let hotBucketCount: Int
    public let coolBucketCount: Int
    public let openHourPct: Double
    public let middayPct: Double
    public let closeHourPct: Double
    public let openVs20DPct: Double
    public let middayVs20DPct: Double
    public let closeVs20DPct: Double
    public let openingLeadSymbol: String
    public let openingLeadPct: Double
    public let middayHoldSymbol: String
    public let middayHoldPct: Double
    public let closingLiftSymbol: String
    public let closingLiftPt: Double

    public init(
        riskScore: Int,
        peakShockSlot: String,
        peakShockDeltaPct: Double,
        peakShockVolumeTenK: Double,
        peakShockSharePct: Double,
        peakVolumeSlot: String,
        peakVolumeTenK: Double,
        defensiveCPSlot: String,
        defensiveCPRatio: Double,
        callChaseSlot: String,
        callChaseCPRatio: Double,
        top3BucketConcentrationPct: Double,
        top3BucketSlots: [String],
        top3SymbolConcentrationPct: Double,
        top3Symbols: [String],
        hotBucketCount: Int,
        coolBucketCount: Int,
        openHourPct: Double,
        middayPct: Double,
        closeHourPct: Double,
        openVs20DPct: Double,
        middayVs20DPct: Double,
        closeVs20DPct: Double,
        openingLeadSymbol: String,
        openingLeadPct: Double,
        middayHoldSymbol: String,
        middayHoldPct: Double,
        closingLiftSymbol: String,
        closingLiftPt: Double
    ) {
        self.riskScore = riskScore
        self.peakShockSlot = peakShockSlot
        self.peakShockDeltaPct = peakShockDeltaPct
        self.peakShockVolumeTenK = peakShockVolumeTenK
        self.peakShockSharePct = peakShockSharePct
        self.peakVolumeSlot = peakVolumeSlot
        self.peakVolumeTenK = peakVolumeTenK
        self.defensiveCPSlot = defensiveCPSlot
        self.defensiveCPRatio = defensiveCPRatio
        self.callChaseSlot = callChaseSlot
        self.callChaseCPRatio = callChaseCPRatio
        self.top3BucketConcentrationPct = top3BucketConcentrationPct
        self.top3BucketSlots = top3BucketSlots
        self.top3SymbolConcentrationPct = top3SymbolConcentrationPct
        self.top3Symbols = top3Symbols
        self.hotBucketCount = hotBucketCount
        self.coolBucketCount = coolBucketCount
        self.openHourPct = openHourPct
        self.middayPct = middayPct
        self.closeHourPct = closeHourPct
        self.openVs20DPct = openVs20DPct
        self.middayVs20DPct = middayVs20DPct
        self.closeVs20DPct = closeVs20DPct
        self.openingLeadSymbol = openingLeadSymbol
        self.openingLeadPct = openingLeadPct
        self.middayHoldSymbol = middayHoldSymbol
        self.middayHoldPct = middayHoldPct
        self.closingLiftSymbol = closingLiftSymbol
        self.closingLiftPt = closingLiftPt
    }
}

public struct RotationAnalyticsResult: Codable, Hashable, Sendable {
    public let totalCount: Int
    public let warmCount: Int
    public let coolCount: Int
    public let netBreadth: Int
    public let breadthPct: Double
    public let bothWarming: [DailyOptionTickerRow]
    public let premiumFirst: [DailyOptionTickerRow]
    public let volumeFirst: [DailyOptionTickerRow]
    public let bothCooling: [DailyOptionTickerRow]
    public let capitalConfirmationRatePct: Double
    public let sameDirectionCount: Int
    public let premiumFastCount: Int
    public let volumeFastCount: Int
    public let premiumAccelerationLeader: DailyOptionTickerRow?
    public let premiumAccelerationSpreadPt: Double
    public let volumeAccelerationLeader: DailyOptionTickerRow?
    public let volumeAccelerationSpreadPt: Double
    public let callLead: DailyOptionTickerRow?
    public let putDefenseLead: DailyOptionTickerRow?
    public let warmingRanked: [DailyOptionTickerRow]
    public let coolingRanked: [DailyOptionTickerRow]

    public init(
        totalCount: Int,
        warmCount: Int,
        coolCount: Int,
        netBreadth: Int,
        breadthPct: Double,
        bothWarming: [DailyOptionTickerRow],
        premiumFirst: [DailyOptionTickerRow],
        volumeFirst: [DailyOptionTickerRow],
        bothCooling: [DailyOptionTickerRow],
        capitalConfirmationRatePct: Double,
        sameDirectionCount: Int,
        premiumFastCount: Int,
        volumeFastCount: Int,
        premiumAccelerationLeader: DailyOptionTickerRow?,
        premiumAccelerationSpreadPt: Double,
        volumeAccelerationLeader: DailyOptionTickerRow?,
        volumeAccelerationSpreadPt: Double,
        callLead: DailyOptionTickerRow?,
        putDefenseLead: DailyOptionTickerRow?,
        warmingRanked: [DailyOptionTickerRow],
        coolingRanked: [DailyOptionTickerRow]
    ) {
        self.totalCount = totalCount
        self.warmCount = warmCount
        self.coolCount = coolCount
        self.netBreadth = netBreadth
        self.breadthPct = breadthPct
        self.bothWarming = bothWarming
        self.premiumFirst = premiumFirst
        self.volumeFirst = volumeFirst
        self.bothCooling = bothCooling
        self.capitalConfirmationRatePct = capitalConfirmationRatePct
        self.sameDirectionCount = sameDirectionCount
        self.premiumFastCount = premiumFastCount
        self.volumeFastCount = volumeFastCount
        self.premiumAccelerationLeader = premiumAccelerationLeader
        self.premiumAccelerationSpreadPt = premiumAccelerationSpreadPt
        self.volumeAccelerationLeader = volumeAccelerationLeader
        self.volumeAccelerationSpreadPt = volumeAccelerationSpreadPt
        self.callLead = callLead
        self.putDefenseLead = putDefenseLead
        self.warmingRanked = warmingRanked
        self.coolingRanked = coolingRanked
    }
}

public struct BlackScholesResult: Codable, Hashable, Sendable {
    public let price: Double
    public let delta: Double
    public let gamma: Double
    public let thetaDaily: Double
    public let vegaPer1PctIV: Double
    public let intrinsicValue: Double
    public let timeValue: Double

    public init(
        price: Double,
        delta: Double,
        gamma: Double,
        thetaDaily: Double,
        vegaPer1PctIV: Double,
        intrinsicValue: Double,
        timeValue: Double
    ) {
        self.price = price
        self.delta = delta
        self.gamma = gamma
        self.thetaDaily = thetaDaily
        self.vegaPer1PctIV = vegaPer1PctIV
        self.intrinsicValue = intrinsicValue
        self.timeValue = timeValue
    }
}

public struct PayoffCurvePoint: Codable, Hashable, Sendable {
    public let underlyingPrice: Double
    public let expirationPnL: Double
    public let currentPnL: Double

    public init(underlyingPrice: Double, expirationPnL: Double, currentPnL: Double) {
        self.underlyingPrice = underlyingPrice
        self.expirationPnL = expirationPnL
        self.currentPnL = currentPnL
    }
}

public struct PayoffCurveResult: Codable, Hashable, Sendable {
    public let points: [PayoffCurvePoint]
    public let breakEvens: [Double]
    public let maxProfit: Double
    public let maxLoss: Double
    public let netDebitOrCredit: Double
    public let netDelta: Double
    public let netGamma: Double
    public let netThetaDaily: Double
    public let netVega: Double
    public let isMaxProfitUnlimited: Bool
    public let isMaxLossUnlimited: Bool

    public init(
        points: [PayoffCurvePoint],
        breakEvens: [Double],
        maxProfit: Double,
        maxLoss: Double,
        netDebitOrCredit: Double,
        netDelta: Double,
        netGamma: Double,
        netThetaDaily: Double,
        netVega: Double,
        isMaxProfitUnlimited: Bool,
        isMaxLossUnlimited: Bool
    ) {
        self.points = points
        self.breakEvens = breakEvens
        self.maxProfit = maxProfit
        self.maxLoss = maxLoss
        self.netDebitOrCredit = netDebitOrCredit
        self.netDelta = netDelta
        self.netGamma = netGamma
        self.netThetaDaily = netThetaDaily
        self.netVega = netVega
        self.isMaxProfitUnlimited = isMaxProfitUnlimited
        self.isMaxLossUnlimited = isMaxLossUnlimited
    }
}

public struct FlowIntelligenceSummary: Codable, Hashable, Sendable {
    public let totalNotionalMillions: Double
    public let netBullBearMillions: Double
    public let sweepSharePct: Double
    public let averageTicketMillions: Double
    public let institutionalBlockCount: Int
    public let aggressiveSweepCount: Int
    public let leapPositioningCount: Int
    public let zeroDTEScalpCount: Int

    public init(
        totalNotionalMillions: Double,
        netBullBearMillions: Double,
        sweepSharePct: Double,
        averageTicketMillions: Double,
        institutionalBlockCount: Int,
        aggressiveSweepCount: Int,
        leapPositioningCount: Int,
        zeroDTEScalpCount: Int
    ) {
        self.totalNotionalMillions = totalNotionalMillions
        self.netBullBearMillions = netBullBearMillions
        self.sweepSharePct = sweepSharePct
        self.averageTicketMillions = averageTicketMillions
        self.institutionalBlockCount = institutionalBlockCount
        self.aggressiveSweepCount = aggressiveSweepCount
        self.leapPositioningCount = leapPositioningCount
        self.zeroDTEScalpCount = zeroDTEScalpCount
    }
}

public struct RotationTrailPoint: Codable, Hashable, Sendable {
    public let volDeltaPct: Double
    public let premDeltaPct: Double

    public init(volDeltaPct: Double, premDeltaPct: Double) {
        self.volDeltaPct = volDeltaPct
        self.premDeltaPct = premDeltaPct
    }
}

public struct RotationVelocityTrail: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let symbol: String
    public let lane: OptionAssetLane
    public let points: [RotationTrailPoint]
    public let velocityMagnitude: Double

    public init(
        id: String,
        symbol: String,
        lane: OptionAssetLane,
        points: [RotationTrailPoint],
        velocityMagnitude: Double
    ) {
        self.id = id
        self.symbol = symbol
        self.lane = lane
        self.points = points
        self.velocityMagnitude = velocityMagnitude
    }
}

public struct LaneCentroid: Codable, Hashable, Identifiable, Sendable {
    public var id: String { lane.rawValue }
    public let lane: OptionAssetLane
    public let avgVolDeltaPct: Double
    public let avgPremDeltaPct: Double
    public let count: Int

    public init(
        lane: OptionAssetLane,
        avgVolDeltaPct: Double,
        avgPremDeltaPct: Double,
        count: Int
    ) {
        self.lane = lane
        self.avgVolDeltaPct = avgVolDeltaPct
        self.avgPremDeltaPct = avgPremDeltaPct
        self.count = count
    }
}

public struct PeerRelativeSummary: Codable, Hashable, Sendable {
    public let lane: OptionAssetLane
    public let laneRank: Int
    public let laneCount: Int
    public let volumePercentile: Double
    public let cpPercentile: Double
    public let leapPercentile: Double
    public let lotSizePercentile: Double

    public init(
        lane: OptionAssetLane,
        laneRank: Int,
        laneCount: Int,
        volumePercentile: Double,
        cpPercentile: Double,
        leapPercentile: Double,
        lotSizePercentile: Double
    ) {
        self.lane = lane
        self.laneRank = laneRank
        self.laneCount = laneCount
        self.volumePercentile = volumePercentile
        self.cpPercentile = cpPercentile
        self.leapPercentile = leapPercentile
        self.lotSizePercentile = lotSizePercentile
    }
}

public struct CumulativeIntradayPoint: Codable, Hashable, Identifiable, Sendable {
    public var id: String { slot }
    public let slot: String
    public let todayCumulativePct: Double
    public let avg20DCumulativePct: Double
    public let spreadPct: Double

    public init(
        slot: String,
        todayCumulativePct: Double,
        avg20DCumulativePct: Double,
        spreadPct: Double
    ) {
        self.slot = slot
        self.todayCumulativePct = todayCumulativePct
        self.avg20DCumulativePct = avg20DCumulativePct
        self.spreadPct = spreadPct
    }
}

public struct StrikeWallMetric: Codable, Hashable, Identifiable, Sendable {
    public var id: Double { strike }
    public let strike: Double
    public let callOI: Int
    public let putOI: Int
    public let netGEXMillions: Double
    public let callIV: Double?
    public let putIV: Double?

    public init(
        strike: Double,
        callOI: Int,
        putOI: Int,
        netGEXMillions: Double,
        callIV: Double?,
        putIV: Double?
    ) {
        self.strike = strike
        self.callOI = callOI
        self.putOI = putOI
        self.netGEXMillions = netGEXMillions
        self.callIV = callIV
        self.putIV = putIV
    }
}

public struct OptionChainSurfaceResult: Codable, Hashable, Sendable {
    public let strikes: [StrikeWallMetric]
    public let maxPainStrike: Double
    public let callWallStrike: Double
    public let putWallStrike: Double
    public let gammaFlipStrike: Double
    public let totalNetGEXMillions: Double
    public let putCallOIRatio: Double
    public let atmIVPct: Double
    public let skew25DeltaPct: Double

    public init(
        strikes: [StrikeWallMetric],
        maxPainStrike: Double,
        callWallStrike: Double,
        putWallStrike: Double,
        gammaFlipStrike: Double,
        totalNetGEXMillions: Double,
        putCallOIRatio: Double,
        atmIVPct: Double,
        skew25DeltaPct: Double
    ) {
        self.strikes = strikes
        self.maxPainStrike = maxPainStrike
        self.callWallStrike = callWallStrike
        self.putWallStrike = putWallStrike
        self.gammaFlipStrike = gammaFlipStrike
        self.totalNetGEXMillions = totalNetGEXMillions
        self.putCallOIRatio = putCallOIRatio
        self.atmIVPct = atmIVPct
        self.skew25DeltaPct = skew25DeltaPct
    }
}

public struct DeskAggregateMetrics: Sendable, Equatable, Hashable, Codable {
    public let deskID: String
    public let matchedCount: Int
    public let totalVolumeTenK: Double
    public let totalPremiumMillions: Double
    public let weightedCPRatio: Double
    public let warmingCount: Int
    public let warmingBreadthPct: Double
    public let topMoverSymbol: String
    public let topMoverDeltaPct: Double

    public init(
        deskID: String,
        matchedCount: Int,
        totalVolumeTenK: Double,
        totalPremiumMillions: Double,
        weightedCPRatio: Double,
        warmingCount: Int,
        warmingBreadthPct: Double,
        topMoverSymbol: String,
        topMoverDeltaPct: Double
    ) {
        self.deskID = deskID
        self.matchedCount = matchedCount
        self.totalVolumeTenK = totalVolumeTenK
        self.totalPremiumMillions = totalPremiumMillions
        self.weightedCPRatio = weightedCPRatio
        self.warmingCount = warmingCount
        self.warmingBreadthPct = warmingBreadthPct
        self.topMoverSymbol = topMoverSymbol
        self.topMoverDeltaPct = topMoverDeltaPct
    }
}

// MARK: - Option Analytics Engine

public enum OptionAnalyticsEngine: Sendable {

    // MARK: - Numeric Safety Helpers

    public static func finite(_ value: Double, fallback: Double = 0.0) -> Double {
        value.isFinite ? value : (fallback.isFinite ? fallback : 0.0)
    }

    public static func clamped(_ value: Double, min lower: Double, max upper: Double, fallback: Double = 0.0) -> Double {
        let safe = finite(value, fallback: fallback)
        if upper < lower { return lower }
        return Swift.min(Swift.max(safe, lower), upper)
    }

    public static func safeInt(_ value: Double, fallback: Int = 0) -> Int {
        guard value.isFinite else { return fallback }
        let bounded = clamped(value, min: Double(Int.min / 2), max: Double(Int.max / 2), fallback: Double(fallback))
        return Int(bounded.rounded())
    }

    // MARK: - Session Percentiles (576-Session Rank)

    public static func sessionPercentiles(snapshot: OptionUniverseSnapshot) -> SessionPercentilesResult {
        let history = snapshot.crossDayHistory
        let total = max(1, history.count)

        func computeMetric(current: Double, series: [Double]) -> SessionPercentileMetric {
            let safeCurrent = finite(current)
            guard series.isEmpty == false else {
                return SessionPercentileMetric(value: safeCurrent, percentile: 50.0, highRank: 1, totalSessions: 1)
            }
            let validSeries = series.filter { $0.isFinite }
            let count = max(1, validSeries.count)
            let strictlyHigher = validSeries.reduce(0) { acc, item in
                acc + (item > safeCurrent + 1e-9 ? 1 : 0)
            }
            let rank = Swift.min(Swift.max(strictlyHigher + 1, 1), count)
            let pct = clamped((Double(count - strictlyHigher) / Double(count)) * 100.0, min: 0.0, max: 100.0)
            return SessionPercentileMetric(
                value: safeCurrent,
                percentile: pct,
                highRank: rank,
                totalSessions: count
            )
        }

        return SessionPercentilesResult(
            totalSessions: total,
            volume: computeMetric(current: snapshot.totalVolumeTenK, series: history.map(\.totalVolumeTenK)),
            premium: computeMetric(current: snapshot.totalPremiumBillions, series: history.map(\.premiumBillions)),
            premiumPerContract: computeMetric(current: snapshot.premiumPerContract, series: history.map(\.premiumPerContract)),
            cpRatio: computeMetric(current: snapshot.overallCPRatio, series: history.map(\.cpRatio)),
            stockShare: computeMetric(current: snapshot.stockLane.sharePct, series: history.map(\.stockSharePct))
        )
    }

    // MARK: - Cross-Day Analytics

    public static func crossDayWindow(
        _ history: [CrossDaySessionPoint],
        range: CrossDayRange
    ) -> [CrossDaySessionPoint] {
        guard history.isEmpty == false else { return [] }
        guard let limit = range.sessionLimit, history.count > limit else {
            return history
        }
        return Array(history.suffix(limit))
    }

    public static func fiveDayStageSummary(_ history: [CrossDaySessionPoint]) -> FiveDayStageSummary {
        guard let latest = history.last else {
            return FiveDayStageSummary(
                startDateISO: "",
                endDateISO: "",
                currentAvgVolTenK: 0,
                priorAvgVolTenK: 0,
                volChangePct: 0,
                currentAvgPremB: 0,
                priorAvgPremB: 0,
                premChangePct: 0,
                currentAvgCP: 1.0,
                priorAvgCP: 1.0,
                cpDelta: 0,
                currentStockSharePct: 50.0,
                priorStockSharePct: 50.0,
                stockShareDeltaPt: 0,
                upSteps: 0,
                totalSteps: 0,
                stageHighDateISO: "",
                stageHighVolTenK: 0,
                stageLowDateISO: "",
                stageLowVolTenK: 0,
                closingRankInStage: 1,
                verdictEN: "Insufficient sessions",
                verdictZH: "样本不足"
            )
        }

        let currentSlice = Array(history.suffix(5))
        let priorEnd = max(0, history.count - currentSlice.count)
        let priorStart = max(0, priorEnd - 5)
        let priorSlice: [CrossDaySessionPoint] = priorStart < priorEnd
            ? Array(history[priorStart..<priorEnd])
            : currentSlice

        let curVol = mean(currentSlice.map(\.totalVolumeTenK))
        let preVol = mean(priorSlice.map(\.totalVolumeTenK))
        let volChg = pctChange(from: preVol, to: curVol)

        let curPrem = mean(currentSlice.map(\.premiumBillions))
        let prePrem = mean(priorSlice.map(\.premiumBillions))
        let premChg = pctChange(from: prePrem, to: curPrem)

        let curCP = mean(currentSlice.map(\.cpRatio))
        let preCP = mean(priorSlice.map(\.cpRatio))
        let cpDelta = finite(curCP - preCP)

        let curStock = mean(currentSlice.map(\.stockSharePct))
        let preStock = mean(priorSlice.map(\.stockSharePct))
        let stockDelta = finite(curStock - preStock)

        var upSteps = 0
        let totalSteps = max(0, currentSlice.count - 1)
        if currentSlice.count >= 2 {
            for idx in 1..<currentSlice.count {
                if currentSlice[idx].totalVolumeTenK >= currentSlice[idx - 1].totalVolumeTenK {
                    upSteps += 1
                }
            }
        }

        let stageHigh = currentSlice.max { $0.totalVolumeTenK < $1.totalVolumeTenK } ?? latest
        let stageLow = currentSlice.min { $0.totalVolumeTenK < $1.totalVolumeTenK } ?? latest
        let higherInStage = currentSlice.filter { $0.totalVolumeTenK > latest.totalVolumeTenK + 1e-9 }.count
        let closingRank = higherInStage + 1

        let verdictEN: String
        let verdictZH: String
        if volChg >= 8.0 && premChg >= 8.0 {
            verdictEN = "Stage expanding"
            verdictZH = "阶段放量升温"
        } else if volChg <= -8.0 && premChg <= -8.0 {
            verdictEN = "Stage cooling"
            verdictZH = "阶段缩量降温"
        } else {
            verdictEN = "Balanced stage rhythm"
            verdictZH = "阶段节奏平稳"
        }

        return FiveDayStageSummary(
            startDateISO: currentSlice.first?.dateISO ?? latest.dateISO,
            endDateISO: latest.dateISO,
            currentAvgVolTenK: curVol,
            priorAvgVolTenK: preVol,
            volChangePct: volChg,
            currentAvgPremB: curPrem,
            priorAvgPremB: prePrem,
            premChangePct: premChg,
            currentAvgCP: curCP,
            priorAvgCP: preCP,
            cpDelta: cpDelta,
            currentStockSharePct: curStock,
            priorStockSharePct: preStock,
            stockShareDeltaPt: stockDelta,
            upSteps: upSteps,
            totalSteps: totalSteps,
            stageHighDateISO: stageHigh.dateISO,
            stageHighVolTenK: finite(stageHigh.totalVolumeTenK),
            stageLowDateISO: stageLow.dateISO,
            stageLowVolTenK: finite(stageLow.totalVolumeTenK),
            closingRankInStage: closingRank,
            verdictEN: verdictEN,
            verdictZH: verdictZH
        )
    }

    public static func shortMidLongRhythm(_ history: [CrossDaySessionPoint]) -> ShortMidLongRhythm {
        func band(window: Int, label: String) -> RhythmBandMetric {
            guard history.isEmpty == false else {
                return RhythmBandMetric(label: label, volDeltaPct: 0, premDeltaPct: 0, cpDelta: 0)
            }
            let current = Array(history.suffix(window))
            let priorEnd = max(0, history.count - current.count)
            let priorStart = max(0, priorEnd - window)
            let prior: [CrossDaySessionPoint] = priorStart < priorEnd
                ? Array(history[priorStart..<priorEnd])
                : current
            let volDelta = pctChange(from: mean(prior.map(\.totalVolumeTenK)), to: mean(current.map(\.totalVolumeTenK)))
            let premDelta = pctChange(from: mean(prior.map(\.premiumBillions)), to: mean(current.map(\.premiumBillions)))
            let cpDelta = finite(mean(current.map(\.cpRatio)) - mean(prior.map(\.cpRatio)))
            return RhythmBandMetric(label: label, volDeltaPct: volDelta, premDeltaPct: premDelta, cpDelta: cpDelta)
        }

        let b5 = band(window: 5, label: "5D")
        let b20 = band(window: 20, label: "20D")
        let b60 = band(window: 60, label: "60D")
        let composite = finite((b5.volDeltaPct + b20.volDeltaPct + b60.volDeltaPct) / 3.0)
        return ShortMidLongRhythm(compositeDeltaPct: composite, band5D: b5, band20D: b20, band60D: b60)
    }

    public static func closingDayConfirmation(_ history: [CrossDaySessionPoint]) -> ClosingDayConfirmation {
        guard let current = history.last else {
            return ClosingDayConfirmation(
                prevDateISO: "",
                currentDateISO: "",
                volDeltaPct: 0,
                premDeltaPct: 0,
                cpDelta: 0,
                prevCP: 1.0,
                currentCP: 1.0,
                stockShareDeltaPt: 0,
                prevStockSharePct: 50.0,
                currentStockSharePct: 50.0,
                premPerContractDeltaPct: 0,
                prevPremPerContract: 0,
                currentPremPerContract: 0,
                confirmedCount: 0,
                verdictEN: "No session data",
                verdictZH: "暂无数据"
            )
        }
        let prev = history.count >= 2 ? history[history.count - 2] : current
        let volDelta = pctChange(from: prev.totalVolumeTenK, to: current.totalVolumeTenK)
        let premDelta = pctChange(from: prev.premiumBillions, to: current.premiumBillions)
        let cpDelta = finite(current.cpRatio - prev.cpRatio)
        let stockDelta = finite(current.stockSharePct - prev.stockSharePct)
        let prevPPC = finite(prev.premiumPerContract)
        let curPPC = finite(current.premiumPerContract)
        let ppcDelta = pctChange(from: prevPPC, to: curPPC)

        var confirmed = 0
        if volDelta > 2.0 { confirmed += 1 }
        if premDelta > 2.0 { confirmed += 1 }
        if cpDelta > 0.05 { confirmed += 1 }
        if ppcDelta > 0.0 { confirmed += 1 }

        let verdictEN: String
        let verdictZH: String
        if confirmed >= 3 {
            verdictEN = "Broad closing confirmation"
            verdictZH = "尾日多维确认升温"
        } else if confirmed == 2 {
            verdictEN = "Balanced closing confirmation"
            verdictZH = "尾日确认平稳"
        } else {
            verdictEN = "Selective / cooling close"
            verdictZH = "尾日信号分化"
        }

        return ClosingDayConfirmation(
            prevDateISO: prev.dateISO,
            currentDateISO: current.dateISO,
            volDeltaPct: volDelta,
            premDeltaPct: premDelta,
            cpDelta: cpDelta,
            prevCP: finite(prev.cpRatio, fallback: 1.0),
            currentCP: finite(current.cpRatio, fallback: 1.0),
            stockShareDeltaPt: stockDelta,
            prevStockSharePct: finite(prev.stockSharePct),
            currentStockSharePct: finite(current.stockSharePct),
            premPerContractDeltaPct: ppcDelta,
            prevPremPerContract: prevPPC,
            currentPremPerContract: curPPC,
            confirmedCount: confirmed,
            verdictEN: verdictEN,
            verdictZH: verdictZH
        )
    }

    public static func rangePosition20D60D(_ history: [CrossDaySessionPoint]) -> RangePositionSummary {
        guard let latest = history.last else {
            return RangePositionSummary(
                rankIn20D: 1,
                count20D: 0,
                position20DPct: 0,
                rankIn60D: 1,
                count60D: 0,
                position60DPct: 0,
                high20DDateISO: "",
                high20DVolTenK: 0,
                low20DDateISO: "",
                low20DVolTenK: 0
            )
        }

        func rangePos(in slice: [CrossDaySessionPoint]) -> (rank: Int, pct: Double) {
            guard slice.isEmpty == false else { return (1, 0.0) }
            let cur = finite(latest.totalVolumeTenK)
            let higher = slice.filter { $0.totalVolumeTenK > cur + 1e-9 }.count
            let rank = higher + 1
            let vols = slice.map(\.totalVolumeTenK).filter { $0.isFinite }
            let hi = vols.max() ?? cur
            let lo = vols.min() ?? cur
            let span = hi - lo
            let pct = span > 1e-6 ? clamped(((cur - lo) / span) * 100.0, min: 0.0, max: 100.0) : 100.0
            return (rank, pct)
        }

        let s20 = Array(history.suffix(20))
        let s60 = Array(history.suffix(60))
        let pos20 = rangePos(in: s20)
        let pos60 = rangePos(in: s60)

        let hi20 = s20.max { $0.totalVolumeTenK < $1.totalVolumeTenK } ?? latest
        let lo20 = s20.min { $0.totalVolumeTenK < $1.totalVolumeTenK } ?? latest

        return RangePositionSummary(
            rankIn20D: pos20.rank,
            count20D: s20.count,
            position20DPct: pos20.pct,
            rankIn60D: pos60.rank,
            count60D: s60.count,
            position60DPct: pos60.pct,
            high20DDateISO: hi20.dateISO,
            high20DVolTenK: finite(hi20.totalVolumeTenK),
            low20DDateISO: lo20.dateISO,
            low20DVolTenK: finite(lo20.totalVolumeTenK)
        )
    }

    // MARK: - Intraday Risk Radar

    public static func intradayRiskRadar(
        buckets: [IntradayBucketMetric],
        top15: [DailyOptionTickerRow]
    ) -> IntradayRiskRadarResult {
        let totalBucketVol = buckets.reduce(0.0) { $0 + max(0.0, finite($1.volumeTenK)) }

        let peakShock = buckets.max { finite($0.deltaVs20DPct) < finite($1.deltaVs20DPct) }
        let peakVol = buckets.max { finite($0.volumeTenK) < finite($1.volumeTenK) }
        let defensiveCP = buckets.min { finite($0.cpRatio, fallback: 99) < finite($1.cpRatio, fallback: 99) }
        let callChase = buckets.max { finite($0.cpRatio) < finite($1.cpRatio) }

        let sortedByVol = buckets.sorted { finite($0.volumeTenK) > finite($1.volumeTenK) }
        let top3Buckets = Array(sortedByVol.prefix(3))
        let top3BucketVol = top3Buckets.reduce(0.0) { $0 + max(0.0, finite($1.volumeTenK)) }
        let top3BucketConc = totalBucketVol > 1e-6 ? clamped((top3BucketVol / totalBucketVol) * 100.0, min: 0.0, max: 100.0) : 0.0

        let sortedTop15 = top15.sorted { $0.intradayTotalTenK > $1.intradayTotalTenK }
        let top15Sum = sortedTop15.reduce(0.0) { $0 + max(0.0, finite($1.intradayTotalTenK)) }
        let top3SymList = Array(sortedTop15.prefix(3))
        let top3SymSum = top3SymList.reduce(0.0) { $0 + max(0.0, finite($1.intradayTotalTenK)) }
        let top3SymConc = top15Sum > 1e-6 ? clamped((top3SymSum / top15Sum) * 100.0, min: 0.0, max: 100.0) : 0.0

        let hotCount = buckets.filter { $0.isHot }.count
        let coolCount = buckets.filter { $0.isCool }.count

        func segmentMetrics(indices: [Int]) -> (sharePct: Double, vs20DPct: Double) {
            var volSum = 0.0
            var avgSum = 0.0
            for idx in indices where idx >= 0 && idx < buckets.count {
                volSum += max(0.0, finite(buckets[idx].volumeTenK))
                avgSum += max(0.0, finite(buckets[idx].avg20DVolumeTenK))
            }
            let share = totalBucketVol > 1e-6 ? clamped((volSum / totalBucketVol) * 100.0, min: 0.0, max: 100.0) : 0.0
            let vs20 = pctChange(from: avgSum, to: volSum)
            return (share, vs20)
        }

        // Open = 09:30 + 10:00 (0, 1); Midday = 12:00 + 12:30 + 13:00 (5, 6, 7); Close = 15:00 + 15:30 (11, 12)
        let openSeg = segmentMetrics(indices: [0, 1])
        let midSeg = segmentMetrics(indices: [5, 6, 7])
        let closeSeg = segmentMetrics(indices: [11, 12])

        let openLeader = top15.max { $0.openHourSharePct < $1.openHourSharePct }
        let midLeader = top15.max { $0.middaySharePct < $1.middaySharePct }
        let closeLiftLeader = top15.max {
            ($0.closeHourSharePct - $0.openHourSharePct) < ($1.closeHourSharePct - $1.openHourSharePct)
        }
        let closeLiftPt = closeLiftLeader.map { finite($0.closeHourSharePct - $0.openHourSharePct) } ?? 0.0

        // Composite 0...100 Intraday Risk Radar Score:
        // Shock component + Hot breadth + CP divergence + Top-3 concentration
        let shockDelta = max(0.0, finite(peakShock?.deltaVs20DPct ?? 0.0))
        let shockComponent = min(35.0, shockDelta * 0.42)
        let breadthComponent = buckets.isEmpty ? 0.0 : (Double(hotCount) / Double(buckets.count)) * 22.0
        let cpSpread = max(0.0, finite((callChase?.cpRatio ?? 1.0) - (defensiveCP?.cpRatio ?? 1.0)))
        let cpComponent = min(18.0, cpSpread * 24.0)
        let concComponent = min(25.0, top3BucketConc * 0.39)
        let rawScore = shockComponent + breadthComponent + cpComponent + concComponent
        let riskScore = min(100, max(0, safeInt(rawScore)))

        let peakShockVol = max(0.0, finite(peakShock?.volumeTenK ?? 0.0))
        let peakShockShare = totalBucketVol > 1e-6 ? clamped((peakShockVol / totalBucketVol) * 100.0, min: 0.0, max: 100.0) : 0.0

        return IntradayRiskRadarResult(
            riskScore: riskScore,
            peakShockSlot: peakShock?.slot ?? "12:30",
            peakShockDeltaPct: finite(peakShock?.deltaVs20DPct ?? 0.0),
            peakShockVolumeTenK: peakShockVol,
            peakShockSharePct: peakShockShare,
            peakVolumeSlot: peakVol?.slot ?? "09:30",
            peakVolumeTenK: max(0.0, finite(peakVol?.volumeTenK ?? 0.0)),
            defensiveCPSlot: defensiveCP?.slot ?? "12:30",
            defensiveCPRatio: finite(defensiveCP?.cpRatio ?? 1.0, fallback: 1.0),
            callChaseSlot: callChase?.slot ?? "11:00",
            callChaseCPRatio: finite(callChase?.cpRatio ?? 1.0, fallback: 1.0),
            top3BucketConcentrationPct: top3BucketConc,
            top3BucketSlots: top3Buckets.map(\.slot),
            top3SymbolConcentrationPct: top3SymConc,
            top3Symbols: top3SymList.map(\.symbol),
            hotBucketCount: hotCount,
            coolBucketCount: coolCount,
            openHourPct: openSeg.sharePct,
            middayPct: midSeg.sharePct,
            closeHourPct: closeSeg.sharePct,
            openVs20DPct: openSeg.vs20DPct,
            middayVs20DPct: midSeg.vs20DPct,
            closeVs20DPct: closeSeg.vs20DPct,
            openingLeadSymbol: openLeader?.symbol ?? "TSLA",
            openingLeadPct: finite(openLeader?.openHourSharePct ?? 0.0),
            middayHoldSymbol: midLeader?.symbol ?? "VIX",
            middayHoldPct: finite(midLeader?.middaySharePct ?? 0.0),
            closingLiftSymbol: closeLiftLeader?.symbol ?? "ANT",
            closingLiftPt: closeLiftPt
        )
    }

    // MARK: - Rotation Analytics

    public static func rotationAnalytics(rows: [DailyOptionTickerRow]) -> RotationAnalyticsResult {
        let total = rows.count
        var bothWarming: [DailyOptionTickerRow] = []
        var premiumFirst: [DailyOptionTickerRow] = []
        var volumeFirst: [DailyOptionTickerRow] = []
        var bothCooling: [DailyOptionTickerRow] = []

        for row in rows {
            switch row.quadrant {
            case .bothWarming: bothWarming.append(row)
            case .premiumFirst: premiumFirst.append(row)
            case .volumeFirst: volumeFirst.append(row)
            case .bothCooling: bothCooling.append(row)
            }
        }

        bothWarming.sort { finite($0.volDelta20DPct) > finite($1.volDelta20DPct) }
        premiumFirst.sort { finite($0.premDelta20DPct) > finite($1.premDelta20DPct) }
        volumeFirst.sort { finite($0.volDelta20DPct) > finite($1.volDelta20DPct) }
        bothCooling.sort { finite($0.volDelta20DPct) < finite($1.volDelta20DPct) }

        let warmCount = bothWarming.count + volumeFirst.count
        let coolCount = premiumFirst.count + bothCooling.count
        let netBreadth = warmCount - coolCount
        let breadthPct = total > 0 ? clamped((Double(warmCount) / Double(total)) * 100.0, min: 0.0, max: 100.0) : 0.0
        let confirmRate = warmCount > 0 ? clamped((Double(bothWarming.count) / Double(warmCount)) * 100.0, min: 0.0, max: 100.0) : 0.0
        let sameDir = bothWarming.count + bothCooling.count

        // Acceleration spread = premDelta20DPct - volDelta20DPct
        let premLead = rows.max {
            finite($0.premDelta20DPct - $0.volDelta20DPct) < finite($1.premDelta20DPct - $1.volDelta20DPct)
        }
        let volLead = rows.min {
            finite($0.premDelta20DPct - $0.volDelta20DPct) < finite($1.premDelta20DPct - $1.volDelta20DPct)
        }
        let premSpread = premLead.map { finite($0.premDelta20DPct - $0.volDelta20DPct) } ?? 0.0
        let volSpread = volLead.map { finite($0.premDelta20DPct - $0.volDelta20DPct) } ?? 0.0

        let premFastCount = rows.filter { finite($0.premDelta20DPct - $0.volDelta20DPct) >= 20.0 }.count
        let volFastCount = rows.filter { finite($0.premDelta20DPct - $0.volDelta20DPct) <= -20.0 }.count

        let callLead = rows.max { finite($0.cpRatio) < finite($1.cpRatio) }
        let putDefenseLead = rows.min { finite($0.cpRatio, fallback: 999) < finite($1.cpRatio, fallback: 999) }

        let warmingRanked = rows
            .filter { $0.isWarming }
            .sorted { finite($0.volDelta20DPct) > finite($1.volDelta20DPct) }
        let coolingRanked = rows
            .filter { $0.isWarming == false }
            .sorted { finite($0.volDelta20DPct) < finite($1.volDelta20DPct) }

        return RotationAnalyticsResult(
            totalCount: total,
            warmCount: warmCount,
            coolCount: coolCount,
            netBreadth: netBreadth,
            breadthPct: breadthPct,
            bothWarming: bothWarming,
            premiumFirst: premiumFirst,
            volumeFirst: volumeFirst,
            bothCooling: bothCooling,
            capitalConfirmationRatePct: confirmRate,
            sameDirectionCount: sameDir,
            premiumFastCount: premFastCount,
            volumeFastCount: volFastCount,
            premiumAccelerationLeader: premLead,
            premiumAccelerationSpreadPt: premSpread,
            volumeAccelerationLeader: volLead,
            volumeAccelerationSpreadPt: volSpread,
            callLead: callLead,
            putDefenseLead: putDefenseLead,
            warmingRanked: warmingRanked,
            coolingRanked: coolingRanked
        )
    }

    // MARK: - Wave A Quantitative Analytics (Flow Intelligence, Trails, Centroids, Peer Rank, Cumulative Intraday)

    public static func flowIntelligenceSummary(entries: [OptionFlowEntry]) -> FlowIntelligenceSummary {
        guard entries.isEmpty == false else {
            return FlowIntelligenceSummary(
                totalNotionalMillions: 0.0,
                netBullBearMillions: 0.0,
                sweepSharePct: 0.0,
                averageTicketMillions: 0.0,
                institutionalBlockCount: 0,
                aggressiveSweepCount: 0,
                leapPositioningCount: 0,
                zeroDTEScalpCount: 0
            )
        }

        var totalNotional = 0.0
        var netBullBear = 0.0
        var sweepNotional = 0.0
        var blockCount = 0
        var sweepCount = 0
        var leapCount = 0
        var zeroDTECount = 0

        for entry in entries {
            let prem = max(0.0, finite(entry.premiumMillions))
            totalNotional += prem
            netBullBear += entry.isBullish ? prem : -prem

            if prem >= 250.0 {
                blockCount += 1
            }
            if entry.orderType == .sweep {
                sweepCount += 1
                sweepNotional += prem
            }
            if entry.expiryBucket == .leap {
                leapCount += 1
            }
            if entry.expiryBucket == .dte0 {
                zeroDTECount += 1
            }
        }

        let safeTotal = max(0.0, finite(totalNotional))
        let sweepShare = safeTotal > 1e-6
            ? clamped((sweepNotional / safeTotal) * 100.0, min: 0.0, max: 100.0)
            : 0.0
        let avgTicket = finite(safeTotal / Double(entries.count))

        return FlowIntelligenceSummary(
            totalNotionalMillions: safeTotal,
            netBullBearMillions: finite(netBullBear),
            sweepSharePct: sweepShare,
            averageTicketMillions: max(0.0, avgTicket),
            institutionalBlockCount: blockCount,
            aggressiveSweepCount: sweepCount,
            leapPositioningCount: leapCount,
            zeroDTEScalpCount: zeroDTECount
        )
    }

    public static func rotationVelocityTrails(rows: [DailyOptionTickerRow]) -> [RotationVelocityTrail] {
        guard rows.isEmpty == false else { return [] }

        var trails: [RotationVelocityTrail] = []
        trails.reserveCapacity(rows.count)

        for row in rows {
            let curVol = clamped(row.volDelta20DPct, min: -99.0, max: 2000.0)
            let curPrem = clamped(row.premDelta20DPct, min: -99.0, max: 5000.0)
            let validSpark = row.sparkline60D.filter { $0.isFinite && $0 > 0.0 }

            let vol0: Double
            let prem0: Double
            let vol1: Double
            let prem1: Double

            if validSpark.count >= 3 {
                let n = validSpark.count
                let vCurr = validSpark[n - 1]
                let v1 = validSpark[n - 2]
                let v0 = validSpark[n - 3]

                let denom = max(0.05, 1.0 + (curVol / 100.0))
                let impliedBase20 = max(1e-4, finite(vCurr / denom, fallback: vCurr))
                let rawVol0 = clamped(((v0 - impliedBase20) / impliedBase20) * 100.0, min: -95.0, max: 2000.0)
                let rawVol1 = clamped(((v1 - impliedBase20) / impliedBase20) * 100.0, min: -95.0, max: 2000.0)

                vol0 = clamped(rawVol0 * 0.85 + curVol * 0.15, min: -99.0, max: 2000.0)
                vol1 = clamped(rawVol1 * 0.65 + curVol * 0.35, min: -99.0, max: 2000.0)

                let premSpread = finite(curPrem - curVol)
                prem0 = clamped(vol0 + premSpread * 0.35, min: -99.0, max: 5000.0)
                prem1 = clamped(vol1 + premSpread * 0.68, min: -99.0, max: 5000.0)
            } else {
                vol0 = clamped(curVol * 0.40, min: -99.0, max: 2000.0)
                prem0 = clamped(curPrem * 0.35, min: -99.0, max: 5000.0)
                vol1 = clamped(curVol * 0.72, min: -99.0, max: 2000.0)
                prem1 = clamped(curPrem * 0.68, min: -99.0, max: 5000.0)
            }

            let p0 = RotationTrailPoint(volDeltaPct: vol0, premDeltaPct: prem0)
            let p1 = RotationTrailPoint(volDeltaPct: vol1, premDeltaPct: prem1)
            let p2 = RotationTrailPoint(volDeltaPct: curVol, premDeltaPct: curPrem)

            let seg1 = finite(hypot(p1.volDeltaPct - p0.volDeltaPct, p1.premDeltaPct - p0.premDeltaPct))
            let seg2 = finite(hypot(p2.volDeltaPct - p1.volDeltaPct, p2.premDeltaPct - p1.premDeltaPct))
            let velocity = max(0.0, finite(seg1 + seg2))

            trails.append(
                RotationVelocityTrail(
                    id: row.symbol,
                    symbol: row.symbol,
                    lane: row.lane,
                    points: [p0, p1, p2],
                    velocityMagnitude: velocity
                )
            )
        }

        return trails.sorted { lhs, rhs in
            if lhs.velocityMagnitude != rhs.velocityMagnitude {
                return lhs.velocityMagnitude > rhs.velocityMagnitude
            }
            return lhs.symbol < rhs.symbol
        }
    }

    public static func laneCentroids(rows: [DailyOptionTickerRow]) -> [LaneCentroid] {
        guard rows.isEmpty == false else { return [] }

        var centroids: [LaneCentroid] = []
        centroids.reserveCapacity(OptionAssetLane.allCases.count)

        for lane in OptionAssetLane.allCases {
            let laneRows = rows.filter { $0.lane == lane }
            guard laneRows.isEmpty == false else { continue }

            var weightSum = 0.0
            var weightedVolSum = 0.0
            var weightedPremSum = 0.0

            for row in laneRows {
                let w = max(0.0, finite(row.volumeTenK))
                let v = finite(row.volDelta20DPct)
                let p = finite(row.premDelta20DPct)
                weightSum += w
                weightedVolSum += w * v
                weightedPremSum += w * p
            }

            let avgVol: Double
            let avgPrem: Double
            if weightSum > 1e-6 {
                avgVol = finite(weightedVolSum / weightSum)
                avgPrem = finite(weightedPremSum / weightSum)
            } else {
                avgVol = mean(laneRows.map { finite($0.volDelta20DPct) })
                avgPrem = mean(laneRows.map { finite($0.premDelta20DPct) })
            }

            centroids.append(
                LaneCentroid(
                    lane: lane,
                    avgVolDeltaPct: avgVol,
                    avgPremDeltaPct: avgPrem,
                    count: laneRows.count
                )
            )
        }

        return centroids
    }

    public static func peerRelativeRank(
        for row: DailyOptionTickerRow,
        in rows: [DailyOptionTickerRow]
    ) -> PeerRelativeSummary {
        var peers = rows.filter { $0.lane == row.lane }
        if peers.contains(where: { $0.symbol.caseInsensitiveCompare(row.symbol) == .orderedSame }) == false {
            peers.append(row)
        }

        let count = max(1, peers.count)

        func percentileRank(target: Double, values: [Double]) -> Double {
            let safeTarget = finite(target)
            let strictlyHigher = values.reduce(0) { acc, item in
                acc + (finite(item) > safeTarget + 1e-9 ? 1 : 0)
            }
            return clamped((Double(count - strictlyHigher) / Double(count)) * 100.0, min: 0.0, max: 100.0)
        }

        let targetVol = finite(row.volumeTenK)
        let strictlyHigherVol = peers.reduce(0) { acc, peer in
            acc + (finite(peer.volumeTenK) > targetVol + 1e-9 ? 1 : 0)
        }
        let laneRank = Swift.min(Swift.max(strictlyHigherVol + 1, 1), count)

        return PeerRelativeSummary(
            lane: row.lane,
            laneRank: laneRank,
            laneCount: count,
            volumePercentile: percentileRank(target: row.volumeTenK, values: peers.map(\.volumeTenK)),
            cpPercentile: percentileRank(target: row.cpRatio, values: peers.map(\.cpRatio)),
            leapPercentile: percentileRank(target: row.leapCPRatio, values: peers.map(\.leapCPRatio)),
            lotSizePercentile: percentileRank(target: Double(row.avgLotSize), values: peers.map { Double($0.avgLotSize) })
        )
    }

    public static func cumulativeIntradayProfile(
        buckets: [IntradayBucketMetric]
    ) -> [CumulativeIntradayPoint] {
        guard buckets.isEmpty == false else { return [] }

        let todayVols = buckets.map { max(0.0, finite($0.volumeTenK)) }
        let avg20Vols = buckets.map { max(0.0, finite($0.avg20DVolumeTenK)) }
        let todayTotal = todayVols.reduce(0.0, +)
        let avg20Total = avg20Vols.reduce(0.0, +)

        var points: [CumulativeIntradayPoint] = []
        points.reserveCapacity(buckets.count)

        var runningToday = 0.0
        var runningAvg20 = 0.0
        var prevTodayPct = 0.0
        var prevAvg20Pct = 0.0

        for (idx, bucket) in buckets.enumerated() {
            runningToday += todayVols[idx]
            runningAvg20 += avg20Vols[idx]

            let isLast = (idx == buckets.count - 1)
            let todayPct: Double
            if todayTotal > 1e-6 {
                todayPct = isLast
                    ? 100.0
                    : clamped((runningToday / todayTotal) * 100.0, min: prevTodayPct, max: 100.0)
            } else {
                todayPct = 0.0
            }

            let avg20Pct: Double
            if avg20Total > 1e-6 {
                avg20Pct = isLast
                    ? 100.0
                    : clamped((runningAvg20 / avg20Total) * 100.0, min: prevAvg20Pct, max: 100.0)
            } else {
                avg20Pct = 0.0
            }

            let spread = finite(todayPct - avg20Pct)
            prevTodayPct = todayPct
            prevAvg20Pct = avg20Pct

            points.append(
                CumulativeIntradayPoint(
                    slot: bucket.slot,
                    todayCumulativePct: todayPct,
                    avg20DCumulativePct: avg20Pct,
                    spreadPct: spread
                )
            )
        }

        return points
    }

    // MARK: - Flow Filtering & Row Sorting

    public static func filterFlow(
        _ entries: [OptionFlowEntry],
        includeSymbols: Set<String> = [],
        excludeSymbols: Set<String> = [],
        minPremiumM: Double = 0.0,
        expiry: ExpiryBucket? = nil,
        strategyTag: OptionStrategyTag? = nil,
        orderType: FlowOrderType? = nil,
        bias: FlowBiasFilter = .all,
        searchQuery: String = ""
    ) -> [OptionFlowEntry] {
        let normalizedInclude = Set(
            includeSymbols
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
                .filter { $0.isEmpty == false }
        )
        let normalizedExclude = Set(
            excludeSymbols
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
                .filter { $0.isEmpty == false }
        )
        let safeMinPrem = max(0.0, finite(minPremiumM))
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        return entries.filter { entry in
            let sym = entry.symbol.uppercased()
            if normalizedInclude.isEmpty == false, normalizedInclude.contains(sym) == false {
                return false
            }
            if normalizedExclude.contains(sym) {
                return false
            }
            if finite(entry.premiumMillions) < safeMinPrem {
                return false
            }
            if let expiry, entry.expiryBucket != expiry {
                return false
            }
            if let strategyTag, entry.strategyTag != strategyTag {
                return false
            }
            if let orderType, entry.orderType != orderType {
                return false
            }
            switch bias {
            case .all: break
            case .bullish: if entry.isBullish == false { return false }
            case .bearish: if entry.isBullish { return false }
            }
            if trimmedQuery.isEmpty == false {
                let hay = "\(sym) \(entry.strategyText.uppercased()) \(entry.contractTicker.uppercased()) \(entry.strategyTag.titleEN.uppercased()) \(entry.orderType.titleEN.uppercased())"
                if hay.contains(trimmedQuery) == false {
                    return false
                }
            }
            return true
        }
    }

    public static func sortRows(
        _ rows: [DailyOptionTickerRow],
        by key: ReportSortKey,
        ascending: Bool = false
    ) -> [DailyOptionTickerRow] {
        rows.sorted { lhs, rhs in
            let lv: Double
            let rv: Double
            switch key {
            case .rank:
                // Rank #1 is smallest integer; default (ascending == false) places #1 first.
                if lhs.rank != rhs.rank {
                    return ascending ? (lhs.rank > rhs.rank) : (lhs.rank < rhs.rank)
                }
                return lhs.symbol < rhs.symbol
            case .volume:
                lv = finite(lhs.volumeTenK)
                rv = finite(rhs.volumeTenK)
            case .premium:
                lv = finite(lhs.premiumMillions)
                rv = finite(rhs.premiumMillions)
            case .cpRatio:
                lv = finite(lhs.cpRatio)
                rv = finite(rhs.cpRatio)
            case .leapCPRatio:
                lv = finite(lhs.leapCPRatio)
                rv = finite(rhs.leapCPRatio)
            case .avgLotSize:
                lv = Double(lhs.avgLotSize)
                rv = Double(rhs.avgLotSize)
            case .volDelta20D:
                lv = finite(lhs.volDelta20DPct)
                rv = finite(rhs.volDelta20DPct)
            case .premDelta20D:
                lv = finite(lhs.premDelta20DPct)
                rv = finite(rhs.premDelta20DPct)
            }
            if lv != rv {
                return ascending ? (lv < rv) : (lv > rv)
            }
            return lhs.symbol < rhs.symbol
        }
    }

    // MARK: - Black-Scholes Pricing & Strategy Payoff Lab

    public static func blackScholesPriceAndGreeks(
        spot: Double,
        strike: Double,
        timeYears: Double,
        rate: Double = 0.0425,
        iv: Double,
        isCall: Bool
    ) -> BlackScholesResult {
        let s = max(1e-4, finite(spot, fallback: 100.0))
        let k = max(1e-4, finite(strike, fallback: s))
        let t = max(0.0, finite(timeYears, fallback: 0.0))
        let r = clamped(rate, min: -0.10, max: 0.50, fallback: 0.0425)
        let sigma = clamped(iv, min: 0.005, max: 5.0, fallback: 0.30)

        let intrinsic = isCall ? max(0.0, s - k) : max(0.0, k - s)

        // At or near expiration: return exact intrinsic & step delta
        if t <= 1e-6 {
            let stepDelta: Double
            if isCall {
                stepDelta = s > k ? 1.0 : (s < k ? 0.0 : 0.5)
            } else {
                stepDelta = s < k ? -1.0 : (s > k ? 0.0 : -0.5)
            }
            return BlackScholesResult(
                price: intrinsic,
                delta: stepDelta,
                gamma: 0.0,
                thetaDaily: 0.0,
                vegaPer1PctIV: 0.0,
                intrinsicValue: intrinsic,
                timeValue: 0.0
            )
        }

        let sqrtT = sqrt(t)
        let sigmaSqrtT = sigma * sqrtT
        let d1 = (log(s / k) + (r + 0.5 * sigma * sigma) * t) / sigmaSqrtT
        let d2 = d1 - sigmaSqrtT
        let discount = exp(-r * t)

        let nd1 = normalCDF(d1)
        let nd2 = normalCDF(d2)
        let pdfD1 = normalPDF(d1)

        let price: Double
        let delta: Double
        let thetaAnnual: Double

        if isCall {
            price = max(intrinsic, s * nd1 - k * discount * nd2)
            delta = nd1
            thetaAnnual = -(s * pdfD1 * sigma) / (2.0 * sqrtT) - r * k * discount * nd2
        } else {
            let nMinusD1 = normalCDF(-d1)
            let nMinusD2 = normalCDF(-d2)
            price = max(intrinsic, k * discount * nMinusD2 - s * nMinusD1)
            delta = nd1 - 1.0
            thetaAnnual = -(s * pdfD1 * sigma) / (2.0 * sqrtT) + r * k * discount * nMinusD2
        }

        let gamma = finite(pdfD1 / (s * sigmaSqrtT))
        let thetaDaily = finite(thetaAnnual / 365.0)
        let vegaPer1Pct = finite((s * pdfD1 * sqrtT) / 100.0)
        let safePrice = finite(price, fallback: intrinsic)
        let timeVal = max(0.0, safePrice - intrinsic)

        return BlackScholesResult(
            price: safePrice,
            delta: clamped(delta, min: -1.0, max: 1.0),
            gamma: max(0.0, gamma),
            thetaDaily: thetaDaily,
            vegaPer1PctIV: max(0.0, vegaPer1Pct),
            intrinsicValue: intrinsic,
            timeValue: timeVal
        )
    }

    public static func payoffCurve(
        legs: [OptionPayoffLeg],
        spot: Double,
        steps: Int = 81,
        rate: Double = 0.0425
    ) -> PayoffCurveResult {
        let safeSpot = max(0.5, finite(spot, fallback: 100.0))
        let count = max(11, min(201, steps))
        guard legs.isEmpty == false else {
            return PayoffCurveResult(
                points: [],
                breakEvens: [],
                maxProfit: 0,
                maxLoss: 0,
                netDebitOrCredit: 0,
                netDelta: 0,
                netGamma: 0,
                netThetaDaily: 0,
                netVega: 0,
                isMaxProfitUnlimited: false,
                isMaxLossUnlimited: false
            )
        }

        let strikes = legs.map { max(0.5, finite($0.strike, fallback: safeSpot)) }
        let minStrike = strikes.min() ?? safeSpot
        let maxStrike = strikes.max() ?? safeSpot
        let lowerBound = max(0.25, min(safeSpot * 0.72, minStrike * 0.80))
        let upperBound = max(safeSpot * 1.28, maxStrike * 1.20)
        let span = max(1.0, upperBound - lowerBound)

        var points: [PayoffCurvePoint] = []
        points.reserveCapacity(count)

        var netDebit = 0.0
        var netDelta = 0.0
        var netGamma = 0.0
        var netTheta = 0.0
        var netVega = 0.0
        var netCallTailSlope = 0.0

        for leg in legs {
            let qty = Double(max(1, leg.contracts)) * 100.0
            let sign: Double = leg.isLong ? 1.0 : -1.0
            let prem = max(0.0, finite(leg.premium))
            netDebit += sign * prem * qty
            if leg.isCall {
                netCallTailSlope += sign * qty
            }
            let bsAtSpot = blackScholesPriceAndGreeks(
                spot: safeSpot,
                strike: leg.strike,
                timeYears: max(0.0, finite(leg.dteDays)) / 365.0,
                rate: rate,
                iv: leg.impliedVol,
                isCall: leg.isCall
            )
            netDelta += sign * bsAtSpot.delta * qty
            netGamma += sign * bsAtSpot.gamma * qty
            netTheta += sign * bsAtSpot.thetaDaily * qty
            netVega += sign * bsAtSpot.vegaPer1PctIV * qty
        }

        for idx in 0..<count {
            let frac = Double(idx) / Double(count - 1)
            let px = lowerBound + frac * span
            var expPnL = 0.0
            var curPnL = 0.0

            for leg in legs {
                let qty = Double(max(1, leg.contracts)) * 100.0
                let sign: Double = leg.isLong ? 1.0 : -1.0
                let k = max(0.25, finite(leg.strike, fallback: safeSpot))
                let prem = max(0.0, finite(leg.premium))
                let intrinsic = leg.isCall ? max(0.0, px - k) : max(0.0, k - px)
                expPnL += sign * (intrinsic - prem) * qty

                let bs = blackScholesPriceAndGreeks(
                    spot: px,
                    strike: k,
                    timeYears: max(0.0, finite(leg.dteDays)) / 365.0,
                    rate: rate,
                    iv: leg.impliedVol,
                    isCall: leg.isCall
                )
                curPnL += sign * (bs.price - prem) * qty
            }

            points.append(
                PayoffCurvePoint(
                    underlyingPrice: finite(px),
                    expirationPnL: finite(expPnL),
                    currentPnL: finite(curPnL)
                )
            )
        }

        // Detect zero-crossing breakeven prices by linear interpolation
        var breakEvens: [Double] = []
        if points.count >= 2 {
            for idx in 1..<points.count {
                let p0 = points[idx - 1]
                let p1 = points[idx]
                let y0 = p0.expirationPnL
                let y1 = p1.expirationPnL
                if abs(y0) < 1e-4 {
                    breakEvens.append(p0.underlyingPrice)
                } else if (y0 < 0 && y1 > 0) || (y0 > 0 && y1 < 0) {
                    let denom = y1 - y0
                    if abs(denom) > 1e-9 {
                        let t = -y0 / denom
                        let cross = p0.underlyingPrice + t * (p1.underlyingPrice - p0.underlyingPrice)
                        if cross.isFinite {
                            breakEvens.append(cross)
                        }
                    }
                }
            }
        }
        // Deduplicate closely spaced breakevens
        var uniqueBE: [Double] = []
        for be in breakEvens.sorted() {
            if let last = uniqueBE.last, abs(be - last) < 0.05 { continue }
            uniqueBE.append(be)
        }

        let maxProfit = points.map(\.expirationPnL).max() ?? 0.0
        let maxLoss = points.map(\.expirationPnL).min() ?? 0.0

        return PayoffCurveResult(
            points: points,
            breakEvens: uniqueBE,
            maxProfit: finite(maxProfit),
            maxLoss: finite(maxLoss),
            netDebitOrCredit: finite(netDebit),
            netDelta: finite(netDelta),
            netGamma: finite(netGamma),
            netThetaDaily: finite(netTheta),
            netVega: finite(netVega),
            isMaxProfitUnlimited: netCallTailSlope > 1e-6,
            isMaxLossUnlimited: netCallTailSlope < -1e-6
        )
    }

    // MARK: - Wave B Quantitative Surface & Scenario Lab (OI Walls, GEX, Max Pain, IV Smile, T+N Scenario)

    public static func optionChainSurfaceAnalytics(
        chain: [OptionContractChainItem],
        spot: Double
    ) -> OptionChainSurfaceResult {
        let validItems = chain.filter { $0.strike.isFinite && $0.strike > 0.0 }
        guard validItems.isEmpty == false else {
            let fallbackSpot = (spot.isFinite && spot > 0.0) ? spot : 0.0
            return OptionChainSurfaceResult(
                strikes: [],
                maxPainStrike: fallbackSpot,
                callWallStrike: fallbackSpot,
                putWallStrike: fallbackSpot,
                gammaFlipStrike: fallbackSpot,
                totalNetGEXMillions: 0.0,
                putCallOIRatio: 0.0,
                atmIVPct: 0.0,
                skew25DeltaPct: 0.0
            )
        }

        let safeSpot: Double
        if spot.isFinite && spot > 0.0 {
            safeSpot = spot
        } else if let refSpot = validItems.first(where: { $0.underlyingPrice.isFinite && $0.underlyingPrice > 0.0 })?.underlyingPrice {
            safeSpot = refSpot
        } else {
            let sortedStrikes = validItems.map(\.strike).sorted()
            safeSpot = sortedStrikes[sortedStrikes.count / 2]
        }

        // Dealer Net GEX in $M: (callGamma * callOI - putGamma * putOI) * 100 * spot^2 * 0.01 / 1e6
        let gexScale = finite((safeSpot * safeSpot) / 1_000_000.0)

        struct StrikeAccumulator {
            let strike: Double
            var callOI: Int = 0
            var putOI: Int = 0
            var netGEXMillions: Double = 0.0
            var callIVWeightedSum: Double = 0.0
            var callIVWeight: Double = 0.0
            var putIVWeightedSum: Double = 0.0
            var putIVWeight: Double = 0.0
            var callAbsDeltaSum: Double = 0.0
            var callDeltaCount: Int = 0
            var putAbsDeltaSum: Double = 0.0
            var putDeltaCount: Int = 0
        }

        var bucketsByKey: [Int64: StrikeAccumulator] = [:]
        bucketsByKey.reserveCapacity(validItems.count)

        for item in validItems {
            let clampedStrike = clamped(item.strike, min: 0.0001, max: 1_000_000_000.0)
            let key = Int64((clampedStrike * 10_000.0).rounded())
            let canonicalStrike = Double(key) / 10_000.0

            var acc = bucketsByKey[key] ?? StrikeAccumulator(strike: canonicalStrike)
            let oi = max(0, item.openInterest)
            let gamma = max(0.0, finite(item.gamma))
            let gexContrib = finite(gamma * Double(oi) * gexScale)

            let normalizedIV: Double?
            if item.impliedVol.isFinite && item.impliedVol > 0.0 {
                let pct = item.impliedVol <= 5.0 ? (item.impliedVol * 100.0) : item.impliedVol
                normalizedIV = clamped(pct, min: 0.0, max: 300.0)
            } else {
                normalizedIV = nil
            }
            let ivWeight = Double(max(1, oi))
            let absDelta = item.delta.isFinite ? abs(item.delta) : 0.0

            if item.isCall {
                acc.callOI += oi
                acc.netGEXMillions = finite(acc.netGEXMillions + gexContrib)
                if let iv = normalizedIV {
                    acc.callIVWeightedSum += iv * ivWeight
                    acc.callIVWeight += ivWeight
                }
                if absDelta > 0.001 && absDelta < 0.999 {
                    acc.callAbsDeltaSum += absDelta
                    acc.callDeltaCount += 1
                }
            } else {
                acc.putOI += oi
                acc.netGEXMillions = finite(acc.netGEXMillions - gexContrib)
                if let iv = normalizedIV {
                    acc.putIVWeightedSum += iv * ivWeight
                    acc.putIVWeight += ivWeight
                }
                if absDelta > 0.001 && absDelta < 0.999 {
                    acc.putAbsDeltaSum += absDelta
                    acc.putDeltaCount += 1
                }
            }

            bucketsByKey[key] = acc
        }

        let sortedKeys = bucketsByKey.keys.sorted()
        var strikes: [StrikeWallMetric] = []
        var avgCallDeltas: [Double?] = []
        var avgPutDeltas: [Double?] = []
        strikes.reserveCapacity(sortedKeys.count)
        avgCallDeltas.reserveCapacity(sortedKeys.count)
        avgPutDeltas.reserveCapacity(sortedKeys.count)

        var totalCallOI = 0
        var totalPutOI = 0
        var totalNetGEX = 0.0

        for key in sortedKeys {
            guard let acc = bucketsByKey[key] else { continue }
            let callIV: Double? = acc.callIVWeight > 0.0
                ? clamped(acc.callIVWeightedSum / acc.callIVWeight, min: 0.0, max: 300.0)
                : nil
            let putIV: Double? = acc.putIVWeight > 0.0
                ? clamped(acc.putIVWeightedSum / acc.putIVWeight, min: 0.0, max: 300.0)
                : nil
            let metric = StrikeWallMetric(
                strike: acc.strike,
                callOI: acc.callOI,
                putOI: acc.putOI,
                netGEXMillions: finite(acc.netGEXMillions),
                callIV: callIV,
                putIV: putIV
            )
            strikes.append(metric)
            avgCallDeltas.append(acc.callDeltaCount > 0 ? (acc.callAbsDeltaSum / Double(acc.callDeltaCount)) : nil)
            avgPutDeltas.append(acc.putDeltaCount > 0 ? (acc.putAbsDeltaSum / Double(acc.putDeltaCount)) : nil)

            totalCallOI += acc.callOI
            totalPutOI += acc.putOI
            totalNetGEX = finite(totalNetGEX + metric.netGEXMillions)
        }

        guard let firstMetric = strikes.first, let lastMetric = strikes.last else {
            return OptionChainSurfaceResult(
                strikes: [],
                maxPainStrike: safeSpot,
                callWallStrike: safeSpot,
                putWallStrike: safeSpot,
                gammaFlipStrike: safeSpot,
                totalNetGEXMillions: 0.0,
                putCallOIRatio: 0.0,
                atmIVPct: 0.0,
                skew25DeltaPct: 0.0
            )
        }

        // Call Wall & Put Wall (highest OI, tie-breaking by proximity to spot then lower strike)
        var bestCallWall = firstMetric
        var bestPutWall = firstMetric
        for m in strikes {
            let mDist = abs(m.strike - safeSpot)
            let callBestDist = abs(bestCallWall.strike - safeSpot)
            if m.callOI > bestCallWall.callOI
                || (m.callOI == bestCallWall.callOI && mDist < callBestDist - 1e-9) {
                bestCallWall = m
            }
            let putBestDist = abs(bestPutWall.strike - safeSpot)
            if m.putOI > bestPutWall.putOI
                || (m.putOI == bestPutWall.putOI && mDist < putBestDist - 1e-9) {
                bestPutWall = m
            }
        }

        // Max Pain: strike S minimizing sum_k [max(0, S - K) * callOI + max(0, K - S) * putOI]
        var maxPainStrike = firstMetric.strike
        var bestPayout = Double.greatestFiniteMagnitude
        for candidate in strikes {
            let s = candidate.strike
            var payout = 0.0
            for other in strikes {
                if s > other.strike {
                    payout += (s - other.strike) * Double(other.callOI)
                } else if other.strike > s {
                    payout += (other.strike - s) * Double(other.putOI)
                }
            }
            let candDist = abs(s - safeSpot)
            let bestDist = abs(maxPainStrike - safeSpot)
            if payout < bestPayout - 1e-6
                || (abs(payout - bestPayout) <= 1e-6 && candDist < bestDist - 1e-9) {
                bestPayout = payout
                maxPainStrike = s
            }
        }

        // Gamma Flip: interpolated zero-crossing of Net GEX closest to spot, clamped to [minStrike, maxStrike]
        let minStrike = firstMetric.strike
        let maxStrike = lastMetric.strike
        var zeroCrossings: [Double] = []
        if strikes.count >= 2 {
            for idx in 0..<(strikes.count - 1) {
                let g0 = strikes[idx].netGEXMillions
                let g1 = strikes[idx + 1].netGEXMillions
                if (g0 < 0.0 && g1 > 0.0) || (g0 > 0.0 && g1 < 0.0) {
                    let denom = g1 - g0
                    if abs(denom) > 1e-12 {
                        let frac = clamped(-g0 / denom, min: 0.0, max: 1.0)
                        let cross = strikes[idx].strike + frac * (strikes[idx + 1].strike - strikes[idx].strike)
                        if cross.isFinite {
                            zeroCrossings.append(cross)
                        }
                    }
                }
            }
            for idx in 1..<(strikes.count - 1) {
                let g = strikes[idx].netGEXMillions
                if abs(g) <= 1e-9 {
                    let prevG = strikes[idx - 1].netGEXMillions
                    let nextG = strikes[idx + 1].netGEXMillions
                    if (prevG < 0.0 && nextG > 0.0) || (prevG > 0.0 && nextG < 0.0) {
                        zeroCrossings.append(strikes[idx].strike)
                    }
                }
            }
        }

        let rawGammaFlip: Double
        if let closestCross = zeroCrossings.min(by: { abs($0 - safeSpot) < abs($1 - safeSpot) }) {
            rawGammaFlip = closestCross
        } else {
            // No sign flip: select strike whose net GEX is nearest zero (tie-break by spot proximity)
            var nearestZero = firstMetric
            for m in strikes {
                let absM = abs(m.netGEXMillions)
                let absBest = abs(nearestZero.netGEXMillions)
                if absM < absBest - 1e-9
                    || (abs(absM - absBest) <= 1e-9 && abs(m.strike - safeSpot) < abs(nearestZero.strike - safeSpot) - 1e-9) {
                    nearestZero = m
                }
            }
            rawGammaFlip = nearestZero.strike
        }
        let gammaFlipStrike = clamped(rawGammaFlip, min: minStrike, max: maxStrike, fallback: safeSpot)

        // Put / Call OI Ratio
        let putCallOIRatio: Double
        if totalCallOI > 0 {
            putCallOIRatio = clamped(Double(totalPutOI) / Double(totalCallOI), min: 0.0, max: 999.0)
        } else {
            putCallOIRatio = 0.0
        }

        // ATM IV (%): closest strike to spot having at least one valid IV
        var atmIVPct = 0.0
        var bestATMDist = Double.greatestFiniteMagnitude
        for m in strikes {
            let candidateIV: Double?
            if let cIV = m.callIV, let pIV = m.putIV {
                candidateIV = (cIV + pIV) * 0.5
            } else if let cIV = m.callIV {
                candidateIV = cIV
            } else if let pIV = m.putIV {
                candidateIV = pIV
            } else {
                candidateIV = nil
            }
            if let iv = candidateIV {
                let dist = abs(m.strike - safeSpot)
                if dist < bestATMDist - 1e-9 {
                    bestATMDist = dist
                    atmIVPct = clamped(iv, min: 0.0, max: 300.0)
                }
            }
        }

        // 25-Delta Skew (% pts): OTM Put IV (~25Δ) minus OTM Call IV (~25Δ)
        var otmPutIV: Double?
        var otmPutHasDelta = false
        var otmPutScore = Double.greatestFiniteMagnitude
        let putMoneynessTarget = safeSpot * 0.95

        var otmCallIV: Double?
        var otmCallHasDelta = false
        var otmCallScore = Double.greatestFiniteMagnitude
        let callMoneynessTarget = safeSpot * 1.05

        for idx in 0..<strikes.count {
            let m = strikes[idx]
            if m.strike < safeSpot - 1e-9, let pIV = m.putIV {
                if let pDelta = avgPutDeltas[idx] {
                    let score = abs(pDelta - 0.25)
                    if otmPutHasDelta == false || score < otmPutScore - 1e-9 {
                        otmPutHasDelta = true
                        otmPutScore = score
                        otmPutIV = pIV
                    }
                } else if otmPutHasDelta == false {
                    let score = abs(m.strike - putMoneynessTarget)
                    if score < otmPutScore - 1e-9 {
                        otmPutScore = score
                        otmPutIV = pIV
                    }
                }
            }

            if m.strike > safeSpot + 1e-9, let cIV = m.callIV {
                if let cDelta = avgCallDeltas[idx] {
                    let score = abs(cDelta - 0.25)
                    if otmCallHasDelta == false || score < otmCallScore - 1e-9 {
                        otmCallHasDelta = true
                        otmCallScore = score
                        otmCallIV = cIV
                    }
                } else if otmCallHasDelta == false {
                    let score = abs(m.strike - callMoneynessTarget)
                    if score < otmCallScore - 1e-9 {
                        otmCallScore = score
                        otmCallIV = cIV
                    }
                }
            }
        }

        let skew25DeltaPct: Double
        if let pIV = otmPutIV, let cIV = otmCallIV {
            skew25DeltaPct = clamped(pIV - cIV, min: -200.0, max: 200.0)
        } else {
            skew25DeltaPct = 0.0
        }

        return OptionChainSurfaceResult(
            strikes: strikes,
            maxPainStrike: finite(maxPainStrike, fallback: safeSpot),
            callWallStrike: finite(bestCallWall.strike, fallback: safeSpot),
            putWallStrike: finite(bestPutWall.strike, fallback: safeSpot),
            gammaFlipStrike: finite(gammaFlipStrike, fallback: safeSpot),
            totalNetGEXMillions: finite(totalNetGEX),
            putCallOIRatio: finite(putCallOIRatio),
            atmIVPct: finite(atmIVPct),
            skew25DeltaPct: finite(skew25DeltaPct)
        )
    }

    public static func payoffCurveWithScenario(
        legs: [OptionPayoffLeg],
        spot: Double,
        ivShiftPct: Double,
        daysElapsed: Double,
        steps: Int = 64,
        rate: Double = 0.042
    ) -> PayoffCurveResult {
        let safeSpot = max(0.5, finite(spot, fallback: 100.0))
        let count = max(11, min(201, steps))
        guard legs.isEmpty == false else {
            return PayoffCurveResult(
                points: [],
                breakEvens: [],
                maxProfit: 0,
                maxLoss: 0,
                netDebitOrCredit: 0,
                netDelta: 0,
                netGamma: 0,
                netThetaDaily: 0,
                netVega: 0,
                isMaxProfitUnlimited: false,
                isMaxLossUnlimited: false
            )
        }

        let safeIVShift = clamped(ivShiftPct, min: -100.0, max: 300.0, fallback: 0.0)
        let safeDaysElapsed = max(0.0, finite(daysElapsed, fallback: 0.0))
        let safeRate = clamped(rate, min: -0.10, max: 0.50, fallback: 0.042)

        let strikes = legs.map { max(0.5, finite($0.strike, fallback: safeSpot)) }
        let minStrike = strikes.min() ?? safeSpot
        let maxStrike = strikes.max() ?? safeSpot
        let lowerBound = max(0.25, min(safeSpot * 0.72, minStrike * 0.80))
        let upperBound = max(safeSpot * 1.28, maxStrike * 1.20)
        let span = max(1.0, upperBound - lowerBound)

        var points: [PayoffCurvePoint] = []
        points.reserveCapacity(count)

        var netDebit = 0.0
        var netDelta = 0.0
        var netGamma = 0.0
        var netTheta = 0.0
        var netVega = 0.0
        var netCallTailSlope = 0.0

        for leg in legs {
            let qty = Double(max(1, leg.contracts)) * 100.0
            let sign: Double = leg.isLong ? 1.0 : -1.0
            let prem = max(0.0, finite(leg.premium))
            let baseIV = leg.impliedVol.isFinite ? leg.impliedVol : 0.35
            let effectiveIV = clamped(max(0.05, baseIV + safeIVShift / 100.0), min: 0.05, max: 5.0)
            let remainingDTE = max(0.0, max(0.0, finite(leg.dteDays)) - safeDaysElapsed)

            netDebit += sign * prem * qty
            if leg.isCall {
                netCallTailSlope += sign * qty
            }
            let bsAtSpot = blackScholesPriceAndGreeks(
                spot: safeSpot,
                strike: leg.strike,
                timeYears: remainingDTE / 365.0,
                rate: safeRate,
                iv: effectiveIV,
                isCall: leg.isCall
            )
            netDelta += sign * bsAtSpot.delta * qty
            netGamma += sign * bsAtSpot.gamma * qty
            netTheta += sign * bsAtSpot.thetaDaily * qty
            netVega += sign * bsAtSpot.vegaPer1PctIV * qty
        }

        for idx in 0..<count {
            let frac = Double(idx) / Double(count - 1)
            let px = lowerBound + frac * span
            var expPnL = 0.0
            var curPnL = 0.0

            for leg in legs {
                let qty = Double(max(1, leg.contracts)) * 100.0
                let sign: Double = leg.isLong ? 1.0 : -1.0
                let k = max(0.25, finite(leg.strike, fallback: safeSpot))
                let prem = max(0.0, finite(leg.premium))
                let intrinsic = leg.isCall ? max(0.0, px - k) : max(0.0, k - px)
                expPnL += sign * (intrinsic - prem) * qty

                let baseIV = leg.impliedVol.isFinite ? leg.impliedVol : 0.35
                let effectiveIV = clamped(max(0.05, baseIV + safeIVShift / 100.0), min: 0.05, max: 5.0)
                let remainingDTE = max(0.0, max(0.0, finite(leg.dteDays)) - safeDaysElapsed)

                let bs = blackScholesPriceAndGreeks(
                    spot: px,
                    strike: k,
                    timeYears: remainingDTE / 365.0,
                    rate: safeRate,
                    iv: effectiveIV,
                    isCall: leg.isCall
                )
                curPnL += sign * (bs.price - prem) * qty
            }

            points.append(
                PayoffCurvePoint(
                    underlyingPrice: finite(px),
                    expirationPnL: finite(expPnL),
                    currentPnL: finite(curPnL)
                )
            )
        }

        var breakEvens: [Double] = []
        if points.count >= 2 {
            for idx in 1..<points.count {
                let p0 = points[idx - 1]
                let p1 = points[idx]
                let y0 = p0.expirationPnL
                let y1 = p1.expirationPnL
                if abs(y0) < 1e-4 {
                    breakEvens.append(p0.underlyingPrice)
                } else if (y0 < 0 && y1 > 0) || (y0 > 0 && y1 < 0) {
                    let denom = y1 - y0
                    if abs(denom) > 1e-9 {
                        let t = -y0 / denom
                        let cross = p0.underlyingPrice + t * (p1.underlyingPrice - p0.underlyingPrice)
                        if cross.isFinite {
                            breakEvens.append(cross)
                        }
                    }
                }
            }
        }
        var uniqueBE: [Double] = []
        for be in breakEvens.sorted() {
            if let last = uniqueBE.last, abs(be - last) < 0.05 { continue }
            uniqueBE.append(be)
        }

        let maxProfit = points.map(\.expirationPnL).max() ?? 0.0
        let maxLoss = points.map(\.expirationPnL).min() ?? 0.0

        return PayoffCurveResult(
            points: points,
            breakEvens: uniqueBE,
            maxProfit: finite(maxProfit),
            maxLoss: finite(maxLoss),
            netDebitOrCredit: finite(netDebit),
            netDelta: finite(netDelta),
            netGamma: finite(netGamma),
            netThetaDaily: finite(netTheta),
            netVega: finite(netVega),
            isMaxProfitUnlimited: netCallTailSlope > 1e-6,
            isMaxLossUnlimited: netCallTailSlope < -1e-6
        )
    }

    // MARK: - Watchlist Desk Aggregate Telemetry & Trading Journal Markdown (v1.08)

    public static func deskAggregateMetrics(
        desk: WatchlistDesk,
        rows: [DailyOptionTickerRow]
    ) -> DeskAggregateMetrics {
        var targetSymbols = Set<String>()
        targetSymbols.reserveCapacity(desk.symbols.count)
        for raw in desk.symbols {
            let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            if clean.isEmpty == false {
                targetSymbols.insert(clean)
            }
        }

        guard targetSymbols.isEmpty == false, rows.isEmpty == false else {
            return DeskAggregateMetrics(
                deskID: desk.id,
                matchedCount: 0,
                totalVolumeTenK: 0.0,
                totalPremiumMillions: 0.0,
                weightedCPRatio: 0.0,
                warmingCount: 0,
                warmingBreadthPct: 0.0,
                topMoverSymbol: "",
                topMoverDeltaPct: 0.0
            )
        }

        var seenMatched = Set<String>()
        var matched: [DailyOptionTickerRow] = []
        matched.reserveCapacity(min(targetSymbols.count, rows.count))
        for row in rows {
            let sym = row.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard targetSymbols.contains(sym), seenMatched.insert(sym).inserted else { continue }
            matched.append(row)
        }

        guard matched.isEmpty == false else {
            return DeskAggregateMetrics(
                deskID: desk.id,
                matchedCount: 0,
                totalVolumeTenK: 0.0,
                totalPremiumMillions: 0.0,
                weightedCPRatio: 0.0,
                warmingCount: 0,
                warmingBreadthPct: 0.0,
                topMoverSymbol: "",
                topMoverDeltaPct: 0.0
            )
        }

        var totalVol = 0.0
        var totalPrem = 0.0
        var weightedCPSum = 0.0
        var cpWeightTotal = 0.0
        var simpleCPSum = 0.0
        var simpleCPCount = 0
        var warmingCount = 0

        var bestMoverSymbol = ""
        var bestMoverDelta = 0.0
        var bestMoverAbsDelta = -1.0
        var bestMoverVol = -1.0

        for row in matched {
            let vol = max(0.0, finite(row.volumeTenK))
            let prem = max(0.0, finite(row.premiumMillions))
            let delta = finite(row.volDelta20DPct)
            let absDelta = abs(delta)

            totalVol += vol
            totalPrem += prem

            if row.cpRatio.isFinite && row.cpRatio >= 0.0 {
                let safeCP = row.cpRatio
                simpleCPSum += safeCP
                simpleCPCount += 1
                if vol > 0.0 {
                    weightedCPSum += vol * safeCP
                    cpWeightTotal += vol
                }
            }

            if row.volDelta20DPct.isFinite && row.volDelta20DPct > 0.0 {
                warmingCount += 1
            }

            let cleanSym = row.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            let isBetterMover: Bool
            if absDelta > bestMoverAbsDelta + 1e-9 {
                isBetterMover = true
            } else if abs(absDelta - bestMoverAbsDelta) <= 1e-9 {
                if delta > bestMoverDelta + 1e-9 {
                    isBetterMover = true
                } else if abs(delta - bestMoverDelta) <= 1e-9 {
                    if vol > bestMoverVol + 1e-9 {
                        isBetterMover = true
                    } else if abs(vol - bestMoverVol) <= 1e-9 {
                        isBetterMover = bestMoverSymbol.isEmpty || cleanSym < bestMoverSymbol
                    } else {
                        isBetterMover = false
                    }
                } else {
                    isBetterMover = false
                }
            } else {
                isBetterMover = false
            }

            if isBetterMover {
                bestMoverSymbol = cleanSym
                bestMoverDelta = delta
                bestMoverAbsDelta = absDelta
                bestMoverVol = vol
            }
        }

        let weightedCP: Double
        if cpWeightTotal > 1e-9 {
            weightedCP = max(0.0, finite(weightedCPSum / cpWeightTotal))
        } else if simpleCPCount > 0 {
            weightedCP = max(0.0, finite(simpleCPSum / Double(simpleCPCount)))
        } else {
            weightedCP = 0.0
        }

        let breadthPct = clamped(
            (Double(warmingCount) / Double(matched.count)) * 100.0,
            min: 0.0,
            max: 100.0
        )

        return DeskAggregateMetrics(
            deskID: desk.id,
            matchedCount: matched.count,
            totalVolumeTenK: max(0.0, finite(totalVol)),
            totalPremiumMillions: max(0.0, finite(totalPrem)),
            weightedCPRatio: weightedCP,
            warmingCount: warmingCount,
            warmingBreadthPct: breadthPct,
            topMoverSymbol: bestMoverSymbol,
            topMoverDeltaPct: finite(bestMoverDelta)
        )
    }

    public static func formatTradingJournalMarkdown(
        snapshot: OptionUniverseSnapshot,
        notes: [SymbolNote],
        desks: [WatchlistDesk],
        languageIsChinese: Bool
    ) -> String {
        func sanitizeCell(_ text: String) -> String {
            text
                .replacingOccurrences(of: "|", with: "/")
                .replacingOccurrences(of: "\r\n", with: " ")
                .replacingOccurrences(of: "\n", with: " ")
                .replacingOccurrences(of: "\r", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var lines: [String] = []
        let trimmedDate = snapshot.dateISO.trimmingCharacters(in: .whitespacesAndNewlines)
        let dateLabel = trimmedDate.isEmpty ? "N/A" : trimmedDate

        let totalVolStr = safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: languageIsChinese)
        let totalPremStr = safeFormatPremium(billions: snapshot.totalPremiumBillions)
        let overallCPStr = safeFormatCP(snapshot.overallCPRatio)
        let vsPrevStr = safeFormatPct(snapshot.volumeVsPrevPct)
        let vs20DStr = safeFormatPct(snapshot.volumeVs20DPct)

        let idxShare = String(format: "%.1f%%", clamped(snapshot.indexLane.sharePct, min: 0.0, max: 100.0))
        let etfShare = String(format: "%.1f%%", clamped(snapshot.etfLane.sharePct, min: 0.0, max: 100.0))
        let stkShare = String(format: "%.1f%%", clamped(snapshot.stockLane.sharePct, min: 0.0, max: 100.0))

        if languageIsChinese {
            lines.append("# KZG 期权简报 · 交易复盘笔记 (\(dateLabel))")
            lines.append("")
            lines.append("> 数据源：\(snapshot.dataSource.titleZH) · 版本：\(snapshot.dataVersionLabel)")
            lines.append("")
            lines.append("## 市场总线摘要")
            lines.append("- **全市场成交量**：\(totalVolStr)（较前日 \(vsPrevStr) · 较20日均 \(vs20DStr)）")
            lines.append("- **权利金名义金额**：\(totalPremStr) · **全市场 C/P**：\(overallCPStr)")
            lines.append("- **通道结构**：指数 \(idxShare) (C/P \(safeFormatCP(snapshot.indexLane.cpRatio))) | ETF \(etfShare) (C/P \(safeFormatCP(snapshot.etfLane.cpRatio))) | 个股 \(stkShare) (C/P \(safeFormatCP(snapshot.stockLane.cpRatio)))")
            let headline = snapshot.digest.headlineZH.trimmingCharacters(in: .whitespacesAndNewlines)
            if headline.isEmpty == false {
                lines.append("- **当日定调**：\(headline)")
            }
        } else {
            lines.append("# OptionBrief · Trading Journal (\(dateLabel))")
            lines.append("")
            lines.append("> Source: \(snapshot.dataSource.titleEN) · Dataset: \(snapshot.dataVersionLabel)")
            lines.append("")
            lines.append("## Session Market Tape")
            lines.append("- **Total Volume**: \(totalVolStr) (vs Prior \(vsPrevStr) · vs 20D \(vs20DStr))")
            lines.append("- **Total Premium**: \(totalPremStr) · **Overall C/P**: \(overallCPStr)")
            lines.append("- **Lane Split**: Index \(idxShare) (C/P \(safeFormatCP(snapshot.indexLane.cpRatio))) | ETF \(etfShare) (C/P \(safeFormatCP(snapshot.etfLane.cpRatio))) | Single Stock \(stkShare) (C/P \(safeFormatCP(snapshot.stockLane.cpRatio)))")
            let headline = snapshot.digest.headlineEN.trimmingCharacters(in: .whitespacesAndNewlines)
            if headline.isEmpty == false {
                lines.append("- **Session Headline**: \(headline)")
            }
        }

        // Watchlist Desks Telemetry Summary
        lines.append("")
        lines.append(languageIsChinese ? "## 自选观察席位汇总" : "## Watchlist Desks Summary")
        if desks.isEmpty {
            lines.append(languageIsChinese ? "_暂无自定义观察席位。_" : "_No custom watchlist desks configured._")
        } else {
            if languageIsChinese {
                lines.append("| 席位 | 匹配标的 | 总成交量 | 总权利金 | 加权 C/P | 升温广度 | 异动领跑 |")
            } else {
                lines.append("| Desk | Matched | Total Vol | Premium | Wtd C/P | Warming Breadth | Top Mover |")
            }
            lines.append("| :--- | :---: | :---: | :---: | :---: | :---: | :--- |")

            let rankedRows = snapshot.allRankedRows
            for desk in desks {
                let m = deskAggregateMetrics(desk: desk, rows: rankedRows)
                let cleanName = sanitizeCell(desk.name)
                let displayName = cleanName.isEmpty ? (languageIsChinese ? "未命名席位" : "Untitled Desk") : cleanName
                let volCol = safeFormatVolumeTenK(m.totalVolumeTenK, isChinese: languageIsChinese)
                let premCol = safeFormatPremium(millions: m.totalPremiumMillions)
                let cpCol = safeFormatCP(m.weightedCPRatio)
                let breadthCol = String(format: "%.0f%% (%d/%d)", m.warmingBreadthPct, m.warmingCount, m.matchedCount)
                let moverCol = m.topMoverSymbol.isEmpty
                    ? "—"
                    : "\(m.topMoverSymbol) \(safeFormatPct(m.topMoverDeltaPct))"
                lines.append("| \(displayName) | \(m.matchedCount)/\(desk.symbols.count) | \(volCol) | \(premCol) | \(cpCol) | \(breadthCol) | \(moverCol) |")
            }
        }

        // Symbol Research Notes
        lines.append("")
        lines.append(languageIsChinese ? "## 标的个人研究笔记" : "## Symbol Research Notes")

        let validNotes = notes
            .compactMap { note -> (symbol: String, text: String)? in
                let sym = note.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                let body = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard sym.isEmpty == false, body.isEmpty == false else { return nil }
                return (symbol: sym, text: body)
            }
            .sorted { $0.symbol < $1.symbol }

        if validNotes.isEmpty {
            lines.append(
                languageIsChinese
                    ? "_本交易日暂无已保存的标的笔记。可在标的聚焦页或 iPad 右侧透视台记录复盘观点。_"
                    : "_No saved symbol notes yet. Add thesis notes from any Symbol Focus sheet or the iPad Inspector pane._"
            )
        } else {
            for item in validNotes {
                if let row = snapshot.row(for: item.symbol) {
                    let volStr = safeFormatVolumeTenK(row.volumeTenK, isChinese: languageIsChinese)
                    let premStr = safeFormatPremium(millions: row.premiumMillions)
                    let cpStr = safeFormatCP(row.cpRatio)
                    let deltaStr = safeFormatPct(row.volDelta20DPct)
                    if languageIsChinese {
                        lines.append("### \(item.symbol) — 成交量 \(volStr) · 权利金 \(premStr) · C/P \(cpStr) · 较20日 \(deltaStr)")
                    } else {
                        lines.append("### \(item.symbol) — Vol \(volStr) · Prem \(premStr) · C/P \(cpStr) · 20D \(deltaStr)")
                    }
                } else {
                    lines.append("### \(item.symbol)")
                }
                lines.append(item.text)
                lines.append("")
            }
        }

        lines.append("---")
        lines.append(
            languageIsChinese
                ? "_由 OptionBrief（KZG 期权简报）本地生成 · 仅供期权市场微结构研究与复盘记录，不构成投资建议。_"
                : "_Generated locally by OptionBrief (KZG Option House) · For informational options microstructure research only; not investment advice._"
        )

        return lines.joined(separator: "\n")
    }

    // MARK: - Safe Formatters

    public static func safeFormatVolumeTenK(_ value: Double, isChinese: Bool = false) -> String {
        let safe = max(0.0, finite(value))
        let formatted = formatNumberWithCommas(safe, decimals: 1)
        return isChinese ? "\(formatted)万" : "\(formatted) x10k"
    }

    public static func safeFormatPremium(millions: Double) -> String {
        let safe = finite(millions)
        let absVal = abs(safe)
        let sign = safe < 0 ? "-" : ""
        if absVal >= 1000.0 {
            return String(format: "%@$%.1fB", sign, absVal / 1000.0)
        }
        if absVal >= 1.0 {
            return String(format: "%@$%.1fM", sign, absVal)
        }
        return String(format: "%@$%.0fK", sign, absVal * 1000.0)
    }

    public static func safeFormatPremium(billions: Double) -> String {
        safeFormatPremium(millions: finite(billions) * 1000.0)
    }

    public static func safeFormatPct(
        _ value: Double,
        decimals: Int = 1,
        showPlus: Bool = true
    ) -> String {
        let safe = finite(value)
        let places = min(max(decimals, 0), 4)
        let prefix = (showPlus && safe > 0.0) ? "+" : ""
        let absFormatted = formatNumberWithCommas(abs(safe), decimals: places)
        let sign = safe < 0.0 ? "-" : prefix
        return "\(sign)\(absFormatted)%"
    }

    public static func safeFormatCP(_ value: Double) -> String {
        let safe = max(0.0, finite(value))
        return String(format: "%.2f", safe)
    }

    public static func safeFormatCurrency(_ value: Double, decimals: Int = 2) -> String {
        let safe = finite(value)
        let places = min(max(decimals, 0), 4)
        let sign = safe < 0.0 ? "-" : ""
        return "\(sign)$\(formatNumberWithCommas(abs(safe), decimals: places))"
    }

    // MARK: - Private Math Helpers

    private static func mean(_ values: [Double]) -> Double {
        let valid = values.filter { $0.isFinite }
        guard valid.isEmpty == false else { return 0.0 }
        return valid.reduce(0.0, +) / Double(valid.count)
    }

    private static func pctChange(from prior: Double, to current: Double) -> Double {
        let safePrior = finite(prior)
        let safeCurrent = finite(current)
        guard abs(safePrior) > 1e-6 else { return 0.0 }
        return finite(((safeCurrent - safePrior) / abs(safePrior)) * 100.0)
    }

    private static func normalPDF(_ x: Double) -> Double {
        guard x.isFinite else { return 0.0 }
        let invSqrt2Pi = 0.3989422804014327
        return invSqrt2Pi * exp(-0.5 * x * x)
    }

    /// Abramowitz & Stegun formula 7.1.26 approximation (error < 7.5e-8).
    private static func normalCDF(_ x: Double) -> Double {
        guard x.isFinite else { return x.sign == .minus ? 0.0 : 1.0 }
        let z = abs(x) / sqrt(2.0)
        let t = 1.0 / (1.0 + 0.3275911 * z)
        let poly = t * (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))))
        let erfApprox = 1.0 - poly * exp(-z * z)
        let result = x >= 0.0 ? 0.5 * (1.0 + erfApprox) : 0.5 * (1.0 - erfApprox)
        return clamped(result, min: 0.0, max: 1.0)
    }

    private static func formatNumberWithCommas(_ value: Double, decimals: Int) -> String {
        let safe = finite(value)
        let raw = String(format: "%.\(decimals)f", safe)
        let parts = raw.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let intPart = String(parts.first ?? "0")
        let fracPart = parts.count > 1 ? String(parts[1]) : nil

        let negative = intPart.hasPrefix("-")
        let digits = negative ? String(intPart.dropFirst()) : intPart
        var grouped = ""
        grouped.reserveCapacity(digits.count + digits.count / 3)
        for (idx, ch) in digits.reversed().enumerated() {
            if idx > 0 && idx % 3 == 0 {
                grouped.append(",")
            }
            grouped.append(ch)
        }
        let intGrouped = (negative ? "-" : "") + String(grouped.reversed())
        if let fracPart, decimals > 0 {
            return "\(intGrouped).\(fracPart)"
        }
        return intGrouped
    }
}
