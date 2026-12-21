import Foundation
import SwiftUI
import UIKit
import XCTest
@testable import OptionBrief

final class OptionBriefTests: XCTestCase {

    // MARK: - Ephemeral Test Helpers

    private static func makeIsolatedDefaults() throws -> (defaults: UserDefaults, suiteName: String) {
        let suiteName = "com.kzg.optionbrief.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    private static func cleanupDefaults(_ suiteName: String) {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
        if let suite = UserDefaults(suiteName: suiteName) {
            suite.removePersistentDomain(forName: suiteName)
        }
    }

    private func makeTempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("OptionBriefTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static func makeIsolatedKeychainService() -> String {
        "com.kzg.optionbrief.tests.kc.\(UUID().uuidString)"
    }

    private func makeSyntheticRow(
        rank: Int = 1,
        symbol: String = "TEST",
        lane: OptionAssetLane = .singleStock,
        volumeTenK: Double = 100.0,
        premiumMillions: Double = 250.0,
        cpRatio: Double = 1.50,
        leapCPRatio: Double = 1.40,
        avgLotSize: Int = 10,
        tradeCountTenK: Double = 10.0,
        topContract: String = "1218.C.100",
        topContractDTE: String = "0DTE",
        topContractSide: OptionContractSide = .call,
        topContractStrike: Double = 100.0,
        volDelta20DPct: Double = 20.0,
        premDelta20DPct: Double = 30.0,
        cpAvg90D: Double = 1.25,
        percentile90D: Double = 80.0,
        farDatedSharePct: Double = 22.0,
        lotSizePercentile: Double = 55.0,
        sparkline60D: [Double] = [80.0, 90.0, 100.0],
        intraday13Slots: [Double] = [10, 9, 8, 7, 7, 6, 8, 6, 5, 6, 7, 9, 12]
    ) -> DailyOptionTickerRow {
        DailyOptionTickerRow(
            rank: rank,
            symbol: symbol,
            lane: lane,
            volumeTenK: volumeTenK,
            premiumMillions: premiumMillions,
            cpRatio: cpRatio,
            leapCPRatio: leapCPRatio,
            avgLotSize: avgLotSize,
            tradeCountTenK: tradeCountTenK,
            topContract: topContract,
            topContractDTE: topContractDTE,
            topContractSide: topContractSide,
            topContractStrike: topContractStrike,
            volDelta20DPct: volDelta20DPct,
            premDelta20DPct: premDelta20DPct,
            cpAvg90D: cpAvg90D,
            percentile90D: percentile90D,
            farDatedSharePct: farDatedSharePct,
            lotSizePercentile: lotSizePercentile,
            sparkline60D: sparkline60D,
            intraday13Slots: intraday13Slots
        )
    }

    private func makeSessionPoint(
        dateISO: String,
        vol: Double,
        premB: Double,
        cp: Double = 1.30,
        stockShare: Double = 52.0
    ) -> CrossDaySessionPoint {
        CrossDaySessionPoint(
            dateISO: dateISO,
            totalVolumeTenK: vol,
            premiumBillions: premB,
            cpRatio: cp,
            indexSharePct: 40.0,
            etfSharePct: max(0.0, 100.0 - 40.0 - stockShare),
            stockSharePct: stockShare,
            openHourPct: 22.0,
            middayPct: 19.0,
            closeHourPct: 16.5,
            validRowsCount: 2_500_000,
            topLeaderSymbol: "SPY"
        )
    }

    private func makeUTCDate(year: Int, month: Int, day: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        return try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
    }

    // MARK: - 1. Baseline & 576-Session Archive Integrity

    func testBaselineDateRangeAndExact576Sessions() {
        XCTAssertEqual(EmbeddedOptionBaseline.earliestDateISO, "2024-05-17")
        XCTAssertEqual(EmbeddedOptionBaseline.latestDateISO, "2026-12-18")

        let history = EmbeddedOptionBaseline.allSessionHistory
        let dates = EmbeddedOptionBaseline.allSessionDatesISO
        XCTAssertEqual(history.count, 576)
        XCTAssertEqual(dates.count, 576)
        XCTAssertEqual(dates.first, "2024-05-17")
        XCTAssertEqual(dates.last, "2026-12-18")
        XCTAssertEqual(Set(dates).count, 576)

        for idx in 1..<dates.count {
            XCTAssertLessThan(dates[idx - 1], dates[idx], "Session dates must be strictly ascending")
        }
        for pt in history {
            XCTAssertTrue(pt.totalVolumeTenK.isFinite && pt.totalVolumeTenK > 0)
            XCTAssertTrue(pt.premiumBillions.isFinite && pt.premiumBillions > 0)
            XCTAssertTrue(pt.cpRatio.isFinite && pt.cpRatio > 0)
            XCTAssertTrue(pt.premiumPerContract.isFinite && pt.premiumPerContract > 0)
            XCTAssertGreaterThan(pt.validRowsCount, 0)
        }
    }

