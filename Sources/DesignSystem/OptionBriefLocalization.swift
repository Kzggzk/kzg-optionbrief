import Foundation
import SwiftUI

// MARK: - AppLanguage

/// Supported institutional display languages for OptionBrief (Simplified Chinese × English).
public enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case zhHans = "zh-Hans"
    case en = "en"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .zhHans: return "简体中文"
        case .en: return "English"
        }
    }

    /// Masthead toggle button label showing the target language (`EN` when viewing ZH, `中文` when viewing EN).
    public var toggleButtonTitle: String {
        switch self {
        case .zhHans: return "EN"
        case .en: return "中文"
        }
    }

    public var toggled: AppLanguage {
        self == .zhHans ? .en : .zhHans
    }

    public var locale: Locale {
        Locale(identifier: rawValue)
    }

    public static var systemDefault: AppLanguage {
        let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
        return preferred.hasPrefix("zh") ? .zhHans : .en
    }
}

// MARK: - SwiftUI Environment Key

private struct AppLanguageEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .zhHans
}

public extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageEnvironmentKey.self] }
        set { self[AppLanguageEnvironmentKey.self] = newValue }
    }
}

public extension View {
    func appLanguage(_ language: AppLanguage) -> some View {
        environment(\.appLanguage, language)
    }
}

// MARK: - L10n Bilingual Catalog

/// Complete institutional bilingual localization catalog for OptionBrief (KZG Option House · 期权简报).
public enum L10n: Sendable {
    /// Primary compact helper returning the localized string for `lang`.
    public static func t(_ zh: String, _ en: String, _ lang: AppLanguage) -> String {
        lang == .zhHans ? zh : en
    }

    /// Labeled overload for explicit call sites (`L10n.t("总览", "Overview", lang: language)`).
    public static func t(_ zh: String, _ en: String, lang: AppLanguage) -> String {
        lang == .zhHans ? zh : en
    }

    // MARK: Brand & Masthead

    public enum BrandText: Sendable {
        public static let mastheadTitle = "KZG OPTION HOUSE"
        public static let mastheadSubtitle = "MINUTE AGGREGATE OPTION REPORT"

        public static func appName(_ lang: AppLanguage) -> String {
            t("期权简报", "OptionBrief", lang)
        }

        public static func curatedBy(_ lang: AppLanguage) -> String {
            t("Curated by 口罩哥 | KZG 期权屋", "Curated by 口罩哥 | KZG Option House", lang)
        }

        public static func curatedFooter(_ lang: AppLanguage) -> String {
            t("Curated by 口罩哥 | KZG 内参 | KZG Option House", "Curated by 口罩哥 | KZG Inner Circle | KZG Option House", lang)
        }

        public static func disclaimer(_ lang: AppLanguage) -> String {
            t(
                "本应用仅供美股期权市场微观结构与历史统计研究参考，不构成任何投资、交易或财务建议。",
                "For US options market microstructure research and historical statistical analysis only. Not financial, investment, or trading advice.",
                lang
            )
        }
    }

    // MARK: Navigation Lenses & Tabs

    public enum TabsText: Sendable {
        public static func overview(_ lang: AppLanguage) -> String { t("总览", "Overview", lang) }
        public static func report(_ lang: AppLanguage) -> String { t("日报", "Report", lang) }
        public static func flow(_ lang: AppLanguage) -> String { t("资金流", "Flow", lang) }
        public static func crossDay(_ lang: AppLanguage) -> String { t("跨日", "Cross-day", lang) }
        public static func intraday(_ lang: AppLanguage) -> String { t("日内", "Intraday", lang) }
        public static func rotation(_ lang: AppLanguage) -> String { t("轮动", "Rotation", lang) }

        // 5-Tab iOS Bottom Bar Labels
        public static func markets(_ lang: AppLanguage) -> String { t("脉络", "Markets", lang) }
        public static func desk(_ lang: AppLanguage) -> String { t("工作台", "Desk", lang) }

        public static func nowPrefix(_ lang: AppLanguage) -> String { t("当前", "Now", lang) }
        public static func focusSuffix(_ lang: AppLanguage) -> String { t("聚焦", "focus", lang) }
    }

