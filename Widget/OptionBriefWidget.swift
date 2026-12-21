import Foundation
import SwiftUI
import WidgetKit

// MARK: - WidgetKit Bundle Entry Point

@main
struct OptionBriefWidgetBundle: WidgetBundle {
    var body: some Widget {
        OptionBriefPulseWidget()
        OptionBriefFlowWidget()
        OptionBriefLockWidget()
    }
}

// MARK: - Home Screen Pulse Widget (.systemSmall, .systemMedium, .systemLarge)

struct OptionBriefPulseWidget: Widget {
    let kind: String = "com.kzg.optionbrief.widget.pulse"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OptionBriefTimelineProvider()) { entry in
            OptionBriefPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("OptionBrief Pulse")
        .description("KZG Option House daily volume, premium notional, C/P ratio, breadth, risk radar, intraday 13-slot rhythm, and top active symbols.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

// MARK: - Home Screen Options Flow Widget (.systemSmall, .systemMedium)

struct OptionBriefFlowWidget: Widget {
    let kind: String = "com.kzg.optionbrief.widget.flow"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OptionBriefTimelineProvider()) { entry in
            OptionBriefFlowWidgetView(entry: entry)
        }
        .configurationDisplayName("OptionBrief Flow")
        .description("Today's Top 3 institutional US options flow prints with bull/bear rail, strategy tag, expiry pill, and champagne-gold notional.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - Lock Screen Accessory Widget (.accessoryCircular, .accessoryRectangular, .accessoryInline)

struct OptionBriefLockWidget: Widget {
    let kind: String = "com.kzg.optionbrief.widget.lock"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OptionBriefTimelineProvider()) { entry in
            OptionBriefLockWidgetView(entry: entry)
        }
        .configurationDisplayName("OptionBrief Lock")
        .description("Glanceable Lock Screen C/P ratio gauge, total option volume, premium notional, and top call tilt.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Lightweight Sendable Timeline Models (<12MB Footprint)

struct OptionBriefWidgetEntry: TimelineEntry, Sendable {
    let date: Date
    let payload: OptionBriefWidgetPayload
}

struct WidgetIntradayBar: Hashable, Sendable, Identifiable {
    var id: String { slot }
    let slot: String
    let volumeTenK: Double
    let avg20DVolumeTenK: Double
    let deltaVs20DPct: Double
    let isHot: Bool
    let isCool: Bool
}

struct WidgetSymbolSummary: Hashable, Sendable, Identifiable {
    var id: String { symbol }
    let rank: Int
    let symbol: String
    let volumeTenK: Double
    let premiumMillions: Double
    let cpRatio: Double
    let topContract: String
    let topContractSide: OptionContractSide
}

struct WidgetFlowPreview: Hashable, Sendable, Identifiable {
    let id: String
    let symbol: String
    let time: String
    let strategyText: String
    let strategyTagLabel: String
    let premiumMillions: Double
    let isBullish: Bool
    let expiryLabel: String

    var formattedPremium: String {
        OptionAnalyticsEngine.safeFormatPremium(millions: premiumMillions)
    }

    var directionBadge: String {
        isBullish ? "BULL" : "BEAR"
    }
}

struct OptionBriefWidgetPayload: Hashable, Sendable {
    let dateISO: String
    let isLiveSource: Bool
    let totalVolumeTenK: Double
    let volumeVsPrevPct: Double
    let volumeVs20DPct: Double
    let totalPremiumBillions: Double
    let overallCPRatio: Double
    let dominantLane: OptionAssetLane
    let dominantLaneSharePct: Double
    let indexSharePct: Double
    let etfSharePct: Double
    let stockSharePct: Double
    let topCallTiltSymbol: String
    let topCallTiltCP: Double
    let premiumAnchorSymbol: String
    let premiumAnchorMillions: Double
    let warmingCount: Int
    let coolingCount: Int
    let breadthPct: Double
    let riskRadarScore: Int
    let intradayBuckets: [WidgetIntradayBar]
    let topSymbols: [WidgetSymbolSummary]
    let topFlows: [WidgetFlowPreview]

    // MARK: - Formatted Display Strings (Always Finite & Monospaced-Ready)

    var shortDateLabel: String {
        let trimmed = dateISO.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count >= 10 {
            return String(trimmed.suffix(5))
        }
        return trimmed.isEmpty ? "12-18" : trimmed
    }

    var formattedTotalVolume: String {
        OptionAnalyticsEngine.safeFormatVolumeTenK(totalVolumeTenK, isChinese: true)
    }

    var compactCircularVolumeLabel: String {
        let roundedTenK = max(0, OptionAnalyticsEngine.safeInt(totalVolumeTenK))
        return "\(WidgetFormatting.integerWithCommas(roundedTenK))万"
    }

    var formattedTotalPremium: String {
        OptionAnalyticsEngine.safeFormatPremium(billions: totalPremiumBillions)
    }

    var formattedOverallCP: String {
        OptionAnalyticsEngine.safeFormatCP(overallCPRatio)
    }

    var formattedVolVsPrev: String {
        OptionAnalyticsEngine.safeFormatPct(volumeVsPrevPct, decimals: 1, showPlus: true)
    }

    var formattedTopCallTilt: String {
        "\(topCallTiltSymbol) \(OptionAnalyticsEngine.safeFormatCP(topCallTiltCP))"
    }

    var formattedPremiumAnchor: String {
        "\(premiumAnchorSymbol) \(OptionAnalyticsEngine.safeFormatPremium(millions: premiumAnchorMillions))"
    }

    var formattedBreadthCompact: String {
        let warm = max(0, warmingCount)
        let cool = max(0, coolingCount)
        let pct = min(100, max(0, OptionAnalyticsEngine.safeInt(breadthPct)))
        return "\(warm)W / \(cool)C · \(pct)%"
    }

    var formattedRiskRadar: String {
        let clampedScore = min(100, max(0, riskRadarScore))
        return "Risk \(clampedScore)"
    }

    var normalizedBreadthFraction: Double {
        let safe = OptionAnalyticsEngine.clamped(breadthPct, min: 0.0, max: 100.0, fallback: 50.0)
        return safe / 100.0
    }

    var dominantLaneCompactTitle: String {
        let pct = OptionAnalyticsEngine.safeInt(dominantLaneSharePct)
        switch dominantLane {
        case .singleStock:
            return "Single Stock \(pct)%"
        case .index:
            return "Index \(pct)%"
        case .etf:
            return "ETF \(pct)%"
        }
    }

    var dominantLaneShortPill: String {
        let pct = OptionAnalyticsEngine.safeInt(dominantLaneSharePct)
        switch dominantLane {
        case .singleStock:
            return "Stock \(pct)%"
        case .index:
            return "Index \(pct)%"
        case .etf:
            return "ETF \(pct)%"
        }
    }

    var peakVolumeBucketIndex: Int {
        guard intradayBuckets.isEmpty == false else { return 0 }
        var bestIdx = 0
        var bestVal = -Double.greatestFiniteMagnitude
        for (idx, bar) in intradayBuckets.enumerated() where bar.volumeTenK.isFinite {
            if bar.volumeTenK > bestVal {
                bestVal = bar.volumeTenK
                bestIdx = idx
            }
        }
        return bestIdx
    }

    var peakShockBucketIndex: Int {
        guard intradayBuckets.isEmpty == false else { return 0 }
        var bestIdx = 0
        var bestDelta = -Double.greatestFiniteMagnitude
        for (idx, bar) in intradayBuckets.enumerated() where bar.deltaVs20DPct.isFinite {
            if bar.deltaVs20DPct > bestDelta {
                bestDelta = bar.deltaVs20DPct
                bestIdx = idx
            }
        }
        return bestIdx
    }

    var peakVolumeSlotLabel: String {
        guard intradayBuckets.isEmpty == false else { return "09:30" }
        let idx = min(max(peakVolumeBucketIndex, 0), intradayBuckets.count - 1)
        return intradayBuckets[idx].slot
    }

    var peakShockSummaryLabel: String {
        guard intradayBuckets.isEmpty == false else { return "12:30 +63%" }
        let idx = min(max(peakShockBucketIndex, 0), intradayBuckets.count - 1)
        let bar = intradayBuckets[idx]
        let deltaText = OptionAnalyticsEngine.safeFormatPct(bar.deltaVs20DPct, decimals: 0, showPlus: true)
        return "\(bar.slot) \(deltaText)"
    }

    // MARK: - Projection From Full Snapshot (Discards 576-Session Archive Immediately)

    static func from(snapshot: OptionUniverseSnapshot) -> OptionBriefWidgetPayload {
        let top5Rows = snapshot.allRankedRows
            .sorted { lhs, rhs in
                let lv = OptionAnalyticsEngine.finite(lhs.volumeTenK)
                let rv = OptionAnalyticsEngine.finite(rhs.volumeTenK)
                if lv != rv { return lv > rv }
                return lhs.symbol < rhs.symbol
            }
            .prefix(5)
            .enumerated()
            .map { idx, row in
                WidgetSymbolSummary(
                    rank: idx + 1,
                    symbol: row.symbol,
                    volumeTenK: max(0.0, OptionAnalyticsEngine.finite(row.volumeTenK)),
                    premiumMillions: max(0.0, OptionAnalyticsEngine.finite(row.premiumMillions)),
                    cpRatio: OptionAnalyticsEngine.clamped(row.cpRatio, min: 0.01, max: 99.9, fallback: 1.0),
                    topContract: row.topContract,
                    topContractSide: row.topContractSide
                )
            }

        let compactBuckets = Array(snapshot.intradayBuckets.prefix(13)).map { bucket in
            WidgetIntradayBar(
                slot: bucket.slot,
                volumeTenK: max(0.0, OptionAnalyticsEngine.finite(bucket.volumeTenK)),
                avg20DVolumeTenK: max(0.0, OptionAnalyticsEngine.finite(bucket.avg20DVolumeTenK)),
                deltaVs20DPct: OptionAnalyticsEngine.clamped(bucket.deltaVs20DPct, min: -99.9, max: 5000.0),
                isHot: bucket.isHot,
                isCool: bucket.isCool
            )
        }

        let rotation = OptionAnalyticsEngine.rotationAnalytics(rows: snapshot.allRankedRows)
        let radar = OptionAnalyticsEngine.intradayRiskRadar(
            buckets: snapshot.intradayBuckets,
            top15: snapshot.intradayHeatmapTop15
        )

        let sortedFlows = snapshot.flowEntries.sorted { lhs, rhs in
            let lp = max(0.0, OptionAnalyticsEngine.finite(lhs.premiumMillions))
            let rp = max(0.0, OptionAnalyticsEngine.finite(rhs.premiumMillions))
            if abs(lp - rp) > 1e-6 { return lp > rp }
            if lhs.time != rhs.time { return lhs.time < rhs.time }
            return lhs.symbol < rhs.symbol
        }

        var seenFlowSymbols = Set<String>()
        var top3Flows: [WidgetFlowPreview] = []
        top3Flows.reserveCapacity(3)
        for flow in sortedFlows {
            let cleanSym = flow.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard cleanSym.isEmpty == false, seenFlowSymbols.insert(cleanSym).inserted else { continue }
            let cleanStrategy = flow.strategyText.trimmingCharacters(in: .whitespacesAndNewlines)
            top3Flows.append(
                WidgetFlowPreview(
                    id: flow.id.isEmpty ? "\(cleanSym)-\(flow.time)-\(top3Flows.count)" : flow.id,
                    symbol: cleanSym,
                    time: flow.time.isEmpty ? "09:30" : flow.time,
                    strategyText: cleanStrategy.isEmpty ? flow.strategyTag.titleEN : cleanStrategy,
                    strategyTagLabel: flow.strategyTag.titleEN,
                    premiumMillions: max(0.0, OptionAnalyticsEngine.finite(flow.premiumMillions)),
                    isBullish: flow.isBullish,
                    expiryLabel: flow.expiryBucket.titleEN
                )
            )
            if top3Flows.count >= 3 { break }
        }

        let dominant = snapshot.dominantLane
        let callTiltRow = snapshot.cpExtremeRow
        let premAnchorRow = snapshot.premiumAnchorRow

        return OptionBriefWidgetPayload(
            dateISO: snapshot.dateISO,
            isLiveSource: snapshot.dataSource.isLive,
            totalVolumeTenK: max(0.1, OptionAnalyticsEngine.finite(snapshot.totalVolumeTenK, fallback: 8_575.8)),
            volumeVsPrevPct: OptionAnalyticsEngine.finite(snapshot.volumeVsPrevPct, fallback: 0.0),
            volumeVs20DPct: OptionAnalyticsEngine.finite(snapshot.volumeVs20DPct, fallback: 0.0),
            totalPremiumBillions: max(0.01, OptionAnalyticsEngine.finite(snapshot.totalPremiumBillions, fallback: 57.2)),
            overallCPRatio: OptionAnalyticsEngine.clamped(snapshot.overallCPRatio, min: 0.05, max: 50.0, fallback: 1.55),
            dominantLane: dominant.lane,
            dominantLaneSharePct: OptionAnalyticsEngine.clamped(dominant.sharePct, min: 0.0, max: 100.0, fallback: 51.1),
            indexSharePct: OptionAnalyticsEngine.clamped(snapshot.indexLane.sharePct, min: 0.0, max: 100.0, fallback: 41.0),
            etfSharePct: OptionAnalyticsEngine.clamped(snapshot.etfLane.sharePct, min: 0.0, max: 100.0, fallback: 7.8),
            stockSharePct: OptionAnalyticsEngine.clamped(snapshot.stockLane.sharePct, min: 0.0, max: 100.0, fallback: 51.1),
            topCallTiltSymbol: callTiltRow?.symbol ?? "RIOT",
            topCallTiltCP: OptionAnalyticsEngine.clamped(callTiltRow?.cpRatio ?? 17.14, min: 0.01, max: 99.9, fallback: 17.14),
            premiumAnchorSymbol: premAnchorRow?.symbol ?? "QQQ",
            premiumAnchorMillions: max(0.0, OptionAnalyticsEngine.finite(premAnchorRow?.premiumMillions ?? 3_700.0, fallback: 3_700.0)),
            warmingCount: max(0, rotation.warmCount),
            coolingCount: max(0, rotation.coolCount),
            breadthPct: OptionAnalyticsEngine.clamped(rotation.breadthPct, min: 0.0, max: 100.0, fallback: 84.2),
            riskRadarScore: min(100, max(0, radar.riskScore)),
            intradayBuckets: compactBuckets,
            topSymbols: top5Rows,
            topFlows: top3Flows
        )
    }

    // MARK: - Instant Zero-Allocation Placeholder Matching 2026-12-18 Canonical Baseline

    static let placeholder = OptionBriefWidgetPayload(
        dateISO: EmbeddedOptionBaseline.latestDateISO,
        isLiveSource: false,
        totalVolumeTenK: 8_575.8,
        volumeVsPrevPct: 17.2,
        volumeVs20DPct: 30.9,
        totalPremiumBillions: 57.2,
        overallCPRatio: 1.55,
        dominantLane: .singleStock,
        dominantLaneSharePct: 51.1,
        indexSharePct: 41.0,
        etfSharePct: 7.8,
        stockSharePct: 51.1,
        topCallTiltSymbol: "RIOT",
        topCallTiltCP: 17.14,
        premiumAnchorSymbol: "QQQ",
        premiumAnchorMillions: 3_700.0,
        warmingCount: 32,
        coolingCount: 6,
        breadthPct: 84.2,
        riskRadarScore: 66,
        intradayBuckets: [
            WidgetIntradayBar(slot: "09:30", volumeTenK: 1_049.1, avg20DVolumeTenK: 896.7, deltaVs20DPct: 17.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "10:00", volumeTenK: 846.2, avg20DVolumeTenK: 699.3, deltaVs20DPct: 21.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "10:30", volumeTenK: 770.8, avg20DVolumeTenK: 621.6, deltaVs20DPct: 24.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "11:00", volumeTenK: 704.1, avg20DVolumeTenK: 506.5, deltaVs20DPct: 39.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "11:30", volumeTenK: 658.8, avg20DVolumeTenK: 477.4, deltaVs20DPct: 38.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "12:00", volumeTenK: 580.0, avg20DVolumeTenK: 432.8, deltaVs20DPct: 34.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "12:30", volumeTenK: 657.2, avg20DVolumeTenK: 404.4, deltaVs20DPct: 62.5, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "13:00", volumeTenK: 447.4, avg20DVolumeTenK: 366.7, deltaVs20DPct: 22.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "13:30", volumeTenK: 391.7, avg20DVolumeTenK: 343.6, deltaVs20DPct: 14.0, isHot: false, isCool: false),
            WidgetIntradayBar(slot: "14:00", volumeTenK: 438.4, avg20DVolumeTenK: 362.3, deltaVs20DPct: 21.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "14:30", volumeTenK: 493.2, avg20DVolumeTenK: 385.3, deltaVs20DPct: 28.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "15:00", volumeTenK: 619.3, avg20DVolumeTenK: 433.1, deltaVs20DPct: 43.0, isHot: true, isCool: false),
            WidgetIntradayBar(slot: "15:30", volumeTenK: 790.4, avg20DVolumeTenK: 530.5, deltaVs20DPct: 49.0, isHot: true, isCool: false)
        ],
        topSymbols: [
            WidgetSymbolSummary(rank: 1, symbol: "SPY", volumeTenK: 1_630.5, premiumMillions: 3_000.0, cpRatio: 1.34, topContract: "1218.C.727", topContractSide: .call),
            WidgetSymbolSummary(rank: 2, symbol: "QQQ", volumeTenK: 972.6, premiumMillions: 3_700.0, cpRatio: 1.08, topContract: "1218.C.532", topContractSide: .call),
            WidgetSymbolSummary(rank: 3, symbol: "NVDA", volumeTenK: 670.4, premiumMillions: 2_100.0, cpRatio: 2.34, topContract: "1218.C.140", topContractSide: .call),
            WidgetSymbolSummary(rank: 4, symbol: "MU", volumeTenK: 246.7, premiumMillions: 3_000.0, cpRatio: 1.84, topContract: "1218.C.800", topContractSide: .call),
            WidgetSymbolSummary(rank: 5, symbol: "TSLA", volumeTenK: 238.2, premiumMillions: 1_950.0, cpRatio: 1.50, topContract: "1218.C.390", topContractSide: .call)
        ],
        topFlows: [
            WidgetFlowPreview(
                id: "flow-06",
                symbol: "QQQ",
                time: "09:48",
                strategyText: "Sell 1218.C.532 Collar",
                strategyTagLabel: "Bear Put",
                premiumMillions: 3_700.0,
                isBullish: false,
                expiryLabel: "1W"
            ),
            WidgetFlowPreview(
                id: "flow-01",
                symbol: "SPY",
                time: "09:30",
                strategyText: "Buy 1218.C.727 Hedge",
                strategyTagLabel: "Long Put",
                premiumMillions: 3_000.0,
                isBullish: false,
                expiryLabel: "0DTE"
            ),
            WidgetFlowPreview(
                id: "flow-10",
                symbol: "MU",
                time: "10:29",
                strategyText: "Sell 1218.P.780 Cash Put",
                strategyTagLabel: "Cash Put",
                premiumMillions: 3_000.0,
                isBullish: true,
                expiryLabel: "0DTE"
            )
        ]
    )
}

// MARK: - Lightweight Local-Cache Timeline Provider (Zero Network, 15-Minute Cadence)

struct OptionBriefTimelineProvider: TimelineProvider, Sendable {
    typealias Entry = OptionBriefWidgetEntry

    func placeholder(in context: Context) -> OptionBriefWidgetEntry {
        OptionBriefWidgetEntry(date: Date(), payload: .placeholder)
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping (OptionBriefWidgetEntry) -> Void
    ) {
        let now = Date()
        let snapshot = OptionSnapshotCache.loadLatestWidgetSnapshot()
        let payload = OptionBriefWidgetPayload.from(snapshot: snapshot)
        completion(OptionBriefWidgetEntry(date: now, payload: payload))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<OptionBriefWidgetEntry>) -> Void
    ) {
        let now = Date()
        let snapshot = OptionSnapshotCache.loadLatestWidgetSnapshot()
        let payload = OptionBriefWidgetPayload.from(snapshot: snapshot)
        let entry = OptionBriefWidgetEntry(date: now, payload: payload)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: now)
            ?? now.addingTimeInterval(15.0 * 60.0)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

// MARK: - Self-Contained KZG Option House Widget Palette (Matches DESIGN.md)

private enum WidgetDeepLinks {
    static let overviewURL: URL? = URL(string: "optionbrief://lens/overview")
    static let intradayURL: URL? = URL(string: "optionbrief://lens/intraday")
    static let flowURL: URL? = URL(string: "optionbrief://lens/flow")
    static let rotationURL: URL? = URL(string: "optionbrief://lens/rotation")

    static func symbolURL(for symbol: String) -> URL? {
        let clean = symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard clean.isEmpty == false else { return overviewURL }
        return URL(string: "optionbrief://symbol/\(clean)")
    }
}

private enum WidgetFormatting {
    static func integerWithCommas(_ value: Int) -> String {
        let negative = value < 0
        let digits = String(abs(value))
        var grouped = ""
        grouped.reserveCapacity(digits.count + digits.count / 3)
        for (idx, ch) in digits.reversed().enumerated() {
            if idx > 0 && idx % 3 == 0 {
                grouped.append(",")
            }
            grouped.append(ch)
        }
        return (negative ? "-" : "") + String(grouped.reversed())
    }
}

private extension Color {
    init(widgetHex hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

private struct WidgetPalette: Sendable {
    let isDark: Bool
    let canvas: Color
    let card: Color
    let surfaceElevated: Color
    let surfaceSubtle: Color
    let masthead: Color
    let mastheadInk: Color
    let mastheadMuted: Color
    let inkPrimary: Color
    let inkSecondary: Color
    let inkMuted: Color
    let antiqueGold: Color
    let goldText: Color
    let terracotta: Color
    let terracottaTint: Color
    let cobalt: Color
    let cobaltTint: Color
    let emerald: Color
    let emeraldTint: Color
    let hairline: Color
    let hairlineStrong: Color

    static let ivoryLight = WidgetPalette(
        isDark: false,
        canvas: Color(widgetHex: 0xF6F3EC),
        card: Color(widgetHex: 0xFFFFFF),
        surfaceElevated: Color(widgetHex: 0xEFECE3),
        surfaceSubtle: Color(widgetHex: 0xE7E2D6),
        masthead: Color(widgetHex: 0x131820),
        mastheadInk: Color(widgetHex: 0xF4F0E8),
        mastheadMuted: Color(widgetHex: 0x9CA4B2),
        inkPrimary: Color(widgetHex: 0x131820),
        inkSecondary: Color(widgetHex: 0x4E5563),
        inkMuted: Color(widgetHex: 0x636A78),
        antiqueGold: Color(widgetHex: 0xD8A84E),
        goldText: Color(widgetHex: 0x8A631D),
        terracotta: Color(widgetHex: 0xB84526),
        terracottaTint: Color(widgetHex: 0xFCF5F2),
        cobalt: Color(widgetHex: 0x3B638C),
        cobaltTint: Color(widgetHex: 0xF3F6FA),
        emerald: Color(widgetHex: 0x267553),
        emeraldTint: Color(widgetHex: 0xEFF8F3),
        hairline: Color(widgetHex: 0x131820, alpha: 0.10),
        hairlineStrong: Color(widgetHex: 0x131820, alpha: 0.18)
    )

    static let obsidianDark = WidgetPalette(
        isDark: true,
        canvas: Color(widgetHex: 0x0C0F15),
        card: Color(widgetHex: 0x131822),
        surfaceElevated: Color(widgetHex: 0x1B2230),
        surfaceSubtle: Color(widgetHex: 0x232C3D),
        masthead: Color(widgetHex: 0x0E121A),
        mastheadInk: Color(widgetHex: 0xF4F0E8),
        mastheadMuted: Color(widgetHex: 0x949DAE),
        inkPrimary: Color(widgetHex: 0xF4F0E8),
        inkSecondary: Color(widgetHex: 0x9CA4B2),
        inkMuted: Color(widgetHex: 0x858E9E),
        antiqueGold: Color(widgetHex: 0xD8A84E),
        goldText: Color(widgetHex: 0xD8A84E),
        terracotta: Color(widgetHex: 0xE3724E),
        terracottaTint: Color(widgetHex: 0x261816),
        cobalt: Color(widgetHex: 0x679BD0),
        cobaltTint: Color(widgetHex: 0x141E2B),
        emerald: Color(widgetHex: 0x3FB07E),
        emeraldTint: Color(widgetHex: 0x12261E),
        hairline: Color(widgetHex: 0xF4F0E8, alpha: 0.09),
        hairlineStrong: Color(widgetHex: 0xF4F0E8, alpha: 0.16)
    )

    static func resolved(for scheme: ColorScheme) -> WidgetPalette {
        scheme == .dark ? .obsidianDark : .ivoryLight
    }

    func cpForeground(for ratio: Double) -> Color {
        if ratio >= 1.50 { return terracotta }
        if ratio <= 0.95 { return cobalt }
        return goldText
    }

    func cpFill(for ratio: Double) -> Color {
        if ratio >= 1.50 { return terracottaTint }
        if ratio <= 0.95 { return cobaltTint }
        return surfaceElevated
    }

    func cpStroke(for ratio: Double) -> Color {
        if ratio >= 1.50 { return terracotta.opacity(0.32) }
        if ratio <= 0.95 { return cobalt.opacity(0.32) }
        return hairlineStrong
    }

    func riskForeground(for score: Int) -> Color {
        if score >= 65 { return terracotta }
        if score >= 40 { return goldText }
        return emerald
    }

    func riskFill(for score: Int) -> Color {
        if score >= 65 { return terracottaTint }
        if score >= 40 { return surfaceElevated }
        return emeraldTint
    }

    func riskStroke(for score: Int) -> Color {
        if score >= 65 { return terracotta.opacity(0.34) }
        if score >= 40 { return antiqueGold.opacity(0.45) }
        return emerald.opacity(0.34)
    }

    func flowAccent(isBullish: Bool) -> Color {
        isBullish ? terracotta : cobalt
    }

    func flowFill(isBullish: Bool) -> Color {
        isBullish ? terracottaTint : cobaltTint
    }

    func laneAccent(for lane: OptionAssetLane) -> Color {
        switch lane {
        case .singleStock: return terracotta
        case .index: return cobalt
        case .etf: return antiqueGold
        }
    }
}

// MARK: - Home Screen Pulse Root View

struct OptionBriefPulseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    let entry: OptionBriefWidgetEntry

    private var palette: WidgetPalette {
        WidgetPalette.resolved(for: colorScheme)
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                WidgetSmallPulseView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            case .systemMedium:
                WidgetMediumPulseView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            case .systemLarge:
                WidgetLargePulseView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            default:
                WidgetMediumPulseView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            }
        }
        .containerBackground(for: .widget) {
            palette.canvas
        }
        .widgetURL(WidgetDeepLinks.overviewURL)
        .accessibilityElement(children: family == .systemLarge ? .contain : .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        let p = entry.payload
        return "KZG OptionBrief \(p.dateISO). Total volume \(p.formattedTotalVolume), premium \(p.formattedTotalPremium), call put ratio \(p.formattedOverallCP), breadth \(p.formattedBreadthCompact), intraday \(p.formattedRiskRadar), dominant lane \(p.dominantLaneCompactTitle)."
    }
}

// MARK: - .systemSmall Layout

private struct WidgetSmallPulseView: View {
    let payload: OptionBriefWidgetPayload
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.antiqueGold)
                .frame(width: 3)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 6) {
                // Masthead row: KZG seal + ISO date
                HStack(alignment: .center, spacing: 6) {
                    WidgetKZGMark(
                        size: 21,
                        onDarkMasthead: palette.isDark,
                        palette: palette
                    )

                    Spacer(minLength: 4)

                    Text(payload.dateISO)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Rectangle()
                    .fill(palette.hairline)
                    .frame(height: 1)

                // Hero total option volume
                VStack(alignment: .leading, spacing: 1.5) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("OPTION VOL")
                            .font(.system(size: 8.5, weight: .semibold, design: .default))
                            .tracking(0.6)
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        Text(payload.formattedVolVsPrev)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(payload.volumeVsPrevPct >= 0.0 ? palette.emerald : palette.cobalt)
                            .lineLimit(1)
                    }

                    Text(payload.formattedTotalVolume)
                        .font(.system(size: 21, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                        .widgetAccentable()
                }

                // Premium + Call/Put split strip
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("PREMIUM")
                            .font(.system(size: 8, weight: .semibold, design: .default))
                            .tracking(0.5)
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)

                        Text(payload.formattedTotalPremium)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.goldText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(width: 1, height: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("C/P RATIO")
                            .font(.system(size: 8, weight: .semibold, design: .default))
                            .tracking(0.5)
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)

                        Text("CP \(payload.formattedOverallCP)")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.cpForeground(for: payload.overallCPRatio))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: 1)

                // Dominant Lane editorial badge
                WidgetDominantLaneBadge(
                    title: payload.dominantLaneCompactTitle,
                    lane: payload.dominantLane,
                    palette: palette,
                    isFullColor: isFullColor
                )
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - .systemMedium Layout (Pulse + Breadth + Risk Radar + 13-Slot Canvas)

private struct WidgetMediumPulseView: View {
    let payload: OptionBriefWidgetPayload
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.antiqueGold)
                .frame(width: 3)
                .widgetAccentable()

            HStack(alignment: .top, spacing: 10) {
                // Left Column: Masthead + Session KPIs
                VStack(alignment: .leading, spacing: 5.5) {
                    HStack(alignment: .center, spacing: 6) {
                        WidgetKZGMark(
                            size: 20,
                            onDarkMasthead: palette.isDark,
                            palette: palette
                        )

                        VStack(alignment: .leading, spacing: 0.5) {
                            Text("OPTIONBRIEF")
                                .font(.system(size: 9.5, weight: .bold, design: .serif))
                                .tracking(0.5)
                                .foregroundStyle(palette.inkPrimary)
                                .lineLimit(1)

                            Text(payload.dateISO)
                                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(palette.inkMuted)
                                .lineLimit(1)
                        }
                    }

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)

                    // Hero Volume
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text("TOTAL VOL")
                                .font(.system(size: 8.5, weight: .semibold))
                                .tracking(0.5)
                                .foregroundStyle(palette.inkMuted)
                                .lineLimit(1)

                            Spacer(minLength: 2)

                            Text(payload.formattedVolVsPrev)
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(payload.volumeVsPrevPct >= 0.0 ? palette.emerald : palette.cobalt)
                                .lineLimit(1)
                        }

                        Text(payload.formattedTotalVolume)
                            .font(.system(size: 19, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .widgetAccentable()
                    }

                    // Premium & CP Badge
                    HStack(alignment: .center, spacing: 5) {
                        Text(payload.formattedTotalPremium)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.goldText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        WidgetCPBadge(
                            text: "CP \(payload.formattedOverallCP)",
                            ratio: payload.overallCPRatio,
                            palette: palette,
                            isFullColor: isFullColor
                        )
                    }

                    Spacer(minLength: 1)

                    // Lane dominance strip
                    WidgetDominantLaneBadge(
                        title: "\(payload.dominantLaneShortPill) · Idx \(OptionAnalyticsEngine.safeInt(payload.indexSharePct))%",
                        lane: payload.dominantLane,
                        palette: palette,
                        isFullColor: isFullColor
                    )
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                Rectangle()
                    .fill(palette.hairline)
                    .frame(width: 1)
                    .padding(.vertical, 2)

                // Right Column: Risk Radar + 13-Bucket Intraday Canvas + Warm/Cool Breadth
                VStack(alignment: .leading, spacing: 4.5) {
                    HStack(alignment: .center, spacing: 4) {
                        Text("INTRADAY 13-SLOT")
                            .font(.system(size: 8, weight: .semibold))
                            .tracking(0.45)
                            .foregroundStyle(palette.inkMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Spacer(minLength: 2)

                        WidgetRiskRadarBadge(
                            score: payload.riskRadarScore,
                            label: payload.formattedRiskRadar,
                            palette: palette,
                            isFullColor: isFullColor
                        )
                    }

                    // Mini Intraday Canvas Silhouette Well
                    VStack(spacing: 2.5) {
                        WidgetIntradayBarCanvas(
                            buckets: payload.intradayBuckets,
                            peakVolumeIndex: payload.peakVolumeBucketIndex,
                            peakShockIndex: payload.peakShockBucketIndex,
                            palette: palette,
                            isFullColor: isFullColor
                        )
                        .frame(maxWidth: .infinity, minHeight: 32, maxHeight: 44)

                        HStack {
                            Text("09:30")
                            Spacer()
                            Text("12:30")
                            Spacer()
                            Text("15:30")
                        }
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkMuted)
                    }
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .fill(isFullColor ? palette.card : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .stroke(palette.hairline, lineWidth: 1)
                    )

                    // Warm/Cool Breadth Editorial Strip
                    WidgetBreadthCompactCard(
                        breadthText: payload.formattedBreadthCompact,
                        warmFraction: payload.normalizedBreadthFraction,
                        palette: palette,
                        isFullColor: isFullColor
                    )

                    Spacer(minLength: 0)

                    // Compact Call Tilt & Hot Shock Footnote
                    HStack(spacing: 4) {
                        Text("Tilt \(payload.formattedTopCallTilt)")
                            .foregroundStyle(palette.terracotta)
                        Text("·")
                            .foregroundStyle(palette.inkMuted)
                        Text("Hot \(payload.peakShockSummaryLabel)")
                            .foregroundStyle(palette.inkSecondary)
                    }
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - .systemLarge Layout (Pulse + Breadth & Risk Radar Ribbon + 13-Slot + Top 5)

private struct WidgetLargePulseView: View {
    let payload: OptionBriefWidgetPayload
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Editorial Dark Masthead Strip
            HStack(alignment: .center, spacing: 8) {
                WidgetKZGMark(
                    size: 23,
                    onDarkMasthead: true,
                    palette: palette
                )

                VStack(alignment: .leading, spacing: 1) {
                    Text("KZG OPTION HOUSE")
                        .font(.system(size: 11, weight: .bold, design: .serif))
                        .tracking(0.8)
                        .foregroundStyle(isFullColor ? palette.mastheadInk : palette.inkPrimary)
                        .lineLimit(1)

                    Text("OptionBrief · 期权简报")
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundStyle(isFullColor ? palette.mastheadMuted : palette.inkMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 1.5) {
                    Text(payload.dateISO)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.antiqueGold)
                        .lineLimit(1)
                        .widgetAccentable()

                    HStack(spacing: 4) {
                        Circle()
                            .fill(payload.isLiveSource ? palette.emerald : palette.antiqueGold)
                            .frame(width: 5, height: 5)

                        Text("\(payload.isLiveSource ? "LIVE" : "ARCHIVE") · \(payload.dominantLaneShortPill)")
                            .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(isFullColor ? palette.mastheadMuted : palette.inkSecondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6.5)
            .background(isFullColor ? palette.masthead : Color.clear)

            Rectangle()
                .fill(palette.antiqueGold.opacity(0.42))
                .frame(height: 1)
                .widgetAccentable()

            // Main Monograph Body
            VStack(spacing: 5) {
                // Session KPI Strip (3 cards)
                HStack(spacing: 6) {
                    WidgetLargeKPITile(
                        eyebrow: "VOLUME",
                        value: payload.formattedTotalVolume,
                        detail: "\(payload.formattedVolVsPrev) prev",
                        accentColor: palette.antiqueGold,
                        valueColor: palette.inkPrimary,
                        detailColor: payload.volumeVsPrevPct >= 0.0 ? palette.emerald : palette.cobalt,
                        palette: palette,
                        isFullColor: isFullColor
                    )

                    WidgetLargeKPITile(
                        eyebrow: "PREMIUM",
                        value: payload.formattedTotalPremium,
                        detail: payload.formattedPremiumAnchor,
                        accentColor: palette.antiqueGold,
                        valueColor: palette.goldText,
                        detailColor: palette.inkSecondary,
                        palette: palette,
                        isFullColor: isFullColor
                    )

                    WidgetLargeKPITile(
                        eyebrow: "C/P RATIO",
                        value: "CP \(payload.formattedOverallCP)",
                        detail: payload.formattedTopCallTilt,
                        accentColor: palette.cpForeground(for: payload.overallCPRatio),
                        valueColor: palette.cpForeground(for: payload.overallCPRatio),
                        detailColor: palette.terracotta,
                        palette: palette,
                        isFullColor: isFullColor
                    )
                }

                // Breadth & Intraday Risk Radar Dual-Tile Telemetry Ribbon
                HStack(spacing: 6) {
                    breadthLinkTile
                    riskRadarLinkTile
                }

                // 13-Bucket Intraday Chart Card (Links to Intraday Lens)
                intradayChartSection

                // Top 5 Active Symbols Table Card
                VStack(spacing: 0) {
                    HStack(spacing: 6) {
                        Text("TOP 5 ACTIVE")
                            .frame(width: 66, alignment: .leading)
                        Text("VOLUME")
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text("C/P")
                            .frame(width: 46, alignment: .center)
                        Text("TOP CONTRACT")
                            .frame(width: 80, alignment: .trailing)
                    }
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(palette.inkMuted)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(isFullColor ? palette.surfaceElevated : Color.clear)

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)

                    ForEach(Array(payload.topSymbols.prefix(5).enumerated()), id: \.element.id) { index, row in
                        if index > 0 {
                            Rectangle()
                                .fill(palette.hairline)
                                .frame(height: 0.75)
                                .padding(.horizontal, 9)
                        }

                        WidgetLargeSymbolRow(
                            row: row,
                            palette: palette,
                            isFullColor: isFullColor
                        )
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isFullColor ? palette.card : Color.clear)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(palette.hairline, lineWidth: 1)
                )

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .padding(.top, 6)
            .padding(.bottom, 7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var breadthLinkTile: some View {
        let content = WidgetBreadthCompactCard(
            breadthText: payload.formattedBreadthCompact,
            warmFraction: payload.normalizedBreadthFraction,
            palette: palette,
            isFullColor: isFullColor
        )
        if let destination = WidgetDeepLinks.rotationURL {
            Link(destination: destination) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    @ViewBuilder
    private var riskRadarLinkTile: some View {
        let content = HStack(spacing: 0) {
            Rectangle()
                .fill(palette.riskForeground(for: payload.riskRadarScore))
                .frame(width: 2.5)
                .widgetAccentable()

            HStack(spacing: 5) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("RISK RADAR")
                        .font(.system(size: 7.5, weight: .semibold))
                        .tracking(0.45)
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)

                    Text("Hot \(payload.peakShockSummaryLabel)")
                        .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                Spacer(minLength: 2)

                WidgetRiskRadarBadge(
                    score: payload.riskRadarScore,
                    label: payload.formattedRiskRadar,
                    palette: palette,
                    isFullColor: isFullColor
                )
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
        }
        .background(
            RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6.5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                .stroke(palette.hairline, lineWidth: 0.9)
        )

        if let destination = WidgetDeepLinks.intradayURL {
            Link(destination: destination) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    @ViewBuilder
    private var intradayChartSection: some View {
        if let intradayDestination = WidgetDeepLinks.intradayURL {
            Link(destination: intradayDestination) {
                intradayChartCard
            }
            .buttonStyle(.plain)
        } else {
            intradayChartCard
        }
    }

    private var intradayChartCard: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.cobalt)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("INTRADAY 13-SLOT VOLUME")
                        .font(.system(size: 8.5, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text("Peak \(payload.peakVolumeSlotLabel) · Hot \(payload.peakShockSummaryLabel)")
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.terracotta)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                WidgetIntradayBarCanvas(
                    buckets: payload.intradayBuckets,
                    peakVolumeIndex: payload.peakVolumeBucketIndex,
                    peakShockIndex: payload.peakShockBucketIndex,
                    palette: palette,
                    isFullColor: isFullColor
                )
                .frame(maxWidth: .infinity, minHeight: 26, maxHeight: 38)

                HStack {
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
                .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 4.5)
        }
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(palette.hairline, lineWidth: 1)
        )
    }
}

// MARK: - Home Screen Options Flow Widget View (.systemSmall & .systemMedium)

struct OptionBriefFlowWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    let entry: OptionBriefWidgetEntry

    private var palette: WidgetPalette {
        WidgetPalette.resolved(for: colorScheme)
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                WidgetSmallFlowView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            default:
                WidgetMediumFlowView(
                    payload: entry.payload,
                    palette: palette,
                    isFullColor: renderingMode == .fullColor
                )
            }
        }
        .containerBackground(for: .widget) {
            palette.canvas
        }
        .widgetURL(WidgetDeepLinks.flowURL)
        .accessibilityElement(children: family == .systemMedium ? .contain : .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        let p = entry.payload
        let summaryPrints = p.topFlows.prefix(3).map { flow in
            "\(flow.symbol) \(flow.directionBadge) \(flow.strategyTagLabel) \(flow.expiryLabel) \(flow.formattedPremium)"
        }.joined(separator: ", ")
        if summaryPrints.isEmpty {
            return "OptionBrief Flow \(p.dateISO)."
        }
        return "OptionBrief Flow \(p.dateISO). Top prints: \(summaryPrints)."
    }
}

private struct WidgetSmallFlowView: View {
    let payload: OptionBriefWidgetPayload
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.antiqueGold)
                .frame(width: 3)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 4.5) {
                HStack(alignment: .center, spacing: 5) {
                    WidgetKZGMark(
                        size: 18,
                        onDarkMasthead: palette.isDark,
                        palette: palette
                    )

                    Text("TOP FLOW")
                        .font(.system(size: 9, weight: .bold, design: .serif))
                        .tracking(0.45)
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(payload.shortDateLabel)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)
                }

                Rectangle()
                    .fill(palette.hairline)
                    .frame(height: 1)

                if payload.topFlows.isEmpty {
                    Spacer(minLength: 4)
                    Text("No active flow prints")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.inkMuted)
                    Spacer(minLength: 4)
                } else {
                    VStack(spacing: 4) {
                        ForEach(Array(payload.topFlows.prefix(3))) { flow in
                            WidgetFlowSmallPrintRow(
                                flow: flow,
                                palette: palette,
                                isFullColor: isFullColor
                            )
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 9.5)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct WidgetMediumFlowView: View {
    let payload: OptionBriefWidgetPayload
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(palette.antiqueGold)
                .frame(width: 3)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 5) {
                // Header links to full Options Flow Tape lens
                headerBar

                Rectangle()
                    .fill(palette.hairline)
                    .frame(height: 1)

                if payload.topFlows.isEmpty {
                    Spacer(minLength: 6)
                    Text("No active flow prints for \(payload.dateISO)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(palette.inkMuted)
                    Spacer(minLength: 6)
                } else {
                    VStack(spacing: 4.5) {
                        ForEach(Array(payload.topFlows.prefix(3))) { flow in
                            WidgetFlowMediumPrintRow(
                                flow: flow,
                                palette: palette,
                                isFullColor: isFullColor
                            )
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10.5)
            .padding(.vertical, 8.5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var headerBar: some View {
        let barContent = HStack(alignment: .center, spacing: 6) {
            WidgetKZGMark(
                size: 19,
                onDarkMasthead: palette.isDark,
                palette: palette
            )

            Text("OPTIONS FLOW · TOP 3")
                .font(.system(size: 10, weight: .bold, design: .serif))
                .tracking(0.55)
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Text(payload.dateISO)
                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)

            WidgetCPBadge(
                text: "CP \(payload.formattedOverallCP)",
                ratio: payload.overallCPRatio,
                palette: palette,
                isFullColor: isFullColor
            )
        }

        if let flowDest = WidgetDeepLinks.flowURL {
            Link(destination: flowDest) {
                barContent
            }
            .buttonStyle(.plain)
        } else {
            barContent
        }
    }
}

private struct WidgetFlowSmallPrintRow: View {
    let flow: WidgetFlowPreview
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        let railColor = palette.flowAccent(isBullish: flow.isBullish)

        HStack(spacing: 0) {
            Rectangle()
                .fill(railColor)
                .frame(width: 2.5)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(flow.symbol)
                        .font(.system(size: 11, weight: .bold, design: .serif))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Text(flow.expiryLabel)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.inkSecondary)
                        .padding(.horizontal, 3.5)
                        .padding(.vertical, 0.5)
                        .background(
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(isFullColor ? palette.surfaceElevated : Color.clear)
                        )
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(flow.formattedPremium)
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.goldText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                HStack(spacing: 4) {
                    Text(flow.strategyTagLabel)
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(railColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 2)

                    Text(flow.time)
                        .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 3.5)
        }
        .background(
            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                .stroke(palette.hairline, lineWidth: 0.8)
        )
    }
}

private struct WidgetFlowMediumPrintRow: View {
    let flow: WidgetFlowPreview
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        if let destination = WidgetDeepLinks.symbolURL(for: flow.symbol) {
            Link(destination: destination) {
                rowCard
            }
            .buttonStyle(.plain)
        } else {
            rowCard
        }
    }

    private var rowCard: some View {
        let railColor = palette.flowAccent(isBullish: flow.isBullish)
        let tagTint = palette.flowFill(isBullish: flow.isBullish)

        return HStack(spacing: 0) {
            Rectangle()
                .fill(railColor)
                .frame(width: 2.5)
                .widgetAccentable()

            HStack(alignment: .center, spacing: 7) {
                // Symbol & print timestamp
                VStack(alignment: .leading, spacing: 1) {
                    Text(flow.symbol)
                        .font(.system(size: 12, weight: .bold, design: .serif))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)

                    Text(flow.time)
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.inkMuted)
                        .lineLimit(1)
                }
                .frame(width: 46, alignment: .leading)

                // Strategy text + strategy tag pill + expiry pill
                VStack(alignment: .leading, spacing: 2) {
                    Text(flow.strategyText)
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(palette.inkPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    HStack(spacing: 4) {
                        Text(flow.strategyTagLabel)
                            .font(.system(size: 7.5, weight: .bold))
                            .foregroundStyle(isFullColor ? railColor : palette.inkPrimary)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1)
                            .background(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .fill(isFullColor ? tagTint : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .stroke(railColor.opacity(0.32), lineWidth: 0.65)
                            )
                            .lineLimit(1)

                        Text(flow.expiryLabel)
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.inkSecondary)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1)
                            .background(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .fill(isFullColor ? palette.surfaceElevated : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .stroke(palette.hairlineStrong, lineWidth: 0.65)
                            )
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Champagne-gold notional + bull/bear bias label
                VStack(alignment: .trailing, spacing: 1) {
                    Text(flow.formattedPremium)
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.goldText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(flow.directionBadge)
                        .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundStyle(railColor)
                        .lineLimit(1)
                }
                .frame(width: 52, alignment: .trailing)
            }
            .padding(.horizontal, 7.5)
            .padding(.vertical, 3.5)
        }
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .stroke(palette.hairline, lineWidth: 0.85)
        )
    }
}

private struct WidgetRiskRadarBadge: View {
    let score: Int
    let label: String
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        let fg = palette.riskForeground(for: score)
        let fill = palette.riskFill(for: score)
        let stroke = palette.riskStroke(for: score)

        HStack(spacing: 3) {
            Circle()
                .fill(fg)
                .frame(width: 4.5, height: 4.5)
                .widgetAccentable()

            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(isFullColor ? fg : palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .padding(.horizontal, 5.5)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                .fill(isFullColor ? fill : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                .stroke(isFullColor ? stroke : palette.hairlineStrong, lineWidth: 0.8)
        )
    }
}

private struct WidgetBreadthCompactCard: View {
    let breadthText: String
    let warmFraction: Double
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        let clampedWarm = OptionAnalyticsEngine.clamped(warmFraction, min: 0.04, max: 0.96, fallback: 0.5)
        let pal = palette
        let fullColor = isFullColor

        HStack(spacing: 0) {
            Rectangle()
                .fill(pal.emerald)
                .frame(width: 2.5)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("BREADTH")
                        .font(.system(size: 7.5, weight: .semibold))
                        .tracking(0.45)
                        .foregroundStyle(pal.inkMuted)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text(breadthText)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(pal.emerald)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                // Micro Warm vs Cool Breadth Ratio Bar (Pure SwiftUI Canvas)
                Canvas { context, size in
                    guard size.width > 4, size.height > 1 else { return }
                    let fullRect = CGRect(x: 0, y: 0, width: size.width, height: size.height)
                    let radius = size.height * 0.5
                    let coolColor = fullColor ? pal.cobalt.opacity(0.32) : pal.hairlineStrong
                    context.fill(
                        Path(roundedRect: fullRect, cornerRadius: radius),
                        with: .color(coolColor)
                    )
                    let warmWidth = max(2.0, size.width * CGFloat(clampedWarm))
                    let warmRect = CGRect(x: 0, y: 0, width: warmWidth, height: size.height)
                    let warmColor = fullColor ? pal.emerald : Color.primary
                    context.fill(
                        Path(roundedRect: warmRect, cornerRadius: radius),
                        with: .color(warmColor)
                    )
                }
                .frame(maxWidth: .infinity, minHeight: 3, maxHeight: 3)
            }
            .padding(.horizontal, 6.5)
            .padding(.vertical, 4)
        }
        .background(
            RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6.5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                .stroke(palette.hairline, lineWidth: 0.9)
        )
    }
}

// MARK: - Lock Screen Accessory Widget View

struct OptionBriefLockWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: OptionBriefWidgetEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                WidgetAccessoryCircularView(payload: entry.payload)
            case .accessoryRectangular:
                WidgetAccessoryRectangularView(payload: entry.payload)
            case .accessoryInline:
                WidgetAccessoryInlineView(payload: entry.payload)
            default:
                WidgetAccessoryRectangularView(payload: entry.payload)
            }
        }
        .containerBackground(for: .widget) {
            Color.clear
        }
        .widgetURL(WidgetDeepLinks.overviewURL)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "OptionBrief \(entry.payload.formattedTotalVolume), premium \(entry.payload.formattedTotalPremium), call put ratio \(entry.payload.formattedOverallCP), top call tilt \(entry.payload.formattedTopCallTilt)."
        )
    }
}