    func testDefaultSnapshotExact20261218KPIs() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        XCTAssertEqual(snap.dateISO, "2026-12-18")
        XCTAssertEqual(snap.dataSource, .embeddedBaseline)
        XCTAssertEqual(snap.dataVersionLabel, "23_DATA_Minute_Aggregate")
        XCTAssertEqual(snap.validRowsCount, 3_398_851)
        XCTAssertEqual(snap.totalVolumeTenK, 8_575.8, accuracy: 0.01)
        XCTAssertEqual(snap.totalTradesTenK, 1_404.2, accuracy: 0.01)
        XCTAssertEqual(snap.volumeVsPrevPct, 17.2, accuracy: 0.01)
        XCTAssertEqual(snap.volumeVs20DPct, 30.9, accuracy: 0.01)
        XCTAssertEqual(snap.totalPremiumBillions, 57.2, accuracy: 0.01)
        XCTAssertEqual(snap.overallCPRatio, 1.55, accuracy: 0.001)
        XCTAssertEqual(snap.crossDayHistory.count, 576)
    }

    func testDefaultSnapshotLaneBreakdownAndComputedShares() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        XCTAssertEqual(snap.indexLane.sharePct, 41.0, accuracy: 0.01)
        XCTAssertEqual(snap.indexLane.cpRatio, 1.20, accuracy: 0.001)
        XCTAssertEqual(snap.indexLane.premiumBillions, 29.1, accuracy: 0.01)
        XCTAssertEqual(snap.indexLane.volumeTenK, 3_516.1, accuracy: 0.01)

        XCTAssertEqual(snap.etfLane.sharePct, 7.8, accuracy: 0.01)
        XCTAssertEqual(snap.etfLane.cpRatio, 1.29, accuracy: 0.001)
        XCTAssertEqual(snap.etfLane.premiumBillions, 3.0, accuracy: 0.01)
        XCTAssertEqual(snap.etfLane.volumeTenK, 668.9, accuracy: 0.01)

        XCTAssertEqual(snap.stockLane.sharePct, 51.1, accuracy: 0.01)
        XCTAssertEqual(snap.stockLane.cpRatio, 1.99, accuracy: 0.001)
        XCTAssertEqual(snap.stockLane.premiumBillions, 25.1, accuracy: 0.01)
        XCTAssertEqual(snap.stockLane.volumeTenK, 4_382.2, accuracy: 0.01)

        XCTAssertEqual(snap.dominantLane.lane, .singleStock)
        XCTAssertEqual(snap.stockPremiumSharePct + snap.hedgePremiumSharePct, 100.0, accuracy: 0.001)
        XCTAssertEqual(snap.stockPremiumSharePct, (25.1 / 57.2) * 100.0, accuracy: 0.05)
        XCTAssertGreaterThanOrEqual(snap.hedgeLaneCPRatio, 1.20)
        XCTAssertLessThanOrEqual(snap.hedgeLaneCPRatio, 1.29)
    }

    func testDefaultSnapshotUniverseCounts38RankedAnd40Known() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        XCTAssertEqual(snap.indexRows.count, 3)
        XCTAssertEqual(snap.etfRows.count, 10)
        XCTAssertEqual(snap.stockRows.count, 25)
        XCTAssertEqual(snap.allRankedRows.count, 38)
        XCTAssertEqual(snap.extraHeatmapRows.count, 2)
        XCTAssertEqual(snap.allKnownRows.count, 40)

        XCTAssertEqual(snap.indexRows.map(\.symbol), ["SPY", "QQQ", "IWM"])
        XCTAssertEqual(snap.extraHeatmapRows.map(\.symbol), ["SPXW", "VIX"])
        XCTAssertEqual(Set(snap.allKnownRows.map(\.symbol)).count, 40)

        for (idx, row) in snap.indexRows.enumerated() {
            XCTAssertEqual(row.rank, idx + 1)
            XCTAssertEqual(row.lane, .index)
        }
        for (idx, row) in snap.etfRows.enumerated() {
            XCTAssertEqual(row.rank, idx + 1)
            XCTAssertEqual(row.lane, .etf)
        }
        for (idx, row) in snap.stockRows.enumerated() {
            XCTAssertEqual(row.rank, idx + 1)
            XCTAssertEqual(row.lane, .singleStock)
        }
    }

    func testDefaultSnapshotAnchorExtremesAndLookup() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        XCTAssertEqual(snap.premiumAnchorRow?.symbol, "QQQ")
        XCTAssertEqual(snap.premiumAnchorRow?.premiumMillions ?? 0, 3700.0, accuracy: 0.01)
        XCTAssertEqual(snap.cpExtremeRow?.symbol, "RIOT")
        XCTAssertEqual(snap.cpExtremeRow?.cpRatio ?? 0, 17.14, accuracy: 0.001)

        XCTAssertEqual(snap.row(for: "nvda")?.volumeTenK ?? 0, 670.4, accuracy: 0.01)
        XCTAssertEqual(snap.row(for: "  spxw  ")?.symbol, "SPXW")
        XCTAssertEqual(snap.row(for: "vix")?.symbol, "VIX")
        XCTAssertNil(snap.row(for: "UNKNOWN_TICKER"))
    }

    func testDefaultSnapshotIntraday13BucketsAnd15x13Heatmap() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        XCTAssertEqual(snap.intradayBuckets.count, 13)
        XCTAssertEqual(snap.intradayBuckets.map(\.slot), IntradayBucketMetric.allSlots)
        XCTAssertEqual(snap.intradayBuckets.first?.volumeTenK ?? 0, 1049.1, accuracy: 0.01)
        XCTAssertEqual(snap.intradayBuckets.last?.volumeTenK ?? 0, 790.4, accuracy: 0.01)

        let top15 = snap.intradayHeatmapTop15
        XCTAssertEqual(top15.count, 15)
        XCTAssertEqual(top15.first?.symbol, "SPY")
        XCTAssertTrue(top15.contains(where: { $0.symbol == "SPXW" }))
        XCTAssertTrue(top15.contains(where: { $0.symbol == "VIX" }))

        for row in snap.allKnownRows {
            XCTAssertEqual(row.intraday13Slots.count, 13)
            XCTAssertEqual(row.sparkline60D.count, 60)
            XCTAssertTrue(row.intraday13Slots.allSatisfy { $0.isFinite && $0 >= 0 })
            XCTAssertTrue(row.sparkline60D.allSatisfy { $0.isFinite && $0 > 0 })
        }
    }

    func testDefaultSnapshot28FlowsCoverAll15Tags8TypesAnd5Expiries() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let flows = snap.flowEntries
        XCTAssertEqual(flows.count, 28)
        XCTAssertEqual(Set(flows.map(\.id)).count, 28)

        let coveredTags = Set(flows.map(\.strategyTag))
        let coveredTypes = Set(flows.map(\.orderType))
        let coveredExpiries = Set(flows.map(\.expiryBucket))

        XCTAssertEqual(coveredTags, Set(OptionStrategyTag.allCases))
        XCTAssertEqual(coveredTypes, Set(FlowOrderType.allCases))
        XCTAssertEqual(coveredExpiries, Set(ExpiryBucket.allCases))
        XCTAssertTrue(flows.contains(where: { $0.isBullish }))
        XCTAssertTrue(flows.contains(where: { $0.isBullish == false }))
    }

    func testDefaultSnapshotDigestBilingualFidelity() {
        let digest = EmbeddedOptionBaseline.defaultSnapshot().digest
        XCTAssertFalse(digest.headlineEN.isEmpty)
        XCTAssertFalse(digest.headlineZH.isEmpty)
        XCTAssertTrue(digest.subtitleEN.contains("1.55"))
        XCTAssertTrue(digest.subtitleZH.contains("1.55"))
        XCTAssertEqual(digest.bulletsEN.count, 7)
        XCTAssertEqual(digest.bulletsZH.count, 7)
        XCTAssertTrue(digest.bulletsEN.contains(where: { $0.contains("RIOT") }))
        XCTAssertTrue(digest.bulletsZH.contains(where: { $0.contains("XLE") }))
    }

    func testHistoricalSnapshotFirstMidLatestFiniteAndCoherent() {
        let dates = EmbeddedOptionBaseline.allSessionDatesISO
        let probeDates = [dates[0], dates[288], dates[575]]

        for iso in probeDates {
            let snap = EmbeddedOptionBaseline.snapshot(forDateISO: iso)
            XCTAssertEqual(snap.dateISO, iso)
            XCTAssertTrue(snap.totalVolumeTenK.isFinite && snap.totalVolumeTenK > 0)
            XCTAssertTrue(snap.totalPremiumBillions.isFinite && snap.totalPremiumBillions > 0)
            XCTAssertTrue(snap.overallCPRatio.isFinite && snap.overallCPRatio > 0)
            XCTAssertTrue(snap.volumeVsPrevPct.isFinite)
            XCTAssertTrue(snap.volumeVs20DPct.isFinite)
            XCTAssertEqual(snap.allRankedRows.count, 38)
            XCTAssertEqual(snap.allKnownRows.count, 40)
            XCTAssertEqual(snap.intradayBuckets.count, 13)
            XCTAssertEqual(snap.flowEntries.count, 28)
            XCTAssertEqual(snap.crossDayHistory.count, 576)
            XCTAssertEqual(snap.crossDayHistory.last?.dateISO, EmbeddedOptionBaseline.latestDateISO)
            XCTAssertTrue(snap.crossDayHistory.contains(where: { $0.dateISO == iso }))

            for row in snap.allKnownRows {
                XCTAssertTrue(row.volumeTenK.isFinite && row.volumeTenK > 0)
                XCTAssertTrue(row.premiumMillions.isFinite && row.premiumMillions > 0)
                XCTAssertTrue(row.cpRatio.isFinite && row.cpRatio > 0)
                XCTAssertTrue(row.leapCPRatio.isFinite && row.leapCPRatio > 0)
                XCTAssertTrue(row.volDelta20DPct.isFinite)
                XCTAssertTrue(row.premDelta20DPct.isFinite)
                XCTAssertEqual(row.intraday13Slots.count, 13)
                XCTAssertEqual(row.sparkline60D.count, 60)
            }
        }
    }

    func testHistoricalSnapshotDeterminismAndUnknownDateFallback() {
        let midDate = EmbeddedOptionBaseline.allSessionDatesISO[250]
        let anchor = Date(timeIntervalSince1970: 1_797_600_000)
        let first = EmbeddedOptionBaseline.snapshot(forDateISO: midDate, now: anchor)
        let second = EmbeddedOptionBaseline.snapshot(forDateISO: midDate, now: anchor)
        XCTAssertEqual(first, second)

        let fallback = EmbeddedOptionBaseline.snapshot(forDateISO: "1999-12-31", now: anchor)
        XCTAssertEqual(fallback.dateISO, EmbeddedOptionBaseline.latestDateISO)
    }

    func testSampleOptionChainDeterministic56ContractsAndOverrides() {
        let chain = EmbeddedOptionBaseline.sampleOptionChain(for: "NVDA")
        XCTAssertEqual(chain.count, 56)
        XCTAssertEqual(chain.filter { $0.isCall }.count, 28)
        XCTAssertEqual(chain.filter { $0.isCall == false }.count, 28)

        for item in chain {
            XCTAssertEqual(item.underlying, "NVDA")
            XCTAssertTrue(item.contractTicker.hasPrefix("O:NVDA"))
            XCTAssertGreaterThan(item.strike, 0)
            XCTAssertLessThanOrEqual(item.bid, item.ask)
            XCTAssertGreaterThan(item.volume, 0)
            XCTAssertGreaterThanOrEqual(item.openInterest, item.volume)
            XCTAssertTrue(item.delta.isFinite && item.gamma.isFinite && item.theta.isFinite && item.vega.isFinite)
            XCTAssertTrue(item.breakEven.isFinite && item.breakEven >= 0)
        }

        let emptyFallback = EmbeddedOptionBaseline.sampleOptionChain(for: "   ")
        XCTAssertEqual(emptyFallback.first?.underlying, "SPY")

        let overridden = EmbeddedOptionBaseline.sampleOptionChain(for: "TSLA", spotOverride: 500.0)
        XCTAssertEqual(overridden.first?.underlyingPrice ?? 0, 500.0, accuracy: 0.01)
    }

    func testReferenceSpotAndIVAllKnownTickersAndDefaultFallback() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        for row in snap.allKnownRows {
            let spot = EmbeddedOptionBaseline.referenceSpotPrice(for: row.symbol)
            let iv = EmbeddedOptionBaseline.referenceImpliedVol(for: row.symbol)
            XCTAssertTrue(spot.isFinite && spot > 1.0, "Missing spot for \(row.symbol)")
            XCTAssertTrue(iv.isFinite && iv >= 0.10 && iv <= 1.50, "Invalid IV for \(row.symbol)")
        }
        XCTAssertEqual(EmbeddedOptionBaseline.referenceSpotPrice(for: "ZZZZ"), 100.0, accuracy: 0.01)
        XCTAssertEqual(EmbeddedOptionBaseline.referenceImpliedVol(for: "ZZZZ"), 0.38, accuracy: 0.001)
    }

    func testDefaultChangelogEntryV100() {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        XCTAssertFalse(log.isEmpty)
        let v100 = log.first(where: { $0.version == "1.00" })
        XCTAssertNotNil(v100)
        XCTAssertEqual(log.last?.version, "1.00")
        XCTAssertFalse(v100?.highlightsEN.isEmpty ?? true)
        XCTAssertFalse(v100?.highlightsZH.isEmpty ?? true)
    }

    func testModelComputedPropertiesAndTaxonomyIntegrity() {
        XCTAssertEqual(OptionLensTab.fromDeepLink("overview"), .overview)
        XCTAssertEqual(OptionLensTab.fromDeepLink("sheet"), .report)
        XCTAssertEqual(OptionLensTab.fromDeepLink("tape"), .flow)
        XCTAssertEqual(OptionLensTab.fromDeepLink("cross-day"), .crossDay)
        XCTAssertEqual(OptionLensTab.fromDeepLink("history"), .crossDay)
        XCTAssertEqual(OptionLensTab.fromDeepLink("heatmap"), .intraday)
        XCTAssertEqual(OptionLensTab.fromDeepLink("quadrant"), .rotation)
        XCTAssertNil(OptionLensTab.fromDeepLink("invalid_lens"))

        let groupedTags = OptionStrategyCategory.allCases.flatMap(\.tags)
        XCTAssertEqual(groupedTags.count, 15)
        XCTAssertEqual(Set(groupedTags), Set(OptionStrategyTag.allCases))
        for tag in OptionStrategyTag.allCases {
            XCTAssertTrue(tag.category.tags.contains(tag))
            XCTAssertFalse(tag.titleEN.isEmpty)
            XCTAssertFalse(tag.titleZH.isEmpty)
        }

        let row = makeSyntheticRow(volumeTenK: 100.0, premiumMillions: 500.0)
        XCTAssertEqual(row.premiumBillions, 0.5, accuracy: 0.001)
        XCTAssertEqual(row.premiumPerContract, 500.0, accuracy: 0.01)
        XCTAssertEqual(row.peakSlotLabel, "15:30")
        XCTAssertGreaterThan(row.openHourSharePct, 0)
        XCTAssertGreaterThan(row.middaySharePct, 0)
        XCTAssertGreaterThan(row.closeHourSharePct, 0)

        let contract = OptionContractChainItem(
            contractTicker: "O:NVDA261218C00140000",
            underlying: "NVDA",
            expirationISO: "2026-12-18",
            strike: 140.0,
            isCall: true,
            bid: 4.80,
            ask: 5.20,
            last: 5.00,
            volume: 1000,
            openInterest: 5000,
            impliedVol: 0.52,
            delta: 0.52,
            gamma: 0.04,
            theta: -0.15,
            vega: 0.12,
            breakEven: 145.0,
            underlyingPrice: 140.0
        )
        XCTAssertEqual(contract.side, .call)
        XCTAssertEqual(contract.midPrice, 5.0, accuracy: 0.001)
        XCTAssertEqual(contract.spreadPct, 8.0, accuracy: 0.01)
        XCTAssertEqual(contract.notionalDollars, 500_000.0, accuracy: 0.01)
    }

    // MARK: - 2. Analytics Engine

    func testSessionPercentilesExact576RanksAndPercentiles() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let result = OptionAnalyticsEngine.sessionPercentiles(snapshot: snap)

        XCTAssertEqual(result.totalSessions, 576)
        XCTAssertEqual(result.volume.highRank, 7)
        XCTAssertEqual(result.volume.percentile, 99.0, accuracy: 0.1)

        XCTAssertEqual(result.premium.highRank, 17)
        XCTAssertEqual(result.premium.percentile, 97.2, accuracy: 0.1)

        XCTAssertEqual(result.premiumPerContract.highRank, 36)
        XCTAssertEqual(result.premiumPerContract.percentile, 93.9, accuracy: 0.1)

        XCTAssertEqual(result.cpRatio.highRank, 79)
        XCTAssertEqual(result.cpRatio.percentile, 86.5, accuracy: 0.1)

        XCTAssertEqual(result.stockShare.highRank, 442)
        XCTAssertEqual(result.stockShare.percentile, 23.4, accuracy: 0.1)
    }

    func testSessionPercentilesEmptyHistoryFallback() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let emptyHistorySnap = OptionUniverseSnapshot(
            dateISO: base.dateISO,
            generatedAt: base.generatedAt,
            dataSource: base.dataSource,
            dataVersionLabel: base.dataVersionLabel,
            validRowsCount: base.validRowsCount,
            totalVolumeTenK: base.totalVolumeTenK,
            totalTradesTenK: base.totalTradesTenK,
            volumeVsPrevPct: base.volumeVsPrevPct,
            volumeVs20DPct: base.volumeVs20DPct,
            totalPremiumBillions: base.totalPremiumBillions,
            overallCPRatio: base.overallCPRatio,
            indexLane: base.indexLane,
            etfLane: base.etfLane,
            stockLane: base.stockLane,
            indexRows: base.indexRows,
            etfRows: base.etfRows,
            stockRows: base.stockRows,
            extraHeatmapRows: base.extraHeatmapRows,
            intradayBuckets: base.intradayBuckets,
            flowEntries: base.flowEntries,
            crossDayHistory: [],
            digest: base.digest
        )
        let pct = OptionAnalyticsEngine.sessionPercentiles(snapshot: emptyHistorySnap)
        XCTAssertEqual(pct.totalSessions, 1)
        XCTAssertEqual(pct.volume.highRank, 1)
        XCTAssertEqual(pct.volume.percentile, 50.0, accuracy: 0.01)
    }

    func testCrossDayWindowAllFourRangesAndEdgeCases() {
        let history = EmbeddedOptionBaseline.allSessionHistory
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(history, range: .d30).count, 30)
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(history, range: .d90).count, 90)
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(history, range: .y1).count, 252)
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(history, range: .all).count, 576)
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(history, range: .d30).last?.dateISO, "2026-12-18")
        XCTAssertTrue(OptionAnalyticsEngine.crossDayWindow([], range: .d30).isEmpty)

        let shortSlice = Array(history.prefix(12))
        XCTAssertEqual(OptionAnalyticsEngine.crossDayWindow(shortSlice, range: .d90).count, 12)
    }

    func testFiveDayStageSummaryLatestAndEmpty() {
        let summary = OptionAnalyticsEngine.fiveDayStageSummary(EmbeddedOptionBaseline.allSessionHistory)
        XCTAssertEqual(summary.endDateISO, "2026-12-18")
        XCTAssertFalse(summary.startDateISO.isEmpty)
        XCTAssertEqual(summary.totalSteps, 4)
        XCTAssertGreaterThanOrEqual(summary.upSteps, 0)
        XCTAssertLessThanOrEqual(summary.upSteps, 4)
        XCTAssertEqual(summary.closingRankInStage, 1)
        XCTAssertEqual(summary.stageHighDateISO, "2026-12-18")
        XCTAssertTrue(summary.volChangePct.isFinite && summary.premChangePct.isFinite)
        XCTAssertFalse(summary.verdictEN.isEmpty)
        XCTAssertFalse(summary.verdictZH.isEmpty)

        let empty = OptionAnalyticsEngine.fiveDayStageSummary([])
        XCTAssertEqual(empty.totalSteps, 0)
        XCTAssertEqual(empty.verdictEN, "Insufficient sessions")
    }

    func testFiveDayStageSummaryExpandingCoolingAndBalancedVerdicts() {
        var expanding: [CrossDaySessionPoint] = []
        var cooling: [CrossDaySessionPoint] = []
        var balanced: [CrossDaySessionPoint] = []
        for i in 0..<10 {
            let iso = String(format: "2026-11-%02d", i + 1)
            let prior = i < 5
            expanding.append(makeSessionPoint(dateISO: iso, vol: prior ? 4000 : 6000, premB: prior ? 25 : 42))
            cooling.append(makeSessionPoint(dateISO: iso, vol: prior ? 7000 : 4500, premB: prior ? 48 : 30))
            balanced.append(makeSessionPoint(dateISO: iso, vol: 5000, premB: 32))
        }
        XCTAssertEqual(OptionAnalyticsEngine.fiveDayStageSummary(expanding).verdictEN, "Stage expanding")
        XCTAssertEqual(OptionAnalyticsEngine.fiveDayStageSummary(cooling).verdictEN, "Stage cooling")
        XCTAssertEqual(OptionAnalyticsEngine.fiveDayStageSummary(balanced).verdictEN, "Balanced stage rhythm")
    }

    func testShortMidLongRhythmBandsAndComposite() {
        let rhythm = OptionAnalyticsEngine.shortMidLongRhythm(EmbeddedOptionBaseline.allSessionHistory)
        XCTAssertEqual(rhythm.band5D.label, "5D")
        XCTAssertEqual(rhythm.band20D.label, "20D")
        XCTAssertEqual(rhythm.band60D.label, "60D")
        let expectedComposite = (rhythm.band5D.volDeltaPct + rhythm.band20D.volDeltaPct + rhythm.band60D.volDeltaPct) / 3.0
        XCTAssertEqual(rhythm.compositeDeltaPct, expectedComposite, accuracy: 1e-6)
        XCTAssertTrue(rhythm.band5D.premDeltaPct.isFinite)
        XCTAssertTrue(rhythm.band20D.cpDelta.isFinite)

        let empty = OptionAnalyticsEngine.shortMidLongRhythm([])
        XCTAssertEqual(empty.compositeDeltaPct, 0.0, accuracy: 1e-6)
    }

    func testClosingDayConfirmationBaselineAndEmpty() {
        let confirm = OptionAnalyticsEngine.closingDayConfirmation(EmbeddedOptionBaseline.allSessionHistory)
        XCTAssertEqual(confirm.currentDateISO, "2026-12-18")
        XCTAssertEqual(confirm.prevDateISO, "2026-12-17")
        XCTAssertEqual(confirm.volDeltaPct, 17.2, accuracy: 0.1)
        XCTAssertEqual(confirm.premDeltaPct, 4.95, accuracy: 0.1)
        XCTAssertEqual(confirm.cpDelta, 0.41, accuracy: 0.01)
        XCTAssertEqual(confirm.confirmedCount, 3)
        XCTAssertEqual(confirm.verdictEN, "Broad closing confirmation")

        let empty = OptionAnalyticsEngine.closingDayConfirmation([])
        XCTAssertEqual(empty.confirmedCount, 0)
        XCTAssertEqual(empty.verdictEN, "No session data")
    }

    func testRangePosition20D60DExactRankOne() {
        let range = OptionAnalyticsEngine.rangePosition20D60D(EmbeddedOptionBaseline.allSessionHistory)
        XCTAssertEqual(range.rankIn20D, 1)
        XCTAssertEqual(range.count20D, 20)
        XCTAssertEqual(range.position20DPct, 100.0, accuracy: 0.01)
        XCTAssertEqual(range.rankIn60D, 1)
        XCTAssertEqual(range.count60D, 60)
        XCTAssertEqual(range.position60DPct, 100.0, accuracy: 0.01)
        XCTAssertEqual(range.high20DDateISO, "2026-12-18")
        XCTAssertLessThan(range.low20DVolTenK, range.high20DVolTenK)

        let empty = OptionAnalyticsEngine.rangePosition20D60D([])
        XCTAssertEqual(empty.count20D, 0)
        XCTAssertEqual(empty.count60D, 0)
    }

    func testIntradayRiskRadarExactScore66AndLeaders() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let radar = OptionAnalyticsEngine.intradayRiskRadar(
            buckets: snap.intradayBuckets,
            top15: snap.intradayHeatmapTop15
        )
        XCTAssertEqual(radar.riskScore, 66)
        XCTAssertEqual(radar.peakShockSlot, "12:30")
        XCTAssertEqual(radar.peakShockDeltaPct, 62.5, accuracy: 0.01)
        XCTAssertEqual(radar.peakVolumeSlot, "09:30")
        XCTAssertEqual(radar.peakVolumeTenK, 1049.1, accuracy: 0.01)
        XCTAssertEqual(radar.defensiveCPRatio, 1.44, accuracy: 0.001)
        XCTAssertEqual(radar.callChaseCPRatio, 1.75, accuracy: 0.001)
        XCTAssertEqual(radar.hotBucketCount, 12)
        XCTAssertEqual(radar.coolBucketCount, 0)
        XCTAssertEqual(radar.top3BucketSlots.count, 3)
        XCTAssertEqual(radar.top3Symbols.count, 3)
        XCTAssertEqual(radar.top3Symbols.first, "SPY")
        XCTAssertGreaterThan(radar.openHourPct, 15.0)
        XCTAssertGreaterThan(radar.middayPct, 15.0)
        XCTAssertGreaterThan(radar.closeHourPct, 12.0)
        XCTAssertEqual(radar.openingLeadSymbol, "TSLA")
        XCTAssertEqual(radar.middayHoldSymbol, "VIX")
        XCTAssertEqual(radar.closingLiftSymbol, "ANT")

        let emptyRadar = OptionAnalyticsEngine.intradayRiskRadar(buckets: [], top15: [])
        XCTAssertEqual(emptyRadar.riskScore, 0)
        XCTAssertEqual(emptyRadar.hotBucketCount, 0)
    }

    func testRotationAnalyticsExact38UniverseMetrics() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let rot = OptionAnalyticsEngine.rotationAnalytics(rows: snap.allRankedRows)

        XCTAssertEqual(rot.totalCount, 38)
        XCTAssertEqual(rot.warmCount, 32)
        XCTAssertEqual(rot.coolCount, 6)
        XCTAssertEqual(rot.netBreadth, 26)
        XCTAssertEqual(rot.breadthPct, 84.2, accuracy: 0.1)

        XCTAssertEqual(rot.bothWarming.count, 23)
        XCTAssertEqual(rot.premiumFirst.count, 2)
        XCTAssertEqual(rot.volumeFirst.count, 9)
        XCTAssertEqual(rot.bothCooling.count, 4)

        XCTAssertEqual(rot.capitalConfirmationRatePct, 71.9, accuracy: 0.1)
        XCTAssertEqual(rot.sameDirectionCount, 27)
        XCTAssertEqual(rot.premiumAccelerationLeader?.symbol, "XLE")
        XCTAssertEqual(rot.callLead?.symbol, "RIOT")
        XCTAssertEqual(rot.putDefenseLead?.symbol, "HYG")
        XCTAssertEqual(rot.warmingRanked.count, 32)
        XCTAssertEqual(rot.coolingRanked.count, 6)
    }

    func testRotationAnalyticsEmptyInputSafety() {
        let rot = OptionAnalyticsEngine.rotationAnalytics(rows: [])
        XCTAssertEqual(rot.totalCount, 0)
        XCTAssertEqual(rot.warmCount, 0)
        XCTAssertEqual(rot.coolCount, 0)
        XCTAssertEqual(rot.breadthPct, 0.0, accuracy: 1e-6)
        XCTAssertEqual(rot.capitalConfirmationRatePct, 0.0, accuracy: 1e-6)
        XCTAssertNil(rot.callLead)
        XCTAssertNil(rot.putDefenseLead)
    }

    func testFilterFlowIncludeAndExcludeSymbols() {
        let flows = EmbeddedOptionBaseline.defaultSnapshot().flowEntries

        let included = OptionAnalyticsEngine.filterFlow(flows, includeSymbols: [" nvda ", "qqq"])
        XCTAssertFalse(included.isEmpty)
        XCTAssertTrue(included.allSatisfy { $0.symbol == "NVDA" || $0.symbol == "QQQ" })

        let excluded = OptionAnalyticsEngine.filterFlow(flows, excludeSymbols: ["SPY", "QQQ"])
        XCTAssertEqual(excluded.count, flows.count - 2)
        XCTAssertFalse(excluded.contains(where: { $0.symbol == "SPY" || $0.symbol == "QQQ" }))
    }

    func testFilterFlowMinPremiumExpiryTagOrderBiasAndSearch() {
        let flows = EmbeddedOptionBaseline.defaultSnapshot().flowEntries

        let whales = OptionAnalyticsEngine.filterFlow(flows, minPremiumM: 1000.0)
        XCTAssertFalse(whales.isEmpty)
        XCTAssertTrue(whales.allSatisfy { $0.premiumMillions >= 1000.0 })

        let zeroDTE = OptionAnalyticsEngine.filterFlow(flows, expiry: .dte0)
        XCTAssertFalse(zeroDTE.isEmpty)
        XCTAssertTrue(zeroDTE.allSatisfy { $0.expiryBucket == .dte0 })

        let longCalls = OptionAnalyticsEngine.filterFlow(flows, strategyTag: .longCall)
        XCTAssertEqual(longCalls.count, 4)

        let sweeps = OptionAnalyticsEngine.filterFlow(flows, orderType: .sweep)
        XCTAssertFalse(sweeps.isEmpty)
        XCTAssertTrue(sweeps.allSatisfy { $0.orderType == .sweep })

        let bullish = OptionAnalyticsEngine.filterFlow(flows, bias: .bullish)
        let bearish = OptionAnalyticsEngine.filterFlow(flows, bias: .bearish)
        XCTAssertEqual(bullish.count + bearish.count, flows.count)
        XCTAssertTrue(bullish.allSatisfy { $0.isBullish })
        XCTAssertTrue(bearish.allSatisfy { $0.isBullish == false })

        let searched = OptionAnalyticsEngine.filterFlow(flows, searchQuery: "Condor")
        XCTAssertEqual(searched.count, 1)
        XCTAssertEqual(searched.first?.symbol, "AMD")
    }

    func testFilterFlowHandlesNaNMinPremiumSafely() {
        let flows = EmbeddedOptionBaseline.defaultSnapshot().flowEntries
        let filtered = OptionAnalyticsEngine.filterFlow(flows, minPremiumM: .nan)
        XCTAssertEqual(filtered.count, flows.count)
    }

    func testSortRowsAllEightSortKeysAscendingAndDescending() {
        let rows = EmbeddedOptionBaseline.defaultSnapshot().allRankedRows

        let byVolDesc = OptionAnalyticsEngine.sortRows(rows, by: .volume, ascending: false)
        XCTAssertEqual(byVolDesc.first?.symbol, "SPY")
        let byVolAsc = OptionAnalyticsEngine.sortRows(rows, by: .volume, ascending: true)
        XCTAssertEqual(byVolAsc.first?.symbol, "SOFI")

        let byPremDesc = OptionAnalyticsEngine.sortRows(rows, by: .premium, ascending: false)
        XCTAssertEqual(byPremDesc.first?.symbol, "QQQ")

        let byCPDesc = OptionAnalyticsEngine.sortRows(rows, by: .cpRatio, ascending: false)
        XCTAssertEqual(byCPDesc.first?.symbol, "RIOT")
        let byCPAsc = OptionAnalyticsEngine.sortRows(rows, by: .cpRatio, ascending: true)
        XCTAssertEqual(byCPAsc.first?.symbol, "HYG")

        let byLeapDesc = OptionAnalyticsEngine.sortRows(rows, by: .leapCPRatio, ascending: false)
        XCTAssertEqual(byLeapDesc.first?.symbol, "SLV")

        let byLotDesc = OptionAnalyticsEngine.sortRows(rows, by: .avgLotSize, ascending: false)
        XCTAssertEqual(byLotDesc.first?.symbol, "HYG")

        let byVolDeltaDesc = OptionAnalyticsEngine.sortRows(rows, by: .volDelta20D, ascending: false)
        XCTAssertEqual(byVolDeltaDesc.first?.symbol, "XLE")

        let byPremDeltaDesc = OptionAnalyticsEngine.sortRows(rows, by: .premDelta20D, ascending: false)
        XCTAssertEqual(byPremDeltaDesc.first?.symbol, "XLE")

        let stockRows = EmbeddedOptionBaseline.defaultSnapshot().stockRows
        let byRankDefault = OptionAnalyticsEngine.sortRows(stockRows, by: .rank, ascending: false)
        XCTAssertEqual(byRankDefault.first?.rank, 1)
        let byRankReversed = OptionAnalyticsEngine.sortRows(stockRows, by: .rank, ascending: true)
        XCTAssertEqual(byRankReversed.first?.rank, 25)
    }

    func testBlackScholesPutCallParityAndGreekBounds() {
        let spot = 150.0
        let rate = 0.0425
        let cases: [(strike: Double, t: Double, iv: Double)] = [
            (130.0, 30.0 / 365.0, 0.25),
            (150.0, 60.0 / 365.0, 0.40),
            (175.0, 180.0 / 365.0, 0.55)
        ]

        for c in cases {
            let call = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                spot: spot, strike: c.strike, timeYears: c.t, rate: rate, iv: c.iv, isCall: true
            )
            let put = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
                spot: spot, strike: c.strike, timeYears: c.t, rate: rate, iv: c.iv, isCall: false
            )

            // Put-Call Parity: C - P = S - K * exp(-rT)
            let parityRHS = spot - c.strike * exp(-rate * c.t)
            XCTAssertEqual(call.price - put.price, parityRHS, accuracy: 1e-3)

            // Delta bounds & Call Delta - Put Delta == 1
            XCTAssertGreaterThanOrEqual(call.delta, 0.0)
            XCTAssertLessThanOrEqual(call.delta, 1.0)
            XCTAssertGreaterThanOrEqual(put.delta, -1.0)
            XCTAssertLessThanOrEqual(put.delta, 0.0)
            XCTAssertEqual(call.delta - put.delta, 1.0, accuracy: 1e-4)

            // Gamma > 0 and Vega > 0, equal between Calls & Puts
            XCTAssertGreaterThan(call.gamma, 0.0)
            XCTAssertGreaterThan(call.vegaPer1PctIV, 0.0)
            XCTAssertEqual(call.gamma, put.gamma, accuracy: 1e-6)
            XCTAssertEqual(call.vegaPer1PctIV, put.vegaPer1PctIV, accuracy: 1e-6)
            XCTAssertGreaterThanOrEqual(call.timeValue, 0.0)
            XCTAssertGreaterThanOrEqual(put.timeValue, 0.0)
        }
    }

    func testBlackScholesExpirationAndExtremeZeroNaNInputs() {
        let itmCallExp = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 120, strike: 100, timeYears: 0.0, iv: 0.35, isCall: true
        )
        XCTAssertEqual(itmCallExp.price, 20.0, accuracy: 1e-6)
        XCTAssertEqual(itmCallExp.delta, 1.0, accuracy: 1e-6)
        XCTAssertEqual(itmCallExp.gamma, 0.0, accuracy: 1e-6)
        XCTAssertEqual(itmCallExp.timeValue, 0.0, accuracy: 1e-6)

        let atmCallExp = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 0.0, iv: 0.35, isCall: true
        )
        XCTAssertEqual(atmCallExp.delta, 0.5, accuracy: 1e-6)

        let itmPutExp = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 80, strike: 100, timeYears: -0.5, iv: 0.35, isCall: false
        )
        XCTAssertEqual(itmPutExp.price, 20.0, accuracy: 1e-6)
        XCTAssertEqual(itmPutExp.delta, -1.0, accuracy: 1e-6)

        let extreme = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: .nan, strike: .infinity, timeYears: .nan, rate: .infinity, iv: .nan, isCall: true
        )
        XCTAssertTrue(extreme.price.isFinite)
        XCTAssertTrue(extreme.delta.isFinite)
        XCTAssertTrue(extreme.gamma.isFinite)
        XCTAssertTrue(extreme.thetaDaily.isFinite)
        XCTAssertTrue(extreme.vegaPer1PctIV.isFinite)

        let zeroInputs = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 0.0, strike: 0.0, timeYears: 0.1, rate: 0.0, iv: 0.0, isCall: false
        )
        XCTAssertTrue(zeroInputs.price.isFinite && zeroInputs.delta.isFinite)
    }

    func testPayoffCurveLongCallAndLongPutBreakevensAndRisk() {
        let longCall = [OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 5.0, contracts: 1, impliedVol: 0.35, dteDays: 21)]
        let callCurve = OptionAnalyticsEngine.payoffCurve(legs: longCall, spot: 100.0, steps: 101)
        XCTAssertEqual(callCurve.points.count, 101)
        XCTAssertEqual(callCurve.breakEvens.count, 1)
        XCTAssertEqual(callCurve.breakEvens.first ?? 0, 105.0, accuracy: 0.6)
        XCTAssertEqual(callCurve.maxLoss, -500.0, accuracy: 1.0)
        XCTAssertTrue(callCurve.isMaxProfitUnlimited)
        XCTAssertFalse(callCurve.isMaxLossUnlimited)
        XCTAssertGreaterThan(callCurve.netDelta, 0)

        let longPut = [OptionPayoffLeg(isCall: false, isLong: true, strike: 100.0, premium: 5.0, contracts: 1, impliedVol: 0.35, dteDays: 21)]
        let putCurve = OptionAnalyticsEngine.payoffCurve(legs: longPut, spot: 100.0, steps: 101)
        XCTAssertEqual(putCurve.breakEvens.count, 1)
        XCTAssertEqual(putCurve.breakEvens.first ?? 0, 95.0, accuracy: 0.6)
        XCTAssertEqual(putCurve.maxLoss, -500.0, accuracy: 1.0)
        XCTAssertFalse(putCurve.isMaxProfitUnlimited)
        XCTAssertFalse(putCurve.isMaxLossUnlimited)
        XCTAssertLessThan(putCurve.netDelta, 0)
    }

    func testPayoffCurveLongStraddleTwoBreakevens() {
        let straddle = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 6.0, contracts: 1, impliedVol: 0.40, dteDays: 30),
            OptionPayoffLeg(isCall: false, isLong: true, strike: 100.0, premium: 6.0, contracts: 1, impliedVol: 0.40, dteDays: 30)
        ]
        let curve = OptionAnalyticsEngine.payoffCurve(legs: straddle, spot: 100.0, steps: 121)
        XCTAssertEqual(curve.breakEvens.count, 2)
        XCTAssertEqual(curve.breakEvens.first ?? 0, 88.0, accuracy: 0.6)
        XCTAssertEqual(curve.breakEvens.last ?? 0, 112.0, accuracy: 0.6)
        XCTAssertEqual(curve.maxLoss, -1200.0, accuracy: 15.0)
        XCTAssertEqual(curve.netDebitOrCredit, 1200.0, accuracy: 0.01)
        XCTAssertTrue(curve.isMaxProfitUnlimited)
        XCTAssertGreaterThan(curve.netGamma, 0)
        XCTAssertGreaterThan(curve.netVega, 0)
    }

    func testPayoffCurveIronCondorBoundedProfitAndLoss() {
        let condor = [
            OptionPayoffLeg(isCall: false, isLong: true, strike: 85.0, premium: 1.0, contracts: 1, impliedVol: 0.35, dteDays: 21),
            OptionPayoffLeg(isCall: false, isLong: false, strike: 90.0, premium: 2.5, contracts: 1, impliedVol: 0.35, dteDays: 21),
            OptionPayoffLeg(isCall: true, isLong: false, strike: 110.0, premium: 2.5, contracts: 1, impliedVol: 0.35, dteDays: 21),
            OptionPayoffLeg(isCall: true, isLong: true, strike: 115.0, premium: 1.0, contracts: 1, impliedVol: 0.35, dteDays: 21)
        ]
        let curve = OptionAnalyticsEngine.payoffCurve(legs: condor, spot: 100.0, steps: 141)
        XCTAssertEqual(curve.breakEvens.count, 2)
        XCTAssertEqual(curve.breakEvens.first ?? 0, 87.0, accuracy: 0.6)
        XCTAssertEqual(curve.breakEvens.last ?? 0, 113.0, accuracy: 0.6)
        XCTAssertEqual(curve.maxProfit, 300.0, accuracy: 1.0)
        XCTAssertEqual(curve.maxLoss, -200.0, accuracy: 1.0)
        XCTAssertEqual(curve.netDebitOrCredit, -300.0, accuracy: 0.01)
        XCTAssertFalse(curve.isMaxProfitUnlimited)
        XCTAssertFalse(curve.isMaxLossUnlimited)
    }

    func testPayoffCurveEmptyAndMalformedLegsSafety() {
        let empty = OptionAnalyticsEngine.payoffCurve(legs: [], spot: 100.0)
        XCTAssertTrue(empty.points.isEmpty)
        XCTAssertTrue(empty.breakEvens.isEmpty)
        XCTAssertEqual(empty.maxProfit, 0.0)

        let badLeg = [OptionPayoffLeg(isCall: true, isLong: true, strike: .nan, premium: .infinity, contracts: 0, impliedVol: .nan, dteDays: .nan)]
        let badCurve = OptionAnalyticsEngine.payoffCurve(legs: badLeg, spot: .nan, steps: 31)
        XCTAssertEqual(badCurve.points.count, 31)
        XCTAssertTrue(badCurve.maxProfit.isFinite && badCurve.maxLoss.isFinite)
        XCTAssertTrue(badCurve.points.allSatisfy { $0.underlyingPrice.isFinite && $0.expirationPnL.isFinite && $0.currentPnL.isFinite })
    }

    func testSafeNumericHelpersFiniteClampedSafeInt() {
        XCTAssertEqual(OptionAnalyticsEngine.finite(.nan, fallback: 42.0), 42.0)
        XCTAssertEqual(OptionAnalyticsEngine.finite(.infinity, fallback: .nan), 0.0)
        XCTAssertEqual(OptionAnalyticsEngine.clamped(150.0, min: 0.0, max: 100.0), 100.0)
        XCTAssertEqual(OptionAnalyticsEngine.clamped(-10.0, min: 0.0, max: 100.0), 0.0)
        XCTAssertEqual(OptionAnalyticsEngine.clamped(50.0, min: 10.0, max: 5.0), 10.0)
        XCTAssertEqual(OptionAnalyticsEngine.safeInt(.nan, fallback: 7), 7)
        XCTAssertEqual(OptionAnalyticsEngine.safeInt(.infinity, fallback: 7), 7)
        XCTAssertEqual(OptionAnalyticsEngine.safeInt(66.49), 66)
    }

    func testSafeFormattersNormalValuesBilingual() {
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatVolumeTenK(8_575.8, isChinese: true), "8,575.8万")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatVolumeTenK(8_575.8, isChinese: false), "8,575.8 x10k")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPremium(millions: 3700.0), "$3.7B")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPremium(millions: 420.2), "$420.2M")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPremium(millions: 0.5), "$500K")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPremium(billions: 57.2), "$57.2B")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPct(17.2), "+17.2%")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPct(-39.4), "-39.4%")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatPct(17.2, decimals: 1, showPlus: false), "17.2%")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatCP(1.55), "1.55")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatCurrency(1234.56), "$1,234.56")
        XCTAssertEqual(OptionAnalyticsEngine.safeFormatCurrency(-42.1), "-$42.10")
    }

    func testSafeFormattersNaNAndInfinityNeverCrash() {
        let badValues: [Double] = [.nan, .infinity, -.infinity, .signalingNaN]
        for bad in badValues {
            let outputs = [
                OptionAnalyticsEngine.safeFormatVolumeTenK(bad, isChinese: true),
                OptionAnalyticsEngine.safeFormatVolumeTenK(bad, isChinese: false),
                OptionAnalyticsEngine.safeFormatPremium(millions: bad),
                OptionAnalyticsEngine.safeFormatPremium(billions: bad),
                OptionAnalyticsEngine.safeFormatPct(bad),
                OptionAnalyticsEngine.safeFormatCP(bad),
                OptionAnalyticsEngine.safeFormatCurrency(bad)
            ]
            for out in outputs {
                XCTAssertFalse(out.isEmpty)
                XCTAssertFalse(out.lowercased().contains("nan"), "Unexpected NaN in formatted output: \(out)")
                XCTAssertFalse(out.lowercased().contains("inf"), "Unexpected Inf in formatted output: \(out)")
            }
        }
    }

    // MARK: - 3. Persistence, Sanitization & Security

    func testSnapshotCacheSanitizeClampsNaNInfAndRepairsShortArrays() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let brokenRow = makeSyntheticRow(
            rank: -3,
            symbol: " nvda ",
            lane: .singleStock,
            volumeTenK: .nan,
            premiumMillions: -.infinity,
            cpRatio: .infinity,
            leapCPRatio: .nan,
            avgLotSize: 0,
            tradeCountTenK: .nan,
            topContract: "",
            topContractDTE: "",
            topContractStrike: .nan,
            volDelta20DPct: .infinity,
            premDelta20DPct: -.infinity,
            cpAvg90D: .nan,
            percentile90D: 250.0,
            farDatedSharePct: -20.0,
            lotSizePercentile: .nan,
            sparkline60D: [.nan],
            intraday13Slots: [.nan, 5.0]
        )

        let corrupted = OptionUniverseSnapshot(
            dateISO: "   ",
            generatedAt: base.generatedAt,
            dataSource: .massiveDirect,
            dataVersionLabel: "",
            validRowsCount: -50,
            totalVolumeTenK: .nan,
            totalTradesTenK: -.infinity,
            volumeVsPrevPct: .infinity,
            volumeVs20DPct: .nan,
            totalPremiumBillions: -10.0,
            overallCPRatio: .nan,
            indexLane: LaneSummaryMetrics(lane: .index, sharePct: 180.0, cpRatio: .nan, premiumBillions: -5.0, volumeTenK: .infinity),
            etfLane: base.etfLane,
            stockLane: base.stockLane,
            indexRows: base.indexRows,
            etfRows: base.etfRows,
            stockRows: [brokenRow],
            extraHeatmapRows: base.extraHeatmapRows,
            intradayBuckets: base.intradayBuckets,
            flowEntries: base.flowEntries,
            crossDayHistory: base.crossDayHistory,
            digest: base.digest
        )

        let clean = OptionSnapshotCache.sanitize(corrupted)
        XCTAssertEqual(clean.dateISO, EmbeddedOptionBaseline.latestDateISO)
        XCTAssertFalse(clean.dataVersionLabel.isEmpty)
        XCTAssertEqual(clean.validRowsCount, 0)
        XCTAssertTrue(clean.totalVolumeTenK.isFinite && clean.totalVolumeTenK > 0)
        XCTAssertTrue(clean.totalPremiumBillions.isFinite && clean.totalPremiumBillions > 0)
        XCTAssertTrue(clean.overallCPRatio.isFinite && clean.overallCPRatio >= 0.05)
        XCTAssertLessThanOrEqual(clean.indexLane.sharePct, 100.0)

        let cleanRow = clean.stockRows.first
        XCTAssertEqual(cleanRow?.symbol, "NVDA")
        XCTAssertEqual(cleanRow?.rank, 1)
        XCTAssertEqual(cleanRow?.avgLotSize, 1)
        XCTAssertEqual(cleanRow?.intraday13Slots.count, 13)
        XCTAssertGreaterThanOrEqual(cleanRow?.sparkline60D.count ?? 0, 2)
        XCTAssertTrue(cleanRow?.cpRatio.isFinite ?? false)
        XCTAssertTrue(cleanRow?.volDelta20DPct.isFinite ?? false)
        XCTAssertLessThanOrEqual(cleanRow?.percentile90D ?? 999, 100.0)
        XCTAssertGreaterThanOrEqual(cleanRow?.farDatedSharePct ?? -1, 0.0)
    }

    func testSnapshotCacheSanitizeDeduplicatesDuplicateSymbolsAndIDs() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let spy1 = makeSyntheticRow(rank: 1, symbol: "spy", lane: .index, volumeTenK: 1000.0)
        let spy2 = makeSyntheticRow(rank: 2, symbol: "SPY", lane: .index, volumeTenK: 1650.0)
        let qqq = makeSyntheticRow(rank: 3, symbol: "QQQ", lane: .index, volumeTenK: 900.0)
        let extraDupSpy = makeSyntheticRow(rank: 4, symbol: "SPY", lane: .index, volumeTenK: 500.0)
        let extraVix = makeSyntheticRow(rank: 5, symbol: "VIX", lane: .index, volumeTenK: 85.0)

        let dupFlow1 = base.flowEntries[0]
        let dupFlow2 = base.flowEntries[0]

        let malformed = OptionUniverseSnapshot(
            dateISO: base.dateISO,
            generatedAt: base.generatedAt,
            dataSource: base.dataSource,
            dataVersionLabel: base.dataVersionLabel,
            validRowsCount: base.validRowsCount,
            totalVolumeTenK: base.totalVolumeTenK,
            totalTradesTenK: base.totalTradesTenK,
            volumeVsPrevPct: base.volumeVsPrevPct,
            volumeVs20DPct: base.volumeVs20DPct,
            totalPremiumBillions: base.totalPremiumBillions,
            overallCPRatio: base.overallCPRatio,
            indexLane: base.indexLane,
            etfLane: base.etfLane,
            stockLane: base.stockLane,
            indexRows: [spy1, spy2, qqq],
            etfRows: base.etfRows,
            stockRows: base.stockRows,
            extraHeatmapRows: [extraDupSpy, extraVix, extraVix],
            intradayBuckets: [base.intradayBuckets[0], base.intradayBuckets[0]],
            flowEntries: [dupFlow1, dupFlow2],
            crossDayHistory: [base.crossDayHistory[0], base.crossDayHistory[0]],
            digest: base.digest,
            triggeredAlertIDs: ["a1", "a1", "", "a2"]
        )

        let clean = OptionSnapshotCache.sanitize(malformed)
        XCTAssertEqual(clean.indexRows.map(\.symbol), ["SPY", "QQQ"])
        XCTAssertEqual(clean.indexRows.first?.volumeTenK ?? 0, 1650.0, accuracy: 0.01)
        XCTAssertEqual(clean.indexRows.map(\.rank), [1, 2])
        XCTAssertEqual(clean.extraHeatmapRows.map(\.symbol), ["VIX"])
        XCTAssertEqual(clean.intradayBuckets.count, 1)
        XCTAssertEqual(clean.flowEntries.count, 1)
        XCTAssertEqual(clean.crossDayHistory.count, 1)
        XCTAssertEqual(clean.triggeredAlertIDs, ["a1", "a2"])
    }

    func testSnapshotCacheSanitizeEmptyLanesFallbackToBaseline() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let empty = OptionUniverseSnapshot(
            dateISO: base.dateISO,
            generatedAt: base.generatedAt,
            dataSource: base.dataSource,
            dataVersionLabel: base.dataVersionLabel,
            validRowsCount: 0,
            totalVolumeTenK: 100,
            totalTradesTenK: 20,
            volumeVsPrevPct: 0,
            volumeVs20DPct: 0,
            totalPremiumBillions: 5,
            overallCPRatio: 1.1,
            indexLane: base.indexLane,
            etfLane: base.etfLane,
            stockLane: base.stockLane,
            indexRows: [],
            etfRows: [],
            stockRows: [],
            extraHeatmapRows: [],
            intradayBuckets: [],
            flowEntries: [],
            crossDayHistory: [],
            digest: base.digest
        )

        let clean = OptionSnapshotCache.sanitize(empty)
        XCTAssertEqual(clean.indexRows.count, 3)
        XCTAssertEqual(clean.etfRows.count, 10)
        XCTAssertEqual(clean.stockRows.count, 25)
        XCTAssertEqual(clean.intradayBuckets.count, 13)
        XCTAssertEqual(clean.crossDayHistory.count, 576)
    }

    func testSnapshotCacheAtomicDiskSaveLoadAndClear() throws {
        let tempDir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: tempDir) }

        XCTAssertNil(OptionSnapshotCache.loadCached(from: tempDir))

        let target = EmbeddedOptionBaseline.snapshot(forDateISO: "2026-12-11")
        XCTAssertTrue(OptionSnapshotCache.save(target, to: tempDir))

        let reloaded = try XCTUnwrap(OptionSnapshotCache.loadCached(from: tempDir))
        XCTAssertEqual(reloaded.dateISO, "2026-12-11")
        XCTAssertEqual(reloaded.totalVolumeTenK, target.totalVolumeTenK, accuracy: 0.01)
        XCTAssertEqual(reloaded.allRankedRows.count, 38)

        OptionSnapshotCache.clearCache(in: tempDir)
        XCTAssertNil(OptionSnapshotCache.loadCached(from: tempDir))

        let initialFallback = OptionSnapshotCache.loadInitialSnapshot(from: tempDir)
        XCTAssertEqual(initialFallback.dateISO, EmbeddedOptionBaseline.latestDateISO)
    }

    func testUserStoreWatchlistDesksCRUDAndCapacityCaps() throws {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        defer { Self.cleanupDefaults(suite) }

        let initial = OptionUserStore.loadDesks(defaults: defaults)
        XCTAssertEqual(initial.count, 4)

        let custom = WatchlistDesk(
            id: "desk-custom-1",
            name: "  Momentum Desk With Very Long Title Beyond Thirty Two Characters  ",
            iconName: "bolt.fill",
            symbols: ["nvda", "NVDA", " tsla ", "", "spy"]
        )
        let afterAdd = OptionUserStore.upsertDesk(custom, existing: initial, defaults: defaults)
        XCTAssertEqual(afterAdd.count, 5)
        let stored = try XCTUnwrap(afterAdd.first(where: { $0.id == "desk-custom-1" }))
        XCTAssertLessThanOrEqual(stored.name.count, OptionUserStore.maxDeskNameLength)
        XCTAssertEqual(stored.symbols, ["NVDA", "TSLA", "SPY"])

        var renamed = stored
        renamed.name = "Gamma Desk"
        let afterUpdate = OptionUserStore.upsertDesk(renamed, existing: afterAdd, defaults: defaults)
        XCTAssertEqual(afterUpdate.count, 5)
        XCTAssertEqual(afterUpdate.first(where: { $0.id == "desk-custom-1" })?.name, "Gamma Desk")

        let reloaded = OptionUserStore.loadDesks(defaults: defaults)
        XCTAssertEqual(reloaded.count, 5)

        let afterDelete = OptionUserStore.deleteDesk(id: "desk-custom-1", existing: reloaded, defaults: defaults)
        XCTAssertEqual(afterDelete.count, 4)
        XCTAssertNil(afterDelete.first(where: { $0.id == "desk-custom-1" }))

        // Enforce maxDesks (12) cap
        var many = afterDelete
        for idx in 1...15 {
            many = OptionUserStore.upsertDesk(
                WatchlistDesk(id: "bulk-\(idx)", name: "Desk \(idx)", symbols: ["SPY"]),
                existing: many,
                defaults: defaults
            )
        }
        XCTAssertEqual(many.count, OptionUserStore.maxDesks)
    }

    func testUserStoreAlertRulesCRUDAndTriggerEvaluation() throws {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        defer { Self.cleanupDefaults(suite) }

        let baseline = EmbeddedOptionBaseline.defaultSnapshot()
        let defaultsRules = OptionUserStore.loadAlertRules(defaults: defaults)
        XCTAssertEqual(defaultsRules.count, 3)

        // All 3 default rules (XLE, RIOT, HYG) trigger on canonical 2026-12-18 baseline
        for rule in defaultsRules {
            let row = try XCTUnwrap(baseline.row(for: rule.symbol))
            XCTAssertTrue(rule.isTriggered(by: row), "Default rule \(rule.id) should trigger on 2026-12-18")
        }

        // Verify all 5 OptionAlertMetric variants + comparators + guards
        let nvda = try XCTUnwrap(baseline.row(for: "NVDA"))
        XCTAssertTrue(OptionAlertRule(symbol: "NVDA", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: 600).isTriggered(by: nvda))
        XCTAssertTrue(OptionAlertRule(symbol: "NVDA", metric: .cpRatio, comparator: .greaterThanOrEqual, threshold: 2.0).isTriggered(by: nvda))
        XCTAssertTrue(OptionAlertRule(symbol: "NVDA", metric: .premiumMillions, comparator: .greaterThanOrEqual, threshold: 2000).isTriggered(by: nvda))
        XCTAssertTrue(OptionAlertRule(symbol: "NVDA", metric: .volDelta20DPct, comparator: .greaterThanOrEqual, threshold: 50).isTriggered(by: nvda))
        XCTAssertTrue(OptionAlertRule(symbol: "NVDA", metric: .leapCPRatio, comparator: .lessThanOrEqual, threshold: 2.0).isTriggered(by: nvda))
        XCTAssertFalse(OptionAlertRule(symbol: "NVDA", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: 600, isEnabled: false).isTriggered(by: nvda))
        XCTAssertFalse(OptionAlertRule(symbol: "SPY", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: 10).isTriggered(by: nvda))
        XCTAssertFalse(OptionAlertRule(symbol: "NVDA", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: .nan).isTriggered(by: nvda))

        // CRUD & NaN rejection
        let customRule = OptionAlertRule(id: "alert-nvda-1", symbol: "nvda", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: 500.0)
        let added = OptionUserStore.upsertAlertRule(customRule, existing: defaultsRules, defaults: defaults)
        XCTAssertEqual(added.count, 4)

        let rejectedNaN = OptionUserStore.upsertAlertRule(
            OptionAlertRule(id: "bad-nan", symbol: "SPY", metric: .cpRatio, comparator: .greaterThanOrEqual, threshold: .nan),
            existing: added,
            defaults: defaults
        )
        XCTAssertEqual(rejectedNaN.count, 4)

        let deleted = OptionUserStore.deleteAlertRule(id: "alert-nvda-1", existing: rejectedNaN, defaults: defaults)
        XCTAssertEqual(deleted.count, 3)
    }

    func testUserStoreSymbolNotesCRUDAnd280CharTruncation() throws {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(OptionUserStore.loadNotes(defaults: defaults).isEmpty)

        let longText = String(repeating: "A", count: 350)
        let saved = OptionUserStore.upsertNote(symbol: " nvda ", text: longText, existing: [], defaults: defaults)
        XCTAssertEqual(saved.count, 1)
        XCTAssertEqual(OptionUserStore.note(for: "nvda", in: saved).count, OptionUserStore.maxNoteLength)

        let updated = OptionUserStore.upsertNote(symbol: "NVDA", text: "Watch 140C 0DTE gamma pin", existing: saved, defaults: defaults)
        XCTAssertEqual(OptionUserStore.note(for: "NVDA", in: updated), "Watch 140C 0DTE gamma pin")

        let reloaded = OptionUserStore.loadNotes(defaults: defaults)
        XCTAssertEqual(OptionUserStore.note(for: "nvda", in: reloaded), "Watch 140C 0DTE gamma pin")

        // Empty text deletes note
        let cleared = OptionUserStore.upsertNote(symbol: "NVDA", text: "   ", existing: reloaded, defaults: defaults)
        XCTAssertTrue(cleared.isEmpty)
        XCTAssertEqual(OptionUserStore.note(for: "NVDA", in: cleared), "")
    }

    func testUserStoreScalarPreferencesAndAtomicReset() throws {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        defer { Self.cleanupDefaults(suite) }

        OptionUserStore.saveThemeModeRaw(OptionThemeMode.dark.rawValue, defaults: defaults)
        OptionUserStore.saveLanguageRaw(AppLanguage.en.rawValue, defaults: defaults)
        OptionUserStore.saveDataSourceMode(.kzgProxy, defaults: defaults)
        OptionUserStore.saveHapticsEnabled(false, defaults: defaults)
        OptionUserStore.saveFocusedSymbol("  tsla ", defaults: defaults)
        OptionUserStore.saveKzgWatermarkEnabled(false, defaults: defaults)
        _ = OptionUserStore.upsertNote(symbol: "TSLA", text: "Test note", existing: [], defaults: defaults)

        XCTAssertEqual(OptionUserStore.loadThemeModeRaw(defaults: defaults), "dark")
        XCTAssertEqual(OptionUserStore.loadLanguageRaw(defaults: defaults), "en")
        XCTAssertEqual(OptionUserStore.loadDataSourceMode(defaults: defaults), .kzgProxy)
        XCTAssertFalse(OptionUserStore.loadHapticsEnabled(defaults: defaults))
        XCTAssertEqual(OptionUserStore.loadFocusedSymbol(defaults: defaults), "TSLA")
        XCTAssertFalse(OptionUserStore.loadKzgWatermarkEnabled(defaults: defaults))
        XCTAssertEqual(OptionUserStore.loadNotes(defaults: defaults).count, 1)

        OptionUserStore.resetAllLocalPreferences(defaults: defaults)

        XCTAssertNil(OptionUserStore.loadThemeModeRaw(defaults: defaults))
        XCTAssertNil(OptionUserStore.loadLanguageRaw(defaults: defaults))
        XCTAssertEqual(OptionUserStore.loadDataSourceMode(defaults: defaults), .embeddedBaseline)
        XCTAssertTrue(OptionUserStore.loadHapticsEnabled(defaults: defaults))
        XCTAssertNil(OptionUserStore.loadFocusedSymbol(defaults: defaults))
        XCTAssertTrue(OptionUserStore.loadKzgWatermarkEnabled(defaults: defaults))
        XCTAssertTrue(OptionUserStore.loadNotes(defaults: defaults).isEmpty)
        XCTAssertEqual(OptionUserStore.loadDesks(defaults: defaults).count, 4)
        XCTAssertEqual(OptionUserStore.loadAlertRules(defaults: defaults).count, 3)
    }

    func testUserStoreLossyDecodingResilience() throws {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        defer { Self.cleanupDefaults(suite) }

        // Inject corrupt JSON for desks/alerts/notes; verify graceful fallback without crash
        let brokenJSON = Data("not-valid-json".utf8)
        defaults.set(brokenJSON, forKey: "com.kzg.optionbrief.desks.v1")
        defaults.set(brokenJSON, forKey: "com.kzg.optionbrief.alerts.v1")
        defaults.set(brokenJSON, forKey: "com.kzg.optionbrief.notes.v1")

        XCTAssertEqual(OptionUserStore.loadDesks(defaults: defaults).count, 4)
        XCTAssertEqual(OptionUserStore.loadAlertRules(defaults: defaults).count, 3)
        XCTAssertTrue(OptionUserStore.loadNotes(defaults: defaults).isEmpty)

        // Inject partially corrupt array (1 valid note + 1 malformed object)
        let mixedNotesJSON = Data("""
        [
          {"symbol":"SPY","text":"Valid note","updatedAt":"2026-12-18T12:00:00Z"},
          {"broken_field": 123}
        ]
        """.utf8)
        defaults.set(mixedNotesJSON, forKey: "com.kzg.optionbrief.notes.v1")
        let recovered = OptionUserStore.loadNotes(defaults: defaults)
        XCTAssertEqual(recovered.count, 1)
        XCTAssertEqual(recovered.first?.symbol, "SPY")
    }

    func testKeychainStoreValidationAndIsolatedLifecycle() {
        let testService = Self.makeIsolatedKeychainService()
        defer {
            _ = OptionKeychainStore.deleteMassiveAPIKey(service: testService)
            _ = OptionKeychainStore.deleteProxyURL(service: testService)
        }

        // Strict validation checks (always deterministic even without code-signing entitlements)
        XCTAssertFalse(OptionKeychainStore.saveProxyURL("ftp://invalid.example.com", service: testService))
        XCTAssertFalse(OptionKeychainStore.saveProxyURL("not a url", service: testService))
        XCTAssertNil(OptionKeychainStore.loadSecret(account: "", service: testService))
        XCTAssertFalse(OptionKeychainStore.saveSecret("TEST_VAL", account: "", service: testService))

        // Full Keychain CRUD when Simulator entitlement allows writes
        if OptionKeychainStore.saveMassiveAPIKey("TEST_MASSIVE_KEY_001", service: testService) {
            XCTAssertTrue(OptionKeychainStore.hasMassiveAPIKey(service: testService))
            XCTAssertEqual(OptionKeychainStore.loadMassiveAPIKey(service: testService), "TEST_MASSIVE_KEY_001")

            XCTAssertTrue(OptionKeychainStore.saveMassiveAPIKey("TEST_MASSIVE_KEY_002", service: testService))
            XCTAssertEqual(OptionKeychainStore.loadMassiveAPIKey(service: testService), "TEST_MASSIVE_KEY_002")

            // Empty string deletes key
            XCTAssertTrue(OptionKeychainStore.saveMassiveAPIKey("   ", service: testService))
            XCTAssertFalse(OptionKeychainStore.hasMassiveAPIKey(service: testService))
            XCTAssertNil(OptionKeychainStore.loadMassiveAPIKey(service: testService))
        }

        if OptionKeychainStore.saveProxyURL("https://proxy.example.com", service: testService) {
            XCTAssertEqual(OptionKeychainStore.loadProxyURL(service: testService), "https://proxy.example.com")
            XCTAssertTrue(OptionKeychainStore.deleteProxyURL(service: testService))
            XCTAssertNil(OptionKeychainStore.loadProxyURL(service: testService))
        }
    }

    func testThemePalettesAndHeatColorScaleSafety() {
        XCTAssertFalse(OptionPalette.ivoryLight.isDark)
        XCTAssertTrue(OptionPalette.obsidianDark.isDark)
        XCTAssertEqual(OptionPalette.resolved(mode: .light, systemScheme: .dark), .ivoryLight)
        XCTAssertEqual(OptionPalette.resolved(mode: .dark, systemScheme: .light), .obsidianDark)
        XCTAssertEqual(OptionPalette.resolved(mode: .system, systemScheme: .dark), .obsidianDark)
        XCTAssertEqual(OptionPalette.resolved(mode: .system, systemScheme: .light), .ivoryLight)

        XCTAssertEqual(HeatColorScale.clampUnit(.nan), 0.0)
        XCTAssertEqual(HeatColorScale.clampUnit(-.infinity), 0.0)
        XCTAssertEqual(HeatColorScale.clampUnit(2.5), 1.0)
        XCTAssertEqual(HeatColorScale.clampUnit(0.45), 0.45, accuracy: 1e-6)

        // Ensure all heat color functions handle NaN/Inf cleanly without crashing
        for palette in [OptionPalette.ivoryLight, OptionPalette.obsidianDark] {
            _ = HeatColorScale.intradaySlotFill(ratio: .nan, palette: palette)
            _ = HeatColorScale.intradaySlotForeground(ratio: .infinity, palette: palette)
            _ = HeatColorScale.cpRatioFill(cpRatio: .nan, palette: palette)
            _ = HeatColorScale.cpRatioAccent(cpRatio: 17.14, palette: palette)
            _ = HeatColorScale.deltaVs20DFill(deltaPct: .nan, palette: palette)
            _ = HeatColorScale.deltaVs20DAccent(deltaPct: -35.0, palette: palette)
            _ = HeatColorScale.percentileAccent(percentile: 99.0, palette: palette)
            _ = HeatColorScale.sheetHeatmapFill(ratio: .nan)
            _ = HeatColorScale.sheetCPRatioFill(cpRatio: .nan)
        }
    }

    func testLocalizationCatalogBilingualCoverage() {
        XCTAssertEqual(AppLanguage.zhHans.toggled, .en)
        XCTAssertEqual(AppLanguage.en.toggled, .zhHans)
        XCTAssertEqual(AppLanguage.zhHans.toggleButtonTitle, "EN")
        XCTAssertEqual(AppLanguage.en.toggleButtonTitle, "中文")

        XCTAssertNotEqual(L10n.BrandText.appName(.zhHans), L10n.BrandText.appName(.en))
        XCTAssertNotEqual(L10n.TabsText.overview(.zhHans), L10n.TabsText.overview(.en))
        XCTAssertNotEqual(L10n.OverviewText.totalOptionVolume(.zhHans), L10n.OverviewText.totalOptionVolume(.en))
        XCTAssertNotEqual(L10n.ReportText.indexOptions(.zhHans), L10n.ReportText.indexOptions(.en))
        XCTAssertNotEqual(L10n.FlowText.tapeTitle(.zhHans), L10n.FlowText.tapeTitle(.en))
        XCTAssertNotEqual(L10n.CrossDayText.title(.zhHans), L10n.CrossDayText.title(.en))
        XCTAssertNotEqual(L10n.IntradayText.riskRadar(.zhHans), L10n.IntradayText.riskRadar(.en))
        XCTAssertNotEqual(L10n.RotationText.title(.zhHans), L10n.RotationText.title(.en))
        XCTAssertNotEqual(L10n.PayoffLabText.title(.zhHans), L10n.PayoffLabText.title(.en))
        XCTAssertNotEqual(L10n.ExportText.title(.zhHans), L10n.ExportText.title(.en))
        XCTAssertTrue(L10n.CommonText.highRank(rank: 7, total: 576, .en).contains("#7 / 576"))
        XCTAssertTrue(L10n.CommonText.highRank(rank: 7, total: 576, .zhHans).contains("#7 / 576"))
    }

    @MainActor
    func testHapticsManagerSafetyAndNaNIntensityGuard() {
        let original = HapticsManager.shared.isEnabled
        defer { HapticsManager.shared.isEnabled = original }

        HapticsManager.shared.isEnabled = true
        HapticsManager.shared.warmUpIfSupported()
        HapticsManager.shared.playLensSwitch()
        HapticsManager.shared.playFilterToggle()
        HapticsManager.shared.playTickerFocus()
        HapticsManager.shared.playSelection()
        HapticsManager.shared.playSliderDetent(intensity: .nan)
        HapticsManager.shared.playZeroDetent()
        HapticsManager.shared.playTimelineScrubTick()
        HapticsManager.shared.playChartScrubTick()
        HapticsManager.shared.playExportSuccess()
        HapticsManager.shared.playRefreshComplete(isLive: true)
        HapticsManager.shared.playWarning()
        HapticsManager.shared.playError()
        HapticsManager.shared.pauseForBackground()

        HapticsManager.shared.isEnabled = false
        HapticsManager.shared.playLensSwitch()
        XCTAssertFalse(HapticsManager.shared.isEnabled)
    }

    // MARK: - 4. MassiveAPIService Parsers, Sanitizer & Live Overlay

    func testSanitizedSymbolValidNormalizationAndAntiSSRFRejection() {
        XCTAssertEqual(MassiveAPIService.sanitizedSymbol("spy"), "SPY")
        XCTAssertEqual(MassiveAPIService.sanitizedSymbol("  brk.b "), "BRK.B")
        XCTAssertEqual(MassiveAPIService.sanitizedSymbol("vix-1"), "VIX-1")
        XCTAssertEqual(MassiveAPIService.sanitizedSymbol("NVDA"), "NVDA")

        let invalidInputs = [
            "",
            "   ",
            "../etc",
            "SPY/QQQ",
            "SPY?apiKey=1",
            "TOOLONGSYMBOL123",
            "NVDA@host",
            "SPY%2F",
            "A..B",
            "SPY\nQQQ"
        ]
        for bad in invalidInputs {
            XCTAssertNil(MassiveAPIService.sanitizedSymbol(bad), "Should reject unsafe symbol: \(bad)")
        }
    }

    func testParseMarketStatusResponseValidDefaultsAndMalformed() throws {
        let validJSON = Data("""
        {
          "market": "open",
          "serverTime": "2026-12-18T15:30:00Z",
          "afterHours": false,
          "earlyHours": true
        }
        """.utf8)
        let parsed = try MassiveAPIService.parseMarketStatusResponse(data: validJSON)
        XCTAssertEqual(parsed.market, "open")
        XCTAssertEqual(parsed.serverTimeISO, "2026-12-18T15:30:00Z")
        XCTAssertFalse(parsed.afterHours)
        XCTAssertTrue(parsed.earlyHours)
        XCTAssertTrue(parsed.isLiveConnected)

        let emptyObj = try MassiveAPIService.parseMarketStatusResponse(data: Data("{}".utf8))
        XCTAssertEqual(emptyObj.market, "unknown")
        XCTAssertTrue(emptyObj.isLiveConnected)

        XCTAssertThrowsError(try MassiveAPIService.parseMarketStatusResponse(data: Data("not json".utf8))) { err in
            guard case MassiveAPIError.decodingFailed = err else {
                XCTFail("Expected decodingFailed error, got \(err)")
                return
            }
        }
    }

    func testParseMassiveOptionChainResponseFullPayloadAndMetrics() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 18)
        let payload = Data("""
        {
          "results": [
            {
              "ticker": "O:NVDA261218C00140000",
              "break_even_price": 144.2,
              "implied_volatility": 0.54,
              "open_interest": 42000,
              "details": {
                "ticker": "O:NVDA261218C00140000",
                "contract_type": "call",
                "expiration_date": "2026-12-18",
                "strike_price": 140.0
              },
              "day": { "close": 4.2, "volume": 120000, "vwap": 4.1 },
              "last_quote": { "bid": 4.1, "ask": 4.3, "midpoint": 4.2 },
              "last_trade": { "price": 4.2 },
              "greeks": { "delta": 0.56, "gamma": 0.04, "theta": -0.25, "vega": 0.08 },
              "underlying_asset": { "price": 141.5 }
            },
            {
              "ticker": "O:NVDA261218P00135000",
              "break_even_price": 132.5,
              "implied_volatility": 0.58,
              "open_interest": 25000,
              "details": {
                "ticker": "O:NVDA261218P00135000",
                "contract_type": "put",
                "expiration_date": "2026-12-18",
                "strike_price": 135.0
              },
              "day": { "close": 2.5, "volume": 60000 },
              "last_quote": { "bid": 2.4, "ask": 2.6, "midpoint": 2.5 },
              "last_trade": { "price": 2.5 },
              "greeks": { "delta": -0.34, "gamma": 0.03, "theta": -0.18, "vega": 0.07 },
              "underlying_asset": { "price": 141.5 }
            },
            {
              "ticker": "O:NVDA270618C00160000",
              "implied_volatility": 0.48,
              "open_interest": 18000,
              "details": {
                "ticker": "O:NVDA270618C00160000",
                "contract_type": "call",
                "expiration_date": "2027-06-18",
                "strike_price": 160.0
              },
              "day": { "close": 15.0, "volume": 30000 },
              "last_quote": { "bid": 14.8, "ask": 15.2, "midpoint": 15.0 },
              "underlying_asset": { "price": 141.5 }
            },
            {
              "ticker": "O:NVDA270618P00120000",
              "implied_volatility": 0.50,
              "open_interest": 12000,
              "details": {
                "ticker": "O:NVDA270618P00120000",
                "contract_type": "put",
                "expiration_date": "2027-06-18",
                "strike_price": 120.0
              },
              "day": { "close": 10.0, "volume": 10000 },
              "last_quote": { "bid": 9.8, "ask": 10.2, "midpoint": 10.0 },
              "underlying_asset": { "price": 141.5 }
            },
            {
              "ticker": "O:INVALID_ZERO_STRIKE",
              "details": { "contract_type": "call", "strike_price": 0.0 }
            }
          ]
        }
        """.utf8)

        let result = try MassiveAPIService.parseMassiveOptionChainResponse(
            symbol: "nvda",
            data: payload,
            sourceMode: .massiveDirect,
            upstreamHost: "api.massive.com",
            now: anchorNow
        )

        XCTAssertEqual(result.symbol, "NVDA")
        XCTAssertEqual(result.contracts.count, 4)
        XCTAssertEqual(result.underlyingPrice, 141.5, accuracy: 0.01)
        XCTAssertEqual(result.totalVolume, 220_000)
        XCTAssertEqual(result.callVolume, 150_000)
        XCTAssertEqual(result.putVolume, 70_000)
        XCTAssertEqual(result.cpRatio, (150_000.0 / 70_000.0), accuracy: 0.02)
        // LEAP (>= 84D): 30,000 calls / 10,000 puts = 3.00
        XCTAssertEqual(result.leapCPRatio, 3.00, accuracy: 0.01)
        // Far-dated (>= 28D): 40,000 / 220,000 = 18.2%
        XCTAssertEqual(result.farDatedSharePct, 18.2, accuracy: 0.2)
        XCTAssertEqual(result.topContract, "1218.C.140")
        XCTAssertEqual(result.topContractDTE, "0DTE")
        XCTAssertEqual(result.topContractSide, .call)
        XCTAssertEqual(result.topContractStrike, 140.0, accuracy: 0.01)
        XCTAssertGreaterThan(result.estimatedNotionalUSD, 100_000_000.0)
        XCTAssertEqual(result.sourceMode, .massiveDirect)
        XCTAssertEqual(result.upstreamHost, "api.massive.com")
    }

    func testParseMassiveOptionChainSynthesizesBlackScholesWhenGreeksOmitted() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 18)
        let sparsePayload = Data("""
        {
          "results": [
            {
              "details": {
                "ticker": "O:SPY270115C00730000",
                "contract_type": "call",
                "expiration_date": "2027-01-15",
                "strike_price": 730.0
              },
              "day": { "close": 12.5, "volume": 15000 }
            }
          ]
        }
        """.utf8)

        let res = try MassiveAPIService.parseMassiveOptionChainResponse(
            symbol: "SPY",
            data: sparsePayload,
            now: anchorNow
        )
        let first = try XCTUnwrap(res.contracts.first)
        XCTAssertGreaterThan(first.delta, 0.0)
        XCTAssertLessThan(first.delta, 1.0)
        XCTAssertGreaterThan(first.gamma, 0.0)
        XCTAssertGreaterThan(first.vega, 0.0)
        XCTAssertGreaterThan(first.breakEven, 730.0)
        XCTAssertEqual(res.topContract, "0115.C.730")
        XCTAssertEqual(res.topContractDTE, "28D out")
    }

    func testParseMassiveOptionChainInvalidJSONThrows() {
        XCTAssertThrowsError(
            try MassiveAPIService.parseMassiveOptionChainResponse(symbol: "SPY", data: Data("{bad".utf8))
        )
    }

    func testParseProxyOptionChainResponseFullPayload() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 18)
        let proxyJSON = Data("""
        {
          "symbol": "SPY",
          "underlying_price": 728.4,
          "upstream": "kzg-edge.example.com",
          "contracts": [
            {
              "contract_ticker": "O:SPY261224C00730000",
              "expiration_date": "2026-12-24",
              "contract_type": "call",
              "strike_price": 730.0,
              "bid": 5.10,
              "ask": 5.30,
              "last": 5.20,
              "volume": 90000,
              "open_interest": 120000,
              "implied_volatility": 0.19,
              "break_even_price": 735.2,
              "greeks": { "delta": 0.48, "gamma": 0.02, "theta": -0.35, "vega": 0.31 }
            },
            {
              "contract_ticker": "O:SPY261224P00720000",
              "expiration_date": "2026-12-24",
              "contract_type": "put",
              "strike_price": 720.0,
              "bid": 3.40,
              "ask": 3.60,
              "last": 3.50,
              "volume": 45000,
              "open_interest": 80000,
              "implied_volatility": 0.21,
              "greeks": { "delta": -0.31, "gamma": 0.02, "theta": -0.28, "vega": 0.29 }
            }
          ]
        }
        """.utf8)

        let res = try MassiveAPIService.parseProxyOptionChainResponse(
            symbol: "SPY",
            data: proxyJSON,
            now: anchorNow
        )
        XCTAssertEqual(res.symbol, "SPY")
        XCTAssertEqual(res.sourceMode, .kzgProxy)
        XCTAssertEqual(res.upstreamHost, "kzg-edge.example.com")
        XCTAssertEqual(res.contracts.count, 2)
        XCTAssertEqual(res.totalVolume, 135_000)
        XCTAssertEqual(res.cpRatio, 2.00, accuracy: 0.01)
        XCTAssertEqual(res.topContract, "1224.C.730")
        XCTAssertEqual(res.topContractDTE, "6D out")
        XCTAssertEqual(res.underlyingPrice, 728.4, accuracy: 0.01)

        XCTAssertThrowsError(
            try MassiveAPIService.parseProxyOptionChainResponse(symbol: "SPY", data: Data("nope".utf8))
        )
    }

    func testParseStockAggsResponseMassiveResultsAndProxyBars() throws {
        let massiveAggs = Data("""
        {
          "results": [
            { "t": 1797465600000, "o": 138.0, "h": 141.0, "l": 137.5, "c": 140.2, "v": 45000000, "vw": 139.6, "n": 250000 },
            { "t": 0, "c": 140.0 },
            { "t": 1797552000000, "o": 140.5, "h": 143.0, "l": 139.0, "c": 142.4, "v": 52000000, "vw": 141.2, "n": 310000 }
          ]
        }
        """.utf8)
        let parsedDirect = try MassiveAPIService.parseStockAggsResponse(data: massiveAggs)
        XCTAssertEqual(parsedDirect.count, 2)
        XCTAssertEqual(parsedDirect[0].close, 140.2, accuracy: 0.01)
        XCTAssertEqual(parsedDirect[1].transactions, 310_000)

        let proxyAggs = Data("""
        {
          "bars": [
            { "t": 1797552000000, "c": 726.8, "v": 80000000 }
          ]
        }
        """.utf8)
        let parsedProxy = try MassiveAPIService.parseStockAggsResponse(data: proxyAggs)
        XCTAssertEqual(parsedProxy.count, 1)
        XCTAssertEqual(parsedProxy[0].open, 726.8, accuracy: 0.01)
        XCTAssertEqual(parsedProxy[0].vwap, 726.8, accuracy: 0.01)

        XCTAssertThrowsError(try MassiveAPIService.parseStockAggsResponse(data: Data("[invalid]".utf8)))
    }

    func testOverlayLiveMetricsUpdatesSymbolsAndPreserves576History() throws {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let liveNVDA = LiveSymbolOverlayMetric(
            symbol: "NVDA",
            totalVolume: 9_200_000, // 920.0 x10k
            cpRatio: 3.15,
            leapCPRatio: 2.60,
            estimatedNotionalUSD: 3_400_000_000.0, // $3,400M
            farDatedSharePct: 24.5,
            topContract: "1224.C.145",
            topContractDTE: "6D out",
            topContractSide: .call,
            topContractStrike: 145.0
        )
        let liveSPY = LiveSymbolOverlayMetric(
            symbol: "SPY",
            totalVolume: 18_500_000, // 1,850.0 x10k
            cpRatio: 1.48,
            leapCPRatio: 1.55,
            estimatedNotionalUSD: 3_600_000_000.0,
            farDatedSharePct: 14.0,
            topContract: "1218.C.730",
            topContractDTE: "0DTE",
            topContractSide: .call,
            topContractStrike: 730.0
        )

        let overlaid = MassiveAPIService.overlayLiveMetrics(
            onto: base,
            metricsBySymbol: ["NVDA": liveNVDA, "SPY": liveSPY],
            mode: .massiveDirect
        )

        XCTAssertEqual(overlaid.dataSource, .massiveDirect)
        XCTAssertEqual(overlaid.dataVersionLabel, "LIVE_Massive_v3_Overlay")
        XCTAssertEqual(overlaid.crossDayHistory.count, 576)

        let nvda = try XCTUnwrap(overlaid.row(for: "NVDA"))
        XCTAssertEqual(nvda.volumeTenK, 920.0, accuracy: 0.1)
        XCTAssertEqual(nvda.premiumMillions, 3400.0, accuracy: 0.1)
        XCTAssertEqual(nvda.cpRatio, 3.15, accuracy: 0.01)
        XCTAssertEqual(nvda.leapCPRatio, 2.60, accuracy: 0.01)
        XCTAssertEqual(nvda.topContract, "1224.C.145")
        XCTAssertEqual(nvda.topContractDTE, "6D out")
        XCTAssertEqual(nvda.topContractStrike, 145.0, accuracy: 0.01)
        XCTAssertEqual(nvda.sparkline60D.last ?? 0, 920.0, accuracy: 0.1)

        let laneShareSum = overlaid.indexLane.sharePct + overlaid.etfLane.sharePct + overlaid.stockLane.sharePct
        XCTAssertEqual(laneShareSum, 100.0, accuracy: 0.2)
        XCTAssertGreaterThan(overlaid.totalVolumeTenK, base.totalVolumeTenK)
    }

    func testOverlayLiveMetricsEmptyAndProxyReranking() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let unchanged = MassiveAPIService.overlayLiveMetrics(onto: base, metricsBySymbol: [:], mode: .kzgProxy)
        XCTAssertEqual(unchanged.totalVolumeTenK, base.totalVolumeTenK, accuracy: 0.01)

        // Boost IWM volume above SPY & QQQ to verify dynamic rank re-sorting
        let hugeIWM = LiveSymbolOverlayMetric(
            symbol: "IWM",
            totalVolume: 25_000_000, // 2,500 x10k
            cpRatio: 1.95,
            leapCPRatio: 1.80,
            estimatedNotionalUSD: 4_500_000_000.0,
            farDatedSharePct: 20.0,
            topContract: "1218.C.230",
            topContractDTE: "0DTE",
            topContractSide: .call,
            topContractStrike: 230.0
        )
        let reranked = MassiveAPIService.overlayLiveMetrics(onto: base, metricsBySymbol: ["IWM": hugeIWM], mode: .kzgProxy)
        XCTAssertEqual(reranked.dataVersionLabel, "LIVE_KZG_Proxy_Overlay")
        XCTAssertEqual(reranked.indexRows.first?.symbol, "IWM")
        XCTAssertEqual(reranked.indexRows.first?.rank, 1)
    }

    func testMassiveAPIServiceOfflineBaselineAsyncEndpoints() async throws {
        let service = MassiveAPIService(keychainService: Self.makeIsolatedKeychainService())
        let status = try await service.fetchMarketStatus(mode: .embeddedBaseline)
        XCTAssertEqual(status, .offline)

        let chain = try await service.fetchOptionChain(symbol: "NVDA", mode: .embeddedBaseline)
        XCTAssertEqual(chain.symbol, "NVDA")
        XCTAssertEqual(chain.contracts.count, 56)
        XCTAssertEqual(chain.sourceMode, .embeddedBaseline)

        let bars = try await service.fetchStockAggs(symbol: "SPY", limit: 30, mode: .embeddedBaseline)
        XCTAssertEqual(bars.count, 30)
        XCTAssertTrue(bars.allSatisfy { $0.close > 0 && $0.high >= $0.low })

        let conn = await service.testConnection(mode: .embeddedBaseline)
        XCTAssertTrue(conn.isSuccess)
        XCTAssertEqual(conn.latencyMs, 0)

        let refresh = try await service.refreshLiveSnapshot(
            base: EmbeddedOptionBaseline.defaultSnapshot(),
            mode: .embeddedBaseline
        )
        XCTAssertFalse(refresh.isLiveOverlay)
        XCTAssertEqual(refresh.snapshot.allRankedRows.count, 38)
    }

    func testMassiveAPIServiceValidationErrorsWithoutNetwork() async {
        let service = MassiveAPIService(keychainService: Self.makeIsolatedKeychainService())

        do {
            _ = try await service.fetchOptionChain(symbol: "../etc", mode: .embeddedBaseline)
            XCTFail("Expected invalidSymbol error")
        } catch let err as MassiveAPIError {
            XCTAssertEqual(err, .invalidSymbol("../etc"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        do {
            _ = try await service.fetchMarketStatus(mode: .massiveDirect, apiKeyOverride: "")
            XCTFail("Expected missingAPIKey error")
        } catch let err as MassiveAPIError {
            XCTAssertEqual(err, .missingAPIKey)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        do {
            _ = try await service.fetchMarketStatus(mode: .kzgProxy, proxyURLOverride: "ftp://bad.host")
            XCTFail("Expected invalidConfiguration error")
        } catch let err as MassiveAPIError {
            guard case .invalidConfiguration = err else {
                XCTFail("Expected invalidConfiguration, got \(err)")
                return
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testMassiveAPIErrorBilingualMessages() {
        let errors: [MassiveAPIError] = [
            .invalidConfiguration("bad"),
            .invalidSymbol("$$$"),
            .missingAPIKey,
            .invalidAPIKey,
            .rateLimited(retryAfterSeconds: 30),
            .rateLimited(retryAfterSeconds: nil),
            .networkOffline,
            .httpError(statusCode: 503, message: "Service Unavailable"),
            .decodingFailed("corrupt"),
            .cancelled
        ]
        for err in errors {
            let en = err.localizedMessage(isChinese: false)
            let zh = err.localizedMessage(isChinese: true)
            XCTAssertFalse(en.isEmpty)
            XCTAssertFalse(zh.isEmpty)
            XCTAssertNotEqual(en, zh)
        }
    }

    // MARK: - 5. ViewModel, Deep Links & Unified Sheet Router (@MainActor)

    @MainActor
    private static func makeTestViewModel() throws -> (vm: OptionBriefViewModel, suiteName: String) {
        let (defaults, suite) = try Self.makeIsolatedDefaults()
        let service = MassiveAPIService(keychainService: Self.makeIsolatedKeychainService())
        let vm = OptionBriefViewModel(
            apiService: service,
            defaults: defaults,
            keychainService: Self.makeIsolatedKeychainService(),
            initialSnapshot: EmbeddedOptionBaseline.defaultSnapshot()
        )
        return (vm, suite)
    }

    @MainActor
    func testViewModelInitialStateOfflineBaseline() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.selectedLens, .overview)
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
        XCTAssertTrue(vm.isViewingLatestSession)
        XCTAssertEqual(vm.selectedDateIndex, 575)
        XCTAssertEqual(vm.focusedSymbol, "NVDA")
        XCTAssertEqual(vm.snapshot.allRankedRows.count, 38)
        XCTAssertEqual(vm.triggeredAlertRules.count, 3)
        XCTAssertEqual(vm.payoffLegs.count, 2)
        XCTAssertNil(vm.activeSheet)
    }

    @MainActor
    func testViewModelLensSwitchingLanguageAndThemeCycle() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        for lens in OptionLensTab.allCases {
            vm.selectLens(lens)
            XCTAssertEqual(vm.selectedLens, lens)
        }

        let startLang = vm.language
        vm.toggleLanguage()
        XCTAssertEqual(vm.language, startLang.toggled)
        vm.toggleLanguage()
        XCTAssertEqual(vm.language, startLang)

        vm.themeMode = .system
        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .light)
        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .dark)
        vm.cycleThemeMode()
        XCTAssertEqual(vm.themeMode, .system)
    }

    @MainActor
    func testViewModelDateSteppingClampingAndJumpToLatest() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.stepSession(by: -1)
        XCTAssertEqual(vm.allSessionDatesISO.count, 576)
        XCTAssertEqual(vm.selectedDateIndex, 574)
        XCTAssertEqual(vm.selectedDateISO, "2026-12-17")
        XCTAssertFalse(vm.isViewingLatestSession)

        // Stepping forward back to latest must work without history truncation
        vm.stepSession(by: 1)
        XCTAssertEqual(vm.selectedDateIndex, 575)
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
        XCTAssertTrue(vm.isViewingLatestSession)

        vm.stepSession(by: -10_000)
        XCTAssertEqual(vm.allSessionDatesISO.count, 576)
        XCTAssertEqual(vm.selectedDateIndex, 0)
        XCTAssertEqual(vm.selectedDateISO, "2024-05-17")
        XCTAssertFalse(vm.isViewingLatestSession)

        vm.selectDateISO("1999-01-01", playHaptic: false)
        XCTAssertEqual(vm.selectedDateISO, "2024-05-17")

        vm.jumpToLatestSession()
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
        XCTAssertTrue(vm.isViewingLatestSession)
        XCTAssertEqual(vm.historyUpToSelectedDate.count, 576)
    }

    @MainActor
    func testViewModelSymbolFocusChainAndSpotLookup() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.focusSymbol(" tsla ", openSheet: false)
        XCTAssertEqual(vm.focusedSymbol, "TSLA")
        XCTAssertEqual(vm.focusedTickerRow?.symbol, "TSLA")
        XCTAssertEqual(vm.spotPrice(for: "TSLA"), 389.40, accuracy: 0.01)
        XCTAssertEqual(vm.optionChain(for: "TSLA").count, 56)
        XCTAssertNil(vm.activeSheet)

        vm.focusSymbol("amd", openSheet: true)
        XCTAssertEqual(vm.focusedSymbol, "AMD")
        XCTAssertEqual(vm.activeSheet, .symbolFocus("AMD"))
    }

    @MainActor
    func testViewModelFlowFilteringMutualExclusionAndReset() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.filteredFlowEntries.count, 28)

        vm.toggleIncludeFlowSymbol("NVDA")
        XCTAssertTrue(vm.flowFilter.includeSymbols.contains("NVDA"))
        XCTAssertEqual(vm.filteredFlowEntries.count, 1)

        // Excluding NVDA removes it from includeSymbols cleanly
        vm.toggleExcludeFlowSymbol("NVDA")
        XCTAssertFalse(vm.flowFilter.includeSymbols.contains("NVDA"))
        XCTAssertTrue(vm.flowFilter.excludeSymbols.contains("NVDA"))
        XCTAssertEqual(vm.filteredFlowEntries.count, 27)

        vm.toggleFlowStrategyTag(.longCall)
        vm.toggleFlowExpiry(.dte0)
        vm.toggleFlowOrderType(.momentum)
        vm.setFlowBias(.bullish)
        XCTAssertGreaterThanOrEqual(vm.flowFilter.activeFilterCount, 4)

        vm.flowFilter.sortByPremiumDescending = true
        let sorted = vm.filteredFlowEntries
        if sorted.count >= 2 {
            XCTAssertGreaterThanOrEqual(sorted[0].premiumMillions, sorted[1].premiumMillions)
        }

        vm.resetFlowFilters()
        XCTAssertFalse(vm.flowFilter.isActive)
        XCTAssertEqual(vm.filteredFlowEntries.count, 28)
        XCTAssertGreaterThanOrEqual(vm.filteredFlowBullishSharePct, 0.0)
        XCTAssertLessThanOrEqual(vm.filteredFlowBullishSharePct, 100.0)
    }

    @MainActor
    func testViewModelReportSortingSearchAndDeskFilter() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.toggleReportSort(.volume)
        XCTAssertEqual(vm.reportSortKey, .volume)
        XCTAssertFalse(vm.reportSortAscending)
        XCTAssertEqual(vm.filteredAllRankedRows.first?.symbol, "SPY")

        vm.toggleReportSort(.volume)
        XCTAssertTrue(vm.reportSortAscending)
        XCTAssertEqual(vm.filteredAllRankedRows.first?.symbol, "SOFI")

        vm.reportLaneFilter = .etf
        XCTAssertEqual(vm.filteredAllRankedRows.count, 10)

        vm.reportLaneFilter = nil
        vm.reportSearchQuery = "1218.C.140"
        XCTAssertEqual(vm.filteredAllRankedRows.map(\.symbol), ["NVDA"])

        vm.reportSearchQuery = ""
        vm.activeDeskFilterID = "desk-ai-semis"
        XCTAssertEqual(vm.activeDesk?.id, "desk-ai-semis")
        XCTAssertEqual(vm.filteredAllRankedRows.count, 8)
    }

    @MainActor
    func testViewModelRotationQuadrantAndLaneFilters() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.filteredRotationRows.count, 38)
        vm.toggleRotationQuadrant(.bothWarming)
        XCTAssertEqual(vm.filteredRotationRows.count, 23)
        vm.toggleRotationQuadrant(.bothWarming)
        XCTAssertNil(vm.rotationQuadrantFilter)
        XCTAssertEqual(vm.filteredRotationRows.count, 38)

        vm.rotationLaneFilter = .index
        XCTAssertEqual(vm.filteredRotationRows.count, 3)
    }

    @MainActor
    func testViewModelPayoffLabPresetsAndLegCRUD() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let expectedLegCounts: [(PayoffStrategyPreset, Int)] = [
            (.longCall, 1),
            (.longPut, 1),
            (.bullCallSpread, 2),
            (.bearPutSpread, 2),
            (.longStraddle, 2),
            (.ironCondor, 4)
        ]

        for (preset, count) in expectedLegCounts {
            vm.applyPayoffPreset(preset, for: "NVDA")
            XCTAssertEqual(vm.payoffLegs.count, count)
            let curve = vm.currentPayoffResult(steps: 41)
            XCTAssertEqual(curve.points.count, 41)
            XCTAssertTrue(curve.maxProfit.isFinite && curve.maxLoss.isFinite)
        }

        // Max 6 legs cap
        vm.addPayoffLeg(OptionPayoffLeg(id: "extra-1", isCall: true, isLong: true, strike: 150, premium: 3.0))
        vm.addPayoffLeg(OptionPayoffLeg(id: "extra-2", isCall: true, isLong: false, strike: 160, premium: 1.5))
        vm.addPayoffLeg(OptionPayoffLeg(id: "extra-3-blocked", isCall: false, isLong: true, strike: 130, premium: 2.0))
        XCTAssertEqual(vm.payoffLegs.count, 6)

        vm.removePayoffLeg(id: "extra-1")
        XCTAssertEqual(vm.payoffLegs.count, 5)

        let sampleContract = try XCTUnwrap(vm.optionChain(for: "AAPL").first)
        vm.addPayoffLeg(from: sampleContract, isLong: true)
        XCTAssertEqual(vm.payoffSymbol, "AAPL")
        XCTAssertEqual(vm.payoffLegs.count, 1)
        XCTAssertEqual(vm.activeSheet, .payoffLab("AAPL"))
    }

    @MainActor
    func testViewModelDesksAlertsAndNotesCRUD() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let desk = WatchlistDesk(id: "desk-test", name: "Earnings", symbols: ["NVDA"])
        vm.upsertWatchlistDesk(desk)
        XCTAssertTrue(vm.isSymbolInAnyDesk("NVDA"))

        vm.toggleSymbol("TSLA", inDesk: "desk-test")
        XCTAssertTrue(vm.desksContaining(symbol: "TSLA").contains(where: { $0.id == "desk-test" }))

        vm.toggleSymbol("TSLA", inDesk: "desk-test")
        XCTAssertFalse(vm.desksContaining(symbol: "TSLA").contains(where: { $0.id == "desk-test" }))

        vm.activeDeskFilterID = "desk-test"
        vm.deleteWatchlistDesk(id: "desk-test")
        XCTAssertNil(vm.activeDeskFilterID)

        let rule = OptionAlertRule(id: "alert-spy-vol", symbol: "SPY", metric: .volumeTenK, comparator: .greaterThanOrEqual, threshold: 1000.0)
        vm.upsertAlertRule(rule)
        XCTAssertEqual(vm.triggeredAlertRules.count, 4)
        vm.toggleAlertRule(id: "alert-spy-vol")
        XCTAssertEqual(vm.triggeredAlertRules.count, 3)
        vm.deleteAlertRule(id: "alert-spy-vol")
        XCTAssertEqual(vm.alerts.count, 3)

        vm.saveSymbolNote(symbol: "SPY", text: "0DTE gamma pin at 727")
        XCTAssertEqual(vm.noteText(for: "spy"), "0DTE gamma pin at 727")
    }

    @MainActor
    func testViewModelDeepLinksLensesSymbolsDatesAndSheets() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://lens/flow"))))
        XCTAssertEqual(vm.selectedLens, .flow)

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://lens/rotation"))))
        XCTAssertEqual(vm.selectedLens, .rotation)

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://symbol/NVDA"))))
        XCTAssertEqual(vm.focusedSymbol, "NVDA")
        XCTAssertEqual(vm.activeSheet, .symbolFocus("NVDA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/2026-12-11"))))
        XCTAssertEqual(vm.selectedDateISO, "2026-12-11")

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel/NVDA/AMD"))))
        XCTAssertEqual(vm.activeSheet, .symbolDuel("NVDA", "AMD"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://calendar"))))
        XCTAssertEqual(vm.activeSheet, .calendar)

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://settings"))))
        XCTAssertEqual(vm.activeSheet, .massiveSettings)

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://export"))))
        XCTAssertEqual(vm.activeSheet, .exportStudio)

        // Invalid scheme, unknown date, SSRF symbol rejected
        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "https://example.com/lens/flow"))))
        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/1990-01-01"))))
        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://lens/unknown"))))
    }

    @MainActor
    func testViewModelUnifiedSheetRouterQueuedHandoffWithMountedHost() async throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.isSheetHostMounted = true
        vm.presentSheet(.calendar)
        XCTAssertEqual(vm.activeSheet, .calendar)

        // Requesting another sheet while one is active clears current & queues target
        vm.presentSheet(.symbolFocus("NVDA"))
        XCTAssertNil(vm.activeSheet)

        // Simulate UIKit .sheet onDismiss callback
        vm.handleActiveSheetDismissed()
        try await Task.sleep(for: .milliseconds(220))
        XCTAssertEqual(vm.activeSheet, .symbolFocus("NVDA"))
    }

    @MainActor
    func testViewModelUnifiedSheetRouterHeadlessFallbackAndDismissCancel() async throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.isSheetHostMounted = false
        vm.presentSheet(.exportStudio)
        XCTAssertEqual(vm.activeSheet, .exportStudio)

        vm.presentSheet(.massiveSettings)
        XCTAssertNil(vm.activeSheet)

        // Headless fallback timer is 420ms -> wait 560ms to confirm delivery
        try await Task.sleep(for: .milliseconds(560))
        XCTAssertEqual(vm.activeSheet, .massiveSettings)

        // Dismiss cancels any queued handoff
        vm.presentSheet(.alerts)
        XCTAssertNil(vm.activeSheet)
        vm.dismissActiveSheet()
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNil(vm.activeSheet)
    }

    @MainActor
    func testViewModelTextDigestSearchAndResetAllPreferences() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let zhDigest = vm.textDigest(language: .zhHans)
        let enDigest = vm.textDigest(language: .en)
        XCTAssertTrue(zhDigest.contains("2026-12-18"))
        XCTAssertTrue(zhDigest.contains("8,575.8万"))
        XCTAssertTrue(zhDigest.contains("1.55"))
        XCTAssertTrue(enDigest.contains("2026-12-18"))
        XCTAssertTrue(enDigest.contains("$57.2B"))
        XCTAssertTrue(enDigest.contains("Not financial advice"))

        XCTAssertEqual(vm.searchResults(for: "").count, 20)
        XCTAssertTrue(vm.searchResults(for: "NVDA").contains(where: { $0.symbol == "NVDA" }))
        XCTAssertTrue(vm.searchResults(for: "1218.C.140").contains(where: { $0.symbol == "NVDA" }))

        vm.themeMode = .dark
        vm.focusedSymbol = "TSLA"
        vm.saveSymbolNote(symbol: "TSLA", text: "Temp")
        vm.resetAllLocalPreferences()

        XCTAssertEqual(vm.themeMode, .system)
        XCTAssertEqual(vm.focusedSymbol, "NVDA")
        XCTAssertEqual(vm.noteText(for: "TSLA"), "")
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
    }

    @MainActor
    func testViewModelAsyncOfflineRefreshAndChainLoad() async throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.dataSourceMode = .embeddedBaseline
        await vm.refreshLiveData()
        XCTAssertFalse(vm.isRefreshing)
        XCTAssertEqual(vm.marketStatus, .offline)

        await vm.loadOptionChain(for: "SPY", forceRefresh: true)
        XCTAssertNil(vm.loadingChainSymbol)
        XCTAssertEqual(vm.liveChains["SPY"]?.count, 56)

        await vm.loadStockAggs(for: "SPY")
        XCTAssertFalse(vm.recentAggBars["SPY"]?.isEmpty ?? true)

        let conn = await vm.testLiveConnection(mode: .embeddedBaseline)
        XCTAssertTrue(conn.isSuccess)
    }

    @MainActor
    func testViewModelComputedAnalyticsFlowCountersAndSessionLookup() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.sessionPercentiles.volume.highRank, 7)
        XCTAssertEqual(vm.crossDaySeries.count, 90)
        XCTAssertEqual(vm.fiveDayStage.endDateISO, "2026-12-18")
        XCTAssertEqual(vm.rhythm5_20_60.band20D.label, "20D")
        XCTAssertEqual(vm.closingConfirmation.confirmedCount, 3)
        XCTAssertEqual(vm.rangePosition.rankIn20D, 1)
        XCTAssertEqual(vm.intradayRiskRadar.riskScore, 66)
        XCTAssertEqual(vm.rotationAnalytics.warmCount, 32)
        XCTAssertEqual(vm.flowCount(for: .longCall), 4)
        XCTAssertGreaterThan(vm.flowCount(for: .sweep), 0)
        XCTAssertGreaterThan(vm.flowCount(for: .dte0), 0)
        XCTAssertNotNil(vm.sessionPoint(for: "2026-12-18"))
        XCTAssertEqual(vm.snapshot(for: "2026-12-11").dateISO, "2026-12-11")
    }

    // MARK: - 6. Additional Edge-Case, Codable & Monotonicity Coverage

    func testCodableRoundTripFullOptionUniverseSnapshot() throws {
        let original = EmbeddedOptionBaseline.defaultSnapshot(now: Date(timeIntervalSince1970: 1_797_600_000))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let encoded = try encoder.encode(original)
        XCTAssertGreaterThan(encoded.count, 5_000)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(OptionUniverseSnapshot.self, from: encoded)
        XCTAssertEqual(decoded, original)
    }

    func testDailyOptionTickerRowQuadrantBoundaryClassification() {
        let bw = makeSyntheticRow(volDelta20DPct: 0.1, premDelta20DPct: 0.1)
        XCTAssertEqual(bw.quadrant, .bothWarming)
        XCTAssertTrue(bw.isWarming)

        let pf = makeSyntheticRow(volDelta20DPct: 0.0, premDelta20DPct: 12.0)
        XCTAssertEqual(pf.quadrant, .premiumFirst)
        XCTAssertFalse(pf.isWarming)

        let vf = makeSyntheticRow(volDelta20DPct: 12.0, premDelta20DPct: 0.0)
        XCTAssertEqual(vf.quadrant, .volumeFirst)
        XCTAssertTrue(vf.isWarming)

        let bc = makeSyntheticRow(volDelta20DPct: 0.0, premDelta20DPct: 0.0)
        XCTAssertEqual(bc.quadrant, .bothCooling)

        let nanRow = makeSyntheticRow(volDelta20DPct: .nan, premDelta20DPct: .nan)
        XCTAssertEqual(nanRow.quadrant, .bothCooling)
        XCTAssertFalse(nanRow.isWarming)
    }

    func testDailyOptionTickerRowZeroVolumeAndEmptySlotsSafety() {
        let empty = makeSyntheticRow(
            volumeTenK: 0.0,
            premiumMillions: 0.0,
            sparkline60D: [],
            intraday13Slots: []
        )
        XCTAssertEqual(empty.premiumPerContract, 0.0)
        XCTAssertEqual(empty.intradayTotalTenK, 0.0)
        XCTAssertEqual(empty.openHourSharePct, 0.0)
        XCTAssertEqual(empty.middaySharePct, 0.0)
        XCTAssertEqual(empty.closeHourSharePct, 0.0)
        XCTAssertEqual(empty.peakSlotIndex, 0)
        XCTAssertEqual(empty.peakSlotLabel, "09:30")
    }

    func testOptionContractChainItemFallbackMidPriceAndNaNSpreadSafety() {
        let lastOnly = OptionContractChainItem(
            contractTicker: "O:SPY261218P00720000",
            underlying: "SPY",
            expirationISO: "2026-12-18",
            strike: 720.0,
            isCall: false,
            bid: 0.0,
            ask: 0.0,
            last: 3.25,
            volume: 200,
            openInterest: 500,
            impliedVol: 0.18,
            delta: -0.30,
            gamma: 0.02,
            theta: -0.10,
            vega: 0.15,
            breakEven: 716.75,
            underlyingPrice: 726.8
        )
        XCTAssertEqual(lastOnly.side, .put)
        XCTAssertEqual(lastOnly.midPrice, 3.25, accuracy: 0.001)
        XCTAssertEqual(lastOnly.notionalDollars, 65_000.0, accuracy: 0.01)

        let nanQuote = OptionContractChainItem(
            contractTicker: "O:BAD",
            underlying: "SPY",
            expirationISO: "2026-12-18",
            strike: 720.0,
            isCall: true,
            bid: .nan,
            ask: .infinity,
            last: .nan,
            volume: -5,
            openInterest: 0,
            impliedVol: 0.2,
            delta: 0.5,
            gamma: 0.01,
            theta: -0.05,
            vega: 0.1,
            breakEven: 720.0,
            underlyingPrice: 720.0
        )
        XCTAssertEqual(nanQuote.midPrice, 0.0)
        XCTAssertEqual(nanQuote.spreadPct, 0.0)
        XCTAssertEqual(nanQuote.notionalDollars, 0.0)
    }

    func testAllModelEnumsExposeBilingualLabelsAndUniqueIDs() {
        XCTAssertEqual(Set(OptionAssetLane.allCases.map(\.id)).count, 3)
        XCTAssertEqual(Set(OptionLensTab.allCases.map(\.id)).count, 6)
        XCTAssertEqual(Set(OptionStrategyCategory.allCases.map(\.id)).count, 5)
        XCTAssertEqual(Set(OptionStrategyTag.allCases.map(\.id)).count, 15)
        XCTAssertEqual(Set(FlowOrderType.allCases.map(\.id)).count, 8)
        XCTAssertEqual(Set(ExpiryBucket.allCases.map(\.id)).count, 5)
        XCTAssertEqual(Set(FlowBiasFilter.allCases.map(\.id)).count, 3)
        XCTAssertEqual(Set(CrossDayRange.allCases.map(\.id)).count, 4)
        XCTAssertEqual(Set(RotationQuadrant.allCases.map(\.id)).count, 4)
        XCTAssertEqual(Set(OptionAlertMetric.allCases.map(\.id)).count, 5)
        XCTAssertEqual(Set(DataSourceMode.allCases.map(\.id)).count, 3)

        XCTAssertFalse(DataSourceMode.embeddedBaseline.isLive)
        XCTAssertTrue(DataSourceMode.massiveDirect.isLive)
        XCTAssertTrue(DataSourceMode.kzgProxy.isLive)
        XCTAssertEqual(OptionAlertOperator.greaterThanOrEqual.symbol, "≥")
        XCTAssertEqual(OptionAlertOperator.lessThanOrEqual.symbol, "≤")
    }

    func testBlackScholesMonotonicityInSpotStrikeIVAndTime() {
        let baseCall = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 30.0 / 365.0, iv: 0.30, isCall: true
        )
        let higherSpotCall = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 110, strike: 100, timeYears: 30.0 / 365.0, iv: 0.30, isCall: true
        )
        let higherStrikeCall = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 110, timeYears: 30.0 / 365.0, iv: 0.30, isCall: true
        )
        let higherIVCall = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 30.0 / 365.0, iv: 0.60, isCall: true
        )
        let longerTimeCall = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 180.0 / 365.0, iv: 0.30, isCall: true
        )

        XCTAssertGreaterThan(higherSpotCall.price, baseCall.price)
        XCTAssertLessThan(higherStrikeCall.price, baseCall.price)
        XCTAssertGreaterThan(higherIVCall.price, baseCall.price)
        XCTAssertGreaterThan(longerTimeCall.price, baseCall.price)

        let basePut = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 30.0 / 365.0, iv: 0.30, isCall: false
        )
        let higherSpotPut = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 110, strike: 100, timeYears: 30.0 / 365.0, iv: 0.30, isCall: false
        )
        let higherIVPut = OptionAnalyticsEngine.blackScholesPriceAndGreeks(
            spot: 100, strike: 100, timeYears: 30.0 / 365.0, iv: 0.60, isCall: false
        )
        XCTAssertLessThan(higherSpotPut.price, basePut.price)
        XCTAssertGreaterThan(higherIVPut.price, basePut.price)
    }

    func testPayoffCurveShortCallUnlimitedLossAndBullCallSpreadBounded() {
        let shortCall = [OptionPayoffLeg(isCall: true, isLong: false, strike: 100, premium: 4.0, contracts: 1, impliedVol: 0.35, dteDays: 21)]
        let shortCurve = OptionAnalyticsEngine.payoffCurve(legs: shortCall, spot: 100.0, steps: 81)
        XCTAssertFalse(shortCurve.isMaxProfitUnlimited)
        XCTAssertTrue(shortCurve.isMaxLossUnlimited)
        XCTAssertEqual(shortCurve.netDebitOrCredit, -400.0, accuracy: 0.01)
        XCTAssertEqual(shortCurve.maxProfit, 400.0, accuracy: 1.0)

        let bullCall = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100, premium: 6.0, contracts: 1, impliedVol: 0.35, dteDays: 21),
            OptionPayoffLeg(isCall: true, isLong: false, strike: 110, premium: 2.0, contracts: 1, impliedVol: 0.35, dteDays: 21)
        ]
        let spreadCurve = OptionAnalyticsEngine.payoffCurve(legs: bullCall, spot: 100.0, steps: 121)
        XCTAssertFalse(spreadCurve.isMaxProfitUnlimited)
        XCTAssertFalse(spreadCurve.isMaxLossUnlimited)
        XCTAssertEqual(spreadCurve.netDebitOrCredit, 400.0, accuracy: 0.01)
        XCTAssertEqual(spreadCurve.maxProfit, 600.0, accuracy: 5.0)
        XCTAssertEqual(spreadCurve.maxLoss, -400.0, accuracy: 5.0)
        XCTAssertEqual(spreadCurve.breakEvens.count, 1)
        XCTAssertEqual(spreadCurve.breakEvens.first ?? 0, 104.0, accuracy: 0.6)
    }

    func testClosingDayConfirmationBalancedAndCoolingVerdicts() {
        let prev = makeSessionPoint(dateISO: "2026-12-10", vol: 6000, premB: 40.0, cp: 1.20)
        let balancedCur = makeSessionPoint(dateISO: "2026-12-11", vol: 6500, premB: 42.0, cp: 1.18)
        let balanced = OptionAnalyticsEngine.closingDayConfirmation([prev, balancedCur])
        XCTAssertEqual(balanced.confirmedCount, 2)
        XCTAssertEqual(balanced.verdictEN, "Balanced closing confirmation")

        let coolCur = makeSessionPoint(dateISO: "2026-12-11", vol: 4800, premB: 30.0, cp: 0.95)
        let cooling = OptionAnalyticsEngine.closingDayConfirmation([prev, coolCur])
        XCTAssertEqual(cooling.confirmedCount, 0)
        XCTAssertEqual(cooling.verdictEN, "Selective / cooling close")
    }

    func testIntradayRiskRadarCoolSessionBoundedScore() {
        let coolBuckets = IntradayBucketMetric.allSlots.map { slot in
            IntradayBucketMetric(
                slot: slot,
                volumeTenK: 300.0,
                avg20DVolumeTenK: 420.0,
                deltaVs20DPct: -28.6,
                cpRatio: 0.88,
                isHot: false,
                isCool: true
            )
        }
        let radar = OptionAnalyticsEngine.intradayRiskRadar(buckets: coolBuckets, top15: [])
        XCTAssertEqual(radar.hotBucketCount, 0)
        XCTAssertEqual(radar.coolBucketCount, 13)
        XCTAssertGreaterThanOrEqual(radar.riskScore, 0)
        XCTAssertLessThanOrEqual(radar.riskScore, 100)
    }

    func testLiveSymbolOverlayMetricInitFromChainCopiesAllFields() {
        let contracts = EmbeddedOptionBaseline.sampleOptionChain(for: "QQQ")
        let chain = MassiveChainFetchResult(
            symbol: "QQQ",
            contracts: contracts,
            underlyingPrice: 532.0,
            totalVolume: 850_000,
            callVolume: 500_000,
            putVolume: 350_000,
            cpRatio: 1.43,
            leapCPRatio: 1.62,
            estimatedNotionalUSD: 2_800_000_000.0,
            farDatedSharePct: 19.4,
            topContract: "1218.C.532",
            topContractDTE: "0DTE",
            topContractSide: .call,
            topContractStrike: 532.0,
            sourceMode: .massiveDirect,
            upstreamHost: "api.massive.com",
            fetchedAt: Date()
        )
        let metric = LiveSymbolOverlayMetric(from: chain)
        XCTAssertEqual(metric.symbol, "QQQ")
        XCTAssertEqual(metric.totalVolume, 850_000)
        XCTAssertEqual(metric.cpRatio, 1.43, accuracy: 0.001)
        XCTAssertEqual(metric.leapCPRatio, 1.62, accuracy: 0.001)
        XCTAssertEqual(metric.estimatedNotionalUSD, 2_800_000_000.0, accuracy: 1.0)
        XCTAssertEqual(metric.farDatedSharePct, 19.4, accuracy: 0.01)
        XCTAssertEqual(metric.topContract, "1218.C.532")
        XCTAssertEqual(metric.topContractDTE, "0DTE")
        XCTAssertEqual(metric.topContractSide, .call)
        XCTAssertEqual(metric.topContractStrike, 532.0, accuracy: 0.01)
    }

    @MainActor
    func testViewModelDeepLinksAllSecondarySheetsAndHostAlias() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://chain/NVDA"))))
        XCTAssertEqual(vm.activeSheet, .optionChain("NVDA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://payoff/TSLA"))))
        XCTAssertEqual(vm.activeSheet, .payoffLab("TSLA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel/RIOT"))))
        XCTAssertEqual(vm.activeSheet, .symbolDuel("RIOT", "MARA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://alerts"))))
        XCTAssertEqual(vm.activeSheet, .alerts)

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://desks"))))
        XCTAssertEqual(vm.activeSheet, .desks)

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://search"))))
        XCTAssertEqual(vm.activeSheet, .search)

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://changelog"))))
        XCTAssertEqual(vm.activeSheet, .changelog)

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://report"))))
        XCTAssertEqual(vm.selectedLens, .report)
    }

    @MainActor
    func testViewModelScenePhaseAndLiveSyncStatusPresentation() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.handleScenePhaseChange(.active)
        vm.handleScenePhaseChange(.inactive)
        vm.handleScenePhaseChange(.background)

        let states: [LiveSyncStatus] = [
            .idle,
            .syncing,
            .live(updatedCount: 12, syncedAt: Date(), upstreamHost: "api.massive.com"),
            .fallback(reasonEN: "Offline baseline", reasonZH: "离线基线")
        ]
        XCTAssertTrue(states[1].isSyncing)
        XCTAssertTrue(states[2].isLive)
        for st in states {
            XCTAssertFalse(st.badgeText(language: .en).isEmpty)
            XCTAssertFalse(st.badgeText(language: .zhHans).isEmpty)
            XCTAssertFalse(st.detailText(language: .en).isEmpty)
            XCTAssertFalse(st.detailText(language: .zhHans).isEmpty)
        }
    }

    // MARK: - 7. OptionReportRenderer Smoke Tests (PNG & Async 3-Page Vector PDF)

    func testRendererDailySheetPNGProducesValidLargePNGZH() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let pngData = OptionReportRenderer.renderDailySheetPNG(
            snapshot: snap,
            language: .zhHans,
            watermark: true,
            scale: 1.0
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
        XCTAssertNotNil(UIImage(data: pngData))
    }

    func testRendererDailySheetPNGProducesValidLargePNGENNoWatermark() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let pngData = OptionReportRenderer.renderDailySheetPNG(
            snapshot: snap,
            language: .en,
            watermark: false,
            scale: 1.0
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
    }

    func testRendererDailySheetPNGAsyncProducesValidPNG() async {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let pngData = await OptionReportRenderer.renderDailySheetPNGAsync(
            snapshot: snap,
            language: .zhHans,
            watermark: true,
            scale: 1.0
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
    }

    func testRendererMonographPDFAsyncProducesValidPDFHeaderZH() async {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let pdfData = await OptionReportRenderer.renderMonographPDFAsync(
            snapshot: snap,
            language: .zhHans,
            watermark: true
        )
        XCTAssertGreaterThan(pdfData.count, 5_000)
        let pdfMagic = Data("%PDF-".utf8)
        XCTAssertEqual(pdfData.prefix(5), pdfMagic)
    }

    func testRendererMonographPDFAsyncProducesValidPDFHeaderEN() async {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let pdfData = await OptionReportRenderer.renderMonographPDFAsync(
            snapshot: snap,
            language: .en,
            watermark: false
        )
        XCTAssertGreaterThan(pdfData.count, 5_000)
        let pdfMagic = Data("%PDF-".utf8)
        XCTAssertEqual(pdfData.prefix(5), pdfMagic)
    }

    // MARK: - 8. Wave A (v1.01–v1.03) Quantitative Engine & Changelog Tests

    private func makeSyntheticFlow(
        id: String = "f-1",
        symbol: String = "NVDA",
        lane: OptionAssetLane = .singleStock,
        expiryBucket: ExpiryBucket = .dte0,
        premiumMillions: Double = 300.0,
        orderType: FlowOrderType = .sweep,
        strategyTag: OptionStrategyTag = .longCall,
        isBullish: Bool = true
    ) -> OptionFlowEntry {
        OptionFlowEntry(
            id: id,
            time: "10:00",
            symbol: symbol,
            lane: lane,
            strategyText: "Sweep 1218.C.140",
            expiryBucket: expiryBucket,
            premiumMillions: premiumMillions,
            orderType: orderType,
            strategyTag: strategyTag,
            isBullish: isBullish,
            hits: 5,
            contractTicker: "O:\(symbol)261218C00140000",
            deltaPct: 25.0
        )
    }

    // MARK: 8A. Flow Intelligence Summary

    func testFlowIntelligenceSummaryCanonical28Baseline() {
        let flows = EmbeddedOptionBaseline.defaultSnapshot().flowEntries
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: flows)

        XCTAssertEqual(summary.totalNotionalMillions, 22_701.1, accuracy: 0.2)
        XCTAssertEqual(summary.netBullBearMillions, 2_573.1, accuracy: 0.2)
        XCTAssertEqual(summary.sweepSharePct, 38.71, accuracy: 0.05)
        XCTAssertEqual(summary.averageTicketMillions, 810.75, accuracy: 0.1)
        XCTAssertEqual(summary.institutionalBlockCount, 18)
        XCTAssertEqual(summary.aggressiveSweepCount, 6)
        XCTAssertEqual(summary.leapPositioningCount, 2)
        XCTAssertEqual(summary.zeroDTEScalpCount, 10)
    }

    func testFlowIntelligenceSummaryEmptyInputReturnsZeroedSummary() {
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: [])
        XCTAssertEqual(summary.totalNotionalMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.netBullBearMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.sweepSharePct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.averageTicketMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.institutionalBlockCount, 0)
        XCTAssertEqual(summary.aggressiveSweepCount, 0)
        XCTAssertEqual(summary.leapPositioningCount, 0)
        XCTAssertEqual(summary.zeroDTEScalpCount, 0)
    }

    func testFlowIntelligenceSummarySingleBullishBlockZeroDTESweep() {
        let entry = makeSyntheticFlow(
            id: "single-block",
            expiryBucket: .dte0,
            premiumMillions: 500.0,
            orderType: .sweep,
            isBullish: true
        )
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: [entry])
        XCTAssertEqual(summary.totalNotionalMillions, 500.0, accuracy: 1e-6)
        XCTAssertEqual(summary.netBullBearMillions, 500.0, accuracy: 1e-6)
        XCTAssertEqual(summary.sweepSharePct, 100.0, accuracy: 1e-6)
        XCTAssertEqual(summary.averageTicketMillions, 500.0, accuracy: 1e-6)
        XCTAssertEqual(summary.institutionalBlockCount, 1)
        XCTAssertEqual(summary.aggressiveSweepCount, 1)
        XCTAssertEqual(summary.leapPositioningCount, 0)
        XCTAssertEqual(summary.zeroDTEScalpCount, 1)
    }

    func testFlowIntelligenceSummaryBearishNetDeltaAndBlockThresholdBoundary() {
        let entries = [
            makeSyntheticFlow(id: "f1", expiryBucket: .monthly, premiumMillions: 249.99, orderType: .spread, isBullish: true),
            makeSyntheticFlow(id: "f2", expiryBucket: .leap, premiumMillions: 250.00, orderType: .sweep, isBullish: false),
            makeSyntheticFlow(id: "f3", expiryBucket: .dte0, premiumMillions: 500.01, orderType: .defense, isBullish: false)
        ]
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: entries)
        XCTAssertEqual(summary.totalNotionalMillions, 1000.0, accuracy: 0.02)
        XCTAssertEqual(summary.netBullBearMillions, -500.02, accuracy: 0.02)
        XCTAssertEqual(summary.sweepSharePct, 25.0, accuracy: 0.02)
        XCTAssertEqual(summary.averageTicketMillions, 1000.0 / 3.0, accuracy: 0.02)
        XCTAssertEqual(summary.institutionalBlockCount, 2)
        XCTAssertEqual(summary.aggressiveSweepCount, 1)
        XCTAssertEqual(summary.leapPositioningCount, 1)
        XCTAssertEqual(summary.zeroDTEScalpCount, 1)
    }

    func testFlowIntelligenceSummaryNaNInfinityAndNegativePremiumGuards() {
        let entries = [
            makeSyntheticFlow(id: "nan", expiryBucket: .dte0, premiumMillions: .nan, orderType: .sweep, isBullish: true),
            makeSyntheticFlow(id: "inf", expiryBucket: .leap, premiumMillions: .infinity, orderType: .sweep, isBullish: false),
            makeSyntheticFlow(id: "neg", expiryBucket: .w1, premiumMillions: -400.0, orderType: .spread, isBullish: true),
            makeSyntheticFlow(id: "ok", expiryBucket: .monthly, premiumMillions: 400.0, orderType: .sweep, isBullish: true)
        ]
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: entries)
        XCTAssertTrue(summary.totalNotionalMillions.isFinite)
        XCTAssertTrue(summary.netBullBearMillions.isFinite)
        XCTAssertTrue(summary.sweepSharePct.isFinite)
        XCTAssertTrue(summary.averageTicketMillions.isFinite)
        XCTAssertEqual(summary.totalNotionalMillions, 400.0, accuracy: 1e-6)
        XCTAssertEqual(summary.netBullBearMillions, 400.0, accuracy: 1e-6)
        XCTAssertEqual(summary.sweepSharePct, 100.0, accuracy: 1e-6)
        XCTAssertEqual(summary.averageTicketMillions, 100.0, accuracy: 1e-6)
        XCTAssertEqual(summary.institutionalBlockCount, 1)
        XCTAssertEqual(summary.aggressiveSweepCount, 3)
        XCTAssertEqual(summary.leapPositioningCount, 1)
        XCTAssertEqual(summary.zeroDTEScalpCount, 1)
    }

    func testFlowIntelligenceSummaryZeroNotionalAvoidsDivisionByZero() {
        let entries = [
            makeSyntheticFlow(id: "z1", premiumMillions: 0.0, orderType: .sweep, isBullish: true),
            makeSyntheticFlow(id: "z2", premiumMillions: 0.0, orderType: .spread, isBullish: false)
        ]
        let summary = OptionAnalyticsEngine.flowIntelligenceSummary(entries: entries)
        XCTAssertEqual(summary.totalNotionalMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.sweepSharePct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.averageTicketMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(summary.aggressiveSweepCount, 1)
    }

    // MARK: 8B. Rotation Velocity Trails

    func testRotationVelocityTrailsCanonical38Universe() throws {
        let rows = EmbeddedOptionBaseline.defaultSnapshot().allRankedRows
        let trails = OptionAnalyticsEngine.rotationVelocityTrails(rows: rows)

        XCTAssertEqual(trails.count, 38)
        XCTAssertEqual(Set(trails.map(\.id)).count, 38)
        XCTAssertEqual(trails.first?.symbol, "XLE")

        for idx in 1..<trails.count {
            XCTAssertGreaterThanOrEqual(trails[idx - 1].velocityMagnitude, trails[idx].velocityMagnitude)
        }

        let rowBySymbol = Dictionary(rows.map { ($0.symbol, $0) }, uniquingKeysWith: { first, _ in first })
        for trail in trails {
            XCTAssertEqual(trail.points.count, 3)
            XCTAssertTrue(trail.velocityMagnitude.isFinite && trail.velocityMagnitude >= 0.0)
            for pt in trail.points {
                XCTAssertTrue(pt.volDeltaPct.isFinite && pt.premDeltaPct.isFinite)
            }
            let row = try XCTUnwrap(rowBySymbol[trail.symbol])
            let latestPt = try XCTUnwrap(trail.points.last)
            XCTAssertEqual(latestPt.volDeltaPct, row.volDelta20DPct, accuracy: 0.01)
            XCTAssertEqual(latestPt.premDeltaPct, row.premDelta20DPct, accuracy: 0.01)
        }
    }

    func testRotationVelocityTrailsEmptyInput() {
        XCTAssertTrue(OptionAnalyticsEngine.rotationVelocityTrails(rows: []).isEmpty)
    }

    func testRotationVelocityTrailsDeterministicEquatability() {
        let rows = EmbeddedOptionBaseline.defaultSnapshot().allRankedRows
        let first = OptionAnalyticsEngine.rotationVelocityTrails(rows: rows)
        let second = OptionAnalyticsEngine.rotationVelocityTrails(rows: rows)
        XCTAssertEqual(first, second)
    }

    func testRotationVelocityTrailsShortEmptyAndCorruptSparklineFallback() throws {
        let emptySpark = makeSyntheticRow(symbol: "A", volDelta20DPct: 60.0, premDelta20DPct: 90.0, sparkline60D: [])
        let twoSpark = makeSyntheticRow(symbol: "B", volDelta20DPct: -30.0, premDelta20DPct: -40.0, sparkline60D: [80.0, 70.0])
        let nanSpark = makeSyntheticRow(symbol: "C", volDelta20DPct: 20.0, premDelta20DPct: 10.0, sparkline60D: [.nan, .infinity, -5.0])
        let flatZero = makeSyntheticRow(symbol: "D", volDelta20DPct: 0.0, premDelta20DPct: 0.0, sparkline60D: [])

        let trails = OptionAnalyticsEngine.rotationVelocityTrails(rows: [emptySpark, twoSpark, nanSpark, flatZero])
        XCTAssertEqual(trails.count, 4)

        for trail in trails {
            XCTAssertEqual(trail.points.count, 3)
            XCTAssertTrue(trail.velocityMagnitude.isFinite && trail.velocityMagnitude >= 0.0)
            XCTAssertTrue(trail.points.allSatisfy { $0.volDeltaPct.isFinite && $0.premDeltaPct.isFinite })
        }

        let zeroTrail = try XCTUnwrap(trails.first(where: { $0.symbol == "D" }))
        XCTAssertEqual(zeroTrail.velocityMagnitude, 0.0, accuracy: 1e-9)
        XCTAssertEqual(zeroTrail.points.last, RotationTrailPoint(volDeltaPct: 0.0, premDeltaPct: 0.0))
    }

    func testRotationVelocityTrailsExtremeAndNaNDeltasClampedSafely() throws {
        let nanRow = makeSyntheticRow(symbol: "NAN", volDelta20DPct: .nan, premDelta20DPct: -.infinity, sparkline60D: [10, 20, 30])
        let hugeRow = makeSyntheticRow(symbol: "HUGE", volDelta20DPct: 99_999.0, premDelta20DPct: 99_999.0, sparkline60D: [10, 20, 30])
        let deepNeg = makeSyntheticRow(symbol: "NEG", volDelta20DPct: -500.0, premDelta20DPct: -500.0, sparkline60D: [30, 20, 10])

        let trails = OptionAnalyticsEngine.rotationVelocityTrails(rows: [nanRow, hugeRow, deepNeg])
        XCTAssertEqual(trails.count, 3)
        for trail in trails {
            XCTAssertTrue(trail.velocityMagnitude.isFinite && trail.velocityMagnitude >= 0.0)
            for pt in trail.points {
                XCTAssertTrue(pt.volDeltaPct.isFinite && pt.volDeltaPct >= -99.0 && pt.volDeltaPct <= 2000.0)
                XCTAssertTrue(pt.premDeltaPct.isFinite && pt.premDeltaPct >= -99.0 && pt.premDeltaPct <= 5000.0)
            }
        }

        let hugeTrail = try XCTUnwrap(trails.first(where: { $0.symbol == "HUGE" }))
        XCTAssertEqual(hugeTrail.points.last?.volDeltaPct ?? 0, 2000.0, accuracy: 1e-6)
        XCTAssertEqual(hugeTrail.points.last?.premDeltaPct ?? 0, 5000.0, accuracy: 1e-6)
    }

    // MARK: 8C. Lane Centroids

    func testLaneCentroidsCanonical38ThreeLanesBoundedAndOrdered() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let centroids = OptionAnalyticsEngine.laneCentroids(rows: snap.allRankedRows)

        XCTAssertEqual(centroids.map(\.lane), [.index, .etf, .singleStock])
        XCTAssertEqual(centroids.map(\.id), ["index", "etf", "single_stock"])
        XCTAssertEqual(centroids.map(\.count), [3, 10, 25])

        for centroid in centroids {
            let laneRows = snap.allRankedRows.filter { $0.lane == centroid.lane }
            let minVol = laneRows.map(\.volDelta20DPct).min() ?? 0
            let maxVol = laneRows.map(\.volDelta20DPct).max() ?? 0
            let minPrem = laneRows.map(\.premDelta20DPct).min() ?? 0
            let maxPrem = laneRows.map(\.premDelta20DPct).max() ?? 0

            XCTAssertTrue(centroid.avgVolDeltaPct.isFinite && centroid.avgPremDeltaPct.isFinite)
            XCTAssertGreaterThanOrEqual(centroid.avgVolDeltaPct, minVol - 1e-6)
            XCTAssertLessThanOrEqual(centroid.avgVolDeltaPct, maxVol + 1e-6)
            XCTAssertGreaterThanOrEqual(centroid.avgPremDeltaPct, minPrem - 1e-6)
            XCTAssertLessThanOrEqual(centroid.avgPremDeltaPct, maxPrem + 1e-6)
        }
    }

    func testLaneCentroidsEmptyInput() {
        XCTAssertTrue(OptionAnalyticsEngine.laneCentroids(rows: []).isEmpty)
    }

    func testLaneCentroidsSingleLaneSubsetOmitsMissingLanes() {
        let etfOnly = EmbeddedOptionBaseline.defaultSnapshot().etfRows
        let centroids = OptionAnalyticsEngine.laneCentroids(rows: etfOnly)
        XCTAssertEqual(centroids.count, 1)
        XCTAssertEqual(centroids.first?.lane, .etf)
        XCTAssertEqual(centroids.first?.count, 10)
    }

    func testLaneCentroidsVolumeWeightedAndZeroWeightArithmeticFallback() throws {
        let r1 = makeSyntheticRow(symbol: "A", lane: .index, volumeTenK: 100.0, volDelta20DPct: 10.0, premDelta20DPct: 20.0)
        let r2 = makeSyntheticRow(symbol: "B", lane: .index, volumeTenK: 300.0, volDelta20DPct: 50.0, premDelta20DPct: 100.0)
        let weighted = try XCTUnwrap(OptionAnalyticsEngine.laneCentroids(rows: [r1, r2]).first)
        // (100*10 + 300*50)/400 = 40.0; (100*20 + 300*100)/400 = 80.0
        XCTAssertEqual(weighted.avgVolDeltaPct, 40.0, accuracy: 1e-6)
        XCTAssertEqual(weighted.avgPremDeltaPct, 80.0, accuracy: 1e-6)
        XCTAssertEqual(weighted.count, 2)

        let z1 = makeSyntheticRow(symbol: "Z1", lane: .etf, volumeTenK: 0.0, volDelta20DPct: -20.0, premDelta20DPct: 10.0)
        let z2 = makeSyntheticRow(symbol: "Z2", lane: .etf, volumeTenK: 0.0, volDelta20DPct: 40.0, premDelta20DPct: 30.0)
        let unweighted = try XCTUnwrap(OptionAnalyticsEngine.laneCentroids(rows: [z1, z2]).first)
        XCTAssertEqual(unweighted.avgVolDeltaPct, 10.0, accuracy: 1e-6)
        XCTAssertEqual(unweighted.avgPremDeltaPct, 20.0, accuracy: 1e-6)
    }

    func testLaneCentroidsNaNAndNegativeVolumeSafety() throws {
        let bad1 = makeSyntheticRow(symbol: "BAD1", lane: .singleStock, volumeTenK: .nan, volDelta20DPct: .nan, premDelta20DPct: .infinity)
        let bad2 = makeSyntheticRow(symbol: "BAD2", lane: .singleStock, volumeTenK: -50.0, volDelta20DPct: 30.0, premDelta20DPct: -10.0)
        let centroid = try XCTUnwrap(OptionAnalyticsEngine.laneCentroids(rows: [bad1, bad2]).first)
        XCTAssertEqual(centroid.count, 2)
        XCTAssertTrue(centroid.avgVolDeltaPct.isFinite)
        XCTAssertTrue(centroid.avgPremDeltaPct.isFinite)
        XCTAssertEqual(centroid.avgVolDeltaPct, 15.0, accuracy: 1e-6)
        XCTAssertEqual(centroid.avgPremDeltaPct, -5.0, accuracy: 1e-6)
    }

    // MARK: 8D. Peer Relative Rank

    func testPeerRelativeRankCanonicalNVDAAndSOFIInStockLane() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let nvda = try XCTUnwrap(snap.row(for: "NVDA"))
        let sofi = try XCTUnwrap(snap.row(for: "SOFI"))
        let riot = try XCTUnwrap(snap.row(for: "RIOT"))

        let nvdaPeer = OptionAnalyticsEngine.peerRelativeRank(for: nvda, in: snap.allRankedRows)
        XCTAssertEqual(nvdaPeer.lane, .singleStock)
        XCTAssertEqual(nvdaPeer.laneRank, 1)
        XCTAssertEqual(nvdaPeer.laneCount, 25)
        XCTAssertEqual(nvdaPeer.volumePercentile, 100.0, accuracy: 0.01)

        let sofiPeer = OptionAnalyticsEngine.peerRelativeRank(for: sofi, in: snap.allRankedRows)
        XCTAssertEqual(sofiPeer.laneRank, 25)
        XCTAssertEqual(sofiPeer.laneCount, 25)
        XCTAssertEqual(sofiPeer.volumePercentile, 4.0, accuracy: 0.01)

        let riotPeer = OptionAnalyticsEngine.peerRelativeRank(for: riot, in: snap.allRankedRows)
        XCTAssertEqual(riotPeer.cpPercentile, 100.0, accuracy: 0.01)
    }

    func testPeerRelativeRankIndexAndETFLaneIsolation() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let spy = try XCTUnwrap(snap.row(for: "SPY"))
        let soxl = try XCTUnwrap(snap.row(for: "SOXL"))
        let slv = try XCTUnwrap(snap.row(for: "SLV"))
        let hyg = try XCTUnwrap(snap.row(for: "HYG"))

        let spyPeer = OptionAnalyticsEngine.peerRelativeRank(for: spy, in: snap.allRankedRows)
        XCTAssertEqual(spyPeer.lane, .index)
        XCTAssertEqual(spyPeer.laneRank, 1)
        XCTAssertEqual(spyPeer.laneCount, 3)
        XCTAssertEqual(spyPeer.volumePercentile, 100.0, accuracy: 0.01)

        let soxlPeer = OptionAnalyticsEngine.peerRelativeRank(for: soxl, in: snap.allRankedRows)
        XCTAssertEqual(soxlPeer.lane, .etf)
        XCTAssertEqual(soxlPeer.laneRank, 1)
        XCTAssertEqual(soxlPeer.laneCount, 10)
        XCTAssertEqual(soxlPeer.volumePercentile, 100.0, accuracy: 0.01)

        let slvPeer = OptionAnalyticsEngine.peerRelativeRank(for: slv, in: snap.allRankedRows)
        XCTAssertEqual(slvPeer.leapPercentile, 100.0, accuracy: 0.01)

        let hygPeer = OptionAnalyticsEngine.peerRelativeRank(for: hyg, in: snap.allRankedRows)
        XCTAssertEqual(hygPeer.lotSizePercentile, 100.0, accuracy: 0.01)
    }

    func testPeerRelativeRankMissingOrEmptyRowsSelfIncludesTarget() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let spxw = try XCTUnwrap(snap.row(for: "SPXW"))

        let emptyCohort = OptionAnalyticsEngine.peerRelativeRank(for: spxw, in: [])
        XCTAssertEqual(emptyCohort.lane, .index)
        XCTAssertEqual(emptyCohort.laneRank, 1)
        XCTAssertEqual(emptyCohort.laneCount, 1)
        XCTAssertEqual(emptyCohort.volumePercentile, 100.0, accuracy: 0.01)

        // SPXW is in extraHeatmapRows, not allRankedRows; self-inclusion yields 4 index peers
        let augmented = OptionAnalyticsEngine.peerRelativeRank(for: spxw, in: snap.allRankedRows)
        XCTAssertEqual(augmented.laneCount, 4)
        XCTAssertEqual(augmented.laneRank, 3) // SPY (1630.5) > QQQ (972.6) > SPXW (561.2) > IWM (194.6)
        XCTAssertGreaterThan(augmented.volumePercentile, 0.0)
        XCTAssertLessThanOrEqual(augmented.volumePercentile, 100.0)
    }

    func testPeerRelativeRankTiesAndMonotonicOrdering() {
        let a = makeSyntheticRow(symbol: "A", lane: .etf, volumeTenK: 200, cpRatio: 2.0, leapCPRatio: 2.0, avgLotSize: 20)
        let b = makeSyntheticRow(symbol: "B", lane: .etf, volumeTenK: 200, cpRatio: 1.5, leapCPRatio: 1.0, avgLotSize: 10)
        let c = makeSyntheticRow(symbol: "C", lane: .etf, volumeTenK: 100, cpRatio: 1.0, leapCPRatio: 3.0, avgLotSize: 5)
        let cohort = [a, b, c]

        let peerA = OptionAnalyticsEngine.peerRelativeRank(for: a, in: cohort)
        let peerB = OptionAnalyticsEngine.peerRelativeRank(for: b, in: cohort)
        let peerC = OptionAnalyticsEngine.peerRelativeRank(for: c, in: cohort)

        XCTAssertEqual(peerA.laneRank, 1)
        XCTAssertEqual(peerB.laneRank, 1)
        XCTAssertEqual(peerC.laneRank, 3)
        XCTAssertEqual(peerA.volumePercentile, 100.0, accuracy: 0.01)
        XCTAssertEqual(peerB.volumePercentile, 100.0, accuracy: 0.01)
        XCTAssertGreaterThan(peerA.cpPercentile, peerB.cpPercentile)
        XCTAssertGreaterThan(peerB.cpPercentile, peerC.cpPercentile)
        XCTAssertEqual(peerC.leapPercentile, 100.0, accuracy: 0.01)
        XCTAssertEqual(peerA.lotSizePercentile, 100.0, accuracy: 0.01)
    }

    func testPeerRelativeRankNaNMetricsFiniteSafety() {
        let target = makeSyntheticRow(symbol: "NAN", lane: .singleStock, volumeTenK: .nan, cpRatio: .infinity, leapCPRatio: -.infinity, avgLotSize: 10)
        let peer = makeSyntheticRow(symbol: "OK", lane: .singleStock, volumeTenK: 50.0, cpRatio: 1.2, leapCPRatio: 1.4, avgLotSize: 12)
        let summary = OptionAnalyticsEngine.peerRelativeRank(for: target, in: [target, peer])

        XCTAssertEqual(summary.laneCount, 2)
        XCTAssertGreaterThanOrEqual(summary.laneRank, 1)
        XCTAssertLessThanOrEqual(summary.laneRank, 2)
        XCTAssertTrue(summary.volumePercentile.isFinite && summary.volumePercentile >= 0.0 && summary.volumePercentile <= 100.0)
        XCTAssertTrue(summary.cpPercentile.isFinite && summary.cpPercentile >= 0.0 && summary.cpPercentile <= 100.0)
        XCTAssertTrue(summary.leapPercentile.isFinite && summary.leapPercentile >= 0.0 && summary.leapPercentile <= 100.0)
        XCTAssertTrue(summary.lotSizePercentile.isFinite && summary.lotSizePercentile >= 0.0 && summary.lotSizePercentile <= 100.0)
    }

    // MARK: 8E. Cumulative Intraday Profile

    func testCumulativeIntradayProfileCanonical13BucketsMonotonicAndEndsAt100() throws {
        let buckets = EmbeddedOptionBaseline.defaultSnapshot().intradayBuckets
        let profile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: buckets)

        XCTAssertEqual(profile.count, 13)
        XCTAssertEqual(profile.map(\.id), IntradayBucketMetric.allSlots)
        XCTAssertEqual(profile.map(\.slot), IntradayBucketMetric.allSlots)

        let first = try XCTUnwrap(profile.first)
        let last = try XCTUnwrap(profile.last)
        XCTAssertEqual(first.todayCumulativePct, 12.42, accuracy: 0.05)
        XCTAssertEqual(first.avg20DCumulativePct, 13.88, accuracy: 0.05)
        XCTAssertEqual(first.spreadPct, first.todayCumulativePct - first.avg20DCumulativePct, accuracy: 1e-6)
        XCTAssertEqual(last.todayCumulativePct, 100.0, accuracy: 1e-9)
        XCTAssertEqual(last.avg20DCumulativePct, 100.0, accuracy: 1e-9)
        XCTAssertEqual(last.spreadPct, 0.0, accuracy: 1e-9)

        for idx in 1..<profile.count {
            XCTAssertGreaterThan(profile[idx].todayCumulativePct, profile[idx - 1].todayCumulativePct)
            XCTAssertGreaterThan(profile[idx].avg20DCumulativePct, profile[idx - 1].avg20DCumulativePct)
            XCTAssertEqual(
                profile[idx].spreadPct,
                profile[idx].todayCumulativePct - profile[idx].avg20DCumulativePct,
                accuracy: 1e-6
            )
        }
    }

    func testCumulativeIntradayProfileEmptyInput() {
        XCTAssertTrue(OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: []).isEmpty)
    }

    func testCumulativeIntradayProfileSingleAndUniformBuckets() throws {
        let single = [
            IntradayBucketMetric(slot: "09:30", volumeTenK: 420.0, avg20DVolumeTenK: 300.0, deltaVs20DPct: 40.0, cpRatio: 1.5, isHot: true, isCool: false)
        ]
        let singleProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: single)
        XCTAssertEqual(singleProfile.count, 1)
        let only = try XCTUnwrap(singleProfile.first)
        XCTAssertEqual(only.todayCumulativePct, 100.0, accuracy: 1e-9)
        XCTAssertEqual(only.avg20DCumulativePct, 100.0, accuracy: 1e-9)
        XCTAssertEqual(only.spreadPct, 0.0, accuracy: 1e-9)

        let uniformSlots = ["09:30", "11:00", "13:00", "15:30"]
        let uniform = uniformSlots.map { slot in
            IntradayBucketMetric(slot: slot, volumeTenK: 100.0, avg20DVolumeTenK: 100.0, deltaVs20DPct: 0.0, cpRatio: 1.0, isHot: false, isCool: false)
        }
        let uProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: uniform)
        XCTAssertEqual(uProfile.map(\.todayCumulativePct), [25.0, 50.0, 75.0, 100.0])
        XCTAssertEqual(uProfile.map(\.avg20DCumulativePct), [25.0, 50.0, 75.0, 100.0])
        XCTAssertTrue(uProfile.allSatisfy { abs($0.spreadPct) < 1e-9 })
    }

    func testCumulativeIntradayProfileFrontLoadedVsBackLoadedSpreadSign() throws {
        let frontLoaded = [
            IntradayBucketMetric(slot: "09:30", volumeTenK: 80.0, avg20DVolumeTenK: 20.0, deltaVs20DPct: 300.0, cpRatio: 1.4, isHot: true, isCool: false),
            IntradayBucketMetric(slot: "15:30", volumeTenK: 20.0, avg20DVolumeTenK: 80.0, deltaVs20DPct: -75.0, cpRatio: 1.1, isHot: false, isCool: true)
        ]
        let frontProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: frontLoaded)
        XCTAssertEqual(try XCTUnwrap(frontProfile.first).spreadPct, 60.0, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(frontProfile.last).spreadPct, 0.0, accuracy: 1e-6)

        let backLoaded = [
            IntradayBucketMetric(slot: "09:30", volumeTenK: 20.0, avg20DVolumeTenK: 80.0, deltaVs20DPct: -75.0, cpRatio: 1.0, isHot: false, isCool: true),
            IntradayBucketMetric(slot: "15:30", volumeTenK: 80.0, avg20DVolumeTenK: 20.0, deltaVs20DPct: 300.0, cpRatio: 1.5, isHot: true, isCool: false)
        ]
        let backProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: backLoaded)
        XCTAssertEqual(try XCTUnwrap(backProfile.first).spreadPct, -60.0, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(backProfile.last).spreadPct, 0.0, accuracy: 1e-6)
    }

    func testCumulativeIntradayProfileZeroAndNaNVolumesSafety() throws {
        let zeros = [
            IntradayBucketMetric(slot: "09:30", volumeTenK: 0.0, avg20DVolumeTenK: 0.0, deltaVs20DPct: 0.0, cpRatio: 1.0, isHot: false, isCool: false),
            IntradayBucketMetric(slot: "15:30", volumeTenK: 0.0, avg20DVolumeTenK: 0.0, deltaVs20DPct: 0.0, cpRatio: 1.0, isHot: false, isCool: false)
        ]
        let zeroProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: zeros)
        XCTAssertEqual(zeroProfile.count, 2)
        XCTAssertTrue(zeroProfile.allSatisfy { $0.todayCumulativePct == 0.0 && $0.avg20DCumulativePct == 0.0 && $0.spreadPct == 0.0 })

        let mixed = [
            IntradayBucketMetric(slot: "09:30", volumeTenK: .nan, avg20DVolumeTenK: .infinity, deltaVs20DPct: .nan, cpRatio: .nan, isHot: false, isCool: false),
            IntradayBucketMetric(slot: "12:30", volumeTenK: -10.0, avg20DVolumeTenK: 50.0, deltaVs20DPct: 0.0, cpRatio: 1.0, isHot: false, isCool: false),
            IntradayBucketMetric(slot: "15:30", volumeTenK: 100.0, avg20DVolumeTenK: 50.0, deltaVs20DPct: 100.0, cpRatio: 1.2, isHot: true, isCool: false)
        ]
        let mixedProfile = OptionAnalyticsEngine.cumulativeIntradayProfile(buckets: mixed)
        XCTAssertEqual(mixedProfile.count, 3)
        for idx in 0..<mixedProfile.count {
            let pt = mixedProfile[idx]
            XCTAssertTrue(pt.todayCumulativePct.isFinite && pt.todayCumulativePct >= 0.0 && pt.todayCumulativePct <= 100.0)
            XCTAssertTrue(pt.avg20DCumulativePct.isFinite && pt.avg20DCumulativePct >= 0.0 && pt.avg20DCumulativePct <= 100.0)
            XCTAssertTrue(pt.spreadPct.isFinite)
            if idx > 0 {
                XCTAssertGreaterThanOrEqual(pt.todayCumulativePct, mixedProfile[idx - 1].todayCumulativePct)
                XCTAssertGreaterThanOrEqual(pt.avg20DCumulativePct, mixedProfile[idx - 1].avg20DCumulativePct)
            }
        }
        XCTAssertEqual(try XCTUnwrap(mixedProfile.last).todayCumulativePct, 100.0, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(mixedProfile.last).avg20DCumulativePct, 100.0, accuracy: 1e-9)
    }

    // MARK: 8F. Changelog Progression (Updated for Launch Wave C v1.10)

    func testDefaultChangelogV103ProgressionAndBilingualCompleteness() {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        XCTAssertEqual(log.count, 11)
        XCTAssertEqual(log.map(\.version), ["1.10", "1.09", "1.08", "1.07", "1.06", "1.05", "1.04", "1.03", "1.02", "1.01", "1.00"])
        XCTAssertEqual(log.map(\.id), ["v1.10", "v1.09", "v1.08", "v1.07", "v1.06", "v1.05", "v1.04", "v1.03", "v1.02", "v1.01", "v1.00"])
        XCTAssertEqual(Set(log.map(\.id)).count, 11)

        for entry in log {
            XCTAssertFalse(entry.dateISO.isEmpty)
            XCTAssertFalse(entry.titleEN.isEmpty)
            XCTAssertFalse(entry.titleZH.isEmpty)
            XCTAssertNotEqual(entry.titleEN, entry.titleZH)
            XCTAssertGreaterThanOrEqual(entry.highlightsEN.count, 3)
            XCTAssertGreaterThanOrEqual(entry.highlightsZH.count, 3)
            XCTAssertTrue(entry.highlightsEN.allSatisfy { $0.isEmpty == false })
            XCTAssertTrue(entry.highlightsZH.allSatisfy { $0.isEmpty == false })
        }
    }

    @MainActor
    func testViewModelExposesV103ChangelogLatestFirst() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.changelog.count, 11)
        XCTAssertEqual(vm.changelog.first?.version, "1.10")
        XCTAssertTrue(vm.changelog.contains(where: { $0.version == "1.03" }))
        XCTAssertEqual(vm.changelog.last?.version, "1.00")
    }

    // MARK: - 9. Wave B (v1.04–v1.06) Surface Engine, Scenario Lab, Share Card & Changelog Tests

    private func makeSyntheticChainItem(
        strike: Double,
        isCall: Bool,
        openInterest: Int = 1_000,
        impliedVol: Double = 0.40,
        delta: Double = 0.0,
        gamma: Double = 0.04,
        expirationISO: String = "2026-12-24",
        underlyingPrice: Double = 100.0
    ) -> OptionContractChainItem {
        let sideChar = isCall ? "C" : "P"
        let cleanStrike = strike.isFinite ? Int((strike * 100.0).rounded()) : 0
        return OptionContractChainItem(
            contractTicker: "O:TEST\(expirationISO)\(sideChar)\(cleanStrike)",
            underlying: "TEST",
            expirationISO: expirationISO,
            strike: strike,
            isCall: isCall,
            bid: 2.0,
            ask: 2.2,
            last: 2.1,
            volume: max(1, openInterest / 2),
            openInterest: openInterest,
            impliedVol: impliedVol,
            delta: delta,
            gamma: gamma,
            theta: -0.10,
            vega: 0.12,
            breakEven: strike.isFinite ? (isCall ? strike + 2.1 : max(0.0, strike - 2.1)) : 0.0,
            underlyingPrice: underlyingPrice
        )
    }

    // MARK: 9A. Option Chain Surface Analytics (OI Walls, Net GEX, Max Pain, Gamma Flip, ATM IV, 25Δ Skew)

    func testOptionChainSurfaceCanonicalNVDABaselineCompletenessAndSorting() throws {
        let spot = EmbeddedOptionBaseline.referenceSpotPrice(for: "NVDA")
        let chain = EmbeddedOptionBaseline.sampleOptionChain(for: "NVDA")
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: spot)

        XCTAssertEqual(surface.strikes.count, 7)
        for idx in 1..<surface.strikes.count {
            XCTAssertLessThan(surface.strikes[idx - 1].strike, surface.strikes[idx].strike)
        }
        let minK = try XCTUnwrap(surface.strikes.first).strike
        let maxK = try XCTUnwrap(surface.strikes.last).strike

        XCTAssertGreaterThanOrEqual(surface.maxPainStrike, minK)
        XCTAssertLessThanOrEqual(surface.maxPainStrike, maxK)
        XCTAssertGreaterThanOrEqual(surface.callWallStrike, minK)
        XCTAssertLessThanOrEqual(surface.callWallStrike, maxK)
        XCTAssertGreaterThanOrEqual(surface.putWallStrike, minK)
        XCTAssertLessThanOrEqual(surface.putWallStrike, maxK)
        XCTAssertGreaterThanOrEqual(surface.gammaFlipStrike, minK)
        XCTAssertLessThanOrEqual(surface.gammaFlipStrike, maxK)
        XCTAssertTrue(surface.totalNetGEXMillions.isFinite)
        XCTAssertGreaterThan(surface.putCallOIRatio, 0.0)
        XCTAssertGreaterThan(surface.atmIVPct, 30.0)
        XCTAssertLessThan(surface.atmIVPct, 120.0)
        XCTAssertGreaterThan(surface.skew25DeltaPct, 0.0)
    }

    func testOptionChainSurfaceSingleExpiryNVDAAndSPY() throws {
        for sym in ["NVDA", "SPY"] {
            let spot = EmbeddedOptionBaseline.referenceSpotPrice(for: sym)
            let fullChain = EmbeddedOptionBaseline.sampleOptionChain(for: sym)
            let zeroDTE = fullChain.filter { $0.expirationISO == "2026-12-18" }
            let monthly = fullChain.filter { $0.expirationISO == "2027-01-15" }

            for slice in [zeroDTE, monthly] {
                let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: slice, spot: spot)
                XCTAssertEqual(surface.strikes.count, 7)
                XCTAssertTrue(surface.totalNetGEXMillions.isFinite)
                XCTAssertGreaterThan(surface.atmIVPct, 5.0)
                XCTAssertLessThanOrEqual(surface.atmIVPct, 300.0)
                for m in surface.strikes {
                    XCTAssertEqual(m.id, m.strike)
                    XCTAssertGreaterThan(m.callOI, 0)
                    XCTAssertGreaterThan(m.putOI, 0)
                    XCTAssertTrue(m.netGEXMillions.isFinite)
                    let cIV = try XCTUnwrap(m.callIV)
                    let pIV = try XCTUnwrap(m.putIV)
                    XCTAssertGreaterThan(cIV, 0.0)
                    XCTAssertLessThanOrEqual(cIV, 300.0)
                    XCTAssertGreaterThan(pIV, 0.0)
                    XCTAssertLessThanOrEqual(pIV, 300.0)
                }
            }
        }
    }

    func testOptionChainSurfaceExactMaxPainCalculation() {
        let centered = [
            makeSyntheticChainItem(strike: 90.0, isCall: true, openInterest: 200),
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 200),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 5_000),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 5_000),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 200),
            makeSyntheticChainItem(strike: 110.0, isCall: false, openInterest: 200)
        ]
        let centeredSurface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: centered, spot: 100.0)
        XCTAssertEqual(centeredSurface.maxPainStrike, 100.0, accuracy: 1e-6)

        let shiftedUp = [
            makeSyntheticChainItem(strike: 90.0, isCall: true, openInterest: 100),
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 100),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 200),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 200),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 8_000),
            makeSyntheticChainItem(strike: 110.0, isCall: false, openInterest: 8_000)
        ]
        let shiftedSurface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: shiftedUp, spot: 100.0)
        XCTAssertEqual(shiftedSurface.maxPainStrike, 110.0, accuracy: 1e-6)
    }

    func testOptionChainSurfaceMaxPainAsymmetricCallHeavyShiftsLower() {
        let callHeavyLow = [
            makeSyntheticChainItem(strike: 95.0, isCall: true, openInterest: 20_000),
            makeSyntheticChainItem(strike: 95.0, isCall: false, openInterest: 100),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 500),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 100),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 500),
            makeSyntheticChainItem(strike: 110.0, isCall: false, openInterest: 100)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: callHeavyLow, spot: 102.0)
        XCTAssertEqual(surface.maxPainStrike, 95.0, accuracy: 1e-6)
    }

    func testOptionChainSurfaceCallWallAndPutWallExactDetection() {
        let chain = [
            makeSyntheticChainItem(strike: 90.0, isCall: true, openInterest: 1_000),
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 4_000),
            makeSyntheticChainItem(strike: 95.0, isCall: true, openInterest: 2_000),
            makeSyntheticChainItem(strike: 95.0, isCall: false, openInterest: 22_000),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 5_000),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 8_000),
            makeSyntheticChainItem(strike: 105.0, isCall: true, openInterest: 6_000),
            makeSyntheticChainItem(strike: 105.0, isCall: false, openInterest: 3_000),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 18_000),
            makeSyntheticChainItem(strike: 110.0, isCall: false, openInterest: 1_000)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: 100.0)
        XCTAssertEqual(surface.callWallStrike, 110.0, accuracy: 1e-6)
        XCTAssertEqual(surface.putWallStrike, 95.0, accuracy: 1e-6)
        // Total Put OI = 38,000; Total Call OI = 32,000 -> ratio = 1.1875
        XCTAssertEqual(surface.putCallOIRatio, 38_000.0 / 32_000.0, accuracy: 1e-6)
    }

    func testOptionChainSurfaceNetGEXExactSignAndDollarMillionsFormula() throws {
        // spot = 100 -> 100 * spot^2 * 0.01 / 1e6 = 0.01
        // K=90 Put: -0.04 * 10_000 * 0.01 = -4.0M
        // K=100 Call: +0.05 * 10_000 * 0.01 = +5.0M; Put: -0.05 * 6_000 * 0.01 = -3.0M -> Net = +2.0M
        let chain = [
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 10_000, gamma: 0.04),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 10_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 6_000, gamma: 0.05)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: 100.0)
        XCTAssertEqual(surface.strikes.count, 2)
        let k90 = try XCTUnwrap(surface.strikes.first(where: { $0.strike == 90.0 }))
        let k100 = try XCTUnwrap(surface.strikes.first(where: { $0.strike == 100.0 }))

        XCTAssertEqual(k90.netGEXMillions, -4.0, accuracy: 1e-6)
        XCTAssertEqual(k100.netGEXMillions, 2.0, accuracy: 1e-6)
        XCTAssertEqual(surface.totalNetGEXMillions, -2.0, accuracy: 1e-6)
        XCTAssertEqual(surface.gammaFlipStrike, 90.0 + (4.0 / 6.0) * 10.0, accuracy: 1e-4)
    }

    func testOptionChainSurfaceGammaFlipExactLinearInterpolation() {
        // K=90: -6.0M, K=100: -2.0M, K=110: +6.0M -> crosses at 100 + (2 / 8) * 10 = 102.5
        let chain = [
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 10_000, gamma: 0.06),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 10_000, gamma: 0.02),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 10_000, gamma: 0.06)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: 100.0)
        XCTAssertEqual(surface.gammaFlipStrike, 102.5, accuracy: 1e-4)
        XCTAssertGreaterThanOrEqual(surface.gammaFlipStrike, 90.0)
        XCTAssertLessThanOrEqual(surface.gammaFlipStrike, 110.0)
    }

    func testOptionChainSurfaceGammaFlipAllPositiveAndAllNegativeClamped() {
        let allCalls = [
            makeSyntheticChainItem(strike: 90.0, isCall: true, openInterest: 8_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 2_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 9_000, gamma: 0.05)
        ]
        let posSurface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: allCalls, spot: 100.0)
        XCTAssertGreaterThan(posSurface.totalNetGEXMillions, 0.0)
        XCTAssertEqual(posSurface.gammaFlipStrike, 100.0, accuracy: 1e-6)

        let allPuts = [
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 9_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 7_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 110.0, isCall: false, openInterest: 1_500, gamma: 0.05)
        ]
        let negSurface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: allPuts, spot: 100.0)
        XCTAssertLessThan(negSurface.totalNetGEXMillions, 0.0)
        XCTAssertEqual(negSurface.gammaFlipStrike, 110.0, accuracy: 1e-6)
        XCTAssertGreaterThanOrEqual(negSurface.gammaFlipStrike, 90.0)
        XCTAssertLessThanOrEqual(negSurface.gammaFlipStrike, 110.0)
    }

    func testOptionChainSurfaceGammaFlipExactZeroMiddleStrike() {
        let chain = [
            makeSyntheticChainItem(strike: 90.0, isCall: false, openInterest: 10_000, gamma: 0.05),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: 5_000, gamma: 0.04),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 5_000, gamma: 0.04),
            makeSyntheticChainItem(strike: 110.0, isCall: true, openInterest: 10_000, gamma: 0.05)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: 100.0)
        XCTAssertEqual(surface.gammaFlipStrike, 100.0, accuracy: 1e-6)
        XCTAssertEqual(surface.totalNetGEXMillions, 0.0, accuracy: 1e-6)
    }

    func testOptionChainSurfaceATMIVAndDecimalVsPercentageNormalization() throws {
        let chain = [
            makeSyntheticChainItem(strike: 95.0, isCall: false, impliedVol: 0.50),
            makeSyntheticChainItem(strike: 100.0, isCall: true, impliedVol: 0.425),
            makeSyntheticChainItem(strike: 100.0, isCall: false, impliedVol: 47.5),
            makeSyntheticChainItem(strike: 110.0, isCall: true, impliedVol: 4.5) // 450% -> clamped to 300%
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: 100.2)
        let k100 = try XCTUnwrap(surface.strikes.first(where: { $0.strike == 100.0 }))
        let k110 = try XCTUnwrap(surface.strikes.first(where: { $0.strike == 110.0 }))

        XCTAssertEqual(try XCTUnwrap(k100.callIV), 42.5, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(k100.putIV), 47.5, accuracy: 1e-6)
        XCTAssertEqual(surface.atmIVPct, 45.0, accuracy: 1e-6)
        XCTAssertEqual(try XCTUnwrap(k110.callIV), 300.0, accuracy: 1e-6)
    }

    func testOptionChainSurfaceSkew25DeltaPositiveAndNegativeSkew() {
        let putSkewChain = [
            makeSyntheticChainItem(strike: 85.0, isCall: false, impliedVol: 0.60, delta: -0.08),
            makeSyntheticChainItem(strike: 95.0, isCall: false, impliedVol: 0.46, delta: -0.25),
            makeSyntheticChainItem(strike: 100.0, isCall: true, impliedVol: 0.41, delta: 0.50),
            makeSyntheticChainItem(strike: 105.0, isCall: true, impliedVol: 0.38, delta: 0.25),
            makeSyntheticChainItem(strike: 115.0, isCall: true, impliedVol: 0.35, delta: 0.09)
        ]
        let posSkew = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: putSkewChain, spot: 100.0)
        XCTAssertEqual(posSkew.skew25DeltaPct, 8.0, accuracy: 1e-4)

        let callSkewChain = [
            makeSyntheticChainItem(strike: 95.0, isCall: false, impliedVol: 0.36, delta: -0.24),
            makeSyntheticChainItem(strike: 105.0, isCall: true, impliedVol: 0.43, delta: 0.26)
        ]
        let negSkew = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: callSkewChain, spot: 100.0)
        XCTAssertEqual(negSkew.skew25DeltaPct, -7.0, accuracy: 1e-4)
    }

    func testOptionChainSurfaceSkewFallbackWithoutDeltaUsesMoneyness() {
        let noDeltaChain = [
            makeSyntheticChainItem(strike: 80.0, isCall: false, impliedVol: 0.65, delta: 0.0),
            makeSyntheticChainItem(strike: 95.0, isCall: false, impliedVol: 0.45, delta: 0.0),
            makeSyntheticChainItem(strike: 105.0, isCall: true, impliedVol: 0.40, delta: 0.0),
            makeSyntheticChainItem(strike: 120.0, isCall: true, impliedVol: 0.55, delta: 0.0)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: noDeltaChain, spot: 100.0)
        // Selects 95P (closest to 95) and 105C (closest to 105) -> 45% - 40% = +5.0 pts
        XCTAssertEqual(surface.skew25DeltaPct, 5.0, accuracy: 1e-4)
    }

    func testOptionChainSurfaceAggregatesMultipleExpirationsPerStrike() throws {
        let multiExp = [
            makeSyntheticChainItem(strike: 140.0, isCall: true, openInterest: 1_000, impliedVol: 0.40, gamma: 0.05, expirationISO: "2026-12-18", underlyingPrice: 140.0),
            makeSyntheticChainItem(strike: 140.0, isCall: true, openInterest: 3_000, impliedVol: 0.60, gamma: 0.02, expirationISO: "2027-01-15", underlyingPrice: 140.0)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: multiExp, spot: 140.0)
        XCTAssertEqual(surface.strikes.count, 1)
        let row = try XCTUnwrap(surface.strikes.first)
        XCTAssertEqual(row.callOI, 4_000)
        XCTAssertEqual(try XCTUnwrap(row.callIV), 55.0, accuracy: 1e-6)
        let expectedGEX = (0.05 * 1_000.0 + 0.02 * 3_000.0) * (140.0 * 140.0 / 1_000_000.0)
        XCTAssertEqual(row.netGEXMillions, expectedGEX, accuracy: 1e-6)
    }

    func testOptionChainSurfaceEmptyChainReturnsSafeZeroedResult() {
        let empty = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: [], spot: 140.0)
        XCTAssertTrue(empty.strikes.isEmpty)
        XCTAssertEqual(empty.maxPainStrike, 140.0, accuracy: 1e-6)
        XCTAssertEqual(empty.callWallStrike, 140.0, accuracy: 1e-6)
        XCTAssertEqual(empty.putWallStrike, 140.0, accuracy: 1e-6)
        XCTAssertEqual(empty.gammaFlipStrike, 140.0, accuracy: 1e-6)
        XCTAssertEqual(empty.totalNetGEXMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(empty.putCallOIRatio, 0.0, accuracy: 1e-9)
        XCTAssertEqual(empty.atmIVPct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(empty.skew25DeltaPct, 0.0, accuracy: 1e-9)

        let nanSpot = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: [], spot: .nan)
        XCTAssertTrue(nanSpot.maxPainStrike.isFinite)
        XCTAssertEqual(nanSpot.maxPainStrike, 0.0, accuracy: 1e-9)
    }

    func testOptionChainSurfaceNaNInfinityAndNegativeInputsSafety() {
        let malformed = [
            makeSyntheticChainItem(strike: .nan, isCall: true, openInterest: 500, impliedVol: .nan, delta: .nan, gamma: .infinity),
            makeSyntheticChainItem(strike: -10.0, isCall: false, openInterest: -100, impliedVol: -0.2, delta: .infinity, gamma: .nan),
            makeSyntheticChainItem(strike: 100.0, isCall: true, openInterest: -50, impliedVol: .nan, delta: .nan, gamma: .nan, underlyingPrice: .nan),
            makeSyntheticChainItem(strike: 100.0, isCall: false, openInterest: 2_000, impliedVol: .infinity, delta: -.infinity, gamma: -.infinity, underlyingPrice: 100.0)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: malformed, spot: .nan)
        XCTAssertEqual(surface.strikes.count, 1)
        XCTAssertTrue(surface.maxPainStrike.isFinite)
        XCTAssertTrue(surface.callWallStrike.isFinite)
        XCTAssertTrue(surface.putWallStrike.isFinite)
        XCTAssertTrue(surface.gammaFlipStrike.isFinite)
        XCTAssertTrue(surface.totalNetGEXMillions.isFinite)
        XCTAssertTrue(surface.putCallOIRatio.isFinite)
        XCTAssertTrue(surface.atmIVPct.isFinite)
        XCTAssertTrue(surface.skew25DeltaPct.isFinite)
        for m in surface.strikes {
            XCTAssertGreaterThanOrEqual(m.callOI, 0)
            XCTAssertGreaterThanOrEqual(m.putOI, 0)
            XCTAssertTrue(m.netGEXMillions.isFinite)
            XCTAssertNil(m.callIV)
            XCTAssertNil(m.putIV)
        }
    }

    func testOptionChainSurfaceCodableEquatableAndSingleStrikeEdgeCase() throws {
        let single = [
            makeSyntheticChainItem(strike: 150.0, isCall: true, openInterest: 4_000, impliedVol: 0.44, delta: 0.52, gamma: 0.03, underlyingPrice: 150.0),
            makeSyntheticChainItem(strike: 150.0, isCall: false, openInterest: 2_000, impliedVol: 0.46, delta: -0.48, gamma: 0.03, underlyingPrice: 150.0)
        ]
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: single, spot: 150.0)
        XCTAssertEqual(surface.strikes.count, 1)
        XCTAssertEqual(surface.maxPainStrike, 150.0, accuracy: 1e-6)
        XCTAssertEqual(surface.callWallStrike, 150.0, accuracy: 1e-6)
        XCTAssertEqual(surface.putWallStrike, 150.0, accuracy: 1e-6)
        XCTAssertEqual(surface.gammaFlipStrike, 150.0, accuracy: 1e-6)
        XCTAssertEqual(surface.putCallOIRatio, 0.5, accuracy: 1e-6)
        XCTAssertEqual(surface.atmIVPct, 45.0, accuracy: 1e-6)
        XCTAssertEqual(surface.skew25DeltaPct, 0.0, accuracy: 1e-6)

        let data = try JSONEncoder().encode(surface)
        let decoded = try JSONDecoder().decode(OptionChainSurfaceResult.self, from: data)
        XCTAssertEqual(decoded, surface)
    }

    // MARK: 9B. Payoff Curve With Scenario (IV Shift & T+N Time Decay)

    func testPayoffCurveWithScenarioZeroShiftMatchesBaselineCurve() {
        let legs = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 5.5, contracts: 1, impliedVol: 0.40, dteDays: 30.0),
            OptionPayoffLeg(isCall: true, isLong: false, strike: 110.0, premium: 2.0, contracts: 1, impliedVol: 0.38, dteDays: 30.0)
        ]
        let base = OptionAnalyticsEngine.payoffCurve(legs: legs, spot: 100.0, steps: 64, rate: 0.042)
        let scen = OptionAnalyticsEngine.payoffCurveWithScenario(legs: legs, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 64, rate: 0.042)

        XCTAssertEqual(scen.points.count, base.points.count)
        XCTAssertEqual(scen.breakEvens.count, base.breakEvens.count)
        XCTAssertEqual(scen.maxProfit, base.maxProfit, accuracy: 1e-6)
        XCTAssertEqual(scen.maxLoss, base.maxLoss, accuracy: 1e-6)
        XCTAssertEqual(scen.netDelta, base.netDelta, accuracy: 1e-6)
        XCTAssertEqual(scen.netGamma, base.netGamma, accuracy: 1e-6)
        XCTAssertEqual(scen.netThetaDaily, base.netThetaDaily, accuracy: 1e-6)
        XCTAssertEqual(scen.netVega, base.netVega, accuracy: 1e-6)
        for idx in 0..<base.points.count {
            XCTAssertEqual(scen.points[idx].expirationPnL, base.points[idx].expirationPnL, accuracy: 1e-6)
            XCTAssertEqual(scen.points[idx].currentPnL, base.points[idx].currentPnL, accuracy: 1e-6)
        }
    }

    func testPayoffCurveWithScenarioIVCrushLowersLongStraddleCurrentPnL() throws {
        let straddle = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 6.5, contracts: 1, impliedVol: 0.50, dteDays: 30.0),
            OptionPayoffLeg(isCall: false, isLong: true, strike: 100.0, premium: 6.5, contracts: 1, impliedVol: 0.50, dteDays: 30.0)
        ]
        let base = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 65)
        let crush = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: -20.0, daysElapsed: 0.0, steps: 65)
        let spike = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 20.0, daysElapsed: 0.0, steps: 65)

        let atmIdx = try XCTUnwrap(base.points.indices.min(by: { abs(base.points[$0].underlyingPrice - 100.0) < abs(base.points[$1].underlyingPrice - 100.0) }))
        XCTAssertLessThan(crush.points[atmIdx].currentPnL, base.points[atmIdx].currentPnL - 100.0)
        XCTAssertGreaterThan(spike.points[atmIdx].currentPnL, base.points[atmIdx].currentPnL + 100.0)
    }

    func testPayoffCurveWithScenarioIVExpansionHurtsShortIronCondor() throws {
        let condor = [
            OptionPayoffLeg(isCall: false, isLong: true, strike: 85.0, premium: 1.0, contracts: 1, impliedVol: 0.35, dteDays: 28.0),
            OptionPayoffLeg(isCall: false, isLong: false, strike: 92.0, premium: 2.6, contracts: 1, impliedVol: 0.35, dteDays: 28.0),
            OptionPayoffLeg(isCall: true, isLong: false, strike: 108.0, premium: 2.6, contracts: 1, impliedVol: 0.35, dteDays: 28.0),
            OptionPayoffLeg(isCall: true, isLong: true, strike: 115.0, premium: 1.0, contracts: 1, impliedVol: 0.35, dteDays: 28.0)
        ]
        let base = OptionAnalyticsEngine.payoffCurveWithScenario(legs: condor, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 65)
        let ivUp = OptionAnalyticsEngine.payoffCurveWithScenario(legs: condor, spot: 100.0, ivShiftPct: 25.0, daysElapsed: 0.0, steps: 65)
        let ivDown = OptionAnalyticsEngine.payoffCurveWithScenario(legs: condor, spot: 100.0, ivShiftPct: -20.0, daysElapsed: 0.0, steps: 65)

        let atmIdx = try XCTUnwrap(base.points.indices.min(by: { abs(base.points[$0].underlyingPrice - 100.0) < abs(base.points[$1].underlyingPrice - 100.0) }))
        XCTAssertLessThan(ivUp.points[atmIdx].currentPnL, base.points[atmIdx].currentPnL)
        XCTAssertGreaterThan(ivDown.points[atmIdx].currentPnL, base.points[atmIdx].currentPnL)
    }

    func testPayoffCurveWithScenarioExpirationCurveStrictlyInvariant() {
        let legs = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 6.0, contracts: 2, impliedVol: 0.45, dteDays: 30.0),
            OptionPayoffLeg(isCall: false, isLong: true, strike: 100.0, premium: 6.0, contracts: 2, impliedVol: 0.45, dteDays: 30.0)
        ]
        let reference = OptionAnalyticsEngine.payoffCurveWithScenario(legs: legs, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 64)
        let scenarios: [(ivShift: Double, elapsed: Double)] = [
            (-30.0, 0.0),
            (40.0, 0.0),
            (0.0, 15.0),
            (-25.0, 30.0),
            (35.0, 45.0)
        ]
        for s in scenarios {
            let res = OptionAnalyticsEngine.payoffCurveWithScenario(legs: legs, spot: 100.0, ivShiftPct: s.ivShift, daysElapsed: s.elapsed, steps: 64)
            XCTAssertEqual(res.points.count, reference.points.count)
            XCTAssertEqual(res.maxProfit, reference.maxProfit, accuracy: 1e-6)
            XCTAssertEqual(res.maxLoss, reference.maxLoss, accuracy: 1e-6)
            XCTAssertEqual(res.netDebitOrCredit, reference.netDebitOrCredit, accuracy: 1e-6)
            XCTAssertEqual(res.breakEvens.count, reference.breakEvens.count)
            for idx in 0..<reference.points.count {
                XCTAssertEqual(res.points[idx].underlyingPrice, reference.points[idx].underlyingPrice, accuracy: 1e-6)
                XCTAssertEqual(res.points[idx].expirationPnL, reference.points[idx].expirationPnL, accuracy: 1e-6)
            }
        }
    }

    func testPayoffCurveWithScenarioTimeDecayApproachesExpirationAtFullDTE() throws {
        let straddle = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 6.0, contracts: 1, impliedVol: 0.45, dteDays: 30.0),
            OptionPayoffLeg(isCall: false, isLong: true, strike: 100.0, premium: 6.0, contracts: 1, impliedVol: 0.45, dteDays: 30.0)
        ]
        let d0 = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 41)
        let d10 = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 10.0, steps: 41)
        let d20 = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 20.0, steps: 41)
        let d30 = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 30.0, steps: 41)
        let d45 = OptionAnalyticsEngine.payoffCurveWithScenario(legs: straddle, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 45.0, steps: 41)

        let atmIdx = try XCTUnwrap(d0.points.indices.min(by: { abs(d0.points[$0].underlyingPrice - 100.0) < abs(d0.points[$1].underlyingPrice - 100.0) }))
        XCTAssertGreaterThan(d0.points[atmIdx].currentPnL, d10.points[atmIdx].currentPnL)
        XCTAssertGreaterThan(d10.points[atmIdx].currentPnL, d20.points[atmIdx].currentPnL)
        XCTAssertGreaterThan(d20.points[atmIdx].currentPnL, d30.points[atmIdx].currentPnL)

        for pt in d30.points {
            XCTAssertEqual(pt.currentPnL, pt.expirationPnL, accuracy: 1e-4)
        }
        for pt in d45.points {
            XCTAssertEqual(pt.currentPnL, pt.expirationPnL, accuracy: 1e-4)
        }
        XCTAssertEqual(d30.netGamma, 0.0, accuracy: 1e-9)
        XCTAssertEqual(d30.netThetaDaily, 0.0, accuracy: 1e-9)
        XCTAssertEqual(d30.netVega, 0.0, accuracy: 1e-9)
    }

    func testPayoffCurveWithScenarioMixedDTELegsPartialExpiry() {
        let calendarSpread = [
            OptionPayoffLeg(isCall: true, isLong: false, strike: 100.0, premium: 2.5, contracts: 1, impliedVol: 0.40, dteDays: 7.0),
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 5.5, contracts: 1, impliedVol: 0.40, dteDays: 35.0)
        ]
        let atFrontExpiry = OptionAnalyticsEngine.payoffCurveWithScenario(legs: calendarSpread, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 7.0, steps: 51)
        XCTAssertEqual(atFrontExpiry.points.count, 51)
        XCTAssertTrue(atFrontExpiry.points.allSatisfy { $0.currentPnL.isFinite && $0.expirationPnL.isFinite })
        // Front short leg expired; back long leg still holds 28D positive vega & gamma
        XCTAssertGreaterThan(atFrontExpiry.netVega, 0.0)
        XCTAssertGreaterThan(atFrontExpiry.netGamma, 0.0)
    }

    func testPayoffCurveWithScenarioIVFloorClampedAt5Pct() {
        let call = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 4.0, contracts: 1, impliedVol: 0.25, dteDays: 21.0)
        ]
        let extremeCrush = OptionAnalyticsEngine.payoffCurveWithScenario(legs: call, spot: 100.0, ivShiftPct: -95.0, daysElapsed: 0.0, steps: 41)
        let exactFloor = OptionAnalyticsEngine.payoffCurveWithScenario(legs: call, spot: 100.0, ivShiftPct: -20.0, daysElapsed: 0.0, steps: 41)

        XCTAssertEqual(extremeCrush.netDelta, exactFloor.netDelta, accuracy: 1e-6)
        XCTAssertEqual(extremeCrush.netVega, exactFloor.netVega, accuracy: 1e-6)
        XCTAssertTrue(extremeCrush.points.allSatisfy { $0.currentPnL.isFinite })
    }

    func testPayoffCurveWithScenarioNetGreeksRespondToIVAndTime() {
        let atmCall = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 4.5, contracts: 1, impliedVol: 0.35, dteDays: 30.0)
        ]
        let far = OptionAnalyticsEngine.payoffCurveWithScenario(legs: atmCall, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 41)
        let near = OptionAnalyticsEngine.payoffCurveWithScenario(legs: atmCall, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 25.0, steps: 41)

        // Classic Black-Scholes ATM behavior approaching expiry: gamma rises, vega shrinks, theta burn accelerates
        XCTAssertGreaterThan(near.netGamma, far.netGamma)
        XCTAssertLessThan(near.netVega, far.netVega)
        XCTAssertLessThan(near.netThetaDaily, far.netThetaDaily)
    }

    func testPayoffCurveWithScenarioEmptyLegsAndNaNInputsSafety() {
        let empty = OptionAnalyticsEngine.payoffCurveWithScenario(legs: [], spot: 100.0, ivShiftPct: -15.0, daysElapsed: 5.0)
        XCTAssertTrue(empty.points.isEmpty)
        XCTAssertEqual(empty.maxProfit, 0.0, accuracy: 1e-9)
        XCTAssertEqual(empty.netDelta, 0.0, accuracy: 1e-9)

        let badLeg = [
            OptionPayoffLeg(isCall: true, isLong: true, strike: .nan, premium: .infinity, contracts: 0, impliedVol: .nan, dteDays: .nan)
        ]
        let safe = OptionAnalyticsEngine.payoffCurveWithScenario(
            legs: badLeg,
            spot: .nan,
            ivShiftPct: .nan,
            daysElapsed: -.infinity,
            steps: 31,
            rate: .infinity
        )
        XCTAssertEqual(safe.points.count, 31)
        XCTAssertTrue(safe.maxProfit.isFinite && safe.maxLoss.isFinite)
        XCTAssertTrue(safe.netDelta.isFinite && safe.netGamma.isFinite && safe.netThetaDaily.isFinite && safe.netVega.isFinite)
        XCTAssertTrue(safe.points.allSatisfy { $0.underlyingPrice.isFinite && $0.expirationPnL.isFinite && $0.currentPnL.isFinite })
    }

    func testPayoffCurveWithScenarioDefaultSteps64AndClampedStepBounds() {
        let leg = [OptionPayoffLeg(isCall: true, isLong: true, strike: 100.0, premium: 4.0, contracts: 1, impliedVol: 0.35, dteDays: 14.0)]
        let defaultSteps = OptionAnalyticsEngine.payoffCurveWithScenario(legs: leg, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0)
        let tooLow = OptionAnalyticsEngine.payoffCurveWithScenario(legs: leg, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 2)
        let tooHigh = OptionAnalyticsEngine.payoffCurveWithScenario(legs: leg, spot: 100.0, ivShiftPct: 0.0, daysElapsed: 0.0, steps: 999)

        XCTAssertEqual(defaultSteps.points.count, 64)
        XCTAssertEqual(tooLow.points.count, 11)
        XCTAssertEqual(tooHigh.points.count, 201)
    }

    // MARK: 9C. Single-Symbol Monograph Share Card Renderer (`OptionReportRenderer.renderSymbolCardPNG`)

    func testRendererSymbolCardPNGValidLargePNGZH() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let nvda = try XCTUnwrap(snap.row(for: "NVDA"))
        let pngData = OptionReportRenderer.renderSymbolCardPNG(
            row: nvda,
            snapshot: snap,
            language: .zhHans,
            watermark: true
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)

        let image = try XCTUnwrap(UIImage(data: pngData))
        XCTAssertEqual(image.size.width * image.scale, 1080.0, accuracy: 2.0)
        XCTAssertEqual(image.size.height * image.scale, 1350.0, accuracy: 2.0)
    }

    func testRendererSymbolCardPNGValidLargePNGENNoWatermark() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let spy = try XCTUnwrap(snap.row(for: "SPY"))
        let pngData = OptionReportRenderer.renderSymbolCardPNG(
            row: spy,
            snapshot: snap,
            language: .en,
            watermark: false
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
        XCTAssertNotNil(UIImage(data: pngData))
    }

    func testRendererSymbolCardPNGAsyncWithCustomNoteAndETFLane() async throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let xle = try XCTUnwrap(snap.row(for: "XLE"))
        let pngData = await OptionReportRenderer.renderSymbolCardPNGAsync(
            row: xle,
            snapshot: snap,
            language: .en,
            watermark: true,
            customNote: "Energy call sweep +1,790% premium surge",
            scale: 1.0
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
        XCTAssertNotNil(UIImage(data: pngData))
    }

    func testRendererSymbolCardPNGHandlesNaNRowFieldsSafely() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let broken = makeSyntheticRow(
            symbol: "EDGE",
            lane: .singleStock,
            volumeTenK: .nan,
            premiumMillions: .infinity,
            cpRatio: .nan,
            leapCPRatio: -.infinity,
            volDelta20DPct: .nan,
            premDelta20DPct: .infinity,
            sparkline60D: [],
            intraday13Slots: []
        )
        let pngData = OptionReportRenderer.renderSymbolCardPNG(
            row: broken,
            snapshot: snap,
            language: .zhHans,
            watermark: true,
            customNote: "Edge-case resilience check",
            scale: 1.0
        )
        XCTAssertGreaterThan(pngData.count, 10_000)
        let pngMagic: [UInt8] = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        XCTAssertEqual(Array(pngData.prefix(8)), pngMagic)
        XCTAssertNotNil(UIImage(data: pngData))
    }

    // MARK: 9D. Wave B (v1.04–v1.06) Changelog & ViewModel Surface Integration

    func testDefaultChangelogV106SevenEntriesNewestFirstBilingual() throws {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        XCTAssertEqual(log.count, 11)
        XCTAssertEqual(log.map(\.version), ["1.10", "1.09", "1.08", "1.07", "1.06", "1.05", "1.04", "1.03", "1.02", "1.01", "1.00"])
        XCTAssertEqual(log.map(\.id), ["v1.10", "v1.09", "v1.08", "v1.07", "v1.06", "v1.05", "v1.04", "v1.03", "v1.02", "v1.01", "v1.00"])

        let v106 = try XCTUnwrap(log.first(where: { $0.version == "1.06" }))
        let v105 = try XCTUnwrap(log.first(where: { $0.version == "1.05" }))
        let v104 = try XCTUnwrap(log.first(where: { $0.version == "1.04" }))

        XCTAssertTrue(v106.titleEN.localizedCaseInsensitiveContains("iPad"))
        XCTAssertTrue(v105.titleEN.localizedCaseInsensitiveContains("Export"))
        XCTAssertTrue(v104.titleEN.localizedCaseInsensitiveContains("Surface") || v104.titleEN.localizedCaseInsensitiveContains("Payoff"))
        XCTAssertGreaterThanOrEqual(v106.highlightsEN.count, 3)
        XCTAssertGreaterThanOrEqual(v105.highlightsZH.count, 3)
        XCTAssertGreaterThanOrEqual(v104.highlightsZH.count, 3)
    }

    @MainActor
    func testViewModelExposesV106ChangelogAndWaveBAnalyticsOnDefaultSymbol() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.changelog.count, 11)
        XCTAssertEqual(vm.changelog.first?.version, "1.10")
        XCTAssertTrue(vm.changelog.contains(where: { $0.version == "1.06" }))
        XCTAssertEqual(vm.changelog.last?.version, "1.00")

        let chain = vm.optionChain(for: vm.focusedSymbol)
        let spot = vm.spotPrice(for: vm.focusedSymbol)
        let surface = OptionAnalyticsEngine.optionChainSurfaceAnalytics(chain: chain, spot: spot)
        XCTAssertEqual(surface.strikes.count, 7)
        XCTAssertTrue(surface.maxPainStrike.isFinite && surface.gammaFlipStrike.isFinite)

        let scenario = OptionAnalyticsEngine.payoffCurveWithScenario(
            legs: vm.payoffLegs,
            spot: spot,
            ivShiftPct: -10.0,
            daysElapsed: 3.0
        )
        XCTAssertEqual(scenario.points.count, 64)
        XCTAssertTrue(scenario.netDelta.isFinite && scenario.netVega.isFinite)
    }

    // MARK: - 10. Wave C (v1.07–v1.10) Desk Telemetry, Trading Journal, Deep Links, Widget Sync & v1.10 Changelog Tests

    // MARK: 10A. Desk Aggregate Metrics (`OptionAnalyticsEngine.deskAggregateMetrics`)

    func testDeskAggregateMetricsCanonicalFourDefaultDesksExactValues() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let desks = OptionUserStore.defaultDesks()
        XCTAssertEqual(desks.count, 4)

        let core = try XCTUnwrap(desks.first(where: { $0.id == "desk-core-indices" }))
        let coreMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: core, rows: snap.allRankedRows)
        XCTAssertEqual(coreMetrics.deskID, "desk-core-indices")
        XCTAssertEqual(coreMetrics.matchedCount, 3)
        XCTAssertEqual(coreMetrics.totalVolumeTenK, 2797.7, accuracy: 0.05)
        XCTAssertEqual(coreMetrics.totalPremiumMillions, 7065.8, accuracy: 0.1)
        XCTAssertEqual(coreMetrics.weightedCPRatio, 1.2134, accuracy: 0.002)
        XCTAssertEqual(coreMetrics.warmingCount, 3)
        XCTAssertEqual(coreMetrics.warmingBreadthPct, 100.0, accuracy: 0.01)
        XCTAssertEqual(coreMetrics.topMoverSymbol, "SPY")
        XCTAssertEqual(coreMetrics.topMoverDeltaPct, 36.3, accuracy: 0.05)

        let semis = try XCTUnwrap(desks.first(where: { $0.id == "desk-ai-semis" }))
        let semisMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: semis, rows: snap.allRankedRows)
        XCTAssertEqual(semisMetrics.matchedCount, 8)
        XCTAssertEqual(semisMetrics.totalVolumeTenK, 1252.7, accuracy: 0.05)
        XCTAssertEqual(semisMetrics.totalPremiumMillions, 8353.7, accuracy: 0.1)
        XCTAssertEqual(semisMetrics.weightedCPRatio, 2.1023, accuracy: 0.002)
        XCTAssertEqual(semisMetrics.warmingCount, 8)
        XCTAssertEqual(semisMetrics.warmingBreadthPct, 100.0, accuracy: 0.01)
        XCTAssertEqual(semisMetrics.topMoverSymbol, "MU")
        XCTAssertEqual(semisMetrics.topMoverDeltaPct, 144.5, accuracy: 0.05)

        let highBeta = try XCTUnwrap(desks.first(where: { $0.id == "desk-high-beta" }))
        let betaMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: highBeta, rows: snap.allRankedRows)
        XCTAssertEqual(betaMetrics.matchedCount, 7)
        XCTAssertEqual(betaMetrics.totalVolumeTenK, 752.1, accuracy: 0.05)
        XCTAssertEqual(betaMetrics.totalPremiumMillions, 4061.1, accuracy: 0.1)
        XCTAssertEqual(betaMetrics.weightedCPRatio, 2.5699, accuracy: 0.002)
        XCTAssertEqual(betaMetrics.warmingCount, 6)
        XCTAssertEqual(betaMetrics.warmingBreadthPct, (6.0 / 7.0) * 100.0, accuracy: 0.05)
        XCTAssertEqual(betaMetrics.topMoverSymbol, "RIOT")
        XCTAssertEqual(betaMetrics.topMoverDeltaPct, 153.9, accuracy: 0.05)

        let macro = try XCTUnwrap(desks.first(where: { $0.id == "desk-macro-commodities" }))
        let macroMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: macro, rows: snap.allRankedRows)
        XCTAssertEqual(macroMetrics.matchedCount, 6)
        XCTAssertEqual(macroMetrics.totalVolumeTenK, 234.2, accuracy: 0.05)
        XCTAssertEqual(macroMetrics.totalPremiumMillions, 1233.2, accuracy: 0.1)
        XCTAssertEqual(macroMetrics.weightedCPRatio, 2.8171, accuracy: 0.002)
        XCTAssertEqual(macroMetrics.warmingCount, 3)
        XCTAssertEqual(macroMetrics.warmingBreadthPct, 50.0, accuracy: 0.05)
        XCTAssertEqual(macroMetrics.topMoverSymbol, "XLE")
        XCTAssertEqual(macroMetrics.topMoverDeltaPct, 190.9, accuracy: 0.05)
    }

    func testDeskAggregateMetricsCoreIndicesWithAllKnownRowsIncludesSPXWAndVIX() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let core = try XCTUnwrap(OptionUserStore.defaultDesks().first(where: { $0.id == "desk-core-indices" }))
        let metrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: core, rows: snap.allKnownRows)

        XCTAssertEqual(metrics.matchedCount, 5)
        XCTAssertEqual(metrics.warmingCount, 5)
        XCTAssertEqual(metrics.warmingBreadthPct, 100.0, accuracy: 0.01)
        XCTAssertEqual(metrics.topMoverSymbol, "VIX")
        XCTAssertEqual(metrics.topMoverDeltaPct, 44.2, accuracy: 0.05)
        XCTAssertGreaterThan(metrics.totalPremiumMillions, 20_000.0)
    }

    func testDeskAggregateMetricsExactWeightedCPAndBreadthArithmetic() {
        let desk = WatchlistDesk(id: "d-math", name: "Math Desk", symbols: ["AAA", "BBB", "CCC"])
        let rows = [
            makeSyntheticRow(symbol: "AAA", volumeTenK: 100.0, premiumMillions: 50.0, cpRatio: 1.0, volDelta20DPct: 25.0),
            makeSyntheticRow(symbol: "BBB", volumeTenK: 300.0, premiumMillions: 150.0, cpRatio: 3.0, volDelta20DPct: 60.0),
            makeSyntheticRow(symbol: "CCC", volumeTenK: 100.0, premiumMillions: 40.0, cpRatio: 2.0, volDelta20DPct: -15.0)
        ]
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: rows)
        XCTAssertEqual(m.deskID, "d-math")
        XCTAssertEqual(m.matchedCount, 3)
        XCTAssertEqual(m.totalVolumeTenK, 500.0, accuracy: 1e-6)
        XCTAssertEqual(m.totalPremiumMillions, 240.0, accuracy: 1e-6)
        // (100*1 + 300*3 + 100*2) / 500 = 1200 / 500 = 2.40
        XCTAssertEqual(m.weightedCPRatio, 2.40, accuracy: 1e-6)
        XCTAssertEqual(m.warmingCount, 2)
        XCTAssertEqual(m.warmingBreadthPct, (2.0 / 3.0) * 100.0, accuracy: 1e-4)
        XCTAssertEqual(m.topMoverSymbol, "BBB")
        XCTAssertEqual(m.topMoverDeltaPct, 60.0, accuracy: 1e-6)
    }

    func testDeskAggregateMetricsEmptyDeskSymbolsReturnsZeroedFiniteStruct() {
        let emptyDesk = WatchlistDesk(id: "desk-empty", name: "Empty", symbols: [])
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: emptyDesk, rows: snap.allRankedRows)

        XCTAssertEqual(m.deskID, "desk-empty")
        XCTAssertEqual(m.matchedCount, 0)
        XCTAssertEqual(m.totalVolumeTenK, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.totalPremiumMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.weightedCPRatio, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.warmingCount, 0)
        XCTAssertEqual(m.warmingBreadthPct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.topMoverSymbol, "")
        XCTAssertEqual(m.topMoverDeltaPct, 0.0, accuracy: 1e-9)
    }

    func testDeskAggregateMetricsEmptyRowsArrayReturnsZeroedFiniteStruct() {
        let desk = WatchlistDesk(id: "desk-norows", name: "No Rows", symbols: ["NVDA", "SPY"])
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: [])

        XCTAssertEqual(m.deskID, "desk-norows")
        XCTAssertEqual(m.matchedCount, 0)
        XCTAssertEqual(m.totalVolumeTenK, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.totalPremiumMillions, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.weightedCPRatio, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.topMoverSymbol, "")
    }

    func testDeskAggregateMetricsMissingAndUnknownSymbolsReturnsZeroedStruct() {
        let desk = WatchlistDesk(id: "desk-missing", name: "Unknowns", symbols: ["ZZZZ", "NOPE1", "   "])
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: EmbeddedOptionBaseline.defaultSnapshot().allRankedRows)

        XCTAssertEqual(m.deskID, "desk-missing")
        XCTAssertEqual(m.matchedCount, 0)
        XCTAssertEqual(m.warmingCount, 0)
        XCTAssertEqual(m.warmingBreadthPct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.topMoverSymbol, "")
        XCTAssertEqual(m.topMoverDeltaPct, 0.0, accuracy: 1e-9)
    }

    func testDeskAggregateMetricsPartialMatchWhitespaceCaseInsensitiveAndDedup() {
        let desk = WatchlistDesk(id: "desk-clean", name: "Mixed", symbols: [" nvda ", "NVDA", "mu", "MISSING"])
        let r1 = makeSyntheticRow(symbol: "NVDA", volumeTenK: 200.0, premiumMillions: 800.0, cpRatio: 2.0, volDelta20DPct: 30.0)
        let r1Dup = makeSyntheticRow(symbol: "nvda", volumeTenK: 999.0, premiumMillions: 999.0, cpRatio: 9.0, volDelta20DPct: 999.0)
        let r2 = makeSyntheticRow(symbol: "MU", volumeTenK: 100.0, premiumMillions: 400.0, cpRatio: 1.4, volDelta20DPct: 80.0)
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: [r1, r1Dup, r2])

        XCTAssertEqual(m.matchedCount, 2)
        XCTAssertEqual(m.totalVolumeTenK, 300.0, accuracy: 1e-6)
        XCTAssertEqual(m.totalPremiumMillions, 1200.0, accuracy: 1e-6)
        XCTAssertEqual(m.weightedCPRatio, (200.0 * 2.0 + 100.0 * 1.4) / 300.0, accuracy: 1e-6)
        XCTAssertEqual(m.topMoverSymbol, "MU")
        XCTAssertEqual(m.topMoverDeltaPct, 80.0, accuracy: 1e-6)
    }

    func testDeskAggregateMetricsCoolingOnlyDeskPreservesNegativeTopMover() {
        let desk = WatchlistDesk(id: "desk-cool", name: "Cooling", symbols: ["A", "B", "C"])
        let rows = [
            makeSyntheticRow(symbol: "A", volumeTenK: 50.0, premiumMillions: 100.0, cpRatio: 0.9, volDelta20DPct: -12.5),
            makeSyntheticRow(symbol: "B", volumeTenK: 80.0, premiumMillions: 150.0, cpRatio: 0.7, volDelta20DPct: -54.2),
            makeSyntheticRow(symbol: "C", volumeTenK: 40.0, premiumMillions: 60.0, cpRatio: 1.1, volDelta20DPct: -3.1)
        ]
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: rows)

        XCTAssertEqual(m.matchedCount, 3)
        XCTAssertEqual(m.warmingCount, 0)
        XCTAssertEqual(m.warmingBreadthPct, 0.0, accuracy: 1e-9)
        XCTAssertEqual(m.topMoverSymbol, "B")
        XCTAssertEqual(m.topMoverDeltaPct, -54.2, accuracy: 1e-6)
    }

    func testDeskAggregateMetricsZeroVolumeFallbackWeightedCPAndSingleRowBoundary() {
        let zeroVolDesk = WatchlistDesk(id: "desk-zvol", name: "Zero Vol", symbols: ["Z1", "Z2"])
        let zeroRows = [
            makeSyntheticRow(symbol: "Z1", volumeTenK: 0.0, premiumMillions: 0.0, cpRatio: 1.20, volDelta20DPct: 0.0),
            makeSyntheticRow(symbol: "Z2", volumeTenK: 0.0, premiumMillions: 0.0, cpRatio: 2.00, volDelta20DPct: 10.0)
        ]
        let zMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: zeroVolDesk, rows: zeroRows)
        XCTAssertEqual(zMetrics.matchedCount, 2)
        XCTAssertEqual(zMetrics.weightedCPRatio, 1.60, accuracy: 1e-6)
        XCTAssertEqual(zMetrics.warmingCount, 1)
        XCTAssertEqual(zMetrics.warmingBreadthPct, 50.0, accuracy: 1e-6)

        let singleDesk = WatchlistDesk(id: "desk-one", name: "Single", symbols: ["ONE"])
        let warmOne = OptionAnalyticsEngine.deskAggregateMetrics(
            desk: singleDesk,
            rows: [makeSyntheticRow(symbol: "ONE", volDelta20DPct: 5.0)]
        )
        XCTAssertEqual(warmOne.warmingBreadthPct, 100.0, accuracy: 1e-6)

        let flatOne = OptionAnalyticsEngine.deskAggregateMetrics(
            desk: singleDesk,
            rows: [makeSyntheticRow(symbol: "ONE", volDelta20DPct: 0.0)]
        )
        XCTAssertEqual(flatOne.warmingCount, 0)
        XCTAssertEqual(flatOne.warmingBreadthPct, 0.0, accuracy: 1e-6)
    }

    func testDeskAggregateMetricsNaNInfinityGuardsAndCodableEquatable() throws {
        let desk = WatchlistDesk(id: "desk-nan", name: "NaN Guard", symbols: ["BAD", "GOOD"])
        let rows = [
            makeSyntheticRow(
                symbol: "BAD",
                volumeTenK: .nan,
                premiumMillions: .infinity,
                cpRatio: .nan,
                volDelta20DPct: -.infinity
            ),
            makeSyntheticRow(
                symbol: "GOOD",
                volumeTenK: 120.0,
                premiumMillions: 310.0,
                cpRatio: 1.75,
                volDelta20DPct: 42.5
            )
        ]
        let m = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: rows)

        XCTAssertEqual(m.matchedCount, 2)
        XCTAssertTrue(m.totalVolumeTenK.isFinite && m.totalVolumeTenK >= 0.0)
        XCTAssertTrue(m.totalPremiumMillions.isFinite && m.totalPremiumMillions >= 0.0)
        XCTAssertTrue(m.weightedCPRatio.isFinite && m.weightedCPRatio >= 0.0)
        XCTAssertTrue(m.warmingBreadthPct.isFinite && m.warmingBreadthPct >= 0.0 && m.warmingBreadthPct <= 100.0)
        XCTAssertTrue(m.topMoverDeltaPct.isFinite)
        XCTAssertEqual(m.totalVolumeTenK, 120.0, accuracy: 1e-6)
        XCTAssertEqual(m.totalPremiumMillions, 310.0, accuracy: 1e-6)
        XCTAssertEqual(m.weightedCPRatio, 1.75, accuracy: 1e-6)
        XCTAssertEqual(m.topMoverSymbol, "GOOD")
        XCTAssertEqual(m.topMoverDeltaPct, 42.5, accuracy: 1e-6)

        let encoded = try JSONEncoder().encode(m)
        let decoded = try JSONDecoder().decode(DeskAggregateMetrics.self, from: encoded)
        XCTAssertEqual(decoded, m)
    }

    // MARK: 10B. Trading Journal Markdown (`OptionAnalyticsEngine.formatTradingJournalMarkdown`)

    func testTradingJournalMarkdownZHWithNotesAndDesksCompleteStructure() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let desks = OptionUserStore.defaultDesks()
        let notes = [
            SymbolNote(symbol: "NVDA", text: "关注 140 Call 0DTE 放量与做市商 Gamma 墙支撑。"),
            SymbolNote(symbol: "XLE", text: "能源板块权利金放量 +1790%，跟踪跨周延续性。")
        ]
        let md = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: notes,
            desks: desks,
            languageIsChinese: true
        )

        XCTAssertTrue(md.contains("# KZG 期权简报 · 交易复盘笔记 (2026-12-18)"))
        XCTAssertTrue(md.contains("## 市场总线摘要"))
        XCTAssertTrue(md.contains("8,575.8万"))
        XCTAssertTrue(md.contains("$57.2B"))
        XCTAssertTrue(md.contains("1.55"))
        XCTAssertTrue(md.contains("## 自选观察席位汇总"))
        XCTAssertTrue(md.contains("| 席位 | 匹配标的 | 总成交量 | 总权利金 | 加权 C/P | 升温广度 | 异动领跑 |"))
        XCTAssertTrue(md.contains("Core Indices"))
        XCTAssertTrue(md.contains("AI & Semis"))
        XCTAssertTrue(md.contains("## 标的个人研究笔记"))
        XCTAssertTrue(md.contains("### NVDA — 成交量"))
        XCTAssertTrue(md.contains("关注 140 Call 0DTE 放量与做市商 Gamma 墙支撑。"))
        XCTAssertTrue(md.contains("### XLE — 成交量"))
        XCTAssertTrue(md.contains("不构成投资建议"))
    }

    func testTradingJournalMarkdownENWithNotesAndDesksCompleteStructure() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let desks = OptionUserStore.defaultDesks()
        let notes = [
            SymbolNote(symbol: "SPY", text: "0DTE call wall anchored near 727; watch midday fade."),
            SymbolNote(symbol: "RIOT", text: "Extreme call chase C/P 17.14 — watch vol crush risk.")
        ]
        let md = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: notes,
            desks: desks,
            languageIsChinese: false
        )

        XCTAssertTrue(md.contains("# OptionBrief · Trading Journal (2026-12-18)"))
        XCTAssertTrue(md.contains("## Session Market Tape"))
        XCTAssertTrue(md.contains("8,575.8 x10k"))
        XCTAssertTrue(md.contains("$57.2B"))
        XCTAssertTrue(md.contains("## Watchlist Desks Summary"))
        XCTAssertTrue(md.contains("| Desk | Matched | Total Vol | Premium | Wtd C/P | Warming Breadth | Top Mover |"))
        XCTAssertTrue(md.contains("Macro & Rates"))
        XCTAssertTrue(md.contains("## Symbol Research Notes"))
        XCTAssertTrue(md.contains("### RIOT — Vol"))
        XCTAssertTrue(md.contains("### SPY — Vol"))
        XCTAssertTrue(md.contains("0DTE call wall anchored near 727; watch midday fade."))
        XCTAssertTrue(md.contains("not investment advice"))
    }

    func testTradingJournalMarkdownEmptyNotesGracefulFallbackZHAndEN() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let desks = OptionUserStore.defaultDesks()

        let mdZH = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: [],
            desks: desks,
            languageIsChinese: true
        )
        XCTAssertTrue(mdZH.contains("## 标的个人研究笔记"))
        XCTAssertTrue(mdZH.contains("暂无已保存的标的笔记"))
        XCTAssertTrue(mdZH.contains("AI & Semis"))

        let mdEN = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: [],
            desks: desks,
            languageIsChinese: false
        )
        XCTAssertTrue(mdEN.contains("## Symbol Research Notes"))
        XCTAssertTrue(mdEN.contains("No saved symbol notes yet"))
        XCTAssertTrue(mdEN.contains("AI & Semis"))
    }

    func testTradingJournalMarkdownEmptyDesksGracefulFallbackZHAndEN() {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let notes = [SymbolNote(symbol: "NVDA", text: "Single-stock leader.")]

        let mdZH = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: notes,
            desks: [],
            languageIsChinese: true
        )
        XCTAssertTrue(mdZH.contains("暂无自定义观察席位"))
        XCTAssertTrue(mdZH.contains("Single-stock leader."))

        let mdEN = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: notes,
            desks: [],
            languageIsChinese: false
        )
        XCTAssertTrue(mdEN.contains("No custom watchlist desks configured"))
        XCTAssertTrue(mdEN.contains("Single-stock leader."))
    }

    func testTradingJournalMarkdownUnknownSymbolNoteAndBlankNoteFiltering() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let notes = [
            SymbolNote(symbol: "NVDA", text: "AI leader note."),
            SymbolNote(symbol: "CRDO", text: "Off-universe semiconductor thesis."),
            SymbolNote(symbol: "AAPL", text: "   \n  "),
            SymbolNote(symbol: "AMD", text: "Steady semi flow.")
        ]
        let md = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: notes,
            desks: [],
            languageIsChinese: false
        )

        XCTAssertTrue(md.contains("### CRDO\nOff-universe semiconductor thesis."))
        XCTAssertFalse(md.contains("### AAPL"))
        let amdRange = try XCTUnwrap(md.range(of: "### AMD"))
        let crdoRange = try XCTUnwrap(md.range(of: "### CRDO"))
        let nvdaRange = try XCTUnwrap(md.range(of: "### NVDA"))
        XCTAssertLessThan(amdRange.lowerBound, crdoRange.lowerBound)
        XCTAssertLessThan(crdoRange.lowerBound, nvdaRange.lowerBound)
    }

    func testTradingJournalMarkdownSanitizesPipeAndNewlineInDeskNames() throws {
        let snap = EmbeddedOptionBaseline.defaultSnapshot()
        let trickyDesk = WatchlistDesk(
            id: "desk-tricky",
            name: "AI | Semis\nBreakout",
            symbols: ["NVDA", "MU"]
        )
        let md = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: snap,
            notes: [],
            desks: [trickyDesk],
            languageIsChinese: false
        )

        XCTAssertTrue(md.contains("| AI / Semis Breakout |"))
        let deskLine = try XCTUnwrap(md.components(separatedBy: "\n").first(where: { $0.contains("AI / Semis Breakout") }))
        let pipeCount = deskLine.filter { $0 == "|" }.count
        XCTAssertEqual(pipeCount, 8, "Sanitized 7-column Markdown row must contain exactly 8 pipe delimiters")
    }

    func testTradingJournalMarkdownNaNSnapshotProducesZeroNaNOrInfTokens() {
        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let brokenSnap = OptionUniverseSnapshot(
            dateISO: "2026-12-18",
            generatedAt: base.generatedAt,
            dataSource: .embeddedBaseline,
            dataVersionLabel: base.dataVersionLabel,
            validRowsCount: 0,
            totalVolumeTenK: .nan,
            totalTradesTenK: .infinity,
            volumeVsPrevPct: .nan,
            volumeVs20DPct: -.infinity,
            totalPremiumBillions: .nan,
            overallCPRatio: .infinity,
            indexLane: LaneSummaryMetrics(lane: .index, sharePct: .nan, cpRatio: .nan, premiumBillions: .nan, volumeTenK: .nan),
            etfLane: LaneSummaryMetrics(lane: .etf, sharePct: .infinity, cpRatio: .infinity, premiumBillions: .infinity, volumeTenK: .infinity),
            stockLane: LaneSummaryMetrics(lane: .singleStock, sharePct: -.infinity, cpRatio: -.infinity, premiumBillions: -.infinity, volumeTenK: -.infinity),
            indexRows: [makeSyntheticRow(symbol: "SPY", volumeTenK: .nan, premiumMillions: .infinity, cpRatio: .nan, volDelta20DPct: .nan)],
            etfRows: [],
            stockRows: [],
            extraHeatmapRows: [],
            intradayBuckets: base.intradayBuckets,
            flowEntries: [],
            crossDayHistory: base.crossDayHistory,
            digest: base.digest
        )
        let desk = WatchlistDesk(id: "d-nan", name: "Guard", symbols: ["SPY"])
        let notes = [SymbolNote(symbol: "SPY", text: "Resilience check.")]
        let md = OptionAnalyticsEngine.formatTradingJournalMarkdown(
            snapshot: brokenSnap,
            notes: notes,
            desks: [desk],
            languageIsChinese: false
        )
        let lowered = md.lowercased()
        XCTAssertFalse(lowered.contains("nan"))
        XCTAssertFalse(lowered.contains("inf%"))
        XCTAssertFalse(lowered.contains("$inf"))
        XCTAssertTrue(md.contains("### SPY"))
    }

    // MARK: 10C. ViewModel Desk Telemetry & Trading Journal Integration

    @MainActor
    func testViewModelDeskAggregateMetricsMatchesEngineForAllDefaultDesks() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertFalse(vm.watchlists.isEmpty)
        for desk in vm.watchlists {
            let vmMetrics = vm.deskAggregateMetrics(for: desk)
            let engineMetrics = OptionAnalyticsEngine.deskAggregateMetrics(desk: desk, rows: vm.snapshot.allRankedRows)
            XCTAssertEqual(vmMetrics, engineMetrics)
            XCTAssertGreaterThan(vmMetrics.matchedCount, 0)
            XCTAssertTrue(vmMetrics.totalVolumeTenK.isFinite && vmMetrics.weightedCPRatio.isFinite)
        }
    }

    @MainActor
    func testViewModelDeskAggregateMetricsUpdatesAcrossHistoricalDates() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let semisDesk = try XCTUnwrap(vm.watchlists.first(where: { $0.id == "desk-ai-semis" }))
        let latestMetrics = vm.deskAggregateMetrics(for: semisDesk)

        vm.selectDateISO("2024-05-17", playHaptic: false)
        XCTAssertEqual(vm.selectedDateISO, "2024-05-17")
        let earliestMetrics = vm.deskAggregateMetrics(for: semisDesk)

        XCTAssertEqual(earliestMetrics.deskID, semisDesk.id)
        XCTAssertEqual(earliestMetrics.matchedCount, 8)
        XCTAssertTrue(earliestMetrics.totalVolumeTenK.isFinite && earliestMetrics.totalVolumeTenK > 0.0)
        XCTAssertTrue(earliestMetrics.weightedCPRatio.isFinite && earliestMetrics.weightedCPRatio > 0.0)
        XCTAssertNotEqual(earliestMetrics.totalVolumeTenK, latestMetrics.totalVolumeTenK)
    }

    @MainActor
    func testViewModelTradingJournalMarkdownRespectsActiveLanguageAndOverride() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.language = .zhHans
        let defaultZH = vm.tradingJournalMarkdown()
        XCTAssertTrue(defaultZH.contains("# KZG 期权简报 · 交易复盘笔记"))

        let overrideEN = vm.tradingJournalMarkdown(language: .en)
        XCTAssertTrue(overrideEN.contains("# OptionBrief · Trading Journal"))

        vm.language = .en
        let defaultEN = vm.tradingJournalMarkdown()
        XCTAssertTrue(defaultEN.contains("## Session Market Tape"))

        let overrideZH = vm.tradingJournalMarkdown(language: .zhHans)
        XCTAssertTrue(overrideZH.contains("## 市场总线摘要"))
    }

    @MainActor
    func testViewModelTradingJournalMarkdownReflectsSavedNotesAndCustomDesk() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        vm.saveSymbolNote(symbol: "NVDA", text: "140C OI wall magnet into OPEX close.")
        let customDesk = WatchlistDesk(
            id: "desk-custom-v108",
            name: "Vol Harvest",
            iconName: "scope",
            symbols: ["SPY", "NVDA", "XLE"]
        )
        vm.upsertWatchlistDesk(customDesk)

        let md = vm.tradingJournalMarkdown(language: .en)
        XCTAssertTrue(md.contains("Vol Harvest"))
        XCTAssertTrue(md.contains("3/3"))
        XCTAssertTrue(md.contains("140C OI wall magnet into OPEX close."))
    }

    // MARK: 10D. Complete `optionbrief://` Deep-Link Matrix

    @MainActor
    func testDeepLinkMatrixAllSixLensesAndCanonicalAliases() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let cases: [(url: String, expected: OptionLensTab)] = [
            ("optionbrief://lens/overview", .overview),
            ("optionbrief://lens/report", .report),
            ("optionbrief://lens/sheet", .report),
            ("optionbrief://lens/flow", .flow),
            ("optionbrief://lens/tape", .flow),
            ("optionbrief://lens/crossday", .crossDay),
            ("optionbrief://lens/cross-day", .crossDay),
            ("optionbrief://lens/cross_day", .crossDay),
            ("optionbrief://lens/history", .crossDay),
            ("optionbrief://lens/intraday", .intraday),
            ("optionbrief://lens/heatmap", .intraday),
            ("optionbrief://lens/rotation", .rotation),
            ("optionbrief://lens/quadrant", .rotation),
            ("optionbrief://overview", .overview),
            ("optionbrief://flow", .flow),
            ("optionbrief://intraday", .intraday),
            ("optionbrief://rotation", .rotation)
        ]

        for item in cases {
            let parsed = try XCTUnwrap(URL(string: item.url))
            XCTAssertTrue(vm.handleDeepLink(parsed), "Expected deep link to succeed: \(item.url)")
            XCTAssertEqual(vm.selectedLens, item.expected, "Lens mismatch for \(item.url)")
        }
    }

    @MainActor
    func testDeepLinkMatrixSymbolChainAndPayoffRoutesWithFallbacks() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://symbol/spy"))))
        XCTAssertEqual(vm.focusedSymbol, "SPY")
        XCTAssertEqual(vm.activeSheet, .symbolFocus("SPY"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://chain/TSLA"))))
        XCTAssertEqual(vm.focusedSymbol, "TSLA")
        XCTAssertEqual(vm.activeSheet, .optionChain("TSLA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://chain"))))
        XCTAssertEqual(vm.activeSheet, .optionChain("TSLA"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://payoff/MU"))))
        XCTAssertEqual(vm.focusedSymbol, "MU")
        XCTAssertEqual(vm.activeSheet, .payoffLab("MU"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://payoff"))))
        XCTAssertEqual(vm.activeSheet, .payoffLab("MU"))
    }

    @MainActor
    func testDeepLinkMatrixDuelTwoSymbolsAndSingleSymbolDefaultOpponent() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel/NVDA/AMD"))))
        XCTAssertEqual(vm.activeSheet, .symbolDuel("NVDA", "AMD"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel/spy/qqq"))))
        XCTAssertEqual(vm.activeSheet, .symbolDuel("SPY", "QQQ"))

        vm.dismissActiveSheet()
        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel/NVDA"))))
        if case .symbolDuel(let left, let right) = vm.activeSheet {
            XCTAssertEqual(left, "NVDA")
            XCTAssertFalse(right.isEmpty)
            XCTAssertNotEqual(left, right)
        } else {
            XCTFail("Expected symbolDuel sheet for optionbrief://duel/NVDA")
        }

        vm.dismissActiveSheet()
        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://duel"))))
        XCTAssertNil(vm.activeSheet)
    }

    @MainActor
    func testDeepLinkMatrixDateNavigationBoundaryAndRejection() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/2024-05-17"))))
        XCTAssertEqual(vm.selectedDateISO, "2024-05-17")
        XCTAssertEqual(vm.selectedDateIndex, 0)

        XCTAssertTrue(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/2026-12-18"))))
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
        XCTAssertTrue(vm.isViewingLatestSession)

        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/2020-01-01"))))
        XCTAssertFalse(vm.handleDeepLink(try XCTUnwrap(URL(string: "optionbrief://date/not-a-date"))))
        XCTAssertEqual(vm.selectedDateISO, "2026-12-18")
    }

    @MainActor
    func testDeepLinkMatrixAllWorkspaceModalSheets() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let sheetLinks: [(url: String, expected: ActiveOptionSheet)] = [
            ("optionbrief://desks", .desks),
            ("optionbrief://alerts", .alerts),
            ("optionbrief://export", .exportStudio),
            ("optionbrief://settings", .massiveSettings),
            ("optionbrief://search", .search),
            ("optionbrief://changelog", .changelog),
            ("optionbrief://calendar", .calendar)
        ]

        for item in sheetLinks {
            vm.dismissActiveSheet()
            let parsed = try XCTUnwrap(URL(string: item.url))
            XCTAssertTrue(vm.handleDeepLink(parsed), "Expected sheet deep link to succeed: \(item.url)")
            XCTAssertEqual(vm.activeSheet, item.expected, "Active sheet mismatch for \(item.url)")
        }
    }

    @MainActor
    func testDeepLinkMatrixRejectsInvalidSchemesMalformedHostsAndInjectionSymbols() throws {
        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        let initialLens = vm.selectedLens
        let initialSymbol = vm.focusedSymbol

        let invalidURLs = [
            "https://optionbrief.com/lens/flow",
            "http://optionbrief/desks",
            "optionbrief://unknown-host/foo",
            "optionbrief://lens/doesnotexist",
            "optionbrief://symbol/..%2Fetc",
            "optionbrief://symbol/NVDA$INJECT",
            "optionbrief://chain/BAD!SYM",
            "optionbrief://payoff/TOO_LONG_SYMBOL_NAME_999"
        ]
        for raw in invalidURLs {
            let parsed = try XCTUnwrap(URL(string: raw))
            XCTAssertFalse(vm.handleDeepLink(parsed), "Malformed URL must be rejected: \(raw)")
        }

        XCTAssertEqual(vm.selectedLens, initialLens)
        XCTAssertEqual(vm.focusedSymbol, initialSymbol)
        XCTAssertNil(vm.activeSheet)
    }

    // MARK: 10E. WidgetKit Atomic Snapshot Cache (`writeWidgetSnapshot` & `loadLatestWidgetSnapshot`)

    func testWidgetSnapshotWriteAndLoadLatestRoundTripPreservesSnapshot() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let targetISO = EmbeddedOptionBaseline.allSessionDatesISO[200]
        let anchor = Date(timeIntervalSince1970: 1_797_600_000)
        let original = EmbeddedOptionBaseline.snapshot(forDateISO: targetISO, now: anchor)

        let wrote = OptionSnapshotCache.writeWidgetSnapshot(original, to: dir)
        XCTAssertTrue(wrote)

        let loaded = OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir)
        XCTAssertEqual(loaded.dateISO, targetISO)
        XCTAssertEqual(loaded.totalVolumeTenK, original.totalVolumeTenK, accuracy: 0.01)
        XCTAssertEqual(loaded.totalPremiumBillions, original.totalPremiumBillions, accuracy: 0.01)
        XCTAssertEqual(loaded.overallCPRatio, original.overallCPRatio, accuracy: 0.001)
        XCTAssertEqual(loaded.allRankedRows.count, 38)
        XCTAssertEqual(loaded.flowEntries.count, 28)
        XCTAssertEqual(loaded.intradayBuckets.count, 13)
    }

    func testWidgetSnapshotLoadLatestColdEmptyDirectoryFallsBackWithoutWritingDisk() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let loaded = OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir)
        XCTAssertEqual(loaded.dateISO, EmbeddedOptionBaseline.latestDateISO)
        XCTAssertEqual(loaded.totalVolumeTenK, 8_575.8, accuracy: 0.01)
        XCTAssertEqual(loaded.allRankedRows.count, 38)

        let filesAfterRead = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        XCTAssertTrue(filesAfterRead.isEmpty, "Cold widget read must perform zero disk writes")
    }

    func testWidgetSnapshotWriteSanitizesNaNInfAndDuplicateSymbolsOnRoundTrip() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let base = EmbeddedOptionBaseline.defaultSnapshot()
        let dupRow1 = makeSyntheticRow(symbol: "SPY", lane: .index, volumeTenK: .nan, premiumMillions: .infinity, cpRatio: .nan)
        let dupRow2 = makeSyntheticRow(symbol: "spy", lane: .index, volumeTenK: 900.0, premiumMillions: 2100.0, cpRatio: 1.30)
        let dirty = OptionUniverseSnapshot(
            dateISO: "2026-12-18",
            generatedAt: base.generatedAt,
            dataSource: .massiveDirect,
            dataVersionLabel: base.dataVersionLabel,
            validRowsCount: -50,
            totalVolumeTenK: .nan,
            totalTradesTenK: .infinity,
            volumeVsPrevPct: .nan,
            volumeVs20DPct: .infinity,
            totalPremiumBillions: -.infinity,
            overallCPRatio: .nan,
            indexLane: base.indexLane,
            etfLane: base.etfLane,
            stockLane: base.stockLane,
            indexRows: [dupRow1, dupRow2],
            etfRows: base.etfRows,
            stockRows: base.stockRows,
            extraHeatmapRows: base.extraHeatmapRows,
            intradayBuckets: base.intradayBuckets,
            flowEntries: base.flowEntries,
            crossDayHistory: base.crossDayHistory,
            digest: base.digest
        )

        XCTAssertTrue(OptionSnapshotCache.writeWidgetSnapshot(dirty, to: dir))
        let loaded = OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir)

        XCTAssertEqual(loaded.indexRows.count, 1)
        XCTAssertEqual(loaded.indexRows.first?.symbol, "SPY")
        XCTAssertEqual(loaded.indexRows.first?.volumeTenK ?? 0.0, 900.0, accuracy: 0.01)
        XCTAssertTrue(loaded.totalVolumeTenK.isFinite && loaded.totalVolumeTenK > 0.0)
        XCTAssertTrue(loaded.totalPremiumBillions.isFinite && loaded.totalPremiumBillions > 0.0)
        XCTAssertTrue(loaded.overallCPRatio.isFinite && loaded.overallCPRatio >= 0.05)
        XCTAssertGreaterThanOrEqual(loaded.validRowsCount, 0)
    }

    func testWidgetSnapshotSequentialOverwriteReplacesAtomically() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let dateA = EmbeddedOptionBaseline.allSessionDatesISO[50]
        let dateB = EmbeddedOptionBaseline.allSessionDatesISO[450]
        let snapA = EmbeddedOptionBaseline.snapshot(forDateISO: dateA)
        let snapB = EmbeddedOptionBaseline.snapshot(forDateISO: dateB)

        XCTAssertTrue(OptionSnapshotCache.writeWidgetSnapshot(snapA, to: dir))
        XCTAssertEqual(OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir).dateISO, dateA)

        XCTAssertTrue(OptionSnapshotCache.writeWidgetSnapshot(snapB, to: dir))
        let latest = OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir)
        XCTAssertEqual(latest.dateISO, dateB)
        XCTAssertEqual(latest.totalVolumeTenK, snapB.totalVolumeTenK, accuracy: 0.01)
    }

    func testWidgetSnapshotCorruptFileInDirectoryFallsBackGracefullyToBaseline() throws {
        let dir = try makeTempDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let corruptFile = dir.appendingPathComponent("optionbrief_snapshot_v1.json")
        try Data("{not valid json!!!".utf8).write(to: corruptFile, options: [.atomic])

        let loaded = OptionSnapshotCache.loadLatestWidgetSnapshot(from: dir)
        XCTAssertEqual(loaded.dateISO, EmbeddedOptionBaseline.latestDateISO)
        XCTAssertEqual(loaded.totalVolumeTenK, 8_575.8, accuracy: 0.01)
        XCTAssertEqual(loaded.allRankedRows.count, 38)
    }

    // MARK: 10F. Complete 11-Version `v1.10 → v1.00` Changelog Integrity

    func testChangelogV110FullElevenVersionsStrictlyOrderedNewestFirst() throws {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        let expectedVersions = ["1.10", "1.09", "1.08", "1.07", "1.06", "1.05", "1.04", "1.03", "1.02", "1.01", "1.00"]
        let expectedIDs = expectedVersions.map { "v\($0)" }

        XCTAssertEqual(log.count, 11)
        XCTAssertEqual(log.map(\.version), expectedVersions)
        XCTAssertEqual(log.map(\.id), expectedIDs)
        XCTAssertEqual(Set(log.map(\.id)).count, 11)

        var previousMinor = Int.max
        for idx in 0..<log.count {
            let entry = log[idx]
            let parts = entry.version.split(separator: ".")
            XCTAssertEqual(parts.count, 2)
            XCTAssertEqual(parts[0], "1")
            let minor = try XCTUnwrap(Int(parts[1]))
            XCTAssertLessThan(minor, previousMinor, "Versions must descend strictly")
            previousMinor = minor

            XCTAssertEqual(entry.dateISO.count, 10)
            if idx > 0 {
                XCTAssertGreaterThanOrEqual(log[idx - 1].dateISO, entry.dateISO, "Dates must be monotonic newest-first")
            }
            XCTAssertFalse(entry.titleEN.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(entry.titleZH.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertGreaterThanOrEqual(entry.highlightsEN.count, 3)
            XCTAssertGreaterThanOrEqual(entry.highlightsZH.count, 3)
        }
    }

    func testChangelogV110WaveCEntriesCoverWidgetDesksRedTeamAndLaunch() throws {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        let v110 = try XCTUnwrap(log.first(where: { $0.version == "1.10" }))
        let v109 = try XCTUnwrap(log.first(where: { $0.version == "1.09" }))
        let v108 = try XCTUnwrap(log.first(where: { $0.version == "1.08" }))
        let v107 = try XCTUnwrap(log.first(where: { $0.version == "1.07" }))

        XCTAssertTrue(v110.titleEN.localizedCaseInsensitiveContains("Launch") || v110.titleEN.localizedCaseInsensitiveContains("App Store"))
        XCTAssertTrue(v110.highlightsEN.joined(separator: " ").contains("185+"))
        XCTAssertTrue(v110.highlightsZH.joined(separator: " ").contains("185+"))

        XCTAssertTrue(v109.titleEN.localizedCaseInsensitiveContains("WCAG") || v109.titleEN.localizedCaseInsensitiveContains("Contrast"))
        XCTAssertTrue(v109.titleZH.contains("WCAG") || v109.titleZH.contains("对比度"))

        XCTAssertTrue(v108.titleEN.localizedCaseInsensitiveContains("Desks") && v108.titleEN.localizedCaseInsensitiveContains("Journal"))
        XCTAssertTrue(v108.titleZH.contains("观察席位") && v108.titleZH.contains("对决"))

        XCTAssertTrue(v107.titleEN.localizedCaseInsensitiveContains("WidgetKit"))
        XCTAssertTrue(v107.titleZH.contains("WidgetKit"))
    }

    @MainActor
    func testChangelogV110CodableRoundTripAndViewModelExposure() throws {
        let log = EmbeddedOptionBaseline.defaultChangelog()
        let data = try JSONEncoder().encode(log)
        let decoded = try JSONDecoder().decode([OptionChangelogEntry].self, from: data)
        XCTAssertEqual(decoded, log)
        XCTAssertEqual(decoded.count, 11)

        let (vm, suite) = try Self.makeTestViewModel()
        defer { Self.cleanupDefaults(suite) }

        XCTAssertEqual(vm.changelog, log)
        XCTAssertEqual(vm.changelog.first?.id, "v1.10")
        XCTAssertEqual(vm.changelog.last?.id, "v1.00")
    }

    // MARK: - 11. Live Massive.com Precision Patch Regressions (v1.10 Build #12)

    func testParseMassiveOptionChainLiveOffHoursPreviousCloseAndMissingSpotFallback() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 21)
        let refSpot = EmbeddedOptionBaseline.referenceSpotPrice(for: "NVDA")
        let refIV = EmbeddedOptionBaseline.referenceImpliedVol(for: "NVDA")

        // Exact live off-hours Massive /v3/snapshot/options/NVDA schema:
        // day: {"previous_close": 0.19, "volume": 0}, underlying_asset: {"ticker": "NVDA"} (no price),
        // no last_quote / last_trade / break_even_price, and contracts with empty greeks: {}
        let liveOffHoursJSON = Data("""
        {
          "status": "OK",
          "request_id": "live-nvda-offhours-001",
          "results": [
            {
              "details": {
                "ticker": "O:NVDA261221C00150000",
                "contract_type": "call",
                "expiration_date": "2026-12-21",
                "strike_price": 150.0
              },
              "day": {
                "previous_close": 0.19,
                "volume": 0
              },
              "greeks": {
                "delta": 0.083746,
                "gamma": 0.030492,
                "theta": -0.508935,
                "vega": 0.011931
              },
              "implied_volatility": 0.772255,
              "open_interest": 13326,
              "underlying_asset": {
                "ticker": "NVDA"
              }
            },
            {
              "details": {
                "ticker": "O:NVDA261221C00140000",
                "contract_type": "call",
                "expiration_date": "2026-12-21",
                "strike_price": 140.0
              },
              "day": {
                "volume": 0
              },
              "greeks": {},
              "open_interest": 5200,
              "underlying_asset": {
                "ticker": "NVDA"
              }
            },
            {
              "details": {
                "ticker": "O:NVDA261221P00140000",
                "contract_type": "put",
                "expiration_date": "2026-12-21",
                "strike_price": 140.0
              },
              "day": {
                "close": 0.0,
                "previous_close": 1.45,
                "volume": 0
              },
              "greeks": {},
              "open_interest": 8400,
              "underlying_asset": {
                "ticker": "NVDA"
              }
            }
          ]
        }
        """.utf8)

        let res = try MassiveAPIService.parseMassiveOptionChainResponse(
            symbol: "NVDA",
            data: liveOffHoursJSON,
            sourceMode: .massiveDirect,
            upstreamHost: "api.massive.com",
            now: anchorNow
        )

        XCTAssertEqual(res.contracts.count, 3)
        XCTAssertEqual(res.underlyingPrice, refSpot, accuracy: 0.01)
        XCTAssertGreaterThan(res.underlyingPrice, 0.0)

        let topCall = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261221C00150000" }))
        XCTAssertEqual(topCall.last, 0.19, accuracy: 1e-6)
        XCTAssertEqual(topCall.midPrice, 0.19, accuracy: 1e-6)
        XCTAssertEqual(topCall.breakEven, 150.19, accuracy: 1e-4)
        XCTAssertEqual(topCall.delta, 0.083746, accuracy: 1e-6)
        XCTAssertEqual(topCall.gamma, 0.030492, accuracy: 1e-6)
        XCTAssertEqual(topCall.impliedVol, 0.772255, accuracy: 1e-6)
        XCTAssertEqual(topCall.underlyingPrice, refSpot, accuracy: 0.01)

        let atmEmptyGreeksCall = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261221C00140000" }))
        XCTAssertGreaterThan(atmEmptyGreeksCall.last, 0.0)
        XCTAssertGreaterThan(atmEmptyGreeksCall.midPrice, 0.0)
        XCTAssertEqual(atmEmptyGreeksCall.impliedVol, refIV, accuracy: 1e-6)
        XCTAssertGreaterThan(atmEmptyGreeksCall.delta, 0.0)
        XCTAssertLessThan(atmEmptyGreeksCall.delta, 1.0)
        XCTAssertGreaterThan(atmEmptyGreeksCall.gamma, 0.0)
        XCTAssertGreaterThan(atmEmptyGreeksCall.vega, 0.0)
        XCTAssertGreaterThan(atmEmptyGreeksCall.breakEven, 140.0)

        let zeroClosePut = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261221P00140000" }))
        XCTAssertEqual(zeroClosePut.last, 1.45, accuracy: 1e-6)
        XCTAssertEqual(zeroClosePut.midPrice, 1.45, accuracy: 1e-6)
        XCTAssertEqual(zeroClosePut.breakEven, 138.55, accuracy: 1e-4)
        XCTAssertLessThan(zeroClosePut.delta, 0.0)
        XCTAssertGreaterThan(zeroClosePut.delta, -1.0)
        XCTAssertGreaterThan(zeroClosePut.gamma, 0.0)
        XCTAssertGreaterThan(zeroClosePut.vega, 0.0)
    }

    func testParseProxyOptionChainZeroSpotAndEmptyZeroGreeksFallsBackToBaselineAndBS() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 21)
        let refSpot = EmbeddedOptionBaseline.referenceSpotPrice(for: "NVDA")
        let refIV = EmbeddedOptionBaseline.referenceImpliedVol(for: "NVDA")

        let proxyZeroSpotJSON = Data("""
        {
          "status": "OK",
          "symbol": "NVDA",
          "underlying_price": 0.0,
          "upstream": "api.massive.com",
          "contracts": [
            {
              "contract_ticker": "O:NVDA261226C00140000",
              "expiration_date": "2026-12-26",
              "contract_type": "call",
              "strike_price": 140.0,
              "bid": 0.0,
              "ask": 0.0,
              "last": 0.19,
              "midpoint": 0.19,
              "volume": 0,
              "open_interest": 9500,
              "implied_volatility": 0.0,
              "break_even_price": 140.19,
              "underlying_price": 0.0,
              "greeks": {}
            },
            {
              "contract_ticker": "O:NVDA270115P00140000",
              "expiration_date": "2027-01-15",
              "contract_type": "put",
              "strike_price": 140.0,
              "bid": 0.0,
              "ask": 0.0,
              "last": 0.0,
              "midpoint": 0.0,
              "volume": 0,
              "open_interest": 4100,
              "implied_volatility": 0.0,
              "break_even_price": 140.0,
              "underlying_price": 0.0,
              "greeks": {
                "delta": 0.0,
                "gamma": 0.0,
                "theta": 0.0,
                "vega": 0.0
              }
            }
          ]
        }
        """.utf8)

        let res = try MassiveAPIService.parseProxyOptionChainResponse(
            symbol: "NVDA",
            data: proxyZeroSpotJSON,
            upstreamHost: "sg-proxy",
            now: anchorNow
        )

        XCTAssertEqual(res.underlyingPrice, refSpot, accuracy: 0.01)
        XCTAssertGreaterThan(res.underlyingPrice, 0.0)
        XCTAssertEqual(res.contracts.count, 2)

        let callItem = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261226C00140000" }))
        XCTAssertEqual(callItem.underlyingPrice, refSpot, accuracy: 0.01)
        XCTAssertEqual(callItem.last, 0.19, accuracy: 1e-6)
        XCTAssertEqual(callItem.breakEven, 140.19, accuracy: 1e-4)
        XCTAssertEqual(callItem.impliedVol, refIV, accuracy: 1e-6)
        XCTAssertGreaterThan(callItem.delta, 0.0)
        XCTAssertLessThan(callItem.delta, 1.0)
        XCTAssertGreaterThan(callItem.gamma, 0.0)
        XCTAssertLessThan(callItem.theta, 0.0)
        XCTAssertGreaterThan(callItem.vega, 0.0)

        let putItem = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA270115P00140000" }))
        XCTAssertEqual(putItem.underlyingPrice, refSpot, accuracy: 0.01)
        XCTAssertGreaterThan(putItem.last, 0.0)
        XCTAssertEqual(putItem.impliedVol, refIV, accuracy: 1e-6)
        XCTAssertLessThan(putItem.delta, 0.0)
        XCTAssertGreaterThan(putItem.delta, -1.0)
        XCTAssertGreaterThan(putItem.gamma, 0.0)
        XCTAssertGreaterThan(putItem.vega, 0.0)
        XCTAssertLessThan(putItem.breakEven, 140.0)
    }

    func testParseMarketStatusResponseLiveOvernightExtendedHoursPayload() throws {
        let liveOvernightJSON = Data("""
        {
          "afterHours": false,
          "earlyHours": false,
          "overnight": true,
          "market": "extended-hours",
          "serverTime": "2026-12-21T01:19:57-05:00",
          "exchanges": { "nasdaq": "extended-hours", "nyse": "extended-hours" },
          "indicesGroups": { "s_and_p": "closed" }
        }
        """.utf8)

        let parsed = try MassiveAPIService.parseMarketStatusResponse(data: liveOvernightJSON)
        XCTAssertTrue(parsed.isLiveConnected)
        XCTAssertTrue(parsed.afterHours)
        XCTAssertFalse(parsed.earlyHours)
        XCTAssertEqual(parsed.serverTimeISO, "2026-12-21T01:19:57-05:00")
        XCTAssertTrue(parsed.market.lowercased().contains("extended-hours"))
        XCTAssertTrue(parsed.market.lowercased().contains("overnight"))

        let closedOvernight = try MassiveAPIService.parseMarketStatusResponse(
            data: Data("""
            { "market": "closed", "afterHours": false, "earlyHours": false, "overnight": true }
            """.utf8)
        )
        XCTAssertEqual(closedOvernight.market, "overnight")
        XCTAssertTrue(closedOvernight.afterHours)

        let bareOvernight = try MassiveAPIService.parseMarketStatusResponse(
            data: Data("""
            { "overnight": true }
            """.utf8)
        )
        XCTAssertEqual(bareOvernight.market, "overnight")
        XCTAssertTrue(bareOvernight.afterHours)
    }

    func testParseStockSnapshotSpotResponsePriorityFallbackChain() throws {
        // 1. lastTrade.p takes top priority
        let withLastTrade = Data("""
        { "status": "OK", "ticker": { "lastTrade": { "p": 143.55 }, "min": { "c": 142.99 }, "day": { "c": 142.10 }, "prevDay": { "c": 141.22 } } }
        """.utf8)
        XCTAssertEqual(try XCTUnwrap(MassiveAPIService.parseStockSnapshotSpotResponse(data: withLastTrade)), 143.55, accuracy: 1e-6)

        // 2. Live NVDA schema: lastTrade omitted, min.c = 142.99 beats day.c = 0 and prevDay.c = 141.22
        let liveMinFallback = Data("""
        { "status": "OK", "ticker": { "min": { "c": 142.99 }, "day": { "c": 0 }, "prevDay": { "c": 141.22 } } }
        """.utf8)
        XCTAssertEqual(try XCTUnwrap(MassiveAPIService.parseStockSnapshotSpotResponse(data: liveMinFallback)), 142.99, accuracy: 1e-6)

        // 3. day.c fallback when min.c == 0
        let dayFallback = Data("""
        { "status": "OK", "ticker": { "lastTrade": { "p": 0 }, "min": { "c": 0 }, "day": { "c": 142.10 }, "prevDay": { "c": 141.22 } } }
        """.utf8)
        XCTAssertEqual(try XCTUnwrap(MassiveAPIService.parseStockSnapshotSpotResponse(data: dayFallback)), 142.10, accuracy: 1e-6)

        // 4. prevDay.c fallback when min.c & day.c are absent/zero
        let prevDayFallback = Data("""
        { "status": "OK", "ticker": { "day": { "c": 0.0 }, "prevDay": { "c": 141.22 } } }
        """.utf8)
        XCTAssertEqual(try XCTUnwrap(MassiveAPIService.parseStockSnapshotSpotResponse(data: prevDayFallback)), 141.22, accuracy: 1e-6)

        // 5. All zero or malformed returns nil
        XCTAssertNil(MassiveAPIService.parseStockSnapshotSpotResponse(data: Data("""
        { "status": "OK", "ticker": { "day": { "c": 0.0 }, "prevDay": { "c": -1.0 } } }
        """.utf8)))
        XCTAssertNil(MassiveAPIService.parseStockSnapshotSpotResponse(data: Data("{invalid".utf8)))
    }

    func testDirectFetchOptionChainLiveStockSnapshotSpotFallbackAnd403Resilience() async throws {
        defer { MockMassiveURLStubStore.shared.clear() }

        let optionsOffHoursNVDA = Data("""
        {
          "status": "OK",
          "results": [
            {
              "details": {
                "ticker": "O:NVDA261226C00143000",
                "contract_type": "call",
                "expiration_date": "2026-12-26",
                "strike_price": 143.0
              },
              "day": { "previous_close": 0.19, "volume": 0 },
              "greeks": {},
              "open_interest": 7500,
              "underlying_asset": { "ticker": "NVDA" }
            }
          ]
        }
        """.utf8)
        let stockSnapshotNVDA = Data("""
        {
          "status": "OK",
          "ticker": {
            "ticker": "NVDA",
            "min": { "c": 142.99 },
            "day": { "c": 0.0 },
            "prevDay": { "c": 141.22 }
          }
        }
        """.utf8)

        MockMassiveURLStubStore.shared.reset(with: [
            "/v3/snapshot/options/NVDA": (status: 200, data: optionsOffHoursNVDA),
            "/v2/snapshot/locale/us/markets/stocks/tickers/NVDA": (status: 200, data: stockSnapshotNVDA)
        ])

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockMassiveURLProtocol.self]
        let mockSession = URLSession(configuration: config)
        let service = MassiveAPIService(
            session: mockSession,
            keychainService: Self.makeIsolatedKeychainService()
        )

        let nvdaChain = try await service.fetchOptionChain(
            symbol: "NVDA",
            limit: 50,
            mode: .massiveDirect,
            apiKeyOverride: "TEST_LIVE_PATCH_KEY"
        )
        XCTAssertEqual(nvdaChain.underlyingPrice, 142.99, accuracy: 1e-4)
        let nvdaContract = try XCTUnwrap(nvdaChain.contracts.first)
        XCTAssertEqual(nvdaContract.underlyingPrice, 142.99, accuracy: 1e-4)
        XCTAssertEqual(nvdaContract.last, 0.19, accuracy: 1e-6)
        XCTAssertGreaterThan(nvdaContract.delta, 0.0)
        XCTAssertGreaterThan(nvdaContract.gamma, 0.0)
        XCTAssertGreaterThan(nvdaContract.vega, 0.0)

        let recordedNVDA = MockMassiveURLStubStore.shared.recordedPaths()
        XCTAssertTrue(recordedNVDA.contains("/v3/snapshot/options/NVDA"))
        XCTAssertTrue(recordedNVDA.contains("/v2/snapshot/locale/us/markets/stocks/tickers/NVDA"))

        // Subcase B: Stock snapshot returns HTTP 403 -> must NOT fail fetchOptionChain, falls back to baseline spot!
        let optionsOffHoursTSLA = Data("""
        {
          "status": "OK",
          "results": [
            {
              "details": {
                "ticker": "O:TSLA261226C00390000",
                "contract_type": "call",
                "expiration_date": "2026-12-26",
                "strike_price": 390.0
              },
              "day": { "previous_close": 4.25, "volume": 0 },
              "greeks": {},
              "open_interest": 3200,
              "underlying_asset": { "ticker": "TSLA" }
            }
          ]
        }
        """.utf8)
        MockMassiveURLStubStore.shared.reset(with: [
            "/v3/snapshot/options/TSLA": (status: 200, data: optionsOffHoursTSLA),
            "/v2/snapshot/locale/us/markets/stocks/tickers/TSLA": (status: 403, data: Data("{\"status\":\"NOT_AUTHORIZED\"}".utf8))
        ])

        let tslaChain = try await service.fetchOptionChain(
            symbol: "TSLA",
            limit: 50,
            mode: .massiveDirect,
            apiKeyOverride: "TEST_LIVE_PATCH_KEY"
        )
        let refTSLA = EmbeddedOptionBaseline.referenceSpotPrice(for: "TSLA")
        XCTAssertEqual(tslaChain.underlyingPrice, refTSLA, accuracy: 0.01)
        let tslaContract = try XCTUnwrap(tslaChain.contracts.first)
        XCTAssertEqual(tslaContract.underlyingPrice, refTSLA, accuracy: 0.01)
        XCTAssertEqual(tslaContract.last, 4.25, accuracy: 1e-6)
        XCTAssertGreaterThan(tslaContract.delta, 0.0)
    }

    func testParseMassiveOptionChainRespectsSpotOverrideAndZeroNegativeSpotGuards() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 21)
        let zeroNegSpotJSON = Data("""
        {
          "results": [
            {
              "details": {
                "ticker": "O:NVDA261226C00143000",
                "contract_type": "call",
                "expiration_date": "2026-12-26",
                "strike_price": 143.0
              },
              "day": { "previous_close": 2.40, "volume": 100 },
              "underlying_asset": { "price": 0.0 }
            },
            {
              "details": {
                "ticker": "O:NVDA261226P00140000",
                "contract_type": "put",
                "expiration_date": "2026-12-26",
                "strike_price": 140.0
              },
              "day": { "previous_close": 1.85, "volume": 80 },
              "underlying_asset": { "price": -12.5 }
            }
          ]
        }
        """.utf8)

        let withLiveOverride = try MassiveAPIService.parseMassiveOptionChainResponse(
            symbol: "NVDA",
            data: zeroNegSpotJSON,
            spotOverride: 142.99,
            now: anchorNow
        )
        XCTAssertEqual(withLiveOverride.underlyingPrice, 142.99, accuracy: 1e-4)
        XCTAssertTrue(withLiveOverride.contracts.allSatisfy { abs($0.underlyingPrice - 142.99) < 1e-4 })

        let withZeroOverride = try MassiveAPIService.parseMassiveOptionChainResponse(
            symbol: "NVDA",
            data: zeroNegSpotJSON,
            spotOverride: 0.0,
            now: anchorNow
        )
        let refNVDA = EmbeddedOptionBaseline.referenceSpotPrice(for: "NVDA")
        XCTAssertEqual(withZeroOverride.underlyingPrice, refNVDA, accuracy: 0.01)
        XCTAssertTrue(withZeroOverride.contracts.allSatisfy { abs($0.underlyingPrice - refNVDA) < 0.01 })
    }

    func testParseProxyOptionChainPreservesLiveSpotAndSelectiveBlackScholesFallback() throws {
        let anchorNow = try makeUTCDate(year: 2026, month: 12, day: 21)
        let mixedProxyJSON = Data("""
        {
          "status": "OK",
          "symbol": "NVDA",
          "underlying_price": 142.99,
          "upstream": "api.massive.com",
          "contracts": [
            {
              "contract_ticker": "O:NVDA261221C00150000",
              "expiration_date": "2026-12-21",
              "contract_type": "call",
              "strike_price": 150.0,
              "bid": 0.0,
              "ask": 0.0,
              "last": 0.19,
              "midpoint": 0.19,
              "volume": 0,
              "open_interest": 13326,
              "implied_volatility": 0.772255,
              "break_even_price": 150.19,
              "underlying_price": 142.99,
              "greeks": {
                "delta": 0.083746,
                "gamma": 0.030492,
                "theta": -0.508935,
                "vega": 0.011931
              }
            },
            {
              "contract_ticker": "O:NVDA261226C00143000",
              "expiration_date": "2026-12-26",
              "contract_type": "call",
              "strike_price": 143.0,
              "bid": 0.0,
              "ask": 0.0,
              "last": 2.95,
              "midpoint": 2.95,
              "volume": 0,
              "open_interest": 6400,
              "implied_volatility": 0.0,
              "break_even_price": 145.95,
              "underlying_price": 142.99,
              "greeks": {
                "delta": 0.0,
                "gamma": 0.0,
                "theta": 0.0,
                "vega": 0.0
              }
            }
          ]
        }
        """.utf8)

        let res = try MassiveAPIService.parseProxyOptionChainResponse(
            symbol: "NVDA",
            data: mixedProxyJSON,
            now: anchorNow
        )

        XCTAssertEqual(res.underlyingPrice, 142.99, accuracy: 1e-4)
        let liveContract = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261221C00150000" }))
        XCTAssertEqual(liveContract.delta, 0.083746, accuracy: 1e-6)
        XCTAssertEqual(liveContract.gamma, 0.030492, accuracy: 1e-6)
        XCTAssertEqual(liveContract.theta, -0.508935, accuracy: 1e-6)
        XCTAssertEqual(liveContract.vega, 0.011931, accuracy: 1e-6)
        XCTAssertEqual(liveContract.last, 0.19, accuracy: 1e-6)
        XCTAssertEqual(liveContract.breakEven, 150.19, accuracy: 1e-4)

        let synthesizedContract = try XCTUnwrap(res.contracts.first(where: { $0.contractTicker == "O:NVDA261226C00143000" }))
        XCTAssertEqual(synthesizedContract.underlyingPrice, 142.99, accuracy: 1e-4)
        XCTAssertEqual(synthesizedContract.last, 2.95, accuracy: 1e-6)
        XCTAssertEqual(synthesizedContract.breakEven, 145.95, accuracy: 1e-4)
        XCTAssertGreaterThan(synthesizedContract.delta, 0.40)
        XCTAssertLessThan(synthesizedContract.delta, 0.65)
        XCTAssertGreaterThan(synthesizedContract.gamma, 0.0)
        XCTAssertGreaterThan(synthesizedContract.vega, 0.0)
        XCTAssertGreaterThan(synthesizedContract.impliedVol, 0.10)
    }
}