    // MARK: Overview Lens

    public enum OverviewText: Sendable {
        public static func tradingTimeline(_ lang: AppLanguage) -> String { t("交易日时间轴", "Trading Timeline", lang) }
        public static func selectedTradingDay(_ lang: AppLanguage) -> String { t("已选交易日", "Selected", lang) }
        public static func openCalendar(_ lang: AppLanguage) -> String { t("打开日历", "Choose date", lang) }
        public static func dataLanded(_ lang: AppLanguage) -> String { t("有数据", "Data landed", lang) }
        public static func noLocalData(_ lang: AppLanguage) -> String { t("无交易/未落地", "No local data", lang) }
        public static func backToLatest(_ lang: AppLanguage) -> String { t("回到最新", "Latest", lang) }
        public static func exportPNG(_ lang: AppLanguage) -> String { t("导出 PNG", "Export PNG", lang) }
        public static func generatedAt(_ lang: AppLanguage) -> String { t("生成", "generated", lang) }

        // KPI Strip
        public static func currentDay(_ lang: AppLanguage) -> String { t("当前交易日", "Current Day", lang) }
        public static func validRows(_ lang: AppLanguage) -> String { t("有效行", "valid rows", lang) }
        public static func totalOptionVolume(_ lang: AppLanguage) -> String { t("总期权成交量", "Total Option Volume", lang) }
        public static func premiumNotional(_ lang: AppLanguage) -> String { t("权利金成交额", "Premium Notional", lang) }
        public static func callPutVolume(_ lang: AppLanguage) -> String { t("Call/Put 成交量", "Call / Put Volume", lang) }
        public static func indexLane(_ lang: AppLanguage) -> String { t("指数", "Index", lang) }
        public static func etfLane(_ lang: AppLanguage) -> String { t("ETF", "ETF", lang) }
        public static func singleStockLane(_ lang: AppLanguage) -> String { t("个股", "Single Stock", lang) }
        public static func dataVersion(_ lang: AppLanguage) -> String { t("数据版本", "Data Version", lang) }

        // Session Tape Hero & Telemetry Matrix
        public static func sessionTapeEyebrow(_ lang: AppLanguage) -> String { t("交易日读盘总线", "SESSION TAPE", lang) }
        public static func volumeHeat(_ lang: AppLanguage) -> String { t("量能温度", "VOLUME HEAT", lang) }
        public static func dominantLane(_ lang: AppLanguage) -> String { t("主导通道", "DOMINANT LANE", lang) }
        public static func intradayRhythm(_ lang: AppLanguage) -> String { t("日内节奏", "INTRADAY RHYTHM", lang) }
        public static func high28D(_ lang: AppLanguage) -> String { t("28D 高点", "28D HIGH", lang) }
        public static func premiumAnchor(_ lang: AppLanguage) -> String { t("权利金锚", "PREMIUM ANCHOR", lang) }
        public static func cpExtreme(_ lang: AppLanguage) -> String { t("CP 极端", "CP EXTREME", lang) }

        public static func sessionRank576(_ lang: AppLanguage) -> String { t("576日历史席位", "576-SESSION RANK", lang) }
        public static func volumeMetric(_ lang: AppLanguage) -> String { t("成交量", "VOLUME", lang) }
        public static func premiumMetric(_ lang: AppLanguage) -> String { t("权利金", "PREMIUM", lang) }
        public static func premPerContract(_ lang: AppLanguage) -> String { t("单张权利金", "PREMIUM/CONTRACT", lang) }
        public static func cpPercentile(_ lang: AppLanguage) -> String { t("CP 分位", "CP PERCENTILE", lang) }
        public static func stockShare(_ lang: AppLanguage) -> String { t("个股份额", "STOCK SHARE", lang) }

        public static func crossLaneHedgeSplit(_ lang: AppLanguage) -> String { t("跨通道对冲分裂", "CROSS-LANE HEDGE SPLIT", lang) }
        public static func stockChase(_ lang: AppLanguage) -> String { t("个股追击", "STOCK CHASE", lang) }
        public static func indexHedge(_ lang: AppLanguage) -> String { t("指数对冲", "INDEX HEDGE", lang) }
        public static func etfHedge(_ lang: AppLanguage) -> String { t("ETF 对冲", "ETF HEDGE", lang) }
        public static func premiumSplit(_ lang: AppLanguage) -> String { t("权利金分布", "PREMIUM SPLIT", lang) }