private struct WidgetAccessoryCircularView: View {
    let payload: OptionBriefWidgetPayload

    private var clampedCP: Double {
        OptionAnalyticsEngine.clamped(payload.overallCPRatio, min: 0.25, max: 3.00, fallback: 1.0)
    }

    var body: some View {
        Gauge(value: clampedCP, in: 0.25...3.00) {
            Text("CP")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
        } currentValueLabel: {
            VStack(spacing: -1) {
                Text(payload.formattedOverallCP)
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(payload.compactCircularVolumeLabel)
                    .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
    }
}

private struct WidgetAccessoryRectangularView: View {
    let payload: OptionBriefWidgetPayload

    var body: some View {
        VStack(alignment: .leading, spacing: 2.5) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("KZG OptionBrief")
                    .font(.system(size: 11.5, weight: .bold, design: .serif))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .widgetAccentable()

                Spacer(minLength: 2)

                Text(payload.shortDateLabel)
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text("\(payload.formattedTotalVolume) · \(payload.formattedTotalPremium)")
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.76)

            Text("CP \(payload.formattedOverallCP) · \(payload.formattedTopCallTilt)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WidgetAccessoryInlineView: View {
    let payload: OptionBriefWidgetPayload

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text("OptionBrief \(payload.formattedTotalVolume) · CP \(payload.formattedOverallCP)")
                .monospacedDigit()

            Text("OB \(payload.formattedTotalVolume) · CP \(payload.formattedOverallCP)")
                .monospacedDigit()
        }
    }
}

// MARK: - Editorial Widget Subcomponents

private struct WidgetKZGMark: View {
    let size: CGFloat
    let onDarkMasthead: Bool
    let palette: WidgetPalette