// MARK: - Thread-Safe Ephemeral URLProtocol Stub (Swift 5.10 Strict Concurrency Clean)

private final class MockMassiveURLStubStore: @unchecked Sendable {
    static let shared = MockMassiveURLStubStore()
    private let lock = NSLock()
    private var responses: [String: (status: Int, data: Data)] = [:]
    private var requestedPaths: [String] = []

    func reset(with map: [String: (status: Int, data: Data)]) {
        lock.lock()
        responses = map
        requestedPaths = []
        lock.unlock()
    }

    func clear() {
        lock.lock()
        responses.removeAll()
        requestedPaths.removeAll()
        lock.unlock()
    }

    func lookup(path: String) -> (status: Int, data: Data)? {
        lock.lock()
        requestedPaths.append(path)
        let entry = responses[path]
        lock.unlock()
        return entry
    }

    func recordedPaths() -> [String] {
        lock.lock()
        let snapshot = requestedPaths
        lock.unlock()
        return snapshot
    }
}

private final class MockMassiveURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        let stub = MockMassiveURLStubStore.shared.lookup(path: url.path)
            ?? (status: 404, data: Data("{\"error\":\"not_found\"}".utf8))
        if let http = HTTPURLResponse(
            url: url,
            statusCode: stub.status,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        ) {
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
        }
        client?.urlProtocol(self, didLoad: stub.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