        // Data Views Footer Strip
        public static func dataViewsLabel(_ lang: AppLanguage) -> String { t("数据视图", "DATA VIEWS", lang) }
        public static func dataViewsHeadline(_ lang: AppLanguage) -> String { t("总览 / 资金流 / 历史", "Overview / Flow / History", lang) }
        public static func dailyOverviewCard(_ lang: AppLanguage) -> String { t("日报与导出", "Report and export", lang) }
        public static func optionsFlowCard(_ lang: AppLanguage) -> String { t("交易日流向", "Session flow", lang) }
        public static func historicalTrendsCard(_ lang: AppLanguage) -> String { t("轮动与节奏", "Rotation and rhythm", lang) }
    }

    // MARK: Report / Daily Sheet Lens

    public enum ReportText: Sendable {
        public static func sheetTitle(_ dateISO: String, _ lang: AppLanguage) -> String {
            t("\(dateISO) 美股期权分钟汇总日报", "\(dateISO) US Options Minute Sheet", lang)
        }

        public static func indexOptions(_ lang: AppLanguage) -> String { t("指数期权", "Index Options", lang) }
        public static func intradayDistribution(_ lang: AppLanguage) -> String { t("日内成交量分布", "Intraday Volume Distribution", lang) }
        public static func intradayHeatmapTop15(_ lang: AppLanguage) -> String { t("日内热力图 Top 15 (万张)", "Intraday Heatmap Top 15 (x10k)", lang) }
        public static func etfOptionsTop10(_ lang: AppLanguage) -> String { t("ETF 期权 Top 10", "ETF Options Top 10", lang) }
        public static func singleStockTop25(_ lang: AppLanguage) -> String { t("个股期权 Top 25", "Single-Stock Options Top 25", lang) }

        // Table Headers
        public static func colRank(_ lang: AppLanguage) -> String { t("排名", "Rank", lang) }
        public static func colSymbol(_ lang: AppLanguage) -> String { t("标的", "Symbol", lang) }
        public static func colVolume(_ lang: AppLanguage) -> String { t("成交量", "Vol", lang) }
        public static func colVolumeUnit(_ lang: AppLanguage) -> String { t("成交量 (万张)", "Vol (x10k)", lang) }
        public static func colCPRatio(_ lang: AppLanguage) -> String { t("CP 比", "CP Ratio", lang) }
        public static func colLeap(_ lang: AppLanguage) -> String { t("远期*", "LEAP*", lang) }
        public static func colAvgLot(_ lang: AppLanguage) -> String { t("均手", "Avg", lang) }
        public static func colTopContract(_ lang: AppLanguage) -> String { t("最活跃合约", "Top Contract", lang) }

        public static func leapFootnote(_ lang: AppLanguage) -> String {
            t(
                "*LEAP 比：到期超过 12 周合约的 Call/Put 成交量比 · 极值可能受小样本影响",
                "*LEAP Ratio: C/P volume for expirations beyond 12 weeks · Extreme values may reflect small samples",
                lang
            )
        }
    }

    // MARK: Flow Lens