    var body: some View {
        let boxFill: Color = onDarkMasthead ? Color(widgetHex: 0xF6F3EC) : Color(widgetHex: 0x131820)
        let inkFill: Color = onDarkMasthead ? Color(widgetHex: 0x131820) : Color(widgetHex: 0xF6F3EC)

        Text("KZG")
            .font(.system(size: max(8, size * 0.37), weight: .bold, design: .serif))
            .tracking(0.3)
            .foregroundStyle(inkFill)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(boxFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(palette.antiqueGold.opacity(0.65), lineWidth: 0.75)
            )
            .widgetAccentable()
    }
}

private struct WidgetCPBadge: View {
    let text: String
    let ratio: Double
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .monospacedDigit()
            .foregroundStyle(isFullColor ? palette.cpForeground(for: ratio) : palette.inkPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(isFullColor ? palette.cpFill(for: ratio) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .stroke(isFullColor ? palette.cpStroke(for: ratio) : palette.hairlineStrong, lineWidth: 0.85)
            )
    }
}

private struct WidgetDominantLaneBadge: View {
    let title: String
    let lane: OptionAssetLane
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 4.5) {
            Circle()
                .fill(palette.laneAccent(for: lane))
                .frame(width: 5.5, height: 5.5)
                .widgetAccentable()

            Text(title)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3.5)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(isFullColor ? palette.surfaceElevated : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .stroke(palette.hairlineStrong, lineWidth: 0.75)
        )
    }
}

private struct WidgetLargeKPITile: View {
    let eyebrow: String
    let value: String
    let detail: String
    let accentColor: Color
    let valueColor: Color
    let detailColor: Color
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(accentColor)
                .frame(width: 3)
                .widgetAccentable()

            VStack(alignment: .leading, spacing: 1.5) {
                Text(eyebrow)
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)

                Text(value)
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(detail)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(detailColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4.5)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .fill(isFullColor ? palette.card : Color.clear)
        )
        .clipShape(RoundedRectangle(cornerRadius: 7.5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7.5, style: .continuous)
                .stroke(palette.hairline, lineWidth: 1)
        )
    }
}

private struct WidgetLargeSymbolRow: View {
    let row: WidgetSymbolSummary
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        if let destination = WidgetDeepLinks.symbolURL(for: row.symbol) {
            Link(destination: destination) {
                rowBody
            }
            .buttonStyle(.plain)
        } else {
            rowBody
        }
    }

    private var rowBody: some View {
        HStack(spacing: 6) {
            HStack(spacing: 5) {
                Text("\(row.rank)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.inkMuted)
                    .frame(width: 11, alignment: .leading)

                Text(row.symbol)
                    .font(.system(size: 12, weight: .bold, design: .serif))
                    .foregroundStyle(palette.inkPrimary)
                    .lineLimit(1)
            }
            .frame(width: 66, alignment: .leading)

            Text(OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: true))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .trailing)

            WidgetCPBadge(
                text: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
                ratio: row.cpRatio,
                palette: palette,
                isFullColor: isFullColor
            )
            .frame(width: 46, alignment: .center)

            Text(row.topContract)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(row.topContractSide == .call ? palette.terracotta : palette.cobalt)
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 3.8)
    }
}