    public enum FlowText: Sendable {
        public static func tapeTitle(_ lang: AppLanguage) -> String { t("期权资金流逐笔带", "OPTIONS FLOW TAPE", lang) }
        public static func strategyDistribution(_ lang: AppLanguage) -> String { t("策略分布", "Strategy Matrix", lang) }
        public static func activeStructures(_ lang: AppLanguage) -> String { t("当日活跃结构", "Active Structures", lang) }
        public static func sortByTime(_ lang: AppLanguage) -> String { t("按时间排序", "Sorted by Time", lang) }
        public static func sortByPremium(_ lang: AppLanguage) -> String { t("按权利金排序", "Sorted by Premium", lang) }
        public static func bullishFlow(_ lang: AppLanguage) -> String { t("看涨资金流", "BULLISH FLOW", lang) }
        public static func bearishFlow(_ lang: AppLanguage) -> String { t("看跌资金流", "BEARISH FLOW", lang) }
        public static func allBias(_ lang: AppLanguage) -> String { t("全部方向", "All Bias", lang) }
        public static func bullishOnly(_ lang: AppLanguage) -> String { t("仅看涨", "Bullish", lang) }
        public static func bearishOnly(_ lang: AppLanguage) -> String { t("仅看跌", "Bearish", lang) }
        public static func minPremium(_ lang: AppLanguage) -> String { t("最低权利金", "Min Premium", lang) }
        public static func filterSymbolPlaceholder(_ lang: AppLanguage) -> String { t("筛选代码，如 NVDA, QQQ", "Filter ticker, e.g. NVDA, QQQ", lang) }
        public static func resetFilters(_ lang: AppLanguage) -> String { t("重置筛选", "Reset Filters", lang) }
        public static func noMatchingPrints(_ lang: AppLanguage) -> String { t("当前筛选下无匹配资金流", "No matching flow prints", lang) }

        // Tape Columns
        public static func colTime(_ lang: AppLanguage) -> String { t("时间", "TIME", lang) }
        public static func colStrategy(_ lang: AppLanguage) -> String { t("策略", "STRATEGY", lang) }
        public static func colExpiry(_ lang: AppLanguage) -> String { t("到期", "EXPIRY", lang) }
        public static func colPremium(_ lang: AppLanguage) -> String { t("权利金", "PREMIUM", lang) }
        public static func colType(_ lang: AppLanguage) -> String { t("类型", "TYPE", lang) }

        // Strategy Categories
        public static func catDirectional(_ lang: AppLanguage) -> String { t("方向", "Directional", lang) }
        public static func catIncome(_ lang: AppLanguage) -> String { t("收入", "Income", lang) }
        public static func catSpreads(_ lang: AppLanguage) -> String { t("价差", "Spreads", lang) }
        public static func catVolatility(_ lang: AppLanguage) -> String { t("波动", "Volatility", lang) }
        public static func catAdvanced(_ lang: AppLanguage) -> String { t("高级", "Advanced", lang) }

        // Order Types
        public static func typeSweep(_ lang: AppLanguage) -> String { t("扫单", "Sweep", lang) }
        public static func typeSpread(_ lang: AppLanguage) -> String { t("价差", "Spread", lang) }
        public static func typeStraddle(_ lang: AppLanguage) -> String { t("跨式", "Straddle", lang) }
        public static func typeCalendar(_ lang: AppLanguage) -> String { t("日历", "Calendar", lang) }
        public static func typeDefense(_ lang: AppLanguage) -> String { t("防守", "Defense", lang) }
        public static func typeMomentum(_ lang: AppLanguage) -> String { t("动量", "Momentum", lang) }
        public static func typeIncome(_ lang: AppLanguage) -> String { t("收入", "Income", lang) }
        public static func typeVolatility(_ lang: AppLanguage) -> String { t("波动", "Volatility", lang) }
    }

    // MARK: Cross-Day Lens