// MARK: - 13-Bucket Intraday Mini Bar Silhouette (Pure SwiftUI Canvas, Zero Charts Import)

private struct WidgetIntradayBarCanvas: View {
    let buckets: [WidgetIntradayBar]
    let peakVolumeIndex: Int
    let peakShockIndex: Int
    let palette: WidgetPalette
    let isFullColor: Bool

    var body: some View {
        let bars = buckets
        let peakVolIdx = peakVolumeIndex
        let peakShockIdx = peakShockIndex
        let pal = palette
        let fullColor = isFullColor

        Canvas { context, size in
            let count = bars.count
            guard count > 0, size.width > 8, size.height > 8 else { return }

            let maxVol = max(
                1.0,
                bars.reduce(0.0) { acc, item in
                    let candidate = max(
                        OptionAnalyticsEngine.finite(item.volumeTenK),
                        OptionAnalyticsEngine.finite(item.avg20DVolumeTenK)
                    )
                    return max(acc, candidate)
                }
            )

            // Subtle mid-level & baseline horizontal rules
            let midY = size.height * 0.5
            var midLine = Path()
            midLine.move(to: CGPoint(x: 0, y: midY))
            midLine.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(midLine, with: .color(pal.hairline), lineWidth: 0.6)

            var baseLine = Path()
            baseLine.move(to: CGPoint(x: 0, y: size.height - 0.5))
            baseLine.addLine(to: CGPoint(x: size.width, y: size.height - 0.5))
            context.stroke(baseLine, with: .color(pal.hairlineStrong), lineWidth: 0.75)

            let spacing: CGFloat = max(2.0, min(4.0, size.width * 0.018))
            let totalSpacing = spacing * CGFloat(max(0, count - 1))
            let barWidth = max(2.0, (size.width - totalSpacing) / CGFloat(count))
            let usableHeight = max(4.0, size.height - 3.0)

            var avgLine = Path()
            var hasAvgStart = false

            for (idx, bar) in bars.enumerated() {
                let x = CGFloat(idx) * (barWidth + spacing)
                let vol = max(0.0, OptionAnalyticsEngine.finite(bar.volumeTenK))
                let ratio = CGFloat(OptionAnalyticsEngine.clamped(vol / maxVol, min: 0.06, max: 1.0))
                let barHeight = max(2.5, usableHeight * ratio)
                let y = size.height - 1.0 - barHeight

                let rect = CGRect(x: x, y: y, width: barWidth, height: barHeight)
                let cornerRadius = min(2.0, barWidth * 0.35)
                let barPath = Path(roundedRect: rect, cornerRadius: cornerRadius)
                let fill = Self.barColor(
                    for: bar,
                    index: idx,
                    peakVolumeIndex: peakVolIdx,
                    peakShockIndex: peakShockIdx,
                    palette: pal,
                    isFullColor: fullColor
                )
                context.fill(barPath, with: .color(fill))

                let avgVol = max(0.0, OptionAnalyticsEngine.finite(bar.avg20DVolumeTenK))
                if avgVol > 0.0 {
                    let avgRatio = CGFloat(OptionAnalyticsEngine.clamped(avgVol / maxVol, min: 0.04, max: 1.0))
                    let avgY = size.height - 1.0 - (usableHeight * avgRatio)
                    let midX = x + barWidth * 0.5
                    if hasAvgStart == false {
                        avgLine.move(to: CGPoint(x: midX, y: avgY))
                        hasAvgStart = true
                    } else {
                        avgLine.addLine(to: CGPoint(x: midX, y: avgY))
                    }
                }
            }

            if hasAvgStart {
                let guideColor = fullColor ? pal.antiqueGold.opacity(0.55) : pal.inkSecondary.opacity(0.5)
                context.stroke(
                    avgLine,
                    with: .color(guideColor),
                    style: StrokeStyle(lineWidth: 1.0, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }

    nonisolated private static func barColor(
        for bar: WidgetIntradayBar,
        index: Int,
        peakVolumeIndex: Int,
        peakShockIndex: Int,
        palette: WidgetPalette,
        isFullColor: Bool
    ) -> Color {
        if isFullColor == false {
            if index == peakVolumeIndex || index == peakShockIndex {
                return Color.primary
            }
            return Color.primary.opacity(0.45)
        }
        if index == peakVolumeIndex {
            return palette.antiqueGold
        }
        if index == peakShockIndex && bar.deltaVs20DPct >= 25.0 {
            return palette.terracotta
        }
        if bar.deltaVs20DPct >= 40.0 {
            return palette.terracotta.opacity(0.76)
        }
        if bar.isCool {
            return palette.cobalt.opacity(0.42)
        }
        return palette.cobalt.opacity(0.86)
    }
}