    public enum CrossDayText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("跨日趋势与结构脉络", "Cross-Day Trends", lang) }
        public static func subtitle(_ lang: AppLanguage) -> String { t("576 个交易日量能、权利金与通道权重演变。", "576-session volume, premium, and lane-weight regime trajectory.", lang) }
        public static func fiveDayStage(_ lang: AppLanguage) -> String { t("近 5 日阶段读盘", "5-Day Stage Summary", lang) }
        public static func rhythm5_20_60(_ lang: AppLanguage) -> String { t("短 / 中 / 长周期节奏", "5D / 20D / 60D Rhythm", lang) }
        public static func closingConfirmation(_ lang: AppLanguage) -> String { t("尾盘确认度", "Closing Confirmation", lang) }
        public static func rangePosition(_ lang: AppLanguage) -> String { t("20D / 60D 区间位置", "20D / 60D Range Position", lang) }
        public static func laneMixChart(_ lang: AppLanguage) -> String { t("三通道份额演变", "Lane Share Evolution", lang) }
        public static func compareSessions(_ lang: AppLanguage) -> String { t("交易日对比", "Compare Sessions", lang) }
    }

    // MARK: Intraday Lens

    public enum IntradayText: Sendable {
        public static func minuteHeatmapTitle(_ lang: AppLanguage) -> String { t("标的分时热力图", "Symbol Minute Heatmap", lang) }
        public static func minuteHeatmapSubtitle(_ lang: AppLanguage) -> String { t("Top 15 日内节奏，单位：万张合约。", "Top 15 intraday rhythm, unit: x10k contracts.", lang) }
        public static func hottestSymbol(_ lang: AppLanguage) -> String { t("最热标的", "Hottest symbol", lang) }
        public static func peakSlot(_ lang: AppLanguage) -> String { t("峰值时段", "Peak slot", lang) }
        public static func top3Focus(_ lang: AppLanguage) -> String { t("前三集中度", "Top3 focus", lang) }
        public static func openingLead(_ lang: AppLanguage) -> String { t("开盘领跑", "Opening lead", lang) }
        public static func middayHold(_ lang: AppLanguage) -> String { t("午盘承接", "Midday hold", lang) }
        public static func closingLift(_ lang: AppLanguage) -> String { t("尾盘抬升", "Closing lift", lang) }
        public static func relayPath(_ lang: AppLanguage) -> String { t("日内接力路径", "Intraday relay path", lang) }

        public static func vs20DTitle(_ lang: AppLanguage) -> String { t("日内对比 20 日均值", "Intraday vs 20D Avg", lang) }
        public static func vs20DSubtitle(_ lang: AppLanguage) -> String { t("已选交易日对比近 20 日同时段均值。", "Selected day against trailing 20-session bucket average.", lang) }
        public static func openingHour(_ lang: AppLanguage) -> String { t("开盘一小时", "Opening hour", lang) }
        public static func middayAbsorb(_ lang: AppLanguage) -> String { t("午盘承接", "Midday absorb", lang) }
        public static func closingHour(_ lang: AppLanguage) -> String { t("尾盘一小时", "Closing hour", lang) }
        public static func outlierBucket(_ lang: AppLanguage) -> String { t("异动时段", "Outlier bucket", lang) }
        public static func bucketPressureTape(_ lang: AppLanguage) -> String { t("时段压力带", "Bucket pressure tape", lang) }
        public static func sessionFingerprint(_ lang: AppLanguage) -> String { t("交易日指纹", "Session fingerprint", lang) }
        public static func riskRadar(_ lang: AppLanguage) -> String { t("日内风险雷达", "Intraday risk radar", lang) }
        public static func deviationTape(_ lang: AppLanguage) -> String { t("偏离分布带", "Deviation tape", lang) }
        public static func hotCoolCount(hot: Int, cool: Int, _ lang: AppLanguage) -> String {
            t("\(hot) 个放量时段，\(cool) 个降温时段", "\(hot) hot buckets, \(cool) cool buckets", lang)
        }
    }

    // MARK: Rotation Lens

    public enum RotationText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("标的轮动", "Symbol Rotation", lang) }
        public static func subtitle(_ lang: AppLanguage) -> String { t("标的对比其近 20 个交易日均值的升温与降温分布。", "Warming and cooling symbols versus their 20-session average.", lang) }
        public static func breadth(_ lang: AppLanguage) -> String { t("升温广度", "Breadth", lang) }
        public static func warmCool(_ lang: AppLanguage) -> String { t("升温 / 降温", "Warm / Cool", lang) }
        public static func topLeaders(_ lang: AppLanguage) -> String { t("领涨标杆", "Top leaders", lang) }
        public static func premiumLead(_ lang: AppLanguage) -> String { t("权利金领跑", "Premium lead", lang) }
        public static func callLead(_ lang: AppLanguage) -> String { t("Call 领跑", "Call lead", lang) }
        public static func putDefense(_ lang: AppLanguage) -> String { t("Put 防守", "Put defense", lang) }
        public static func rotationQuadrant(_ lang: AppLanguage) -> String { t("轮动象限", "Rotation quadrant", lang) }
        public static func quadrantGuide(_ lang: AppLanguage) -> String {
            t("右上象限代表量能与权利金双升温；左下代表双降温。", "Upper-right means volume and premium warming; lower-left means cooling.", lang)
        }
        public static func bothWarming(_ lang: AppLanguage) -> String { t("量价双升温", "Both warming", lang) }
        public static func premiumFirst(_ lang: AppLanguage) -> String { t("权利金先行", "Premium first", lang) }
        public static func volumeFirst(_ lang: AppLanguage) -> String { t("成交量先行", "Volume first", lang) }
        public static func bothCooling(_ lang: AppLanguage) -> String { t("量价双降温", "Both cooling", lang) }
        public static func capitalConfirmation(_ lang: AppLanguage) -> String { t("资金确认率", "Capital confirmation", lang) }
        public static func warmingList(_ lang: AppLanguage) -> String { t("升温榜", "Warming Leaders", lang) }
        public static func coolingList(_ lang: AppLanguage) -> String { t("降温榜", "Cooling Movers", lang) }
    }

    // MARK: Trading Calendar

    public enum TradingCalendarText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("交易日历", "Trading Calendar", lang) }
        public static func subtitle(_ lang: AppLanguage) -> String { t("已落地 576 个美股交易日（2024-05-17 至 2026-12-18）", "576 landed US trading sessions (2024-05-17 to 2026-12-18)", lang) }
        public static func jumpLatest(_ lang: AppLanguage) -> String { t("跳转最新交易日", "Jump to Latest", lang) }
        public static func marketHoliday(_ lang: AppLanguage) -> String { t("休市 / 无数据", "Holiday / No Data", lang) }
        public static func historicExtremes(_ lang: AppLanguage) -> String { t("历史极值日", "Historical Extremes", lang) }
    }

    // MARK: Massive.com Live API & Option Chain

    public enum MassiveAPIText: Sendable {
        public static func sectionTitle(_ lang: AppLanguage) -> String { t("实时数据源 · Massive.com", "Live Data · Massive.com", lang) }
        public static func modeBaseline(_ lang: AppLanguage) -> String { t("离线内置基线", "Embedded Baseline", lang) }
        public static func modeDirect(_ lang: AppLanguage) -> String { t("Massive.com 直连", "Massive.com Direct", lang) }
        public static func modeProxy(_ lang: AppLanguage) -> String { t("KZG 代理网关", "KZG Proxy Gateway", lang) }
        public static func apiKeyLabel(_ lang: AppLanguage) -> String { t("Massive API Key", "Massive API Key", lang) }
        public static func apiKeyPlaceholder(_ lang: AppLanguage) -> String { t("输入你的 Massive.com API Key", "Enter your Massive.com API key", lang) }
        public static func keychainNotice(_ lang: AppLanguage) -> String {
            t("密钥仅加密存储于本机 iOS 钥匙串（Keychain），绝不上传至第三方服务器。", "Stored exclusively in device iOS Keychain. Never transmitted to third-party servers.", lang)
        }
        public static func testConnection(_ lang: AppLanguage) -> String { t("测试连接", "Test Connection", lang) }
        public static func saveKey(_ lang: AppLanguage) -> String { t("保存至钥匙串", "Save to Keychain", lang) }
        public static func clearKey(_ lang: AppLanguage) -> String { t("清除密钥", "Clear Key", lang) }
        public static func optionChainTitle(_ lang: AppLanguage) -> String { t("实时期权链与希腊字母", "Live Option Chain & Greeks", lang) }
        public static func syncNow(_ lang: AppLanguage) -> String { t("立即同步", "Sync Now", lang) }
        public static func statusConnected(_ lang: AppLanguage) -> String { t("已连接实时快照", "Live Snapshot Connected", lang) }
        public static func statusBaselineFallback(_ lang: AppLanguage) -> String { t("当前使用内置基线快照", "Using Verified Baseline Snapshot", lang) }
    }

    // MARK: Strategy Payoff Lab

    public enum PayoffLabText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("期权策略盈亏实验室", "Strategy Payoff Lab", lang) }
        public static func subtitle(_ lang: AppLanguage) -> String { t("Black-Scholes 实时定价、希腊字母与到期盈亏曲线。", "Real-time Black-Scholes pricing, Greeks, and expiration payoff curve.", lang) }
        public static func addLeg(_ lang: AppLanguage) -> String { t("添加腿", "Add Leg", lang) }
        public static func maxProfit(_ lang: AppLanguage) -> String { t("最大盈利", "Max Profit", lang) }
        public static func maxLoss(_ lang: AppLanguage) -> String { t("最大亏损", "Max Loss", lang) }
        public static func breakeven(_ lang: AppLanguage) -> String { t("盈亏平衡点", "Breakeven", lang) }
        public static func unlimited(_ lang: AppLanguage) -> String { t("无限", "Unlimited", lang) }
        public static func impliedVol(_ lang: AppLanguage) -> String { t("隐含波动率 IV", "Implied Vol (IV)", lang) }
        public static func daysToExpiry(_ lang: AppLanguage) -> String { t("剩余到期天数", "Days to Expiry", lang) }
        public static func underlyingSpot(_ lang: AppLanguage) -> String { t("标的价格", "Underlying Spot", lang) }
    }

    // MARK: Settings & Personal Desk

    public enum SettingsText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("偏好设置与工作台", "Settings & Desk", lang) }
        public static func appearance(_ lang: AppLanguage) -> String { t("外观主题", "Appearance", lang) }
        public static func language(_ lang: AppLanguage) -> String { t("界面语言", "Language", lang) }
        public static func haptics(_ lang: AppLanguage) -> String { t("触觉反馈", "Tactile Haptics", lang) }
        public static func watchlists(_ lang: AppLanguage) -> String { t("自定义观察台", "Watchlist Desks", lang) }
        public static func alerts(_ lang: AppLanguage) -> String { t("本地异动规则", "Local Alert Rules", lang) }
        public static func notes(_ lang: AppLanguage) -> String { t("标的研报笔记", "Symbol Research Notes", lang) }
        public static func resetPreferences(_ lang: AppLanguage) -> String { t("重置本地偏好", "Reset Local Preferences", lang) }
        public static func resetConfirm(_ lang: AppLanguage) -> String {
            t("将恢复默认主题、语言并清空本地观察台与笔记，钥匙串 API Key 可单独清除。", "Restores default theme/language and clears local desks & notes. Keychain keys are managed separately.", lang)
        }
        public static func about(_ lang: AppLanguage) -> String { t("关于期权简报", "About OptionBrief", lang) }
    }

    // MARK: Export Sheet

    public enum ExportText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("导出期权分钟汇总日报", "Export Daily Minute Sheet", lang) }
        public static func formatPNG(_ lang: AppLanguage) -> String { t("高清长图 PNG", "High-DPI PNG Sheet", lang) }
        public static func formatPDF(_ lang: AppLanguage) -> String { t("矢量排版 PDF", "Archival Vector PDF", lang) }
        public static func shareSheet(_ lang: AppLanguage) -> String { t("分享 / 保存图片", "Share / Save Image", lang) }
        public static func copyDigest(_ lang: AppLanguage) -> String { t("复制文字简报", "Copy Text Digest", lang) }
        public static func copyJournalMarkdown(_ lang: AppLanguage) -> String { t("复制交易笔记 MD", "Copy Journal MD", lang) }
        public static func exportLanguage(_ lang: AppLanguage) -> String { t("导出语言", "Export Language", lang) }
        public static func exportedSuccess(_ lang: AppLanguage) -> String { t("日报已生成，可直接分享或保存", "Daily sheet ready to share or save", lang) }
    }

    // MARK: WidgetKit

    public enum WidgetsText: Sendable {
        public static func sessionWidgetName(_ lang: AppLanguage) -> String { t("期权简报 · 交易日总线", "OptionBrief · Session Tape", lang) }
        public static func sessionWidgetDesc(_ lang: AppLanguage) -> String { t("一眼掌握总成交量、权利金、CP 比与头部标的。", "Track total option volume, premium notional, CP ratio, and leading symbols.", lang) }
        public static func pulseWidgetName(_ lang: AppLanguage) -> String { t("日内节奏与升温榜", "Intraday Pulse & Movers", lang) }
        public static func pulseWidgetDesc(_ lang: AppLanguage) -> String { t("查看 13 时段量能柱状分布与异动标的。", "Inspect the 13-slot intraday distribution and warming leaders.", lang) }
        public static func lockScreenName(_ lang: AppLanguage) -> String { t("CP 情绪表盘", "CP Regime Gauge", lang) }
        public static func lockScreenDesc(_ lang: AppLanguage) -> String { t("锁屏直显当日美股期权 Call/Put 比与量能温度。", "Lock Screen readout for US options Call/Put ratio and volume heat.", lang) }
        public static func flowWidgetName(_ lang: AppLanguage) -> String { t("期权资金流快报", "OptionBrief · Flow Tape", lang) }
        public static func flowWidgetDesc(_ lang: AppLanguage) -> String { t("桌面直显当日 Top 3 机构期权资金流与权利金规模。", "Home Screen readout for top 3 institutional options flow prints and notional.", lang) }
    }

    // MARK: Changelog

    public enum ChangelogText: Sendable {
        public static func title(_ lang: AppLanguage) -> String { t("版本演进日志", "Version Changelog", lang) }
        public static func subtitle(_ lang: AppLanguage) -> String { t("仅记录经真实验证的实质性功能跃迁。", "Material, verified engineering milestones only.", lang) }
        public static func v100Summary(_ lang: AppLanguage) -> String {
            t(
                "完整复刻并升级 KZG Option House 六大视图（总览 / 日报 / 资金流 / 跨日 / 日内 / 轮动），内置 576 个交易日历史基线、双主题（象牙纸 / 黑曜绒）与中英双语。",
                "Complete native launch of all 6 KZG Option House lenses (Overview, Report, Flow, Cross-day, Intraday, Rotation) with 576-session embedded baseline, Warm Ivory / Obsidian Dark themes, and ZH/EN localization.",
                lang
            )
        }
        public static func v110Summary(_ lang: AppLanguage) -> String {
            t(
                "v1.10 首发正式版：涵盖做市商期权曲面（OI 墙 / 净 GEX / IV 微笑）、IV/DTE 盈亏实验室、1080×1350 标的分享卡、WidgetKit 2.0 资金流小组件、WCAG AA 对比度校准与全链路红队安全验证。",
                "Inaugural v1.10 release: Market-Maker Option Chain Surface (OI Walls / Net GEX / IV Smile), Payoff IV/DTE scenario sliders, 1080x1350 Symbol Share Cards, WidgetKit 2.0 Flow widget, WCAG AA contrast calibration, and full red-team verification.",
                lang
            )
        }
    }

    // MARK: Common Helpers

    public enum CommonText: Sendable {
        public static func tenKUnit(_ lang: AppLanguage) -> String { t("万", "x10k", lang) }
        public static func vsPrev(_ lang: AppLanguage) -> String { t("较前日", "vs prev", lang) }
        public static func vs20D(_ lang: AppLanguage) -> String { t("vs 20D", "vs 20D", lang) }
        public static func leadersPrefix(_ lang: AppLanguage) -> String { t("头部", "leaders", lang) }
        public static func close(_ lang: AppLanguage) -> String { t("关闭", "Close", lang) }
        public static func done(_ lang: AppLanguage) -> String { t("完成", "Done", lang) }
        public static func cancel(_ lang: AppLanguage) -> String { t("取消", "Cancel", lang) }
        public static func save(_ lang: AppLanguage) -> String { t("保存", "Save", lang) }
        public static func delete(_ lang: AppLanguage) -> String { t("删除", "Delete", lang) }
        public static func reset(_ lang: AppLanguage) -> String { t("重置", "Reset", lang) }
        public static func search(_ lang: AppLanguage) -> String { t("搜索标的", "Search symbols", lang) }
        public static func liveBadge(_ lang: AppLanguage) -> String { t("实时", "LIVE", lang) }
        public static func baselineBadge(_ lang: AppLanguage) -> String { t("基线", "BASELINE", lang) }

        public static func highRank(rank: Int, total: Int, _ lang: AppLanguage) -> String {
            t("高位 #\(rank) / \(total)", "high rank #\(rank) / \(total)", lang)
        }
    }
}
