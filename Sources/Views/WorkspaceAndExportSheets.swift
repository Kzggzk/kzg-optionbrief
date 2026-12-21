import Foundation
import SwiftUI
import UIKit

// MARK: - 1. MassiveSettingsSheet (Live Data Source, Keychain API Key, Preferences & Reset)

@MainActor
public struct MassiveSettingsSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var apiKeyDraft: String = ""
    @State private var proxyURLDraft: String = ""
    @State private var showResetConfirmation: Bool = false
    @State private var showClearKeyConfirmation: Bool = false

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    dataSourceModeSection
                    massiveKeychainSection
                    kzgProxySection
                    connectionTestSection
                    displayPreferencesSection
                    workspaceAndResetSection
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 14)
                .padding(.vertical, 14)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.SettingsText.title(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("settings_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .onAppear {
            proxyURLDraft = viewModel.configuredProxyURL
        }
        .confirmationDialog(
            L10n.SettingsText.resetPreferences(lang),
            isPresented: $showResetConfirmation,
            titleVisibility: .visible
        ) {
            Button(L10n.SettingsText.resetPreferences(lang), role: .destructive) {
                viewModel.resetAllLocalPreferences()
            }
            Button(L10n.CommonText.cancel(lang), role: .cancel) {}
        } message: {
            Text(L10n.SettingsText.resetConfirm(lang))
        }
        .confirmationDialog(
            L10n.MassiveAPIText.clearKey(lang),
            isPresented: $showClearKeyConfirmation,
            titleVisibility: .visible
        ) {
            Button(L10n.MassiveAPIText.clearKey(lang), role: .destructive) {
                apiKeyDraft = ""
                _ = viewModel.clearMassiveAPIKey()
            }
            Button(L10n.CommonText.cancel(lang), role: .cancel) {}
        } message: {
            Text(L10n.t("将从本机 iOS 钥匙串永久移除已保存的 Massive API Key。", "Permanently removes your saved Massive API key from device Keychain.", lang))
        }
        .accessibilityIdentifier("massive_settings_sheet")
    }

    // MARK: Data Source Mode

    private var dataSourceModeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.MassiveAPIText.sectionTitle(lang))
                    .font(OptionTypography.sheetTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                EditorialBadge(
                    viewModel.liveStatus.badgeText(language: lang),
                    tone: viewModel.liveStatus.isLive ? .positive : .gold,
                    isMonospaced: true
                )
            }

            Text(viewModel.liveStatus.detailText(language: lang))
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkSecondary)

            VStack(spacing: 8) {
                sourceModeCard(
                    mode: .embeddedBaseline,
                    title: L10n.MassiveAPIText.modeBaseline(lang),
                    subtitle: L10n.t("内置 576 交易日离线归档 (2024-05-17 → 2026-12-18)，零网络依赖。", "Built-in 576-session offline archive (2024-05-17 to 2026-12-18), zero network dependency.", lang),
                    icon: "internaldrive",
                    id: "settings_mode_baseline"
                )
                sourceModeCard(
                    mode: .massiveDirect,
                    title: L10n.MassiveAPIText.modeDirect(lang),
                    subtitle: L10n.t("使用本机钥匙串中的个人 Massive.com API Key 直连实时期权链。", "Direct live option chains using your personal Massive.com key stored in Keychain.", lang),
                    icon: "bolt.horizontal.circle",
                    id: "settings_mode_direct"
                )
                sourceModeCard(
                    mode: .kzgProxy,
                    title: L10n.MassiveAPIText.modeProxy(lang),
                    subtitle: L10n.t("通过自建 KZG 安全中继网关拉取聚合快照，无需在手机端输入密钥。", "Connects to your KZG Cloud Proxy endpoint without storing an API key on device.", lang),
                    icon: "network.badge.shield.half.filled",
                    id: "settings_mode_proxy"
                )
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private func sourceModeCard(
        mode: DataSourceMode,
        title: String,
        subtitle: String,
        icon: String,
        id: String
    ) -> some View {
        let isSelected = viewModel.dataSourceMode == mode
        return Button {
            HapticsManager.shared.playFilterToggle()
            viewModel.dataSourceMode = mode
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isSelected ? palette.accentGold : palette.inkMuted)
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(OptionTypography.cardTitle)
                        .foregroundStyle(palette.inkPrimary)
                    Text(subtitle)
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
            }
            .padding(11)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isSelected ? palette.surfaceElevated : palette.canvas.opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isSelected ? palette.accentGold : palette.hairline, lineWidth: isSelected ? 1.3 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    // MARK: Keychain API Key

    private var massiveKeychainSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.MassiveAPIText.apiKeyLabel(lang))
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                EditorialBadge(
                    viewModel.hasMassiveAPIKey
                        ? L10n.t("钥匙串已存", "Saved in Keychain", lang)
                        : L10n.t("未配置", "Not Set", lang),
                    tone: viewModel.hasMassiveAPIKey ? .positive : .neutral,
                    systemImage: viewModel.hasMassiveAPIKey ? "lock.shield.fill" : "key"
                )
            }

            SecureField(L10n.MassiveAPIText.apiKeyPlaceholder(lang), text: $apiKeyDraft)
                .font(OptionTypography.monoTable)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                )
                .accessibilityIdentifier("settings_apikey_field")

            HStack(spacing: 8) {
                Button {
                    let trimmed = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard trimmed.isEmpty == false else { return }
                    if viewModel.saveMassiveAPIKey(trimmed) {
                        apiKeyDraft = ""
                    }
                } label: {
                    Text(L10n.MassiveAPIText.saveKey(lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.accentGoldInk)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.accentGold))
                }
                .buttonStyle(.plain)
                .disabled(apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("settings_save_key_btn")

                if viewModel.hasMassiveAPIKey {
                    Button {
                        showClearKeyConfirmation = true
                    } label: {
                        Text(L10n.MassiveAPIText.clearKey(lang))
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.negativeCrimson)
                            .padding(.horizontal, 14)
                            .frame(minHeight: OptionTheme.minHitTarget)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(palette.negativeCrimson.opacity(0.12))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings_delete_key_btn")
                }
            }

            Text(L10n.MassiveAPIText.keychainNotice(lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
        }
        .editorialCard(accent: .cobalt, padding: 14)
    }

    // MARK: KZG Proxy URL

    private var kzgProxySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("KZG 代理网关地址", "KZG Cloud Proxy URL", lang))
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.inkPrimary)
                Spacer()
                if viewModel.configuredProxyURL.isEmpty == false {
                    EditorialBadge(L10n.t("已配置", "Configured", lang), tone: .gold)
                }
            }

            TextField("https://proxy.example.com", text: $proxyURLDraft)
                .font(OptionTypography.monoTable)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.hairlineStrong, lineWidth: 1))
                .accessibilityIdentifier("settings_proxy_url_field")

            HStack(spacing: 8) {
                Button {
                    _ = viewModel.saveProxyURL(proxyURLDraft)
                } label: {
                    Text(L10n.t("保存代理地址", "Save Proxy URL", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.inkPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 40)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.hairlineStrong, lineWidth: 1))
                }
                .buttonStyle(.plain)

                if viewModel.configuredProxyURL.isEmpty == false {
                    Button {
                        proxyURLDraft = ""
                        _ = viewModel.clearProxyURL()
                    } label: {
                        Text(L10n.CommonText.delete(lang))
                            .font(OptionTypography.eyebrow)
                            .foregroundStyle(palette.negativeCrimson)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 40)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.negativeCrimson.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .editorialCard(accent: .none, padding: 14)
    }

    // MARK: Test Connection & Sync

    private var connectionTestSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Task {
                    let keyOverride = apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    let proxyOverride = proxyURLDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    let test = await viewModel.testLiveConnection(
                        mode: viewModel.dataSourceMode,
                        apiKeyInput: keyOverride.isEmpty ? nil : keyOverride,
                        proxyURLInput: proxyOverride.isEmpty ? nil : proxyOverride
                    )
                    if test.isSuccess && viewModel.dataSourceMode.isLive {
                        await viewModel.refreshLiveData()
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isTestingConnection || viewModel.isRefreshing {
                        ProgressView()
                            .tint(palette.accentGoldInk)
                    } else {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .bold))
                    }
                    Text(L10n.t("测试连接并同步行情", "Test Connection & Sync", lang))
                        .font(OptionTypography.cardTitle)
                }
                .foregroundStyle(palette.accentGoldInk)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 48)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.accentGold)
                )
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isTestingConnection || viewModel.isRefreshing)
            .accessibilityIdentifier("settings_test_sync_btn")

            if let result = viewModel.lastConnectionTest {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        EditorialBadge(
                            result.isSuccess
                                ? L10n.t("连接成功", "CONNECTED", lang)
                                : L10n.t("连接异常", "FAILED", lang),
                            tone: result.isSuccess ? .positive : .bullish,
                            systemImage: result.isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                        )
                        Text(result.upstreamHost)
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                        Spacer()
                        Text("\(result.latencyMs)ms")
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(palette.inkPrimary)
                    }

                    Text(isChinese ? result.messageZH : result.messageEN)
                        .font(OptionTypography.caption)
                        .foregroundStyle(palette.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(result.isSuccess ? palette.positiveEmerald.opacity(0.10) : palette.bullishTint)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(result.isSuccess ? palette.positiveEmerald.opacity(0.35) : palette.bullishTerracotta.opacity(0.35), lineWidth: 1)
                )
            }
        }
    }

    // MARK: Display Preferences (Theme, Language, Haptics, Watermark)

    private var displayPreferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.t("视觉与编辑偏好", "APPEARANCE & PREFERENCES", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            // Theme Mode
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.SettingsText.appearance(lang))
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(palette.inkPrimary)
                HStack(spacing: 8) {
                    ForEach(OptionThemeMode.allCases) { mode in
                        let selected = viewModel.themeMode == mode
                        Button {
                            HapticsManager.shared.playLensSwitch()
                            viewModel.themeMode = mode
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mode.symbolName)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(mode.title(for: lang))
                                    .font(OptionTypography.eyebrow)
                                    .lineLimit(1)
                            }
                            .foregroundStyle(selected ? palette.accentGoldInk : palette.inkSecondary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 38)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(selected ? palette.accentGold : palette.surfaceElevated))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("settings_theme_\(mode.rawValue)")
                    }
                }
            }

            HairlineDivider()

            // Language
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.SettingsText.language(lang))
                    .font(OptionTypography.bodyMedium)
                    .foregroundStyle(palette.inkPrimary)
                HStack(spacing: 8) {
                    ForEach(AppLanguage.allCases) { option in
                        let selected = viewModel.language == option
                        Button {
                            HapticsManager.shared.playLensSwitch()
                            viewModel.language = option
                        } label: {
                            Text(option.displayName)
                                .font(OptionTypography.eyebrow)
                                .foregroundStyle(selected ? palette.accentGoldInk : palette.inkSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 38)
                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(selected ? palette.accentGold : palette.surfaceElevated))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("settings_lang_\(option.rawValue)")
                    }
                }
            }

            HairlineDivider()

            Toggle(isOn: $viewModel.hapticsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.SettingsText.haptics(lang))
                        .font(OptionTypography.bodyMedium)
                        .foregroundStyle(palette.inkPrimary)
                    Text(L10n.t("时间轴刻度、曲线拖动与卡片点击提供细腻触觉反馈。", "Tactile ticks on timeline scrub, chart crosshairs, and focus actions.", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }
            }
            .tint(palette.accentGold)

            HairlineDivider()

            Toggle(isOn: $viewModel.kzgWatermarkEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("导出研报 KZG 水印", "KZG Monograph Watermark", lang))
                        .font(OptionTypography.bodyMedium)
                        .foregroundStyle(palette.inkPrimary)
                    Text(L10n.t("在 PNG 日报长图与 3 页 PDF 中保留 KZG 印章与落款。", "Includes KZG seal and editorial attribution on exported PNG/PDF reports.", lang))
                        .font(OptionTypography.micro)
                        .foregroundStyle(palette.inkMuted)
                }
            }
            .tint(palette.accentGold)
        }
        .editorialCard(accent: .none, padding: 14)
    }

    // MARK: Changelog, Disclaimer & Reset

    private var workspaceAndResetSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                viewModel.openChangelog()
            } label: {
                HStack {
                    Image(systemName: "clock.badge.checkmark")
                        .foregroundStyle(palette.accentGold)
                    Text(L10n.ChangelogText.title(lang))
                        .font(OptionTypography.bodyMedium)
                        .foregroundStyle(palette.inkPrimary)
                    Spacer()
                    EditorialBadge(
                        "v\(viewModel.changelog.first?.version ?? "1.10")",
                        tone: .gold,
                        isMonospaced: true
                    )
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.inkMuted)
                }
                .frame(minHeight: OptionTheme.minHitTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings_changelog_btn")

            HairlineDivider()

            Text(L10n.BrandText.disclaimer(lang))
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                showResetConfirmation = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                    Text(L10n.SettingsText.resetPreferences(lang))
                        .font(OptionTypography.eyebrow)
                }
                .foregroundStyle(palette.negativeCrimson)
                .frame(maxWidth: .infinity)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.negativeCrimson.opacity(0.10))
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings_reset_btn")
        }
        .editorialCard(accent: .none, padding: 14)
    }
}

// MARK: - 2. ExportStudioSheet (Export Studio 2.0 — Daily PNG, 3-Page Vector PDF & 1080×1350 Symbol Card)

private struct ExportSharePayload: Identifiable, Sendable {
    let id = UUID()
    let fileURL: URL
}

private enum ExportStudioPreviewMode: String, CaseIterable, Identifiable, Sendable {
    case dailySheet = "sheet"
    case monographPDF = "pdf"
    case symbolCard = "card"

    var id: String { rawValue }

    var accessibilityID: String {
        switch self {
        case .dailySheet: return "export_preview_sheet"
        case .monographPDF: return "export_preview_pdf"
        case .symbolCard: return "export_preview_card"
        }
    }

    var systemImage: String {
        switch self {
        case .dailySheet: return "doc.text.image"
        case .monographPDF: return "doc.richtext"
        case .symbolCard: return "photo.artframe"
        }
    }

    func title(for language: AppLanguage) -> String {
        switch self {
        case .dailySheet: return L10n.t("日报长图", "Daily PNG", language)
        case .monographPDF: return L10n.t("3页研报", "3-Page PDF", language)
        case .symbolCard: return L10n.t("标的分享卡", "Symbol Card", language)
        }
    }
}

private enum ExportPDFPreviewPage: Int, CaseIterable, Identifiable, Sendable {
    case page1 = 1
    case page2 = 2
    case page3 = 3

    var id: Int { rawValue }

    var accessibilityID: String {
        "export_pdf_page_\(rawValue)"
    }

    func shortTitle(for language: AppLanguage) -> String {
        switch self {
        case .page1: return L10n.t("P1 · 总线", "P1 · Tape", language)
        case .page2: return L10n.t("P2 · 资金流", "P2 · Flow", language)
        case .page3: return L10n.t("P3 · 轮动", "P3 · Rotation", language)
        }
    }

    func fullTitle(for language: AppLanguage) -> String {
        switch self {
        case .page1: return L10n.t("第 1 页 · 交易日总线与每日分钟简报", "Page 1 · Session Tape & Daily Sheet", language)
        case .page2: return L10n.t("第 2 页 · 期权资金流与日内风险雷达", "Page 2 · Options Flow & Intraday Risk Radar", language)
        case .page3: return L10n.t("第 3 页 · 跨日趋势与四象限轮动分布", "Page 3 · Cross-Day Trends & 4-Quadrant Rotation", language)
        }
    }
}

@MainActor
public struct ExportStudioSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var previewMode: ExportStudioPreviewMode = .dailySheet
    @State private var selectedPDFPage: ExportPDFPreviewPage = .page1
    @State private var selectedCardSymbol: String = "NVDA"
    @State private var exportLanguage: AppLanguage = .zhHans
    @State private var customBriefingNote: String = ""
    @State private var previewImage: UIImage? = nil
    @State private var symbolCardPreviewImage: UIImage? = nil
    @State private var isRenderingPreview: Bool = false
    @State private var isRenderingCardPreview: Bool = false
    @State private var isExporting: Bool = false
    @State private var sharePayload: ExportSharePayload? = nil
    @State private var statusBanner: String? = nil
    @State private var lastRenderedCardBaseKey: String = ""

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isExportZH: Bool {
        exportLanguage == .zhHans
    }

    private var trimmedCustomNote: String? {
        let cleaned = customBriefingNote.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    private var resolvedCardRow: DailyOptionTickerRow {
        let trimmed = selectedCardSymbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if trimmed.isEmpty == false, let matched = viewModel.snapshot.row(for: trimmed) {
            return matched
        }
        if let focused = viewModel.focusedTickerRow {
            return focused
        }
        if let firstStock = viewModel.snapshot.stockRows.first {
            return firstStock
        }
        if let firstIndex = viewModel.snapshot.indexRows.first {
            return firstIndex
        }
        return EmbeddedOptionBaseline.defaultSnapshot().indexRows[0]
    }

    private var quickCardSymbols: [String] {
        var ordered: [String] = []
        var seen: Set<String> = []
        var candidates: [String] = [
            selectedCardSymbol.uppercased(),
            viewModel.focusedSymbol.uppercased()
        ]
        candidates.append(contentsOf: viewModel.snapshot.stockRows.prefix(5).map(\.symbol))
        candidates.append(contentsOf: viewModel.snapshot.indexRows.prefix(2).map(\.symbol))
        candidates.append(contentsOf: viewModel.snapshot.etfRows.prefix(2).map(\.symbol))
        for sym in candidates {
            let clean = sym.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard clean.isEmpty == false, seen.contains(clean) == false else { continue }
            guard viewModel.snapshot.row(for: clean) != nil else { continue }
            seen.insert(clean)
            ordered.append(clean)
            if ordered.count >= 8 { break }
        }
        return ordered
    }

    private var sheetPreviewKey: String {
        "\(viewModel.snapshot.dateISO)_\(exportLanguage.rawValue)_\(viewModel.kzgWatermarkEnabled)"
    }

    private var cardPreviewBaseKey: String {
        "\(viewModel.snapshot.dateISO)_\(resolvedCardRow.symbol)_\(exportLanguage.rawValue)_\(viewModel.kzgWatermarkEnabled)"
    }

    private var cardPreviewKey: String {
        "\(previewMode.rawValue)_\(cardPreviewBaseKey)_\(trimmedCustomNote ?? "")"
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    previewModeSwitcher
                    optionsAndNoteCard
                    actionsCard
                    if let banner = statusBanner {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(palette.positiveEmerald)
                            Text(banner)
                                .font(OptionTypography.caption)
                                .foregroundStyle(palette.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }
                        .padding(11)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.positiveEmerald.opacity(0.12)))
                    }
                    activePreviewSection
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 14)
                .padding(.vertical, 12)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.ExportText.title(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("export_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .onAppear {
            exportLanguage = viewModel.language
            selectedCardSymbol = viewModel.focusedTickerRow?.symbol ?? viewModel.focusedSymbol
        }
        .task(id: sheetPreviewKey) {
            await renderPreview()
        }
        .task(id: cardPreviewKey) {
            guard previewMode == .symbolCard else { return }
            await renderSymbolCardPreview()
        }
        .sheet(item: $sharePayload) { payload in
            ExportActivityShareSheet(items: [payload.fileURL])
                .ignoresSafeArea()
        }
        .accessibilityIdentifier("export_studio_sheet")
    }

    // MARK: 3-Mode Preview Switcher

    private var previewModeSwitcher: some View {
        HStack(spacing: 6) {
            ForEach(ExportStudioPreviewMode.allCases) { mode in
                let isSelected = previewMode == mode
                Button {
                    HapticsManager.shared.playLensSwitch()
                    withAnimation(OptionTheme.snappySpring) {
                        previewMode = mode
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: mode.systemImage)
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(mode.title(for: lang))
                            .font(OptionTypography.eyebrow)
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
                    }
                    .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(isSelected ? palette.accentGold : palette.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(isSelected ? palette.accentGold : palette.hairlineStrong, lineWidth: isSelected ? 1.2 : 0.9)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(mode.accessibilityID)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    // MARK: Export Language, KZG Seal & Custom Briefing Note

    private var optionsAndNoteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(L10n.ExportText.exportLanguage(lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    ForEach(AppLanguage.allCases) { option in
                        let selected = exportLanguage == option
                        Button {
                            HapticsManager.shared.playFilterToggle()
                            exportLanguage = option
                        } label: {
                            Text(option == .zhHans ? "中文" : "EN")
                                .font(OptionTypography.eyebrow)
                                .foregroundStyle(selected ? palette.accentGoldInk : palette.inkSecondary)
                                .padding(.horizontal, 11)
                                .frame(minHeight: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(selected ? palette.accentGold : palette.surfaceElevated)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    HapticsManager.shared.playFilterToggle()
                    viewModel.kzgWatermarkEnabled.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.kzgWatermarkEnabled ? "checkmark.seal.fill" : "seal")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text(L10n.t("KZG 印章", "KZG Seal", lang))
                            .font(OptionTypography.eyebrow)
                            .lineLimit(1)
                    }
                    .foregroundStyle(viewModel.kzgWatermarkEnabled ? (palette.isDark ? palette.accentGold : palette.accentGoldSoft) : palette.inkMuted)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(viewModel.kzgWatermarkEnabled ? palette.accentGold.opacity(palette.isDark ? 0.18 : 0.14) : palette.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(viewModel.kzgWatermarkEnabled ? palette.goldHairline : palette.hairline, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            HairlineDivider()

            HStack(spacing: 8) {
                Image(systemName: "quote.bubble")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.accentGold)

                TextField(
                    L10n.t("自定义简报批注（可选，印于分享卡 / PDF 封面）", "Custom briefing note (stamped on Card & PDF cover)", lang),
                    text: $customBriefingNote
                )
                .font(OptionTypography.caption)
                .foregroundStyle(palette.inkPrimary)
                .submitLabel(.done)
                .accessibilityIdentifier("export_custom_note_field")

                if customBriefingNote.isEmpty == false {
                    Button {
                        customBriefingNote = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(palette.inkMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(trimmedCustomNote == nil ? palette.hairline : palette.goldHairline, lineWidth: 1)
            )
        }
        .editorialCard(accent: .gold, padding: 12)
    }

    // MARK: Primary & Secondary Export Action Buttons

    private var actionsCard: some View {
        VStack(spacing: 8) {
            switch previewMode {
            case .dailySheet:
                primaryExportButton(
                    title: L10n.t("导出高清日报长图 PNG", "Export High-DPI PNG", lang),
                    icon: "photo.badge.arrow.down",
                    id: "export_png_btn"
                ) {
                    Task { await exportPNG() }
                }

                HStack(spacing: 8) {
                    secondaryExportButton(
                        title: L10n.t("导出 3 页 PDF 研报", "Export 3-Page PDF", lang),
                        icon: "doc.richtext",
                        isGoldBorder: true,
                        id: "export_pdf_btn"
                    ) {
                        Task { await exportPDF() }
                    }
                    copyDigestButton
                }

            case .monographPDF:
                primaryExportButton(
                    title: L10n.t("导出 3 页矢量 PDF 研报", "Export 3-Page Vector PDF", lang),
                    icon: "doc.richtext",
                    id: "export_pdf_btn"
                ) {
                    Task { await exportPDF() }
                }

                HStack(spacing: 8) {
                    secondaryExportButton(
                        title: L10n.t("导出日报长图 PNG", "Export Daily PNG", lang),
                        icon: "photo.badge.arrow.down",
                        isGoldBorder: true,
                        id: "export_png_btn"
                    ) {
                        Task { await exportPNG() }
                    }
                    copyDigestButton
                }

            case .symbolCard:
                primaryExportButton(
                    title: L10n.t("导出 \(resolvedCardRow.symbol) 标的分享卡 PNG", "Export \(resolvedCardRow.symbol) Symbol Card PNG", lang),
                    icon: "square.and.arrow.up",
                    id: "export_symbol_card_btn"
                ) {
                    Task { await exportSymbolCardPNG() }
                }

                HStack(spacing: 8) {
                    secondaryExportButton(
                        title: L10n.t("导出 3 页 PDF", "Export 3-Page PDF", lang),
                        icon: "doc.richtext",
                        isGoldBorder: true,
                        id: "export_pdf_btn"
                    ) {
                        Task { await exportPDF() }
                    }
                    copyDigestButton
                }
            }

            journalMarkdownRow
        }
    }

    private func primaryExportButton(
        title: String,
        icon: String,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isExporting {
                    ProgressView().tint(palette.accentGoldInk)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(OptionTypography.cardTitle)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }
            .foregroundStyle(palette.accentGoldInk)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 46)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.accentGold))
        }
        .buttonStyle(.plain)
        .disabled(isExporting)
        .accessibilityIdentifier(id)
    }

    private func secondaryExportButton(
        title: String,
        icon: String,
        isGoldBorder: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(title)
                    .font(OptionTypography.eyebrow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .foregroundStyle(palette.inkPrimary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.card))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isGoldBorder ? palette.goldHairline : palette.hairlineStrong, lineWidth: isGoldBorder ? 1.1 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isExporting)
        .accessibilityIdentifier(id)
    }

    private var copyDigestButton: some View {
        Button {
            let baseDigest = viewModel.textDigest(language: exportLanguage)
            let finalDigest: String
            if let note = trimmedCustomNote {
                finalDigest = "[\(L10n.t("简报批注", "Briefing Note", exportLanguage))] \(note)\n\n\(baseDigest)"
            } else {
                finalDigest = baseDigest
            }
            UIPasteboard.general.string = finalDigest
            HapticsManager.shared.playExportSuccess()
            statusBanner = L10n.t("文字简报已复制到剪贴板", "Text digest copied to clipboard", lang)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 12.5, weight: .semibold))
                Text(L10n.ExportText.copyDigest(lang))
                    .font(OptionTypography.eyebrow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .foregroundStyle(palette.inkPrimary)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(minHeight: OptionTheme.minHitTarget)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.card))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(palette.hairlineStrong, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("export_copy_digest_btn")
    }

    private var journalMarkdownRow: some View {
        HStack(spacing: 8) {
            Button {
                copyTradingJournalMarkdown()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(palette.accentGold)
                    Text(L10n.t("复制交易笔记 Markdown", "Copy Journal MD", lang))
                        .font(OptionTypography.eyebrow)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .foregroundStyle(palette.inkPrimary)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.card))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(palette.goldHairline, lineWidth: 1.1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("export_journal_md_btn")

            Button {
                shareTradingJournalMarkdownFile()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 12, weight: .semibold))
                    Text(L10n.t("分享 .md", "Share .md", lang))
                        .font(OptionTypography.eyebrow)
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                }
                .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(palette.goldHairline, lineWidth: 1.0)
                )
                .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("export_journal_md_share_btn")
        }
    }

    private func resolvedTradingJournalMarkdown() -> String {
        let base = viewModel.tradingJournalMarkdown(language: exportLanguage)
        if let note = trimmedCustomNote {
            let prefix = isExportZH ? "> **简报批注：** \(note)" : "> **Briefing Note:** \(note)"
            return "\(prefix)\n\n\(base)"
        }
        return base
    }

    private func copyTradingJournalMarkdown() {
        let markdown = resolvedTradingJournalMarkdown()
        UIPasteboard.general.string = markdown
        HapticsManager.shared.playExportSuccess()
        statusBanner = L10n.t("交易笔记 Markdown 已复制到剪贴板", "Trading journal Markdown copied to clipboard", lang)
    }

    private func shareTradingJournalMarkdownFile() {
        let markdown = resolvedTradingJournalMarkdown()
        let slug = isExportZH ? "zh" : "en"
        let filename = "kzg-option-house-journal-\(viewModel.snapshot.dateISO)-\(slug).md"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try markdown.write(to: url, atomically: true, encoding: .utf8)
            UIPasteboard.general.string = markdown
            HapticsManager.shared.playExportSuccess()
            statusBanner = L10n.t("交易笔记 .md 已生成并复制，可直接分享至 Obsidian / Notion", "Trading journal .md ready to share & copied", lang)
            sharePayload = ExportSharePayload(fileURL: url)
        } catch {
            HapticsManager.shared.playError()
            statusBanner = error.localizedDescription
        }
    }

    // MARK: Active Live Preview Area (Daily PNG / 3-Page PDF / 1080×1350 Symbol Card)

    @ViewBuilder
    private var activePreviewSection: some View {
        switch previewMode {
        case .dailySheet:
            dailySheetPreviewCard
        case .monographPDF:
            pdfMonographPreviewCard
        case .symbolCard:
            symbolCardPreviewSection
        }
    }

    // Mode 1: Existing Live 1120pt KZG Daily Sheet Preview

    private var dailySheetPreviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("日报长图实时预览", "LIVE DAILY SHEET PREVIEW", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                EditorialBadge("1120pt · \(viewModel.snapshot.dateISO)", tone: .neutral, isMonospaced: true)
            }

            ZStack {
                if let image = previewImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(palette.hairlineStrong, lineWidth: 1)
                        )
                } else {
                    HStack(spacing: 10) {
                        ProgressView().tint(palette.accentGold)
                        Text(L10n.t("正在排版渲染高清样张...", "Rendering archival sheet preview...", lang))
                            .font(OptionTypography.caption)
                            .foregroundStyle(palette.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                }

                if isRenderingPreview && previewImage != nil {
                    VStack {
                        HStack {
                            Spacer()
                            ProgressView()
                                .tint(palette.accentGold)
                                .padding(8)
                                .background(Circle().fill(palette.card.opacity(0.90)))
                        }
                        Spacer()
                    }
                    .padding(10)
                }
            }
        }
        .editorialCard(accent: .none, padding: 14)
    }

    // Mode 2: Interactive 3-Page Vector PDF Visual Summary Preview Cards

    private var pdfMonographPreviewCard: some View {
        let snap = viewModel.snapshot
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.t("3 页矢量研报实时预览", "3-PAGE VECTOR PDF PREVIEW", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                EditorialBadge("US Letter · 3P", tone: .gold, isMonospaced: true)
            }

            // Interactive Page 1 / Page 2 / Page 3 Picker Pills
            HStack(spacing: 6) {
                ForEach(ExportPDFPreviewPage.allCases) { page in
                    let isSelected = selectedPDFPage == page
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(OptionTheme.snappySpring) {
                            selectedPDFPage = page
                        }
                    } label: {
                        Text(page.shortTitle(for: lang))
                            .font(OptionTypography.monoContract)
                            .foregroundStyle(isSelected ? palette.accentGoldInk : palette.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(isSelected ? palette.accentGold : palette.surfaceElevated)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(page.accessibilityID)
                }
            }

            // Archival Light-Paper Print Proof Frame
            VStack(alignment: .leading, spacing: 10) {
                pdfProofHeader(page: selectedPDFPage, dateISO: snap.dateISO)

                switch selectedPDFPage {
                case .page1:
                    pdfPage1Proof(snapshot: snap)
                case .page2:
                    pdfPage2Proof(snapshot: snap)
                case .page3:
                    pdfPage3Proof(snapshot: snap)
                }

                pdfProofFooter
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(OptionTheme.sheetPaper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(palette.goldHairline, lineWidth: 1.1)
            )
            .shadow(color: palette.cardShadow, radius: 6, x: 0, y: 3)

            // 3-Page Interactive Directory Index
            VStack(spacing: 6) {
                ForEach(ExportPDFPreviewPage.allCases) { page in
                    let isActive = selectedPDFPage == page
                    Button {
                        HapticsManager.shared.playSelection()
                        withAnimation(OptionTheme.snappySpring) {
                            selectedPDFPage = page
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text("P\(page.rawValue)")
                                .font(OptionTypography.monoTableBold)
                                .foregroundStyle(isActive ? palette.accentGoldInk : palette.inkSecondary)
                                .frame(width: 28, height: 22)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(isActive ? palette.accentGold : palette.surfaceElevated)
                                )
                            Text(page.fullTitle(for: lang))
                                .font(OptionTypography.caption)
                                .foregroundStyle(isActive ? palette.inkPrimary : palette.inkSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Image(systemName: isActive ? "checkmark.circle.fill" : "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(isActive ? palette.accentGold : palette.inkMuted)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isActive ? palette.accentGold.opacity(palette.isDark ? 0.14 : 0.10) : palette.surfaceElevated.opacity(0.6))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private func pdfProofHeader(page: ExportPDFPreviewPage, dateISO: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.kzgWatermarkEnabled ? "KZG OPTION HOUSE · \(dateISO)" : "OPTIONBRIEF · \(dateISO)")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(OptionTheme.sheetInk)
                    Text(page.fullTitle(for: exportLanguage))
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(OptionTheme.sheetSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                if viewModel.kzgWatermarkEnabled {
                    Text("KZG")
                        .font(.system(size: 10, weight: .bold, design: .serif))
                        .foregroundStyle(OptionTheme.sheetInk)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(OptionTheme.sheetRule, lineWidth: 1)
                        )
                } else {
                    Text("P\(page.rawValue)/3")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(OptionTheme.sheetSecondary)
                }
            }
            Rectangle()
                .fill(OptionTheme.sheetRule)
                .frame(height: 1)
                .frame(maxWidth: .infinity)
        }
    }

    private var pdfProofFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            Rectangle()
                .fill(OptionTheme.sheetRule)
                .frame(height: 0.8)
                .frame(maxWidth: .infinity)
            HStack {
                Text(L10n.t("矢量排版 · 仅供微观结构研究", "Vector PDF · Microstructure research only", exportLanguage))
                    .font(.system(size: 8.5, weight: .regular))
                    .foregroundStyle(OptionTheme.sheetSecondary)
                    .lineLimit(1)
                Spacer()
                if viewModel.kzgWatermarkEnabled {
                    Text("KZG Option House")
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(Color(hex: 0xB68834))
                }
            }
        }
    }

    private func pdfPage1Proof(snapshot: OptionUniverseSnapshot) -> some View {
        let percentiles = OptionAnalyticsEngine.sessionPercentiles(snapshot: snapshot)
        let maxBucket = max(1.0, snapshot.intradayBuckets.map { max(0.0, OptionAnalyticsEngine.finite($0.volumeTenK)) }.max() ?? 1.0)
        let topLeaders = Array(snapshot.indexRows.prefix(2)) + Array(snapshot.stockRows.prefix(3))

        return VStack(alignment: .leading, spacing: 9) {
            // Hero Editorial Headline Box
            VStack(alignment: .leading, spacing: 3) {
                Text(isExportZH ? snapshot.digest.headlineZH : snapshot.digest.headlineEN)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                Text(isExportZH ? snapshot.digest.subtitleZH : snapshot.digest.subtitleEN)
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(Color(white: 0.80))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(OptionTheme.sheetInk)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(Color(hex: 0xB68834))
                    .frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

            // Optional Stamped Custom Briefing Note Preview
            if let note = trimmedCustomNote {
                HStack(spacing: 6) {
                    Text(L10n.t("批注", "NOTE", exportLanguage))
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: 0xB68834))
                    Text(note)
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(OptionTheme.sheetInk)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color(hex: 0xFBF6EB))
                .overlay(alignment: .leading) {
                    Rectangle().fill(Color(hex: 0xB68834)).frame(width: 2.5)
                }
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            }

            // 4 KPI Summary Strip
            let kpiCols = Array(repeating: GridItem(.flexible(), spacing: 5), count: 2)
            LazyVGrid(columns: kpiCols, spacing: 5) {
                pdfMiniKPI(
                    label: L10n.OverviewText.totalOptionVolume(exportLanguage),
                    value: OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isExportZH),
                    sub: "\(OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVsPrevPct)) · #\(percentiles.volume.highRank)/\(percentiles.totalSessions)",
                    accent: Color(hex: 0xC95232)
                )
                pdfMiniKPI(
                    label: L10n.OverviewText.premiumNotional(exportLanguage),
                    value: OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions),
                    sub: "P\(String(format: "%.1f", percentiles.premium.percentile)) · #\(percentiles.premium.highRank)",
                    accent: Color(hex: 0xB68834)
                )
                pdfMiniKPI(
                    label: L10n.OverviewText.callPutVolume(exportLanguage),
                    value: OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio),
                    sub: "Stk CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio))",
                    accent: Color(hex: 0x3B638C)
                )
                pdfMiniKPI(
                    label: L10n.OverviewText.dominantLane(exportLanguage),
                    value: isExportZH ? snapshot.dominantLane.lane.titleZH : snapshot.dominantLane.lane.titleEN,
                    sub: String(format: "Idx %.0f%% · Stk %.0f%%", snapshot.indexLane.sharePct, snapshot.stockLane.sharePct),
                    accent: Color(hex: 0xB68834)
                )
            }

            // Miniature 13-Bar Intraday Distribution
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.ReportText.intradayDistribution(exportLanguage))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)

                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(snapshot.intradayBuckets) { bucket in
                        let v = max(0.0, OptionAnalyticsEngine.finite(bucket.volumeTenK))
                        let ratio = CGFloat(min(max(v / maxBucket, 0.08), 1.0))
                        let barH: CGFloat = max(4.0, ratio * 38.0)
                        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                            .fill(OptionTheme.sheetCobaltBar)
                            .frame(maxWidth: .infinity)
                            .frame(height: barH)
                    }
                }
                .frame(height: 40, alignment: .bottom)
                .padding(.top, 2)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(OptionTheme.sheetRule).frame(height: 0.7)
                }
            }

            // Compact Leaders Preview Table
            VStack(spacing: 3) {
                ForEach(topLeaders) { row in
                    HStack(spacing: 6) {
                        Text(row.symbol)
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(OptionTheme.sheetInk)
                            .frame(width: 44, alignment: .leading)
                        Text(OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isExportZH))
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(OptionTheme.sheetSecondary)
                        Spacer(minLength: 4)
                        Text("CP \(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(OptionTheme.sheetCobaltBar)
                        Text(row.topContract)
                            .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                            .foregroundStyle(OptionTheme.sheetSecondary)
                            .lineLimit(1)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func pdfPage2Proof(snapshot: OptionUniverseSnapshot) -> some View {
        let riskRadar = OptionAnalyticsEngine.intradayRiskRadar(
            buckets: snapshot.intradayBuckets,
            top15: snapshot.intradayHeatmapTop15
        )
        let topFlows = Array(snapshot.flowEntries.sorted { $0.premiumMillions > $1.premiumMillions }.prefix(5))
        let heatRows = Array(snapshot.intradayHeatmapTop15.prefix(5))
        let maxCell = max(1.0, heatRows.flatMap(\.intraday13Slots).filter { $0.isFinite }.max() ?? 1.0)

        return VStack(alignment: .leading, spacing: 9) {
            // Risk Radar Strip
            VStack(alignment: .leading, spacing: 2) {
                Text("\(L10n.IntradayText.riskRadar(exportLanguage)): \(riskRadar.riskScore) / 100")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(OptionTheme.sheetInk)
                Text("\(L10n.IntradayText.outlierBucket(exportLanguage)): \(riskRadar.peakShockSlot) (\(OptionAnalyticsEngine.safeFormatPct(riskRadar.peakShockDeltaPct))) · \(L10n.IntradayText.hotCoolCount(hot: riskRadar.hotBucketCount, cool: riskRadar.coolBucketCount, exportLanguage))")
                    .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(OptionTheme.sheetSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xF4F5F7))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(riskRadar.riskScore >= 65 ? Color(hex: 0xC95232) : Color(hex: 0xB68834))
                    .frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

            // Top Flow Prints Table
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.FlowText.tapeTitle(exportLanguage))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)

                VStack(spacing: 3) {
                    ForEach(topFlows) { entry in
                        HStack(spacing: 6) {
                            Rectangle()
                                .fill(entry.isBullish ? Color(hex: 0xC95232) : Color(hex: 0x3B638C))
                                .frame(width: 2.5, height: 14)
                            Text(entry.time)
                                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                                .foregroundStyle(OptionTheme.sheetSecondary)
                                .frame(width: 34, alignment: .leading)
                            Text(entry.symbol)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(OptionTheme.sheetInk)
                                .frame(width: 40, alignment: .leading)
                            Text(entry.strategyText)
                                .font(.system(size: 8.5, weight: .regular))
                                .foregroundStyle(OptionTheme.sheetSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions))
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(hex: 0xB68834))
                        }
                    }
                }
            }

            // Compact 5×13 Intraday Heatmap Matrix Proof
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.ReportText.intradayHeatmapTop15(exportLanguage))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)

                VStack(spacing: 2) {
                    ForEach(heatRows) { row in
                        HStack(spacing: 2) {
                            Text(row.symbol)
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(OptionTheme.sheetInk)
                                .frame(width: 34, alignment: .leading)
                                .lineLimit(1)
                            ForEach(0..<13, id: \.self) { slotIdx in
                                let v = slotIdx < row.intraday13Slots.count ? max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[slotIdx])) : 0.0
                                let norm = pow(min(max(v / maxCell, 0.0), 1.0), 0.52)
                                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                    .fill(HeatColorScale.sheetHeatmapFill(ratio: norm))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 11)
                            }
                        }
                    }
                }
            }
        }
    }

    private func pdfPage3Proof(snapshot: OptionUniverseSnapshot) -> some View {
        let fiveDay = OptionAnalyticsEngine.fiveDayStageSummary(snapshot.crossDayHistory)
        let rotation = OptionAnalyticsEngine.rotationAnalytics(rows: snapshot.allRankedRows)
        let history60 = Array(snapshot.crossDayHistory.suffix(60))
        let warmTop3 = Array(rotation.warmingRanked.prefix(3))
        let coolTop3 = Array(rotation.coolingRanked.prefix(3))

        return VStack(alignment: .leading, spacing: 9) {
            // 5-Day Stage Summary Strip
            VStack(alignment: .leading, spacing: 2) {
                Text("\(L10n.CrossDayText.fiveDayStage(exportLanguage)): \(isExportZH ? fiveDay.verdictZH : fiveDay.verdictEN)")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)
                    .lineLimit(1)
                Text("5D Vol \(OptionAnalyticsEngine.safeFormatPct(fiveDay.volChangePct)) · 5D Prem \(OptionAnalyticsEngine.safeFormatPct(fiveDay.premChangePct)) · Avg CP \(OptionAnalyticsEngine.safeFormatCP(fiveDay.currentAvgCP))")
                    .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                    .foregroundStyle(OptionTheme.sheetSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: 0xF4F5F7))
            .overlay(alignment: .leading) {
                Rectangle().fill(Color(hex: 0xB68834)).frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

            // 60-Session Volume Trajectory Mini Vector Curve
            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.t("近 60 个交易日总成交量走势", "Trailing 60-Session Option Volume", exportLanguage))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)

                GeometryReader { geo in
                    let vols = history60.map { max(0.0, OptionAnalyticsEngine.finite($0.totalVolumeTenK)) }
                    let lo = (vols.min() ?? 0.0) * 0.92
                    let hi = (vols.max() ?? 1.0) * 1.05
                    let span = max(1.0, hi - lo)
                    let w: CGFloat = max(10.0, geo.size.width)
                    let h: CGFloat = max(10.0, geo.size.height)
                    let plotW: CGFloat = max(4.0, w - 12.0)
                    let plotH: CGFloat = max(4.0, h - 12.0)

                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color(hex: 0xF4F5F7))

                        if vols.count >= 2 {
                            Path { path in
                                let denom = CGFloat(vols.count - 1)
                                for (idx, v) in vols.enumerated() {
                                    let xFrac: CGFloat = CGFloat(idx) / denom
                                    let normY: Double = (v - lo) / span
                                    let yFrac: CGFloat = CGFloat(1.0 - normY)
                                    let px: CGFloat = 6.0 + xFrac * plotW
                                    let py: CGFloat = 6.0 + yFrac * plotH
                                    if idx == 0 {
                                        path.move(to: CGPoint(x: px, y: py))
                                    } else {
                                        path.addLine(to: CGPoint(x: px, y: py))
                                    }
                                }
                            }
                            .stroke(OptionTheme.sheetCobaltBar, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
            }

            // 4-Quadrant Rotation Breadth + Top 3 Warming vs Cooling
            VStack(alignment: .leading, spacing: 5) {
                Text("\(L10n.RotationText.rotationQuadrant(exportLanguage)) · \(L10n.RotationText.breadth(exportLanguage)) \(OptionAnalyticsEngine.safeFormatPct(rotation.breadthPct, decimals: 1, showPlus: false)) (\(rotation.warmCount)/\(rotation.coolCount))")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(OptionTheme.sheetInk)
                    .lineLimit(1)

                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.RotationText.warmingList(exportLanguage))
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(Color(hex: 0xC95232))
                        ForEach(warmTop3) { row in
                            HStack {
                                Text(row.symbol)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(OptionTheme.sheetInk)
                                Spacer()
                                Text(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0xC95232))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.RotationText.coolingList(exportLanguage))
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(Color(hex: 0x3B638C))
                        ForEach(coolTop3) { row in
                            HStack {
                                Text(row.symbol)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(OptionTheme.sheetInk)
                                Spacer()
                                Text(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct))
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(hex: 0x3B638C))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func pdfMiniKPI(label: String, value: String, sub: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 1.5) {
            Text(label)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(OptionTheme.sheetSecondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(OptionTheme.sheetInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(sub)
                .font(.system(size: 7.5, weight: .regular, design: .monospaced))
                .foregroundStyle(OptionTheme.sheetSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xF4F5F7))
        .overlay(alignment: .leading) {
            Rectangle().fill(accent).frame(width: 2.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    // Mode 3: 1080×1350 Single-Symbol Monograph Share Card Preview & Quick Symbol Selector

    private var symbolCardPreviewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(L10n.t("标的分享卡实时预览", "LIVE SYMBOL SHARE CARD", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                EditorialBadge("1080×1350 · 4:5", tone: .gold, isMonospaced: true)
            }

            // Quick Symbol Selector Pill Row + Full 40-Ticker Menu
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Menu {
                        ForEach(viewModel.snapshot.allKnownRows) { item in
                            Button {
                                HapticsManager.shared.playSelection()
                                selectedCardSymbol = item.symbol
                            } label: {
                                Text("\(item.symbol) · \(isExportZH ? item.lane.titleZH : item.lane.titleEN)")
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "line.3.horizontal.decrease.circle")
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(L10n.t("全部标的", "All", lang))
                                .font(OptionTypography.eyebrow)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 34)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(palette.accentGold.opacity(palette.isDark ? 0.16 : 0.12))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(palette.goldHairline, lineWidth: 1)
                        )
                    }
                    .accessibilityIdentifier("export_card_symbol_picker")

                    ForEach(quickCardSymbols, id: \.self) { sym in
                        let isChosen = resolvedCardRow.symbol == sym
                        Button {
                            HapticsManager.shared.playSelection()
                            selectedCardSymbol = sym
                        } label: {
                            Text(sym)
                                .font(OptionTypography.monoContract)
                                .foregroundStyle(isChosen ? palette.accentGoldInk : palette.inkPrimary)
                                .padding(.horizontal, 11)
                                .frame(minHeight: 34)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isChosen ? palette.accentGold : palette.surfaceElevated)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isChosen ? palette.accentGold : palette.hairline, lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Live Rendered 4:5 Obsidian-Gold Share Card
            ZStack {
                if let cardImage = symbolCardPreviewImage {
                    Image(uiImage: cardImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(palette.goldHairline, lineWidth: 1.2)
                        )
                        .shadow(color: palette.cardShadow, radius: 8, x: 0, y: 4)
                } else {
                    VStack(spacing: 10) {
                        ProgressView().tint(palette.accentGold)
                        Text(L10n.t("正在精印黑曜烫金单标分享卡...", "Rendering Obsidian & Gold monograph card...", lang))
                            .font(OptionTypography.caption)
                            .foregroundStyle(palette.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(hex: 0x0C0F15))
                    )
                }

                if isRenderingCardPreview && symbolCardPreviewImage != nil {
                    VStack {
                        HStack {
                            Spacer()
                            ProgressView()
                                .tint(Color(hex: 0xD8A84E))
                                .padding(8)
                                .background(Circle().fill(Color.black.opacity(0.65)))
                        }
                        Spacer()
                    }
                    .padding(10)
                }
            }
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    // MARK: Async Preview & Export Pipelines

    private func renderPreview() async {
        isRenderingPreview = true
        let snap = viewModel.snapshot
        let targetLang = exportLanguage
        let wm = viewModel.kzgWatermarkEnabled
        let pngData = await OptionReportRenderer.renderDailySheetPNGAsync(
            snapshot: snap,
            language: targetLang,
            watermark: wm,
            scale: 1.0
        )
        guard Task.isCancelled == false else { return }
        previewImage = UIImage(data: pngData)
        isRenderingPreview = false
    }

    private func renderSymbolCardPreview() async {
        let baseKey = cardPreviewBaseKey
        let shouldDebounce = (symbolCardPreviewImage != nil) && (lastRenderedCardBaseKey == baseKey)
        if shouldDebounce {
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard Task.isCancelled == false else { return }
        }
        isRenderingCardPreview = true
        let row = resolvedCardRow
        let snap = viewModel.snapshot
        let targetLang = exportLanguage
        let wm = viewModel.kzgWatermarkEnabled
        let note = trimmedCustomNote
        let pngData = await OptionReportRenderer.renderSymbolCardPNGAsync(
            row: row,
            snapshot: snap,
            language: targetLang,
            watermark: wm,
            customNote: note,
            scale: 1.0
        )
        guard Task.isCancelled == false else { return }
        symbolCardPreviewImage = UIImage(data: pngData)
        lastRenderedCardBaseKey = baseKey
        isRenderingCardPreview = false
    }

    private func exportPNG() async {
        isExporting = true
        defer { isExporting = false }
        let snap = viewModel.snapshot
        let targetLang = exportLanguage
        let wm = viewModel.kzgWatermarkEnabled
        let data = await OptionReportRenderer.renderDailySheetPNGAsync(
            snapshot: snap,
            language: targetLang,
            watermark: wm,
            scale: 2.0
        )
        let slug = targetLang == .zhHans ? "zh" : "en"
        let filename = "kzg-option-house-\(snap.dateISO)-\(slug).png"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            HapticsManager.shared.playExportSuccess()
            statusBanner = L10n.ExportText.exportedSuccess(lang)
            sharePayload = ExportSharePayload(fileURL: url)
        } catch {
            HapticsManager.shared.playError()
            statusBanner = error.localizedDescription
        }
    }

    private func exportPDF() async {
        isExporting = true
        defer { isExporting = false }
        let snap = viewModel.snapshot
        let targetLang = exportLanguage
        let wm = viewModel.kzgWatermarkEnabled
        let note = trimmedCustomNote
        let data = await OptionReportRenderer.renderMonographPDFAsync(
            snapshot: snap,
            language: targetLang,
            watermark: wm,
            customNote: note
        )
        let slug = targetLang == .zhHans ? "zh" : "en"
        let filename = "kzg-option-house-\(snap.dateISO)-monograph-\(slug).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            HapticsManager.shared.playExportSuccess()
            statusBanner = L10n.t("3 页 PDF 研报已生成，可直接分享或打印", "3-page PDF monograph ready to share or print", lang)
            sharePayload = ExportSharePayload(fileURL: url)
        } catch {
            HapticsManager.shared.playError()
            statusBanner = error.localizedDescription
        }
    }

    private func exportSymbolCardPNG() async {
        isExporting = true
        defer { isExporting = false }
        let row = resolvedCardRow
        let snap = viewModel.snapshot
        let targetLang = exportLanguage
        let wm = viewModel.kzgWatermarkEnabled
        let note = trimmedCustomNote
        let data = await OptionReportRenderer.renderSymbolCardPNGAsync(
            row: row,
            snapshot: snap,
            language: targetLang,
            watermark: wm,
            customNote: note,
            scale: 2.0
        )
        let slug = targetLang == .zhHans ? "zh" : "en"
        let symSlug = row.symbol.lowercased()
        let filename = "kzg-option-house-\(symSlug)-\(snap.dateISO)-card-\(slug).png"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            HapticsManager.shared.playExportSuccess()
            statusBanner = L10n.t("\(row.symbol) 标的分享卡已生成，可直接分享至 X / 微信 / 知识星球", "\(row.symbol) monograph card ready to share", lang)
            sharePayload = ExportSharePayload(fileURL: url)
        } catch {
            HapticsManager.shared.playError()
            statusBanner = error.localizedDescription
        }
    }
}

// MARK: - Safe iPad-Anchored UIActivityViewController Bridge

private struct ExportActivityShareSheet: UIViewControllerRepresentable {
    let items: [URL]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let popover = controller.popoverPresentationController {
            popover.permittedArrowDirections = []
            let windowScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let activeScene = windowScenes.first(where: { $0.activationState == .foregroundActive }) ?? windowScenes.first
            if let window = activeScene?.windows.first(where: { $0.isKeyWindow }) ?? activeScene?.windows.first,
               let hostView = window.rootViewController?.view {
                popover.sourceView = hostView
                popover.sourceRect = CGRect(x: hostView.bounds.midX, y: hostView.bounds.midY, width: 1, height: 1)
            } else {
                popover.sourceRect = CGRect(x: 200, y: 200, width: 1, height: 1)
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 3. AlertsSheet (Custom Anomaly Alert Rules & Triggered Telemetry)

@MainActor
public struct AlertsSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var draftSymbol: String = "NVDA"
    @State private var draftMetric: OptionAlertMetric = .cpRatio
    @State private var draftComparator: OptionAlertOperator = .greaterThanOrEqual
    @State private var draftThresholdText: String = "2.5"
    @State private var draftNote: String = ""

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    triggeredSection
                    createRuleSection
                    allRulesSection
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 14)
                .padding(.vertical, 14)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.SettingsText.alerts(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("alerts_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .accessibilityIdentifier("alerts_sheet")
    }

    private var triggeredSection: some View {
        let triggered = viewModel.triggeredAlertRules
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.t("当日已触发异动", "TRIGGERED ON SESSION", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                EditorialBadge(
                    "\(triggered.count) \(L10n.t("条触发", "active", lang))",
                    tone: triggered.isEmpty ? .neutral : .bullish,
                    isMonospaced: true
                )
            }

            if triggered.isEmpty {
                Text(L10n.t("当前交易日 \(viewModel.snapshot.dateISO) 暂无已触发规则。", "No alert rules triggered on \(viewModel.snapshot.dateISO).", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkSecondary)
            } else {
                ForEach(triggered) { rule in
                    Button {
                        viewModel.openSymbolFocus(rule.symbol)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "bell.badge.fill")
                                .foregroundStyle(palette.bullishTerracotta)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(rule.symbol) · \(isChinese ? rule.metric.titleZH : rule.metric.titleEN) \(rule.comparator.symbol) \(formatThreshold(rule.threshold))")
                                    .font(OptionTypography.monoTableBold)
                                    .monospacedDigit()
                                    .foregroundStyle(palette.inkPrimary)
                                if rule.note.isEmpty == false {
                                    Text(rule.note)
                                        .font(OptionTypography.micro)
                                        .foregroundStyle(palette.inkSecondary)
                                }
                            }
                            Spacer()
                            if let row = viewModel.snapshot.row(for: rule.symbol) {
                                Text(liveMetricText(metric: rule.metric, row: row))
                                    .font(OptionTypography.monoMetric)
                                    .monospacedDigit()
                                    .foregroundStyle(palette.bullishTerracotta)
                            }
                        }
                        .padding(10)
                        .frame(minHeight: OptionTheme.minHitTarget)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.bullishTint))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .editorialCard(accent: triggered.isEmpty ? .none : .terracotta, padding: 14)
    }

    private var createRuleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.t("新建异动监控规则", "CREATE ANOMALY RULE", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            HStack(spacing: 8) {
                Menu {
                    ForEach(viewModel.snapshot.allKnownRows) { row in
                        Button(row.symbol) { draftSymbol = row.symbol }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(draftSymbol)
                            .font(OptionTypography.monoMetric)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(palette.inkPrimary)
                    .padding(.horizontal, 12)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                }

                Menu {
                    ForEach(OptionAlertMetric.allCases) { metric in
                        Button(isChinese ? metric.titleZH : metric.titleEN) { draftMetric = metric }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(isChinese ? draftMetric.titleZH : draftMetric.titleEN)
                            .font(OptionTypography.eyebrow)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(palette.inkPrimary)
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                }
            }

            HStack(spacing: 8) {
                Button {
                    HapticsManager.shared.playFilterToggle()
                    draftComparator = (draftComparator == .greaterThanOrEqual) ? .lessThanOrEqual : .greaterThanOrEqual
                } label: {
                    Text(draftComparator.symbol)
                        .font(OptionTypography.kpiCompact)
                        .foregroundStyle(palette.accentGoldInk)
                        .frame(width: OptionTheme.minHitTarget, height: OptionTheme.minHitTarget)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.accentGold))
                }
                .buttonStyle(.plain)

                TextField(L10n.t("阈值，如 2.5", "Threshold, e.g. 2.5", lang), text: $draftThresholdText)
                    .font(OptionTypography.monoMetric)
                    .keyboardType(.decimalPad)
                    .padding(.horizontal, 12)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.hairlineStrong, lineWidth: 1))
            }

            TextField(L10n.t("备注（可选，如 Call 追击预警）", "Note (optional, e.g. Call chase threshold)", lang), text: $draftNote)
                .font(OptionTypography.body)
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))

            Button {
                let cleaned = draftThresholdText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard let parsed = Double(cleaned), parsed.isFinite else {
                    HapticsManager.shared.playWarning()
                    return
                }
                let rule = OptionAlertRule(
                    symbol: draftSymbol,
                    metric: draftMetric,
                    comparator: draftComparator,
                    threshold: parsed,
                    isEnabled: true,
                    note: draftNote.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                viewModel.upsertAlertRule(rule)
                draftNote = ""
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text(L10n.t("添加异动规则", "Add Alert Rule", lang))
                        .font(OptionTypography.cardTitle)
                }
                .foregroundStyle(palette.accentGoldInk)
                .frame(maxWidth: .infinity)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.accentGold))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("alerts_add_rule_btn")
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private var allRulesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(L10n.t("全部本地规则", "ALL LOCAL RULES", lang)) (\(viewModel.alerts.count))")
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            if viewModel.alerts.isEmpty {
                Text(L10n.t("尚未创建异动规则。", "No alert rules configured.", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkMuted)
            } else {
                ForEach(viewModel.alerts) { rule in
                    let isHit = viewModel.triggeredAlertRules.contains { $0.id == rule.id }
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(rule.symbol)
                                    .font(OptionTypography.cardTitle)
                                    .foregroundStyle(palette.inkPrimary)
                                if isHit {
                                    EditorialBadge(L10n.t("已触发", "HIT", lang), tone: .bullish)
                                }
                            }
                            Text("\(isChinese ? rule.metric.titleZH : rule.metric.titleEN) \(rule.comparator.symbol) \(formatThreshold(rule.threshold))")
                                .font(OptionTypography.monoMicro)
                                .monospacedDigit()
                                .foregroundStyle(palette.inkSecondary)
                            if rule.note.isEmpty == false {
                                Text(rule.note)
                                    .font(OptionTypography.micro)
                                    .foregroundStyle(palette.inkMuted)
                            }
                        }

                        Spacer(minLength: 6)

                        Toggle("", isOn: Binding(
                            get: { rule.isEnabled },
                            set: { _ in viewModel.toggleAlertRule(id: rule.id) }
                        ))
                        .labelsHidden()
                        .tint(palette.accentGold)

                        Button {
                            viewModel.deleteAlertRule(id: rule.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.inkMuted)
                                .frame(width: 36, height: 36)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 6)
                    if rule.id != viewModel.alerts.last?.id {
                        HairlineDivider()
                    }
                }
            }
        }
        .editorialCard(accent: .none, padding: 14)
    }

    private func formatThreshold(_ value: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(value)
        return safe.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", safe) : String(format: "%.2f", safe)
    }

    private func liveMetricText(metric: OptionAlertMetric, row: DailyOptionTickerRow) -> String {
        switch metric {
        case .volumeTenK: return OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese)
        case .cpRatio: return "CP \(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))"
        case .premiumMillions: return OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions)
        case .volDelta20DPct: return OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct)
        case .leapCPRatio: return "LEAP \(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio))"
        }
    }
}

// MARK: - 4. WatchlistDesksSheet (Watchlist Desks 2.0 — Live Desk Telemetry, CRUD & Trading Journal MD Export)

@MainActor
public struct WatchlistDesksSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var editingDeskID: String? = nil
    @State private var deskNameDraft: String = ""
    @State private var deskIconDraft: String = "star.fill"
    @State private var selectedSymbols: Set<String> = ["NVDA", "SPY", "QQQ"]
    @State private var journalSharePayload: ExportSharePayload? = nil
    @State private var journalStatusBanner: String? = nil

    private let iconChoices: [String] = [
        "star.fill", "bolt.fill", "cpu.fill", "shield.fill",
        "chart.line.uptrend.xyaxis", "building.columns.fill", "flame.fill", "globe"
    ]

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    journalExportBannerCard

                    if let banner = journalStatusBanner {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(palette.positiveEmerald)
                            Text(banner)
                                .font(OptionTypography.caption)
                                .foregroundStyle(palette.inkPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(palette.positiveEmerald.opacity(0.12))
                        )
                    }

                    if editingDeskID != nil {
                        deskEditorCard
                    }

                    savedDesksSection

                    if editingDeskID == nil {
                        deskEditorCard
                    }
                }
                .padding(.horizontal, isRegularWidth ? 20 : 14)
                .padding(.vertical, 14)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.SettingsText.watchlists(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("desks_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .sheet(item: $journalSharePayload) { payload in
            ExportActivityShareSheet(items: [payload.fileURL])
                .ignoresSafeArea()
        }
        .accessibilityIdentifier("watchlist_desks_sheet")
    }

    private var journalExportBannerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("个人观察台 2.0 · 交易笔记", "PERSONAL DESKS 2.0 · TRADING JOURNAL", lang))
                        .font(OptionTypography.eyebrow)
                        .foregroundStyle(palette.isDark ? palette.accentGold : palette.accentGoldSoft)
                    Text(
                        "\(viewModel.watchlists.count) \(L10n.t("个观察台", "Desks", lang)) · \(viewModel.notes.count) \(L10n.t("条标的笔记", "Notes", lang)) · \(viewModel.snapshot.dateISO)"
                    )
                    .font(OptionTypography.monoMicro)
                    .monospacedDigit()
                    .foregroundStyle(palette.inkSecondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 6)
                EditorialBadge(L10n.t("实时聚合", "Live Sync", lang), tone: .gold, isMonospaced: true)
            }

            Button {
                exportTradingJournalMarkdown()
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 13, weight: .semibold))
                    Text(L10n.t("导出交易笔记 MD", "Export Journal MD", lang))
                        .font(OptionTypography.cardTitle)
                        .lineLimit(1)
                        .minimumScaleFactor(0.84)
                }
                .foregroundStyle(palette.accentGoldInk)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(palette.accentGold)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("desks_export_journal_btn")
        }
        .editorialCard(accent: .gold, padding: 13)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("desks_journal_banner")
    }

    private func exportTradingJournalMarkdown() {
        let markdown = viewModel.tradingJournalMarkdown(language: lang)
        UIPasteboard.general.string = markdown
        let slug = isChinese ? "zh" : "en"
        let filename = "kzg-option-house-journal-\(viewModel.snapshot.dateISO)-\(slug).md"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try markdown.write(to: url, atomically: true, encoding: .utf8)
            HapticsManager.shared.playExportSuccess()
            journalStatusBanner = L10n.t(
                "交易笔记 Markdown 已复制并生成 .md 文件，可直接导入 Obsidian / Notion",
                "Trading journal Markdown copied & .md file ready to share",
                lang
            )
            journalSharePayload = ExportSharePayload(fileURL: url)
        } catch {
            HapticsManager.shared.playExportSuccess()
            journalStatusBanner = L10n.t(
                "交易笔记 Markdown 已复制到剪贴板",
                "Trading journal Markdown copied to clipboard",
                lang
            )
        }
    }

    private var deskEditorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(editingDeskID == nil
                     ? L10n.t("新建观察台", "CREATE WATCHLIST DESK", lang)
                     : L10n.t("编辑观察台", "EDIT WATCHLIST DESK", lang))
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                if editingDeskID != nil {
                    Button(L10n.CommonText.cancel(lang)) {
                        editingDeskID = nil
                        deskNameDraft = ""
                        selectedSymbols = ["NVDA", "SPY", "QQQ"]
                    }
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkSecondary)
                }
            }

            TextField(L10n.t("观察台名称，如 AI 芯片主线", "Desk name, e.g. AI Semis Core", lang), text: $deskNameDraft)
                .font(OptionTypography.bodyMedium)
                .padding(.horizontal, 12)
                .frame(minHeight: OptionTheme.minHitTarget)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(palette.surfaceElevated))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(palette.hairlineStrong, lineWidth: 1))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(iconChoices, id: \.self) { icon in
                        let isChosen = deskIconDraft == icon
                        Button {
                            HapticsManager.shared.playSelection()
                            deskIconDraft = icon
                        } label: {
                            Image(systemName: icon)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(isChosen ? palette.accentGoldInk : palette.inkSecondary)
                                .frame(width: 38, height: 38)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isChosen ? palette.accentGold : palette.surfaceElevated)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Text("\(L10n.t("选择标的", "Select Symbols", lang)) (\(selectedSymbols.count))")
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)

            let cols = [GridItem(.adaptive(minimum: 64), spacing: 6)]
            LazyVGrid(columns: cols, spacing: 6) {
                ForEach(viewModel.snapshot.allKnownRows) { row in
                    let isPicked = selectedSymbols.contains(row.symbol)
                    Button {
                        HapticsManager.shared.playFilterToggle()
                        if isPicked {
                            selectedSymbols.remove(row.symbol)
                        } else {
                            selectedSymbols.insert(row.symbol)
                        }
                    } label: {
                        Text(row.symbol)
                            .font(OptionTypography.monoContract)
                            .foregroundStyle(isPicked ? palette.accentGoldInk : palette.inkPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 34)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(isPicked ? palette.accentGold : palette.surfaceElevated)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                let cleanName = deskNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                guard cleanName.isEmpty == false, selectedSymbols.isEmpty == false else {
                    HapticsManager.shared.playWarning()
                    return
                }
                let desk = WatchlistDesk(
                    id: editingDeskID ?? UUID().uuidString,
                    name: cleanName,
                    iconName: deskIconDraft,
                    symbols: selectedSymbols.sorted()
                )
                viewModel.upsertWatchlistDesk(desk)
                editingDeskID = nil
                deskNameDraft = ""
                selectedSymbols = ["NVDA", "SPY", "QQQ"]
            } label: {
                Text(editingDeskID == nil
                     ? L10n.t("保存新观察台", "Save New Desk", lang)
                     : L10n.t("更新观察台", "Update Desk", lang))
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGoldInk)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: OptionTheme.minHitTarget)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(palette.accentGold))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("desks_save_btn")
        }
        .editorialCard(accent: .gold, padding: 14)
    }

    private var savedDesksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(L10n.t("已保存观察台", "SAVED DESKS", lang)) (\(viewModel.watchlists.count))")
                    .font(OptionTypography.eyebrow)
                    .foregroundStyle(palette.inkMuted)
                Spacer()
                if viewModel.activeDeskFilterID != nil {
                    Button(L10n.t("清除筛选", "Clear Filter", lang)) {
                        HapticsManager.shared.playFilterToggle()
                        viewModel.activeDeskFilterID = nil
                    }
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.accentGold)
                }
            }

            ForEach(viewModel.watchlists) { desk in
                let isActive = viewModel.activeDeskFilterID == desk.id
                let metrics = viewModel.deskAggregateMetrics(for: desk)

                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 8) {
                        Image(systemName: desk.iconName)
                            .foregroundStyle(palette.accentGold)
                        Text(desk.name)
                            .font(OptionTypography.cardTitle)
                            .foregroundStyle(palette.inkPrimary)
                            .lineLimit(1)
                        EditorialBadge(
                            "\(metrics.matchedCount)/\(desk.symbols.count)",
                            tone: isActive ? .gold : .neutral,
                            isMonospaced: true
                        )
                        Spacer()
                        Button {
                            HapticsManager.shared.playFilterToggle()
                            viewModel.activeDeskFilterID = isActive ? nil : desk.id
                        } label: {
                            Text(isActive ? L10n.t("已启用", "Active", lang) : L10n.t("筛选", "Filter", lang))
                                .font(OptionTypography.micro)
                                .foregroundStyle(isActive ? palette.accentGoldInk : palette.inkPrimary)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isActive ? palette.accentGold : palette.surfaceElevated)
                                )
                        }
                        .buttonStyle(.plain)

                        Button {
                            editingDeskID = desk.id
                            deskNameDraft = desk.name
                            deskIconDraft = desk.iconName
                            selectedSymbols = Set(desk.symbols)
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.inkSecondary)
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.deleteWatchlistDesk(id: desk.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.inkMuted)
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                    }

                    deskAggregateTelemetryStrip(metrics: metrics)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(desk.symbols, id: \.self) { sym in
                                let matchedRow = viewModel.snapshot.row(for: sym)
                                Button {
                                    viewModel.openSymbolFocus(sym)
                                } label: {
                                    HStack(spacing: 4) {
                                        if let row = matchedRow {
                                            Circle()
                                                .fill(row.isWarming ? palette.bullishTerracotta : palette.bearishCobalt)
                                                .frame(width: 5, height: 5)
                                        }
                                        Text(sym)
                                            .font(OptionTypography.monoContract)
                                            .foregroundStyle(palette.inkPrimary)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(palette.surfaceElevated))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .editorialCard(accent: isActive ? .gold : .none, padding: 12, isSelected: isActive)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("desks_card_\(desk.id)")
            }
        }
    }

    private func deskAggregateTelemetryStrip(metrics: DeskAggregateMetrics) -> some View {
        let goldAccent = palette.isDark ? palette.accentGold : palette.accentGoldSoft
        let volText = OptionAnalyticsEngine.safeFormatVolumeTenK(metrics.totalVolumeTenK, isChinese: isChinese)
        let premText = OptionAnalyticsEngine.safeFormatPremium(millions: metrics.totalPremiumMillions)
        let cpText = OptionAnalyticsEngine.safeFormatCP(metrics.weightedCPRatio)
        let cpColor = HeatColorScale.cpRatioAccent(cpRatio: metrics.weightedCPRatio, palette: palette)
        let breadthText = "\(OptionAnalyticsEngine.safeFormatPct(metrics.warmingBreadthPct, decimals: 0, showPlus: false)) (\(metrics.warmingCount)/\(metrics.matchedCount))"
        let breadthColor = metrics.warmingBreadthPct >= 50.0 ? palette.bullishTerracotta : palette.bearishCobalt
        let hasMover = metrics.topMoverSymbol.isEmpty == false
        let moverDeltaColor = metrics.topMoverDeltaPct >= 0.0 ? palette.bullishTerracotta : palette.bearishCobalt
        let moverText = hasMover
            ? "\(metrics.topMoverSymbol) \(OptionAnalyticsEngine.safeFormatPct(metrics.topMoverDeltaPct))"
            : "—"

        return Group {
            if isRegularWidth {
                HStack(spacing: 6) {
                    deskRowMetricTile(label: L10n.t("总成交", "Total Vol", lang), value: volText, valueColor: palette.inkPrimary)
                    deskRowMetricTile(label: L10n.t("权利金", "Premium", lang), value: premText, valueColor: goldAccent)
                    deskRowMetricTile(label: L10n.t("加权 C/P", "Weighted CP", lang), value: cpText, valueColor: cpColor)
                    deskRowMetricTile(label: L10n.t("升温广度", "Breadth %", lang), value: breadthText, valueColor: breadthColor)
                    deskRowTopMoverTile(
                        symbol: metrics.topMoverSymbol,
                        displayText: moverText,
                        hasMover: hasMover,
                        valueColor: hasMover ? moverDeltaColor : palette.inkMuted
                    )
                }
            } else {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        deskRowMetricTile(label: L10n.t("总成交", "Total Vol", lang), value: volText, valueColor: palette.inkPrimary)
                        deskRowMetricTile(label: L10n.t("权利金", "Premium", lang), value: premText, valueColor: goldAccent)
                        deskRowMetricTile(label: L10n.t("加权 C/P", "Weighted CP", lang), value: cpText, valueColor: cpColor)
                    }
                    HStack(spacing: 6) {
                        deskRowMetricTile(label: L10n.t("升温广度", "Breadth %", lang), value: breadthText, valueColor: breadthColor)
                        deskRowTopMoverTile(
                            symbol: metrics.topMoverSymbol,
                            displayText: moverText,
                            hasMover: hasMover,
                            valueColor: hasMover ? moverDeltaColor : palette.inkMuted
                        )
                    }
                }
            }
        }
    }

    private func deskRowMetricTile(label: String, value: String, valueColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(OptionTypography.micro)
                .foregroundStyle(palette.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.80)
            Text(value)
                .font(OptionTypography.monoTableBold)
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(palette.surfaceElevated)
        )
    }

    private func deskRowTopMoverTile(
        symbol: String,
        displayText: String,
        hasMover: Bool,
        valueColor: Color
    ) -> some View {
        Button {
            guard hasMover else { return }
            HapticsManager.shared.playSelection()
            viewModel.openSymbolFocus(symbol)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.t("领动标的", "Top Mover", lang))
                    .font(OptionTypography.micro)
                    .foregroundStyle(palette.inkMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.80)
                Text(displayText)
                    .font(OptionTypography.monoTableBold)
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(palette.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(hasMover ? palette.goldHairline : Color.clear, lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .disabled(hasMover == false)
    }
}

// MARK: - 5. UniversalSearchSheet (Instant Ticker, Contract, Flow & Lens Search)

@MainActor
public struct UniversalSearchSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var query: String = ""

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    private var matchingLenses: [OptionLensTab] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.isEmpty { return OptionLensTab.allCases }
        return OptionLensTab.allCases.filter { tab in
            tab.titleEN.lowercased().contains(trimmed) || tab.titleZH.contains(trimmed)
        }
    }

    private var matchingRows: [DailyOptionTickerRow] {
        viewModel.searchResults(for: query)
    }

    private var matchingFlows: [OptionFlowEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return [] }
        return Array(OptionAnalyticsEngine.filterFlow(viewModel.snapshot.flowEntries, searchQuery: trimmed).prefix(8))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    searchFieldBar

                    if matchingLenses.isEmpty == false {
                        lensesQuickJumpSection
                    }

                    tickersSection

                    if matchingFlows.isEmpty == false {
                        flowMatchesSection
                    }
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 14)
                .padding(.vertical, 12)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.CommonText.search(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("search_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .onAppear {
            query = viewModel.globalSearchQuery
        }
        .accessibilityIdentifier("universal_search_sheet")
    }

    private var searchFieldBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(palette.accentGold)
            TextField(
                L10n.t("搜索 40 只标的、合约代码或 6 大视图...", "Search 40 tickers, contracts, or lenses...", lang),
                text: $query
            )
            .font(OptionTypography.bodyMedium)
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .onChange(of: query) { _, newValue in
                viewModel.globalSearchQuery = newValue
            }
            .accessibilityIdentifier("universal_search_field")

            if query.isEmpty == false {
                Button {
                    query = ""
                    viewModel.globalSearchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(palette.inkMuted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: OptionTheme.minHitTarget)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.card))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.goldHairline, lineWidth: 1.2))
    }

    private var lensesQuickJumpSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("六大核心视图", "NAVIGATION LENSES", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(matchingLenses) { lens in
                        Button {
                            viewModel.selectLens(lens)
                            viewModel.dismissActiveSheet()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: lens.systemImage)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(isChinese ? lens.titleZH : lens.titleEN)
                                    .font(OptionTypography.eyebrow)
                            }
                            .foregroundStyle(viewModel.selectedLens == lens ? palette.accentGoldInk : palette.inkPrimary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(viewModel.selectedLens == lens ? palette.accentGold : palette.card)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(palette.hairline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var tickersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(L10n.t("标的与最热合约", "SYMBOLS & HOTTEST CONTRACTS", lang)) (\(matchingRows.count))")
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            if matchingRows.isEmpty {
                Text(L10n.t("无匹配标的或合约。", "No matching symbols or contracts.", lang))
                    .font(OptionTypography.caption)
                    .foregroundStyle(palette.inkMuted)
                    .padding(.vertical, 12)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(matchingRows) { row in
                        HStack(spacing: 10) {
                            Button {
                                viewModel.openSymbolFocus(row.symbol)
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(row.symbol)
                                            .font(OptionTypography.cardTitle)
                                            .foregroundStyle(palette.inkPrimary)
                                        EditorialBadge(isChinese ? row.lane.titleZH : row.lane.titleEN, tone: .neutral)
                                        Text("CP \(OptionAnalyticsEngine.safeFormatCP(row.cpRatio))")
                                            .font(OptionTypography.monoMicro)
                                            .monospacedDigit()
                                            .foregroundStyle(HeatColorScale.cpRatioAccent(cpRatio: row.cpRatio, palette: palette))
                                    }
                                    Text("\(OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isChinese)) · \(OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions)) · \(row.topContract) \(row.topContractDTE)")
                                        .font(OptionTypography.monoMicro)
                                        .monospacedDigit()
                                        .foregroundStyle(palette.inkSecondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                viewModel.openOptionChain(for: row.symbol)
                            } label: {
                                Text(L10n.t("链", "Chain", lang))
                                    .font(OptionTypography.micro)
                                    .foregroundStyle(palette.inkPrimary)
                                    .padding(.horizontal, 9)
                                    .frame(minHeight: 34)
                                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(palette.surfaceElevated))
                            }
                            .buttonStyle(.plain)

                            Button {
                                viewModel.openPayoffLab(for: row.symbol)
                            } label: {
                                Text(L10n.t("盈亏", "Payoff", lang))
                                    .font(OptionTypography.micro)
                                    .foregroundStyle(palette.accentGoldInk)
                                    .padding(.horizontal, 9)
                                    .frame(minHeight: 34)
                                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(palette.accentGold))
                            }
                            .buttonStyle(.plain)
                        }
                        .editorialCard(accent: row.isWarming ? .terracotta : .cobalt, padding: 11)
                    }
                }
            }
        }
    }

    private var flowMatchesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.t("匹配资金流大单", "MATCHING FLOW PRINTS", lang))
                .font(OptionTypography.eyebrow)
                .foregroundStyle(palette.inkMuted)

            ForEach(matchingFlows) { entry in
                Button {
                    viewModel.openSymbolFocus(entry.symbol)
                } label: {
                    HStack(spacing: 8) {
                        Text(entry.time)
                            .font(OptionTypography.monoMicro)
                            .foregroundStyle(palette.inkMuted)
                        Text(entry.symbol)
                            .font(OptionTypography.cardTitle)
                            .foregroundStyle(palette.inkPrimary)
                        Text(entry.strategyText)
                            .font(OptionTypography.caption)
                            .foregroundStyle(palette.inkSecondary)
                            .lineLimit(1)
                        Spacer()
                        Text(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions))
                            .font(OptionTypography.monoTableBold)
                            .monospacedDigit()
                            .foregroundStyle(palette.accentGold)
                    }
                    .editorialCard(accent: entry.isBullish ? .terracotta : .cobalt, padding: 10)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - 6. ChangelogSheet (Version History v1.00+)

@MainActor
public struct ChangelogSheet: View {
    @ObservedObject var viewModel: OptionBriefViewModel

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    public init(viewModel: OptionBriefViewModel) {
        self.viewModel = viewModel
    }

    private var palette: OptionPalette {
        OptionPalette.resolved(mode: viewModel.themeMode, systemScheme: colorScheme)
    }

    private var lang: AppLanguage {
        viewModel.language
    }

    private var isChinese: Bool {
        lang == .zhHans
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        KZGMonogramSeal(style: .masthead, size: 42)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.BrandText.mastheadTitle)
                                .font(OptionTypography.mastheadTitle)
                                .foregroundStyle(palette.heroInkText)
                            Text(L10n.ChangelogText.subtitle(lang))
                                .font(OptionTypography.caption)
                                .foregroundStyle(palette.heroInkMuted)
                        }
                        Spacer()
                    }
                    .editorialCard(accent: .gold, padding: 14, isInvertedHero: true)

                    ForEach(viewModel.changelog) { entry in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                EditorialBadge("v\(entry.version)", tone: .gold, isMonospaced: true)
                                Text(entry.dateISO)
                                    .font(OptionTypography.monoMicro)
                                    .foregroundStyle(palette.inkMuted)
                                Spacer()
                            }
                            Text(isChinese ? entry.titleZH : entry.titleEN)
                                .font(OptionTypography.sheetTitle)
                                .foregroundStyle(palette.inkPrimary)

                            VStack(alignment: .leading, spacing: 7) {
                                ForEach(isChinese ? entry.highlightsZH : entry.highlightsEN, id: \.self) { bullet in
                                    HStack(alignment: .top, spacing: 8) {
                                        Circle()
                                            .fill(palette.accentGold)
                                            .frame(width: 5, height: 5)
                                            .padding(.top, 6)
                                        Text(bullet)
                                            .font(OptionTypography.body)
                                            .foregroundStyle(palette.inkSecondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }
                        .editorialCard(accent: .gold, padding: 14)
                    }

                    Text("\(L10n.TradingCalendarText.subtitle(lang)) · \(viewModel.snapshot.dataVersionLabel)")
                        .font(OptionTypography.monoMicro)
                        .foregroundStyle(palette.inkMuted)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, horizontalSizeClass == .regular ? 20 : 14)
                .padding(.vertical, 14)
            }
            .background(palette.canvas)
            .navigationTitle(L10n.ChangelogText.title(lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.CommonText.done(lang)) {
                        viewModel.dismissActiveSheet()
                    }
                    .font(OptionTypography.cardTitle)
                    .foregroundStyle(palette.accentGold)
                    .accessibilityIdentifier("changelog_close_btn")
                }
            }
        }
        .optionTheme(mode: viewModel.themeMode, systemScheme: colorScheme)
        .accessibilityIdentifier("changelog_sheet")
    }
}

// MARK: - 7. OptionReportRenderer (Pure UIKit High-DPI PNG + Async Deadlock-Free 3-Page Vector PDF)

public enum OptionReportRenderer: Sendable {

    // Archival Light Monograph Sheet Palette (Fixed across UI Light/Dark modes)
    private static let paperColor = UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
    private static let inkColor = UIColor(red: 0.075, green: 0.094, blue: 0.125, alpha: 1.0)          // #131820
    private static let secondaryInk = UIColor(red: 0.333, green: 0.361, blue: 0.408, alpha: 1.0)      // #555C68
    private static let mutedInk = UIColor(red: 0.478, green: 0.506, blue: 0.561, alpha: 1.0)          // #7A818F
    private static let ruleColor = UIColor(red: 0.902, green: 0.886, blue: 0.847, alpha: 1.0)         // #E6E2D8
    private static let headerBgColor = UIColor(red: 0.957, green: 0.961, blue: 0.969, alpha: 1.0)     // #F4F5F7
    private static let cobaltBarColor = UIColor(red: 0.231, green: 0.388, blue: 0.549, alpha: 1.0)    // #3B638C
    private static let goldAccent = UIColor(red: 0.714, green: 0.533, blue: 0.204, alpha: 1.0)        // #B68834
    private static let terracottaAccent = UIColor(red: 0.788, green: 0.322, blue: 0.196, alpha: 1.0)  // #C95232
    private static let emeraldAccent = UIColor(red: 0.180, green: 0.490, blue: 0.357, alpha: 1.0)     // #2E7D5B

    private static let sheetRampUIColors: [UIColor] = [
        UIColor(red: 0.929, green: 0.949, blue: 0.969, alpha: 1.0), // #EDF2F7
        UIColor(red: 0.835, green: 0.882, blue: 0.925, alpha: 1.0), // #D5E1EC
        UIColor(red: 0.698, green: 0.784, blue: 0.863, alpha: 1.0), // #B2C8DC
        UIColor(red: 0.518, green: 0.651, blue: 0.773, alpha: 1.0), // #84A6C5
        UIColor(red: 0.322, green: 0.490, blue: 0.651, alpha: 1.0), // #527DA6
        UIColor(red: 0.149, green: 0.310, blue: 0.467, alpha: 1.0)  // #264F77
    ]

    // Obsidian Velvet & Burnished Antique Gold Monograph Share Card Palette (1080×1350 4:5)
    private static let obsidianCanvas = UIColor(red: 0.047, green: 0.059, blue: 0.082, alpha: 1.0)      // #0C0F15
    private static let obsidianDeep = UIColor(red: 0.031, green: 0.041, blue: 0.061, alpha: 1.0)        // #080A0F
    private static let obsidianCard = UIColor(red: 0.075, green: 0.094, blue: 0.133, alpha: 1.0)        // #131822
    private static let obsidianElevated = UIColor(red: 0.106, green: 0.133, blue: 0.188, alpha: 1.0)    // #1B2230
    private static let ivoryInk = UIColor(red: 0.957, green: 0.941, blue: 0.910, alpha: 1.0)            // #F4F0E8
    private static let obsidianSecondary = UIColor(red: 0.612, green: 0.643, blue: 0.698, alpha: 1.0)   // #9CA4B2
    private static let obsidianMuted = UIColor(red: 0.412, green: 0.447, blue: 0.510, alpha: 1.0)       // #697282
    private static let champagneGold = UIColor(red: 0.847, green: 0.659, blue: 0.306, alpha: 1.0)       // #D8A84E
    private static let obsidianTerracotta = UIColor(red: 0.878, green: 0.420, blue: 0.278, alpha: 1.0)  // #E06B47
    private static let obsidianCobalt = UIColor(red: 0.357, green: 0.561, blue: 0.769, alpha: 1.0)      // #5B8FC4
    private static let obsidianEmerald = UIColor(red: 0.247, green: 0.690, blue: 0.494, alpha: 1.0)     // #3FB07E
    private static let obsidianHairline = UIColor(red: 0.957, green: 0.941, blue: 0.910, alpha: 0.11)
    private static let obsidianGoldHairline = UIColor(red: 0.847, green: 0.659, blue: 0.306, alpha: 0.38)
    private static let pdfNoteTint = UIColor(red: 0.984, green: 0.965, blue: 0.922, alpha: 1.0)         // #FBF6EB

    // MARK: Public API — High-DPI Daily Sheet PNG

    /// Renders a crisp 1120pt-wide high-DPI `UIImage` faithfully reproducing `kzg-option-house-YYYY-MM-DD.png`.
    public static func renderDailySheetImage(
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        scale: CGFloat = 2.0
    ) -> UIImage {
        let safeScale = scale.isFinite ? min(max(scale, 1.0), 3.0) : 2.0
        let width: CGFloat = 1120.0
        let margin: CGFloat = 36.0
        let contentW = width - margin * 2.0

        let indexRows = Array(snapshot.indexRows.prefix(3))
        let heatmapRows = Array(snapshot.intradayHeatmapTop15.prefix(15))
        let etfRows = Array(snapshot.etfRows.prefix(10))
        let stockRows = Array(snapshot.stockRows.prefix(25))

        let rowH: CGFloat = 26.0
        let heatRowH: CGFloat = 24.0
        let topPadding: CGFloat = 32.0
        let mastheadHeight: CGFloat = 72.0 + 20.0                                      // Masthead
        let indexRowsHeight: CGFloat = CGFloat(max(1, indexRows.count)) * 28.0
        let indexHeight: CGFloat = 78.0 + indexRowsHeight                              // Index Options (26 + 28 + 24 + rows)
        let intradayChartHeight: CGFloat = 178.0
        let intradayHeaderAndChart: CGFloat = 26.0 + intradayChartHeight
        let intradayHeight: CGFloat = intradayHeaderAndChart + 30.0                    // Intraday Distribution (+22pt legend room)
        let heatmapRowsHeight: CGFloat = CGFloat(max(1, heatmapRows.count)) * heatRowH
        let heatmapHeight: CGFloat = 76.0 + heatmapRowsHeight                          // Top 15 Heatmap (26 + 24 + 26 + rows)
        let etfRowsHeight: CGFloat = CGFloat(max(1, etfRows.count)) * rowH
        let etfHeight: CGFloat = 80.0 + etfRowsHeight                                  // ETF Top 10 (26 + 28 + 26 + rows)
        let stockRowsHeight: CGFloat = CGFloat(max(1, stockRows.count)) * rowH
        let stockHeight: CGFloat = 78.0 + stockRowsHeight                              // Stock Top 25 (26 + 28 + 24 + rows)
        let footerHeight: CGFloat = 68.0                                               // Footer + bottom pad

        let upperHeight: CGFloat = topPadding + mastheadHeight + indexHeight
        let middleHeight: CGFloat = intradayHeight + heatmapHeight + etfHeight
        let lowerHeight: CGFloat = stockHeight + footerHeight
        let totalHeight: CGFloat = upperHeight + middleHeight + lowerHeight

        let format = UIGraphicsImageRendererFormat()
        format.scale = safeScale
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: totalHeight), format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            paperColor.setFill()
            cg.fill(CGRect(x: 0, y: 0, width: width, height: totalHeight))

            var y: CGFloat = 32.0
            let watermarkText = watermark ? L10n.BrandText.curatedBy(language) : "OptionBrief · Market Microstructure"

            // --- Masthead ---
            drawText(
                L10n.ReportText.sheetTitle(snapshot.dateISO, language),
                in: CGRect(x: margin, y: y, width: contentW - 80, height: 34),
                font: .systemFont(ofSize: 24, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            drawText(
                watermarkText,
                in: CGRect(x: margin, y: y + 36, width: contentW - 80, height: 20),
                font: .systemFont(ofSize: 13, weight: .regular),
                color: mutedInk,
                alignment: .left
            )

            if watermark {
                let sealRect = CGRect(x: width - margin - 62, y: y + 4, width: 62, height: 42)
                let sealPath = UIBezierPath(roundedRect: sealRect, cornerRadius: 5)
                paperColor.setFill()
                sealPath.fill()
                ruleColor.setStroke()
                sealPath.lineWidth = 1.4
                sealPath.stroke()
                drawText(
                    "KZG",
                    in: sealRect.offsetBy(dx: 0, dy: 10),
                    font: .systemFont(ofSize: 16, weight: .bold),
                    color: inkColor,
                    alignment: .center
                )
            }

            y += 68.0
            drawHorizontalRule(cg: cg, x: margin, y: y, width: contentW, thickness: 1.0)
            y += 22.0

            // --- Section 1: Index Options ---
            drawSectionHeader(
                title: L10n.ReportText.indexOptions(language),
                watermark: watermark ? watermarkText : "",
                x: margin,
                y: y,
                width: contentW
            )
            y += 26.0

            let idxColX: [CGFloat] = [margin, margin + 220, margin + 620, margin + 840]
            let idxColW: [CGFloat] = [210, 390, 210, contentW - 840]
            fillRect(cg: cg, rect: CGRect(x: margin, y: y, width: contentW, height: 28), color: headerBgColor)
            drawText(L10n.ReportText.colRank(language), in: CGRect(x: idxColX[0] + 10, y: y + 6, width: idxColW[0] - 12, height: 18), font: .systemFont(ofSize: 12, weight: .semibold), color: inkColor, alignment: .left)
            drawText(L10n.ReportText.colSymbol(language), in: CGRect(x: idxColX[1] + 6, y: y + 6, width: idxColW[1] - 12, height: 18), font: .systemFont(ofSize: 12, weight: .semibold), color: inkColor, alignment: .left)
            drawText(L10n.ReportText.colVolumeUnit(language), in: CGRect(x: idxColX[2], y: y + 6, width: idxColW[2] - 10, height: 18), font: .systemFont(ofSize: 12, weight: .semibold), color: inkColor, alignment: .right)
            drawText(L10n.ReportText.colCPRatio(language), in: CGRect(x: idxColX[3], y: y + 6, width: idxColW[3] - 12, height: 18), font: .systemFont(ofSize: 12, weight: .semibold), color: inkColor, alignment: .right)
            y += 28.0

            for row in indexRows {
                let cpCellRect = CGRect(x: idxColX[3], y: y, width: idxColW[3], height: 28)
                let (cpFill, cpInk) = rampColorAndInk(forCP: row.cpRatio)
                fillRect(cg: cg, rect: cpCellRect, color: cpFill)
                drawText("\(row.rank)", in: CGRect(x: idxColX[0] + 10, y: y + 6, width: idxColW[0] - 12, height: 18), font: .monospacedDigitSystemFont(ofSize: 12.5, weight: .regular), color: secondaryInk, alignment: .left)
                drawText(row.symbol, in: CGRect(x: idxColX[1] + 6, y: y + 6, width: idxColW[1] - 12, height: 18), font: .systemFont(ofSize: 13, weight: .bold), color: inkColor, alignment: .left)
                drawText(formatComma1(row.volumeTenK), in: CGRect(x: idxColX[2], y: y + 6, width: idxColW[2] - 10, height: 18), font: .monospacedDigitSystemFont(ofSize: 12.5, weight: .medium), color: inkColor, alignment: .right)
                drawText(OptionAnalyticsEngine.safeFormatCP(row.cpRatio), in: CGRect(x: idxColX[3], y: y + 6, width: idxColW[3] - 12, height: 18), font: .monospacedDigitSystemFont(ofSize: 12.5, weight: .semibold), color: cpInk, alignment: .right)
                y += 28.0
                drawHorizontalRule(cg: cg, x: margin, y: y, width: contentW, thickness: 0.7)
            }
            y += 24.0

            // --- Section 2: Intraday Volume Distribution (13 Bars) ---
            drawSectionHeader(
                title: L10n.ReportText.intradayDistribution(language),
                watermark: watermark ? watermarkText : "",
                x: margin,
                y: y,
                width: contentW
            )
            y += 26.0
            drawIntradayBarChart(
                cg: cg,
                buckets: snapshot.intradayBuckets,
                rect: CGRect(x: margin, y: y, width: contentW, height: intradayChartHeight),
                language: language
            )
            let intradayAdvance: CGFloat = intradayChartHeight + 30.0
            y += intradayAdvance

            // --- Section 3: Intraday Heatmap Top 15 (15 × 13) ---
            drawSectionHeader(
                title: L10n.ReportText.intradayHeatmapTop15(language),
                watermark: watermark ? watermarkText : "",
                x: margin,
                y: y,
                width: contentW
            )
            y += 26.0
            drawIntradayHeatmapTable(
                cg: cg,
                rows: heatmapRows,
                x: margin,
                y: y,
                width: contentW,
                rowHeight: heatRowH,
                language: language
            )
            y += 24.0 + CGFloat(max(1, heatmapRows.count)) * heatRowH + 26.0

            // --- Section 4: ETF Options Top 10 ---
            drawSectionHeader(
                title: L10n.ReportText.etfOptionsTop10(language),
                watermark: watermark ? watermarkText : "",
                x: margin,
                y: y,
                width: contentW
            )
            y += 26.0
            y = drawRankedTable(
                cg: cg,
                rows: etfRows,
                x: margin,
                startY: y,
                width: contentW,
                rowHeight: rowH,
                language: language
            )
            y += 26.0

            // --- Section 5: Single-Stock Options Top 25 ---
            drawSectionHeader(
                title: L10n.ReportText.singleStockTop25(language),
                watermark: watermark ? watermarkText : "",
                x: margin,
                y: y,
                width: contentW
            )
            y += 26.0
            y = drawRankedTable(
                cg: cg,
                rows: stockRows,
                x: margin,
                startY: y,
                width: contentW,
                rowHeight: rowH,
                language: language
            )
            y += 22.0

            // --- Footer & Footnote ---
            drawHorizontalRule(cg: cg, x: margin, y: y, width: contentW, thickness: 1.0)
            y += 12.0
            drawText(
                L10n.ReportText.leapFootnote(language),
                in: CGRect(x: margin, y: y, width: contentW, height: 18),
                font: .systemFont(ofSize: 11, weight: .regular),
                color: mutedInk,
                alignment: .left
            )
            if watermark {
                drawText(
                    L10n.BrandText.curatedFooter(language),
                    in: CGRect(x: margin, y: y + 20, width: contentW, height: 18),
                    font: .systemFont(ofSize: 11.5, weight: .semibold),
                    color: secondaryInk,
                    alignment: .right
                )
            }
        }
    }

    /// Returns crisp encoded PNG `Data` for the Daily Sheet (validates non-empty PNG output).
    public static func renderDailySheetPNG(
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        scale: CGFloat = 2.0
    ) -> Data {
        let image = renderDailySheetImage(
            snapshot: snapshot,
            language: language,
            watermark: watermark,
            scale: scale
        )
        return image.pngData() ?? Data()
    }

    /// Async off-main-thread wrapper returning high-DPI Daily Sheet PNG bytes.
    public static func renderDailySheetPNGAsync(
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        scale: CGFloat = 2.0
    ) async -> Data {
        await Task.detached(priority: .userInitiated) {
            renderDailySheetPNG(snapshot: snapshot, language: language, watermark: watermark, scale: scale)
        }.value
    }

    // MARK: Public API — 1080×1350 Obsidian Velvet & Burnished Gold Single-Symbol Monograph Share Card

    /// Renders a museum-grade `1080×1350` (4:5 portrait) Obsidian Velvet & Burnished Antique Gold
    /// KZG Single-Symbol Monograph Share Card ideal for X, WeChat, and ZSXQ.
    public static func renderSymbolCardImage(
        row: DailyOptionTickerRow,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        customNote: String? = nil,
        scale: CGFloat = 1.0
    ) -> UIImage {
        let safeScale: CGFloat = scale.isFinite ? min(max(scale, 0.5), 3.0) : 1.0
        let width: CGFloat = 1080.0
        let height: CGFloat = 1350.0
        let margin: CGFloat = 56.0
        let contentW: CGFloat = width - margin * 2.0

        let format = UIGraphicsImageRendererFormat()
        format.scale = safeScale
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            drawSymbolCardBackdrop(cg: cg, width: width, height: height)
            drawSymbolCardMasthead(
                cg: cg,
                row: row,
                snapshot: snapshot,
                language: language,
                watermark: watermark,
                margin: margin,
                contentW: contentW
            )
            drawSymbolCardHero(
                cg: cg,
                row: row,
                language: language,
                margin: margin,
                contentW: contentW
            )
            drawSymbolCardTelemetryGrid(
                cg: cg,
                row: row,
                language: language,
                margin: margin,
                contentW: contentW,
                startY: 326.0
            )
            drawSymbolCardHottestContract(
                cg: cg,
                row: row,
                language: language,
                margin: margin,
                contentW: contentW,
                startY: 598.0
            )
            drawSymbolCardSparkline60D(
                cg: cg,
                row: row,
                snapshot: snapshot,
                language: language,
                margin: margin,
                contentW: contentW,
                startY: 706.0
            )
            drawSymbolCardIntradayStrip(
                cg: cg,
                row: row,
                language: language,
                margin: margin,
                contentW: contentW,
                startY: 968.0
            )
            drawSymbolCardNoteAndFooter(
                cg: cg,
                snapshot: snapshot,
                language: language,
                watermark: watermark,
                customNote: customNote,
                margin: margin,
                contentW: contentW
            )
        }
    }

    /// Returns crisp encoded PNG `Data` for the `1080×1350` Obsidian-Gold Single-Symbol Monograph Share Card.
    /// Default parameters support both full `(row:snapshot:language:watermark:customNote:scale:)` and compact `(row:snapshot:language:watermark:)` calls cleanly.
    public static func renderSymbolCardPNG(
        row: DailyOptionTickerRow,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        customNote: String? = nil,
        scale: CGFloat = 1.0
    ) -> Data {
        let image = renderSymbolCardImage(
            row: row,
            snapshot: snapshot,
            language: language,
            watermark: watermark,
            customNote: customNote,
            scale: scale
        )
        return image.pngData() ?? Data()
    }

    /// Async off-main-thread wrapper returning high-DPI Single-Symbol Monograph Share Card PNG bytes.
    public static func renderSymbolCardPNGAsync(
        row: DailyOptionTickerRow,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        customNote: String? = nil,
        scale: CGFloat = 1.0
    ) async -> Data {
        await Task.detached(priority: .userInitiated) {
            renderSymbolCardPNG(
                row: row,
                snapshot: snapshot,
                language: language,
                watermark: watermark,
                customNote: customNote,
                scale: scale
            )
        }.value
    }

    // MARK: Public API — Async Deadlock-Free 3-Page Vector Institutional PDF Monograph

    /// Renders a 3-page pure-vector US Letter PDF monograph completely off the main thread.
    /// Zero `UIImage` / JPEG encoding inside the `UIGraphicsPDFRenderer.pdfData` closure guarantees zero deadlock.
    public static func renderMonographPDFAsync(
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage = .zhHans,
        watermark: Bool = true,
        customNote: String? = nil
    ) async -> Data {
        await Task.detached(priority: .userInitiated) {
            renderMonographPDFSync(
                snapshot: snapshot,
                language: language,
                watermark: watermark,
                customNote: customNote
            )
        }.value
    }

    private static func renderMonographPDFSync(
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage,
        watermark: Bool,
        customNote: String? = nil
    ) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter Portrait
        let margin: CGFloat = 34
        let contentW = pageRect.width - margin * 2

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextCreator as String: "OptionBrief · KZG Option House",
            kCGPDFContextAuthor as String: watermark ? "KZG Option House" : "OptionBrief",
            kCGPDFContextTitle as String: L10n.ReportText.sheetTitle(snapshot.dateISO, language)
        ]

        let percentiles = OptionAnalyticsEngine.sessionPercentiles(snapshot: snapshot)
        let riskRadar = OptionAnalyticsEngine.intradayRiskRadar(
            buckets: snapshot.intradayBuckets,
            top15: snapshot.intradayHeatmapTop15
        )
        let rotation = OptionAnalyticsEngine.rotationAnalytics(rows: snapshot.allRankedRows)
        let fiveDay = OptionAnalyticsEngine.fiveDayStageSummary(snapshot.crossDayHistory)
        let isZH = language == .zhHans
        let cleanNote: String? = {
            guard let raw = customNote?.trimmingCharacters(in: .whitespacesAndNewlines), raw.isEmpty == false else {
                return nil
            }
            return raw
        }()

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        return renderer.pdfData { ctx in
            // =====================================================================
            // PAGE 1: Session Tape & Daily Sheet Summary
            // =====================================================================
            ctx.beginPage()
            let cg1 = ctx.cgContext
            paperColor.setFill()
            cg1.fill(pageRect)

            drawPDFPageHeader(
                cg: cg1,
                pageNumber: 1,
                subtitle: L10n.t("第 1 页 · 交易日总线与每日分钟简报", "Page 1 · Session Tape & Daily Sheet", language),
                dateISO: snapshot.dateISO,
                watermark: watermark,
                margin: margin,
                width: contentW
            )

            var y: CGFloat = 94
            let heroH: CGFloat = cleanNote == nil ? 64.0 : 56.0
            let heroAdvance: CGFloat = cleanNote == nil ? 76.0 : 62.0
            // Hero Editorial Headline Box
            fillRect(cg: cg1, rect: CGRect(x: margin, y: y, width: contentW, height: heroH), color: inkColor)
            fillRect(cg: cg1, rect: CGRect(x: margin, y: y, width: 3.5, height: heroH), color: goldAccent)
            drawText(
                isZH ? snapshot.digest.headlineZH : snapshot.digest.headlineEN,
                in: CGRect(x: margin + 14, y: y + 8, width: contentW - 24, height: 22),
                font: .systemFont(ofSize: 15, weight: .bold),
                color: paperColor,
                alignment: .left
            )
            drawText(
                isZH ? snapshot.digest.subtitleZH : snapshot.digest.subtitleEN,
                in: CGRect(x: margin + 14, y: y + 32, width: contentW - 24, height: 18),
                font: .monospacedDigitSystemFont(ofSize: 10, weight: .regular),
                color: UIColor(white: 0.80, alpha: 1.0),
                alignment: .left
            )
            y += heroAdvance

            if let note = cleanNote {
                let noteRect = CGRect(x: margin, y: y, width: contentW, height: 22.0)
                fillRect(cg: cg1, rect: noteRect, color: pdfNoteTint)
                fillRect(cg: cg1, rect: CGRect(x: margin, y: y, width: 3.0, height: 22.0), color: goldAccent)
                let notePrefix = L10n.t("简报批注", "NOTE", language)
                drawText(
                    "\(notePrefix) · \(note)",
                    in: CGRect(x: margin + 10, y: y + 4.5, width: contentW - 18, height: 14),
                    font: .systemFont(ofSize: 9.5, weight: .semibold),
                    color: inkColor,
                    alignment: .left
                )
                y += 28.0
            }

            // 4 KPI Summary Strip
            let kpiH: CGFloat = cleanNote == nil ? 54.0 : 52.0
            let kpiAdvance: CGFloat = cleanNote == nil ? 66.0 : 60.0
            let kpiW = (contentW - 18) / 4.0
            let kpis: [(String, String, String)] = [
                (
                    L10n.OverviewText.totalOptionVolume(language),
                    OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isZH),
                    "vs prev \(OptionAnalyticsEngine.safeFormatPct(snapshot.volumeVsPrevPct)) · #\(percentiles.volume.highRank)/\(percentiles.totalSessions)"
                ),
                (
                    L10n.OverviewText.premiumNotional(language),
                    OptionAnalyticsEngine.safeFormatPremium(billions: snapshot.totalPremiumBillions),
                    "P\(String(format: "%.1f", percentiles.premium.percentile)) · #\(percentiles.premium.highRank)"
                ),
                (
                    L10n.OverviewText.callPutVolume(language),
                    OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio),
                    "P\(String(format: "%.1f", percentiles.cpRatio.percentile)) · Stock CP \(OptionAnalyticsEngine.safeFormatCP(snapshot.stockLane.cpRatio))"
                ),
                (
                    L10n.OverviewText.dominantLane(language),
                    isZH ? snapshot.dominantLane.lane.titleZH : snapshot.dominantLane.lane.titleEN,
                    String(format: "Idx %.1f%% · ETF %.1f%% · Stk %.1f%%", snapshot.indexLane.sharePct, snapshot.etfLane.sharePct, snapshot.stockLane.sharePct)
                )
            ]
            for (idx, item) in kpis.enumerated() {
                let bx = margin + CGFloat(idx) * (kpiW + 6)
                let box = CGRect(x: bx, y: y, width: kpiW, height: kpiH)
                fillRect(cg: cg1, rect: box, color: headerBgColor)
                fillRect(cg: cg1, rect: CGRect(x: bx, y: y, width: 2.5, height: kpiH), color: idx == 0 ? terracottaAccent : goldAccent)
                drawText(item.0, in: CGRect(x: bx + 8, y: y + 5, width: kpiW - 12, height: 12), font: .systemFont(ofSize: 8.5, weight: .semibold), color: mutedInk, alignment: .left)
                drawText(item.1, in: CGRect(x: bx + 8, y: y + 19, width: kpiW - 12, height: 16), font: .monospacedDigitSystemFont(ofSize: 12.5, weight: .bold), color: inkColor, alignment: .left)
                drawText(item.2, in: CGRect(x: bx + 8, y: y + 36, width: kpiW - 12, height: 12), font: .monospacedDigitSystemFont(ofSize: 7.5, weight: .regular), color: secondaryInk, alignment: .left)
            }
            y += kpiAdvance

            // Intraday 13-Bar Distribution (Vector)
            let pdfBarChartH: CGFloat = cleanNote == nil ? 108.0 : 100.0
            let pdfBarAdvance: CGFloat = pdfBarChartH + 12.0
            drawText(
                L10n.ReportText.intradayDistribution(language),
                in: CGRect(x: margin, y: y, width: contentW, height: 16),
                font: .systemFont(ofSize: 11, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y += 18
            drawIntradayBarChart(
                cg: cg1,
                buckets: snapshot.intradayBuckets,
                rect: CGRect(x: margin, y: y, width: contentW, height: pdfBarChartH),
                language: language
            )
            y += pdfBarAdvance

            // Top Active Leaders Table (Index 3 + Top 12 Stocks/ETFs)
            drawText(
                L10n.t("核心指数与高活性标的榜单", "Leading Index, ETF & Single-Stock Options", language),
                in: CGRect(x: margin, y: y, width: contentW, height: 16),
                font: .systemFont(ofSize: 11, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y += 18
            let summaryRows = Array(snapshot.indexRows.prefix(3))
                + Array(snapshot.etfRows.prefix(4))
                + Array(snapshot.stockRows.prefix(10))
            _ = drawCompactPDFTable(
                cg: cg1,
                rows: summaryRows,
                x: margin,
                startY: y,
                width: contentW,
                rowHeight: 19.5,
                language: language
            )

            drawPDFPageFooter(cg: cg1, pageRect: pageRect, margin: margin, language: language, watermark: watermark)

            // =====================================================================
            // PAGE 2: Options Flow & Intraday Risk Radar
            // =====================================================================
            ctx.beginPage()
            let cg2 = ctx.cgContext
            paperColor.setFill()
            cg2.fill(pageRect)

            drawPDFPageHeader(
                cg: cg2,
                pageNumber: 2,
                subtitle: L10n.t("第 2 页 · 期权资金流与日内风险雷达", "Page 2 · Options Flow & Intraday Risk Radar", language),
                dateISO: snapshot.dateISO,
                watermark: watermark,
                margin: margin,
                width: contentW
            )

            var y2: CGFloat = 94
            // Risk Radar Summary Bar
            fillRect(cg: cg2, rect: CGRect(x: margin, y: y2, width: contentW, height: 48), color: headerBgColor)
            fillRect(cg: cg2, rect: CGRect(x: margin, y: y2, width: 3.5, height: 48), color: riskRadar.riskScore >= 65 ? terracottaAccent : goldAccent)
            drawText(
                "\(L10n.IntradayText.riskRadar(language)): \(riskRadar.riskScore) / 100",
                in: CGRect(x: margin + 12, y: y2 + 7, width: 220, height: 16),
                font: .monospacedDigitSystemFont(ofSize: 12.5, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            drawText(
                "\(L10n.IntradayText.outlierBucket(language)): \(riskRadar.peakShockSlot) (\(OptionAnalyticsEngine.safeFormatPct(riskRadar.peakShockDeltaPct))) · \(L10n.IntradayText.hotCoolCount(hot: riskRadar.hotBucketCount, cool: riskRadar.coolBucketCount, language))",
                in: CGRect(x: margin + 12, y: y2 + 26, width: contentW - 24, height: 15),
                font: .monospacedDigitSystemFont(ofSize: 9.5, weight: .regular),
                color: secondaryInk,
                alignment: .left
            )
            y2 += 60

            // Top 14 Flow Tape Entries
            drawText(
                L10n.FlowText.tapeTitle(language),
                in: CGRect(x: margin, y: y2, width: contentW, height: 16),
                font: .systemFont(ofSize: 11, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y2 += 18
            fillRect(cg: cg2, rect: CGRect(x: margin, y: y2, width: contentW, height: 20), color: inkColor)
            drawText(L10n.FlowText.colTime(language), in: CGRect(x: margin + 8, y: y2 + 4, width: 52, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .left)
            drawText(L10n.ReportText.colSymbol(language), in: CGRect(x: margin + 64, y: y2 + 4, width: 64, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .left)
            drawText(L10n.FlowText.colStrategy(language), in: CGRect(x: margin + 132, y: y2 + 4, width: 175, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .left)
            drawText(L10n.FlowText.colExpiry(language), in: CGRect(x: margin + 312, y: y2 + 4, width: 62, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .left)
            drawText(L10n.FlowText.colPremium(language), in: CGRect(x: margin + 378, y: y2 + 4, width: 82, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .right)
            drawText(L10n.FlowText.colType(language), in: CGRect(x: margin + 468, y: y2 + 4, width: contentW - 474, height: 13), font: .systemFont(ofSize: 8.5, weight: .bold), color: paperColor, alignment: .right)
            y2 += 20

            let topFlows = Array(snapshot.flowEntries.sorted { $0.premiumMillions > $1.premiumMillions }.prefix(14))
            for entry in topFlows {
                let stripe = entry.isBullish ? terracottaAccent : cobaltBarColor
                fillRect(cg: cg2, rect: CGRect(x: margin, y: y2, width: 2.5, height: 18), color: stripe)
                drawText(entry.time, in: CGRect(x: margin + 8, y: y2 + 3, width: 52, height: 13), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .regular), color: mutedInk, alignment: .left)
                drawText(entry.symbol, in: CGRect(x: margin + 64, y: y2 + 3, width: 64, height: 13), font: .systemFont(ofSize: 9, weight: .bold), color: inkColor, alignment: .left)
                drawText(entry.strategyText, in: CGRect(x: margin + 132, y: y2 + 3, width: 175, height: 13), font: .systemFont(ofSize: 8.5, weight: .regular), color: secondaryInk, alignment: .left)
                drawText(isZH ? entry.expiryBucket.titleZH : entry.expiryBucket.titleEN, in: CGRect(x: margin + 312, y: y2 + 3, width: 62, height: 13), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .regular), color: secondaryInk, alignment: .left)
                drawText(OptionAnalyticsEngine.safeFormatPremium(millions: entry.premiumMillions), in: CGRect(x: margin + 378, y: y2 + 3, width: 82, height: 13), font: .monospacedDigitSystemFont(ofSize: 9, weight: .bold), color: goldAccent, alignment: .right)
                drawText(isZH ? entry.orderType.titleZH : entry.orderType.titleEN, in: CGRect(x: margin + 468, y: y2 + 3, width: contentW - 474, height: 13), font: .systemFont(ofSize: 8.5, weight: .semibold), color: stripe, alignment: .right)
                y2 += 18
                drawHorizontalRule(cg: cg2, x: margin, y: y2, width: contentW, thickness: 0.5)
            }
            y2 += 16

            // Compact Intraday Top 12 Heatmap
            drawText(
                L10n.ReportText.intradayHeatmapTop15(language),
                in: CGRect(x: margin, y: y2, width: contentW, height: 16),
                font: .systemFont(ofSize: 11, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y2 += 18
            drawIntradayHeatmapTable(
                cg: cg2,
                rows: Array(snapshot.intradayHeatmapTop15.prefix(12)),
                x: margin,
                y: y2,
                width: contentW,
                rowHeight: 17.5,
                language: language
            )

            drawPDFPageFooter(cg: cg2, pageRect: pageRect, margin: margin, language: language, watermark: watermark)

            // =====================================================================
            // PAGE 3: Cross-Day Trends & 4-Quadrant Symbol Rotation
            // =====================================================================
            ctx.beginPage()
            let cg3 = ctx.cgContext
            paperColor.setFill()
            cg3.fill(pageRect)

            drawPDFPageHeader(
                cg: cg3,
                pageNumber: 3,
                subtitle: L10n.t("第 3 页 · 跨日趋势与四象限轮动分布", "Page 3 · Cross-Day Trends & 4-Quadrant Rotation", language),
                dateISO: snapshot.dateISO,
                watermark: watermark,
                margin: margin,
                width: contentW
            )

            var y3: CGFloat = 94
            // 5-Day Stage Summary Strip
            fillRect(cg: cg3, rect: CGRect(x: margin, y: y3, width: contentW, height: 48), color: headerBgColor)
            fillRect(cg: cg3, rect: CGRect(x: margin, y: y3, width: 3.5, height: 48), color: goldAccent)
            drawText(
                "\(L10n.CrossDayText.fiveDayStage(language)): \(isZH ? fiveDay.verdictZH : fiveDay.verdictEN)",
                in: CGRect(x: margin + 12, y: y3 + 7, width: contentW - 24, height: 16),
                font: .systemFont(ofSize: 11.5, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            drawText(
                "5D Vol \(OptionAnalyticsEngine.safeFormatPct(fiveDay.volChangePct)) · 5D Prem \(OptionAnalyticsEngine.safeFormatPct(fiveDay.premChangePct)) · Avg CP \(OptionAnalyticsEngine.safeFormatCP(fiveDay.currentAvgCP)) · Up Steps \(fiveDay.upSteps)/\(fiveDay.totalSteps)",
                in: CGRect(x: margin + 12, y: y3 + 26, width: contentW - 24, height: 15),
                font: .monospacedDigitSystemFont(ofSize: 9.5, weight: .regular),
                color: secondaryInk,
                alignment: .left
            )
            y3 += 58

            // 60-Session Cross-Day Volume Vector Curve
            drawText(
                L10n.t("近 60 个交易日总成交量走势", "Trailing 60-Session Option Volume Trajectory", language),
                in: CGRect(x: margin, y: y3, width: contentW, height: 16),
                font: .systemFont(ofSize: 11, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y3 += 18
            drawCrossDayVectorChart(
                cg: cg3,
                history: Array(snapshot.crossDayHistory.suffix(60)),
                rect: CGRect(x: margin, y: y3, width: contentW, height: 132)
            )
            y3 += 146

            // 4-Quadrant Rotation Vector Scatter Plot
            drawText(
                "\(L10n.RotationText.rotationQuadrant(language)) · \(L10n.RotationText.breadth(language)) \(OptionAnalyticsEngine.safeFormatPct(rotation.breadthPct, decimals: 1, showPlus: false)) (\(rotation.warmCount)/\(rotation.coolCount)) · \(L10n.RotationText.capitalConfirmation(language)) \(OptionAnalyticsEngine.safeFormatPct(rotation.capitalConfirmationRatePct, decimals: 1, showPlus: false))",
                in: CGRect(x: margin, y: y3, width: contentW, height: 16),
                font: .systemFont(ofSize: 10.5, weight: .bold),
                color: inkColor,
                alignment: .left
            )
            y3 += 18
            drawPDFRotationScatter(
                cg: cg3,
                rows: snapshot.allRankedRows,
                rect: CGRect(x: margin, y: y3, width: contentW, height: 196),
                language: language
            )
            y3 += 210

            // Warming & Cooling Leaders Two-Column Table
            let halfW = (contentW - 14) * 0.5
            drawText(L10n.RotationText.warmingList(language), in: CGRect(x: margin, y: y3, width: halfW, height: 16), font: .systemFont(ofSize: 10.5, weight: .bold), color: terracottaAccent, alignment: .left)
            drawText(L10n.RotationText.coolingList(language), in: CGRect(x: margin + halfW + 14, y: y3, width: halfW, height: 16), font: .systemFont(ofSize: 10.5, weight: .bold), color: cobaltBarColor, alignment: .left)
            y3 += 18

            let warmList = Array(rotation.warmingRanked.prefix(6))
            let coolList = Array(rotation.coolingRanked.prefix(6))
            for idx in 0..<max(warmList.count, coolList.count) {
                let rowY = y3 + CGFloat(idx) * 18.5
                if idx < warmList.count {
                    let wRow = warmList[idx]
                    drawText(wRow.symbol, in: CGRect(x: margin, y: rowY, width: 64, height: 15), font: .systemFont(ofSize: 9.5, weight: .bold), color: inkColor, alignment: .left)
                    drawText(OptionAnalyticsEngine.safeFormatPremium(millions: wRow.premiumMillions), in: CGRect(x: margin + 68, y: rowY, width: 90, height: 15), font: .monospacedDigitSystemFont(ofSize: 9, weight: .regular), color: secondaryInk, alignment: .left)
                    drawText(OptionAnalyticsEngine.safeFormatPct(wRow.volDelta20DPct), in: CGRect(x: margin + halfW - 76, y: rowY, width: 76, height: 15), font: .monospacedDigitSystemFont(ofSize: 9.5, weight: .bold), color: terracottaAccent, alignment: .right)
                }
                if idx < coolList.count {
                    let cRow = coolList[idx]
                    let cx = margin + halfW + 14
                    drawText(cRow.symbol, in: CGRect(x: cx, y: rowY, width: 64, height: 15), font: .systemFont(ofSize: 9.5, weight: .bold), color: inkColor, alignment: .left)
                    drawText(OptionAnalyticsEngine.safeFormatPremium(millions: cRow.premiumMillions), in: CGRect(x: cx + 68, y: rowY, width: 90, height: 15), font: .monospacedDigitSystemFont(ofSize: 9, weight: .regular), color: secondaryInk, alignment: .left)
                    drawText(OptionAnalyticsEngine.safeFormatPct(cRow.volDelta20DPct), in: CGRect(x: cx + halfW - 76, y: rowY, width: 76, height: 15), font: .monospacedDigitSystemFont(ofSize: 9.5, weight: .bold), color: cobaltBarColor, alignment: .right)
                }
                drawHorizontalRule(cg: cg3, x: margin, y: rowY + 16.5, width: contentW, thickness: 0.45)
            }

            drawPDFPageFooter(cg: cg3, pageRect: pageRect, margin: margin, language: language, watermark: watermark)
        }
    }

    // MARK: Private CoreGraphics Vector Drawing Helpers

    private static func drawPDFPageHeader(
        cg: CGContext,
        pageNumber: Int,
        subtitle: String,
        dateISO: String,
        watermark: Bool,
        margin: CGFloat,
        width: CGFloat
    ) {
        drawText(
            watermark ? "KZG OPTION HOUSE · \(dateISO)" : "OPTIONBRIEF · \(dateISO)",
            in: CGRect(x: margin, y: 28, width: width - 64, height: 22),
            font: .systemFont(ofSize: 16, weight: .bold),
            color: inkColor,
            alignment: .left
        )
        drawText(
            subtitle,
            in: CGRect(x: margin, y: 52, width: width - 64, height: 15),
            font: .systemFont(ofSize: 9.5, weight: .medium),
            color: mutedInk,
            alignment: .left
        )
        if watermark {
            let box = CGRect(x: margin + width - 46, y: 28, width: 46, height: 32)
            let p = UIBezierPath(roundedRect: box, cornerRadius: 4)
            ruleColor.setStroke()
            p.lineWidth = 1.0
            p.stroke()
            drawText("KZG", in: box.offsetBy(dx: 0, dy: 7), font: .systemFont(ofSize: 12, weight: .bold), color: inkColor, alignment: .center)
        } else {
            drawText("P\(pageNumber)/3", in: CGRect(x: margin + width - 46, y: 34, width: 46, height: 16), font: .monospacedDigitSystemFont(ofSize: 10, weight: .semibold), color: mutedInk, alignment: .right)
        }
        drawHorizontalRule(cg: cg, x: margin, y: 76, width: width, thickness: 1.0)
    }

    private static func drawPDFPageFooter(
        cg: CGContext,
        pageRect: CGRect,
        margin: CGFloat,
        language: AppLanguage,
        watermark: Bool
    ) {
        let fy = pageRect.height - 42
        let width = pageRect.width - margin * 2
        drawHorizontalRule(cg: cg, x: margin, y: fy, width: width, thickness: 0.7)
        drawText(
            L10n.BrandText.disclaimer(language),
            in: CGRect(x: margin, y: fy + 6, width: width * 0.72, height: 24),
            font: .systemFont(ofSize: 7.5, weight: .regular),
            color: mutedInk,
            alignment: .left
        )
        if watermark {
            drawText(
                L10n.BrandText.curatedBy(language),
                in: CGRect(x: margin + width * 0.72, y: fy + 8, width: width * 0.28, height: 16),
                font: .systemFont(ofSize: 8, weight: .semibold),
                color: secondaryInk,
                alignment: .right
            )
        }
    }

    private static func drawSectionHeader(title: String, watermark: String, x: CGFloat, y: CGFloat, width: CGFloat) {
        drawText(
            title,
            in: CGRect(x: x, y: y, width: width * 0.65, height: 22),
            font: .systemFont(ofSize: 16, weight: .bold),
            color: inkColor,
            alignment: .left
        )
        if watermark.isEmpty == false {
            drawText(
                watermark,
                in: CGRect(x: x + width * 0.60, y: y + 4, width: width * 0.40, height: 16),
                font: .systemFont(ofSize: 11, weight: .regular),
                color: mutedInk,
                alignment: .right
            )
        }
    }

    private static func drawIntradayBarChart(
        cg: CGContext,
        buckets: [IntradayBucketMetric],
        rect: CGRect,
        language: AppLanguage
    ) {
        guard buckets.isEmpty == false else { return }
        let isWideSheet = rect.width > 800
        let maxVol = max(1.0, buckets.map { max(0.0, OptionAnalyticsEngine.finite($0.volumeTenK)) }.max() ?? 1.0)
        let topPad: CGFloat = 18.0
        let bottomPad: CGFloat = isWideSheet ? 46.0 : 24.0
        let availableH: CGFloat = rect.height - topPad
        let barAreaH = max(20.0, availableH - bottomPad)
        let slotW = rect.width / CGFloat(buckets.count)
        let barW = max(8.0, slotW * 0.68)
        let axisY: CGFloat = rect.minY + topPad + barAreaH
        let slotLabelY: CGFloat = axisY + 4.0
        let slotLabelH: CGFloat = 13.0

        for (idx, bucket) in buckets.enumerated() {
            let vol = max(0.0, OptionAnalyticsEngine.finite(bucket.volumeTenK))
            let barH = max(3.0, CGFloat(vol / maxVol) * barAreaH)
            let slotX: CGFloat = rect.minX + CGFloat(idx) * slotW
            let bx: CGFloat = slotX + (slotW - barW) * 0.5
            let by: CGFloat = axisY - barH
            fillRect(cg: cg, rect: CGRect(x: bx, y: by, width: barW, height: barH), color: cobaltBarColor)

            let valFontSize: CGFloat = isWideSheet ? 10.5 : 7.0
            let lblFontSize: CGFloat = isWideSheet ? 10.5 : 7.0
            let valY: CGFloat = max(rect.minY, by - 15.0)
            drawText(
                formatComma1(vol),
                in: CGRect(x: slotX, y: valY, width: slotW, height: 14.0),
                font: .monospacedDigitSystemFont(ofSize: valFontSize, weight: .semibold),
                color: cobaltBarColor,
                alignment: .center
            )
            drawText(
                bucket.slot,
                in: CGRect(x: slotX, y: slotLabelY, width: slotW, height: slotLabelH),
                font: .monospacedDigitSystemFont(ofSize: lblFontSize, weight: .regular),
                color: secondaryInk,
                alignment: .center
            )
        }
        drawHorizontalRule(cg: cg, x: rect.minX, y: axisY, width: rect.width, thickness: 0.7)
        if isWideSheet {
            let legendW: CGFloat = 122.0
            let legendX: CGFloat = rect.maxX - legendW
            let slotLabelBottom: CGFloat = slotLabelY + slotLabelH
            let legendY: CGFloat = slotLabelBottom + 16.0
            fillRect(cg: cg, rect: CGRect(x: legendX, y: legendY + 2.0, width: 9.0, height: 9.0), color: cobaltBarColor)
            drawText(
                L10n.ReportText.colVolumeUnit(language),
                in: CGRect(x: legendX + 13.0, y: legendY, width: legendW - 13.0, height: 13.0),
                font: .systemFont(ofSize: 10.5, weight: .medium),
                color: secondaryInk,
                alignment: .left
            )
        }
    }

    private static func drawIntradayHeatmapTable(
        cg: CGContext,
        rows: [DailyOptionTickerRow],
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        rowHeight: CGFloat,
        language: AppLanguage
    ) {
        let slots = IntradayBucketMetric.allSlots
        let symW: CGFloat = width > 800 ? 86 : 48
        let cellW = (width - symW) / CGFloat(max(1, slots.count))
        let headerH: CGFloat = width > 800 ? 24 : 18
        let fontSize: CGFloat = width > 800 ? 11.0 : 7.0

        fillRect(cg: cg, rect: CGRect(x: x, y: y, width: width, height: headerH), color: headerBgColor)
        drawText(L10n.ReportText.colSymbol(language), in: CGRect(x: x + 4, y: y + 4, width: symW - 6, height: headerH - 6), font: .systemFont(ofSize: fontSize, weight: .bold), color: inkColor, alignment: .left)
        for (sIdx, slot) in slots.enumerated() {
            drawText(slot, in: CGRect(x: x + symW + CGFloat(sIdx) * cellW, y: y + 4, width: cellW, height: headerH - 6), font: .monospacedDigitSystemFont(ofSize: fontSize, weight: .semibold), color: inkColor, alignment: .center)
        }

        let maxCell = max(
            1.0,
            rows.flatMap(\.intraday13Slots).filter { $0.isFinite }.max() ?? 1.0
        )

        let textOffsetY: CGFloat = (rowHeight - fontSize - 3.0) * 0.5
        let cellInsetW: CGFloat = cellW - 1.0
        let cellInsetH: CGFloat = rowHeight - 1.0
        var curY = y + headerH
        for row in rows {
            let labelY: CGFloat = curY + textOffsetY
            drawText(row.symbol, in: CGRect(x: x + 4, y: labelY, width: symW - 6, height: rowHeight), font: .systemFont(ofSize: fontSize, weight: .bold), color: inkColor, alignment: .left)
            for sIdx in 0..<slots.count {
                let val = sIdx < row.intraday13Slots.count ? max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[sIdx])) : 0.0
                let normalized = pow(min(max(val / maxCell, 0.0), 1.0), 0.52)
                let (cellFill, cellInk) = rampColorAndInk(ratio: normalized)
                let cellX: CGFloat = x + symW + CGFloat(sIdx) * cellW
                let cellRect = CGRect(x: cellX + 0.5, y: curY + 0.5, width: cellInsetW, height: cellInsetH)
                fillRect(cg: cg, rect: cellRect, color: cellFill)
                drawText(
                    String(format: "%.1f", val),
                    in: CGRect(x: cellRect.minX, y: labelY, width: cellRect.width, height: rowHeight),
                    font: .monospacedDigitSystemFont(ofSize: fontSize, weight: normalized >= 0.65 ? .semibold : .regular),
                    color: cellInk,
                    alignment: .center
                )
            }
            curY += rowHeight
        }
    }

    private static func drawRankedTable(
        cg: CGContext,
        rows: [DailyOptionTickerRow],
        x: CGFloat,
        startY: CGFloat,
        width: CGFloat,
        rowHeight: CGFloat,
        language: AppLanguage
    ) -> CGFloat {
        var y = startY
        let colX: [CGFloat] = [x, x + 76, x + 236, x + 360, x + 492, x + 624, x + 724]
        let colW: [CGFloat] = [70, 154, 118, 132, 132, 92, width - 724]

        fillRect(cg: cg, rect: CGRect(x: x, y: y, width: width, height: 28), color: headerBgColor)
        let hdrFont = UIFont.systemFont(ofSize: 12, weight: .semibold)
        drawText(L10n.ReportText.colRank(language), in: CGRect(x: colX[0] + 8, y: y + 6, width: colW[0] - 8, height: 18), font: hdrFont, color: inkColor, alignment: .left)
        drawText(L10n.ReportText.colSymbol(language), in: CGRect(x: colX[1] + 4, y: y + 6, width: colW[1] - 8, height: 18), font: hdrFont, color: inkColor, alignment: .left)
        drawText(L10n.ReportText.colVolume(language), in: CGRect(x: colX[2], y: y + 6, width: colW[2] - 10, height: 18), font: hdrFont, color: inkColor, alignment: .right)
        drawText(L10n.ReportText.colCPRatio(language), in: CGRect(x: colX[3], y: y + 6, width: colW[3] - 12, height: 18), font: hdrFont, color: inkColor, alignment: .right)
        drawText(L10n.ReportText.colLeap(language), in: CGRect(x: colX[4], y: y + 6, width: colW[4] - 12, height: 18), font: hdrFont, color: inkColor, alignment: .right)
        drawText(L10n.ReportText.colAvgLot(language), in: CGRect(x: colX[5], y: y + 6, width: colW[5] - 10, height: 18), font: hdrFont, color: inkColor, alignment: .right)
        drawText(L10n.ReportText.colTopContract(language), in: CGRect(x: colX[6], y: y + 6, width: colW[6] - 10, height: 18), font: hdrFont, color: inkColor, alignment: .right)
        y += 28.0

        for row in rows {
            let (cpFill, cpInk) = rampColorAndInk(forCP: row.cpRatio)
            let (leapFill, leapInk) = rampColorAndInk(forCP: row.leapCPRatio)
            fillRect(cg: cg, rect: CGRect(x: colX[3], y: y, width: colW[3], height: rowHeight), color: cpFill)
            fillRect(cg: cg, rect: CGRect(x: colX[4], y: y, width: colW[4], height: rowHeight), color: leapFill)

            let ty = y + 5.0
            drawText("\(row.rank)", in: CGRect(x: colX[0] + 8, y: ty, width: colW[0] - 8, height: 18), font: .monospacedDigitSystemFont(ofSize: 12, weight: .regular), color: secondaryInk, alignment: .left)
            drawText(row.symbol, in: CGRect(x: colX[1] + 4, y: ty, width: colW[1] - 8, height: 18), font: .systemFont(ofSize: 12.5, weight: .bold), color: inkColor, alignment: .left)
            drawText(formatComma1(row.volumeTenK), in: CGRect(x: colX[2], y: ty, width: colW[2] - 10, height: 18), font: .monospacedDigitSystemFont(ofSize: 12, weight: .medium), color: inkColor, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatCP(row.cpRatio), in: CGRect(x: colX[3], y: ty, width: colW[3] - 12, height: 18), font: .monospacedDigitSystemFont(ofSize: 12, weight: .semibold), color: cpInk, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio), in: CGRect(x: colX[4], y: ty, width: colW[4] - 12, height: 18), font: .monospacedDigitSystemFont(ofSize: 12, weight: .semibold), color: leapInk, alignment: .right)
            drawText("\(row.avgLotSize)", in: CGRect(x: colX[5], y: ty, width: colW[5] - 10, height: 18), font: .monospacedDigitSystemFont(ofSize: 12, weight: .regular), color: inkColor, alignment: .right)
            drawText("\(row.topContract)  \(row.topContractDTE)", in: CGRect(x: colX[6], y: ty, width: colW[6] - 10, height: 18), font: .monospacedSystemFont(ofSize: 11.5, weight: .medium), color: secondaryInk, alignment: .right)

            y += rowHeight
            drawHorizontalRule(cg: cg, x: x, y: y, width: width, thickness: 0.6)
        }
        return y
    }

    private static func drawCompactPDFTable(
        cg: CGContext,
        rows: [DailyOptionTickerRow],
        x: CGFloat,
        startY: CGFloat,
        width: CGFloat,
        rowHeight: CGFloat,
        language: AppLanguage
    ) -> CGFloat {
        var y = startY
        let colX: [CGFloat] = [x, x + 64, x + 136, x + 216, x + 286, x + 356, x + 412]
        let colW: [CGFloat] = [60, 68, 76, 68, 68, 52, width - 412]

        fillRect(cg: cg, rect: CGRect(x: x, y: y, width: width, height: 20), color: headerBgColor)
        let hFont = UIFont.systemFont(ofSize: 8.5, weight: .bold)
        drawText(L10n.ReportText.colSymbol(language), in: CGRect(x: colX[0] + 4, y: y + 4, width: colW[0], height: 13), font: hFont, color: inkColor, alignment: .left)
        drawText(L10n.ReportText.colVolume(language), in: CGRect(x: colX[1], y: y + 4, width: colW[1] - 4, height: 13), font: hFont, color: inkColor, alignment: .right)
        drawText(L10n.OverviewText.premiumMetric(language), in: CGRect(x: colX[2], y: y + 4, width: colW[2] - 4, height: 13), font: hFont, color: inkColor, alignment: .right)
        drawText("CP", in: CGRect(x: colX[3], y: y + 4, width: colW[3] - 6, height: 13), font: hFont, color: inkColor, alignment: .right)
        drawText("LEAP*", in: CGRect(x: colX[4], y: y + 4, width: colW[4] - 6, height: 13), font: hFont, color: inkColor, alignment: .right)
        drawText("20D Δ", in: CGRect(x: colX[5], y: y + 4, width: colW[5] - 4, height: 13), font: hFont, color: inkColor, alignment: .right)
        drawText(L10n.ReportText.colTopContract(language), in: CGRect(x: colX[6], y: y + 4, width: colW[6] - 4, height: 13), font: hFont, color: inkColor, alignment: .right)
        y += 20

        for row in rows {
            let (cpFill, cpInk) = rampColorAndInk(forCP: row.cpRatio)
            let (leapFill, leapInk) = rampColorAndInk(forCP: row.leapCPRatio)
            fillRect(cg: cg, rect: CGRect(x: colX[3], y: y, width: colW[3], height: rowHeight), color: cpFill)
            fillRect(cg: cg, rect: CGRect(x: colX[4], y: y, width: colW[4], height: rowHeight), color: leapFill)

            let ty = y + 3.5
            drawText(row.symbol, in: CGRect(x: colX[0] + 4, y: ty, width: colW[0], height: 14), font: .systemFont(ofSize: 9, weight: .bold), color: inkColor, alignment: .left)
            drawText(formatComma1(row.volumeTenK), in: CGRect(x: colX[1], y: ty, width: colW[1] - 4, height: 14), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .medium), color: inkColor, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions), in: CGRect(x: colX[2], y: ty, width: colW[2] - 4, height: 14), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .medium), color: secondaryInk, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatCP(row.cpRatio), in: CGRect(x: colX[3], y: ty, width: colW[3] - 6, height: 14), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .semibold), color: cpInk, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio), in: CGRect(x: colX[4], y: ty, width: colW[4] - 6, height: 14), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .semibold), color: leapInk, alignment: .right)
            drawText(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct), in: CGRect(x: colX[5], y: ty, width: colW[5] - 4, height: 14), font: .monospacedDigitSystemFont(ofSize: 8.5, weight: .semibold), color: row.volDelta20DPct >= 0 ? terracottaAccent : cobaltBarColor, alignment: .right)
            drawText("\(row.topContract) \(row.topContractDTE)", in: CGRect(x: colX[6], y: ty, width: colW[6] - 4, height: 14), font: .monospacedSystemFont(ofSize: 8, weight: .regular), color: secondaryInk, alignment: .right)
            y += rowHeight
            drawHorizontalRule(cg: cg, x: x, y: y, width: width, thickness: 0.45)
        }
        return y
    }

    private static func drawCrossDayVectorChart(
        cg: CGContext,
        history: [CrossDaySessionPoint],
        rect: CGRect
    ) {
        fillRect(cg: cg, rect: rect, color: headerBgColor)
        ruleColor.setStroke()
        cg.setLineWidth(0.8)
        cg.stroke(rect)

        guard history.count >= 2 else { return }
        let vols = history.map { max(0.0, OptionAnalyticsEngine.finite($0.totalVolumeTenK)) }
        let lo = (vols.min() ?? 0) * 0.92
        let hi = (vols.max() ?? 1) * 1.05
        let span = max(1.0, hi - lo)
        let pad: CGFloat = 14
        let plotW = max(10, rect.width - pad * 2)
        let plotH = max(10, rect.height - pad * 2 - 14)

        let linePath = UIBezierPath()
        let fillPath = UIBezierPath()
        for (idx, v) in vols.enumerated() {
            let xFrac: CGFloat = CGFloat(idx) / CGFloat(vols.count - 1)
            let yFrac: CGFloat = 1.0 - CGFloat((v - lo) / span)
            let px: CGFloat = rect.minX + pad + xFrac * plotW
            let py: CGFloat = rect.minY + pad + yFrac * plotH
            let pt = CGPoint(x: px, y: py)
            if idx == 0 {
                linePath.move(to: pt)
                fillPath.move(to: CGPoint(x: px, y: rect.minY + pad + plotH))
                fillPath.addLine(to: pt)
            } else {
                linePath.addLine(to: pt)
                fillPath.addLine(to: pt)
            }
        }
        fillPath.addLine(to: CGPoint(x: rect.minX + pad + plotW, y: rect.minY + pad + plotH))
        fillPath.close()
        cobaltBarColor.withAlphaComponent(0.14).setFill()
        fillPath.fill()

        cobaltBarColor.setStroke()
        linePath.lineWidth = 1.6
        linePath.stroke()

        if let first = history.first, let last = history.last {
            drawText(first.dateISO, in: CGRect(x: rect.minX + pad, y: rect.maxY - 16, width: 100, height: 12), font: .monospacedDigitSystemFont(ofSize: 8, weight: .regular), color: mutedInk, alignment: .left)
            drawText(last.dateISO, in: CGRect(x: rect.maxX - pad - 100, y: rect.maxY - 16, width: 100, height: 12), font: .monospacedDigitSystemFont(ofSize: 8, weight: .semibold), color: inkColor, alignment: .right)
        }
    }

    private static func drawPDFRotationScatter(
        cg: CGContext,
        rows: [DailyOptionTickerRow],
        rect: CGRect,
        language: AppLanguage
    ) {
        fillRect(cg: cg, rect: rect, color: paperColor)
        ruleColor.setStroke()
        cg.setLineWidth(0.9)
        cg.stroke(rect)

        guard rows.isEmpty == false else { return }
        func symlog(_ v: Double, _ k: Double) -> Double {
            let s = OptionAnalyticsEngine.finite(v)
            return (s >= 0 ? 1.0 : -1.0) * log1p(abs(s) / k)
        }

        let xs = rows.map { symlog($0.volDelta20DPct, 32.0) }
        let ys = rows.map { symlog($0.premDelta20DPct, 42.0) }
        let xMin = min(-0.6, (xs.min() ?? -1.0) - 0.15)
        let xMax = max(1.1, (xs.max() ?? 1.5) + 0.20)
        let yMin = min(-0.6, (ys.min() ?? -1.0) - 0.15)
        let yMax = max(1.1, (ys.max() ?? 1.5) + 0.20)
        let pad: CGFloat = 16
        let pw = max(10, rect.width - pad * 2)
        let ph = max(10, rect.height - pad * 2)

        let xSpan: Double = max(0.5, xMax - xMin)
        let ySpan: Double = max(0.5, yMax - yMin)
        func mx(_ sx: Double) -> CGFloat {
            let norm: CGFloat = CGFloat((sx - xMin) / xSpan)
            return rect.minX + pad + norm * pw
        }
        func my(_ sy: Double) -> CGFloat {
            let norm: CGFloat = CGFloat(1.0 - (sy - yMin) / ySpan)
            return rect.minY + pad + norm * ph
        }

        let zx = mx(0.0)
        let zy = my(0.0)
        ruleColor.setStroke()
        cg.setLineWidth(0.9)
        cg.move(to: CGPoint(x: zx, y: rect.minY))
        cg.addLine(to: CGPoint(x: zx, y: rect.maxY))
        cg.move(to: CGPoint(x: rect.minX, y: zy))
        cg.addLine(to: CGPoint(x: rect.maxX, y: zy))
        cg.strokePath()

        let isZH = language == .zhHans
        drawText(isZH ? "量价双升温" : "Volume + Premium", in: CGRect(x: rect.maxX - 110, y: rect.minY + 4, width: 102, height: 12), font: .systemFont(ofSize: 8, weight: .semibold), color: terracottaAccent, alignment: .right)
        drawText(isZH ? "同步降温" : "Both Cooling", in: CGRect(x: rect.minX + 8, y: rect.maxY - 15, width: 100, height: 12), font: .systemFont(ofSize: 8, weight: .semibold), color: cobaltBarColor, alignment: .left)

        let maxLog = max(1.0, rows.map { log1p(max(0.0, OptionAnalyticsEngine.finite($0.premiumMillions))) }.max() ?? 1.0)
        let topLabels = Set(
            rows.sorted { abs($0.volDelta20DPct) + abs($0.premDelta20DPct) * 0.2 > abs($1.volDelta20DPct) + abs($1.premDelta20DPct) * 0.2 }
                .prefix(12)
                .map(\.symbol)
        )

        for (idx, row) in rows.enumerated() {
            let cx = mx(xs[idx])
            let cy = my(ys[idx])
            let r = CGFloat(3.5 + (log1p(max(0.0, OptionAnalyticsEngine.finite(row.premiumMillions))) / maxLog) * 7.0)
            let dotColor: UIColor
            switch row.quadrant {
            case .bothWarming: dotColor = terracottaAccent
            case .premiumFirst: dotColor = goldAccent
            case .volumeFirst: dotColor = emeraldAccent
            case .bothCooling: dotColor = cobaltBarColor
            }
            dotColor.withAlphaComponent(0.75).setFill()
            cg.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))

            if topLabels.contains(row.symbol) {
                drawText(
                    row.symbol,
                    in: CGRect(x: cx - 22, y: max(rect.minY + 2, cy - r - 11), width: 44, height: 11),
                    font: .monospacedSystemFont(ofSize: 7.5, weight: .bold),
                    color: inkColor,
                    alignment: .center
                )
            }
        }
    }

    private static func rampColorAndInk(ratio: Double) -> (UIColor, UIColor) {
        let clamped = HeatColorScale.clampUnit(ratio)
        let idx = min(sheetRampUIColors.count - 1, Int((clamped * Double(sheetRampUIColors.count - 1)).rounded()))
        let bg = sheetRampUIColors[idx]
        let fg: UIColor = clamped >= 0.72 ? .white : inkColor
        return (bg, fg)
    }

    private static func rampColorAndInk(forCP cpRatio: Double) -> (UIColor, UIColor) {
        guard cpRatio.isFinite, cpRatio > 0 else { return (headerBgColor, inkColor) }
        let normalized = HeatColorScale.clampUnit(log1p(cpRatio) / log1p(10.0))
        return rampColorAndInk(ratio: normalized)
    }

    private static func fillRect(cg: CGContext, rect: CGRect, color: UIColor) {
        color.setFill()
        cg.fill(rect)
    }

    private static func drawHorizontalRule(cg: CGContext, x: CGFloat, y: CGFloat, width: CGFloat, thickness: CGFloat) {
        ruleColor.setStroke()
        cg.setLineWidth(thickness)
        cg.move(to: CGPoint(x: x, y: y))
        cg.addLine(to: CGPoint(x: x + width, y: y))
        cg.strokePath()
    }

    private static func drawText(
        _ text: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment
    ) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        NSString(string: text).draw(in: rect, withAttributes: attrs)
    }

    private static func formatComma1(_ value: Double) -> String {
        let safe = OptionAnalyticsEngine.finite(value)
        let raw = String(format: "%.1f", safe)
        let parts = raw.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let intPart = String(parts.first ?? "0")
        let fracPart = parts.count > 1 ? String(parts[1]) : "0"
        let neg = intPart.hasPrefix("-")
        let digits = neg ? String(intPart.dropFirst()) : intPart
        var grouped = ""
        for (i, ch) in digits.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { grouped.append(",") }
            grouped.append(ch)
        }
        return "\(neg ? "-" : "")\(String(grouped.reversed())).\(fracPart)"
    }

    // MARK: Private CoreGraphics Helpers — 1080×1350 Obsidian-Gold Single-Symbol Monograph Card

    private static func drawSymbolCardBackdrop(cg: CGContext, width: CGFloat, height: CGFloat) {
        let fullRect = CGRect(x: 0.0, y: 0.0, width: width, height: height)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bgColors = [obsidianCanvas.cgColor, obsidianDeep.cgColor] as CFArray
        let bgLocs: [CGFloat] = [0.0, 1.0]
        if let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: bgLocs) {
            cg.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: 0.0, y: 0.0),
                end: CGPoint(x: 0.0, y: height),
                options: []
            )
        } else {
            fillRect(cg: cg, rect: fullRect, color: obsidianCanvas)
        }

        // Subtle warm champagne-gold velvet highlight near upper-left masthead
        let glowColors = [
            champagneGold.withAlphaComponent(0.08).cgColor,
            champagneGold.withAlphaComponent(0.0).cgColor
        ] as CFArray
        let glowLocs: [CGFloat] = [0.0, 1.0]
        if let glowGrad = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: glowLocs) {
            let center = CGPoint(x: 240.0, y: 180.0)
            cg.drawRadialGradient(
                glowGrad,
                startCenter: center,
                startRadius: 10.0,
                endCenter: center,
                endRadius: 520.0,
                options: []
            )
        }

        // Outer burnished gold editorial border
        let outerInset: CGFloat = 22.0
        let outerW: CGFloat = width - outerInset * 2.0
        let outerH: CGFloat = height - outerInset * 2.0
        let outerRect = CGRect(x: outerInset, y: outerInset, width: outerW, height: outerH)
        let outerPath = UIBezierPath(roundedRect: outerRect, cornerRadius: 18.0)
        obsidianGoldHairline.setStroke()
        outerPath.lineWidth = 1.6
        outerPath.stroke()

        // Inner micro hairline border
        let innerInset: CGFloat = 30.0
        let innerW: CGFloat = width - innerInset * 2.0
        let innerH: CGFloat = height - innerInset * 2.0
        let innerRect = CGRect(x: innerInset, y: innerInset, width: innerW, height: innerH)
        let innerPath = UIBezierPath(roundedRect: innerRect, cornerRadius: 13.0)
        obsidianHairline.setStroke()
        innerPath.lineWidth = 0.8
        innerPath.stroke()

        // Top gold crest bar
        let barW: CGFloat = width - 112.0
        let crestPath = UIBezierPath(
            roundedRect: CGRect(x: 56.0, y: 21.0, width: barW, height: 4.0),
            cornerRadius: 2.0
        )
        champagneGold.setFill()
        crestPath.fill()
    }

    private static func drawSymbolCardMasthead(
        cg: CGContext,
        row: DailyOptionTickerRow,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage,
        watermark: Bool,
        margin: CGFloat,
        contentW: CGFloat
    ) {
        let isZH = language == .zhHans
        let topY: CGFloat = 54.0

        // KZG Monogram Seal
        let sealSize: CGFloat = 58.0
        let sealRect = CGRect(x: margin, y: topY, width: sealSize, height: sealSize)
        let sealPath = UIBezierPath(roundedRect: sealRect, cornerRadius: 10.0)
        let sealBg = watermark ? ivoryInk : obsidianElevated
        let sealFg = watermark ? obsidianCanvas : champagneGold
        sealBg.setFill()
        sealPath.fill()
        champagneGold.setStroke()
        sealPath.lineWidth = 1.8
        sealPath.stroke()

        let sealText = watermark ? "KZG" : "OB"
        let sealFont = serifFont(size: 20.0, weight: .bold)
        drawText(
            sealText,
            in: CGRect(x: margin, y: topY + 17.0, width: sealSize, height: 26.0),
            font: sealFont,
            color: sealFg,
            alignment: .center
        )

        // Masthead Eyebrow & Subtitle
        let textX: CGFloat = margin + sealSize + 18.0
        let leftColW: CGFloat = 560.0
        let brandTitle = watermark
            ? "KZG OPTION HOUSE · SYMBOL BRIEF"
            : "OPTIONBRIEF · SYMBOL BRIEF"
        drawText(
            brandTitle,
            in: CGRect(x: textX, y: topY + 4.0, width: leftColW, height: 24.0),
            font: .systemFont(ofSize: 16.5, weight: .bold),
            color: champagneGold,
            alignment: .left
        )
        let subTitle = L10n.t(
            "美股期权单标深度简报 · 市场微观结构归档",
            "US OPTIONS SINGLE-SYMBOL MONOGRAPH ARCHIVE",
            language
        )
        drawText(
            subTitle,
            in: CGRect(x: textX, y: topY + 32.0, width: leftColW, height: 22.0),
            font: .systemFont(ofSize: 14.0, weight: .medium),
            color: obsidianSecondary,
            alignment: .left
        )

        // Right Column: Trading Date & Lane Badge (#1 Single Stock)
        let rightEdge: CGFloat = margin + contentW
        let dateW: CGFloat = 240.0
        drawText(
            snapshot.dateISO,
            in: CGRect(x: rightEdge - dateW, y: topY + 1.0, width: dateW, height: 28.0),
            font: .monospacedDigitSystemFont(ofSize: 22.0, weight: .bold),
            color: ivoryInk,
            alignment: .right
        )

        let laneName = isZH ? row.lane.titleZH : row.lane.titleEN
        let laneBadgeText = "#\(row.rank) \(laneName)"
        let laneFont = UIFont.monospacedDigitSystemFont(ofSize: 13.5, weight: .bold)
        let badgeTextW = measureTextWidth(laneBadgeText, font: laneFont)
        let badgeW: CGFloat = min(260.0, badgeTextW + 26.0)
        let badgeX: CGFloat = rightEdge - badgeW
        let badgeRect = CGRect(x: badgeX, y: topY + 33.0, width: badgeW, height: 28.0)
        drawPillBadge(
            text: laneBadgeText,
            rect: badgeRect,
            font: laneFont,
            textColor: champagneGold,
            fillColor: champagneGold.withAlphaComponent(0.16),
            borderColor: obsidianGoldHairline
        )

        drawColoredRule(cg: cg, x: margin, y: 140.0, width: contentW, thickness: 1.2, color: obsidianGoldHairline)
    }

    private static func drawSymbolCardHero(
        cg: CGContext,
        row: DailyOptionTickerRow,
        language: AppLanguage,
        margin: CGFloat,
        contentW: CGFloat
    ) {
        let isZH = language == .zhHans
        let rightEdge: CGFloat = margin + contentW

        // Giant New York Serif Hero Symbol
        let heroSize: CGFloat = row.symbol.count >= 5 ? 68.0 : 84.0
        let heroFont = serifFont(size: heroSize, weight: .bold)
        let heroY: CGFloat = row.symbol.count >= 5 ? 166.0 : 156.0
        drawText(
            row.symbol,
            in: CGRect(x: margin, y: heroY, width: 520.0, height: 96.0),
            font: heroFont,
            color: ivoryInk,
            alignment: .left
        )

        // Reference Spot Price + Prem / Contract
        let spot = EmbeddedOptionBaseline.referenceSpotPrice(for: row.symbol)
        let spotLabel = L10n.t("参考现价", "REF SPOT", language)
        let spotValue = OptionAnalyticsEngine.safeFormatCurrency(spot)
        let premCtLabel = L10n.t("单张权利金", "PREM/CT", language)
        let premCtValue = OptionAnalyticsEngine.safeFormatCurrency(row.premiumPerContract, decimals: 0)
        let spotLine = "\(spotLabel) \(spotValue)   ·   \(premCtLabel) \(premCtValue)"
        drawText(
            spotLine,
            in: CGRect(x: margin, y: 262.0, width: 620.0, height: 26.0),
            font: .monospacedDigitSystemFont(ofSize: 18.0, weight: .semibold),
            color: obsidianSecondary,
            alignment: .left
        )

        // Right-Aligned Quadrant Badge Pill
        let quadTitle = isZH ? row.quadrant.titleZH : row.quadrant.titleEN
        let quadColor = quadrantColor(for: row.quadrant)
        let quadFont = UIFont.systemFont(ofSize: 18.0, weight: .bold)
        let quadTextW = measureTextWidth(quadTitle, font: quadFont)
        let quadPillW: CGFloat = min(320.0, quadTextW + 38.0)
        let quadPillX: CGFloat = rightEdge - quadPillW
        let quadRect = CGRect(x: quadPillX, y: 170.0, width: quadPillW, height: 42.0)
        drawPillBadge(
            text: quadTitle,
            rect: quadRect,
            font: quadFont,
            textColor: quadColor,
            fillColor: quadColor.withAlphaComponent(0.18),
            borderColor: quadColor.withAlphaComponent(0.55)
        )

        // Secondary Right Telemetry: 90D Percentile & Avg Lot
        let safePct90 = OptionAnalyticsEngine.clamped(row.percentile90D, min: 0.0, max: 100.0)
        let avgLotLabel = L10n.t("均手", "AVG LOT", language)
        let subRight1 = "90D P\(String(format: "%.1f", safePct90))  ·  \(avgLotLabel) \(row.avgLotSize)"
        drawText(
            subRight1,
            in: CGRect(x: rightEdge - 360.0, y: 226.0, width: 360.0, height: 24.0),
            font: .monospacedDigitSystemFont(ofSize: 16.0, weight: .bold),
            color: champagneGold,
            alignment: .right
        )

        let tradesLabel = L10n.t("成交笔数", "TRADES", language)
        let tradesVal = OptionAnalyticsEngine.safeFormatVolumeTenK(row.tradeCountTenK, isChinese: isZH)
        let subRight2 = "\(tradesLabel) \(tradesVal)"
        drawText(
            subRight2,
            in: CGRect(x: rightEdge - 360.0, y: 262.0, width: 360.0, height: 24.0),
            font: .monospacedDigitSystemFont(ofSize: 15.0, weight: .medium),
            color: obsidianMuted,
            alignment: .right
        )

        drawColoredRule(cg: cg, x: margin, y: 308.0, width: contentW, thickness: 1.0, color: obsidianHairline)
    }

    private static func drawSymbolCardTelemetryGrid(
        cg: CGContext,
        row: DailyOptionTickerRow,
        language: AppLanguage,
        margin: CGFloat,
        contentW: CGFloat,
        startY: CGFloat
    ) {
        let isZH = language == .zhHans
        let gap: CGFloat = 18.0
        let cardW: CGFloat = (contentW - gap) * 0.5
        let cardH: CGFloat = 117.0
        let col2X: CGFloat = margin + cardW + gap
        let row2Y: CGFloat = startY + cardH + gap

        let volAccent = row.volDelta20DPct >= 0.0 ? obsidianTerracotta : obsidianCobalt
        let premDeltaColor = row.premDelta20DPct >= 0.0 ? obsidianTerracotta : obsidianCobalt
        let cpAccent = symbolCardCPColor(for: row.cpRatio)
        let cpDiff = OptionAnalyticsEngine.finite(row.cpRatio - row.cpAvg90D)
        let safePct90 = OptionAnalyticsEngine.clamped(row.percentile90D, min: 0.0, max: 100.0)
        let safeFarShare = OptionAnalyticsEngine.clamped(row.farDatedSharePct, min: 0.0, max: 100.0)
        let leapAccent = row.leapCPRatio >= row.cpRatio ? obsidianEmerald : champagneGold

        // Card 1: Volume + 20D Δ
        drawSymbolCardMetricTile(
            cg: cg,
            rect: CGRect(x: margin, y: startY, width: cardW, height: cardH),
            eyebrow: L10n.t("当日成交量 · 20D 变动", "VOLUME · 20D DELTA", language),
            value: OptionAnalyticsEngine.safeFormatVolumeTenK(row.volumeTenK, isChinese: isZH),
            subline: "\(OptionAnalyticsEngine.safeFormatPct(row.volDelta20DPct)) vs 20D",
            valueColor: ivoryInk,
            subColor: volAccent,
            railColor: volAccent
        )

        // Card 2: Premium + 20D Δ
        drawSymbolCardMetricTile(
            cg: cg,
            rect: CGRect(x: col2X, y: startY, width: cardW, height: cardH),
            eyebrow: L10n.t("权利金成交额 · 20D 变动", "PREMIUM · 20D DELTA", language),
            value: OptionAnalyticsEngine.safeFormatPremium(millions: row.premiumMillions),
            subline: "\(OptionAnalyticsEngine.safeFormatPct(row.premDelta20DPct)) vs 20D",
            valueColor: champagneGold,
            subColor: premDeltaColor,
            railColor: champagneGold
        )

        // Card 3: C/P Ratio vs 90D Avg
        let avg90Label = L10n.t("90日均值", "90D Avg", language)
        drawSymbolCardMetricTile(
            cg: cg,
            rect: CGRect(x: margin, y: row2Y, width: cardW, height: cardH),
            eyebrow: L10n.t("CALL / PUT 比 · 90D 均值", "C/P RATIO · VS 90D AVG", language),
            value: OptionAnalyticsEngine.safeFormatCP(row.cpRatio),
            subline: "\(avg90Label) \(OptionAnalyticsEngine.safeFormatCP(row.cpAvg90D))  (\(String(format: "%+.2f", cpDiff)))",
            valueColor: cpAccent,
            subColor: obsidianSecondary,
            railColor: cpAccent
        )

        // Card 4: LEAP C/P & 90D Pct
        let pctLabel = L10n.t("90D 分位", "90D Pct", language)
        let farLabel = L10n.t("远期占比", "Far", language)
        drawSymbolCardMetricTile(
            cg: cg,
            rect: CGRect(x: col2X, y: row2Y, width: cardW, height: cardH),
            eyebrow: L10n.t("远期 LEAP C/P · 90D 分位", "LEAP C/P · 90D PERCENTILE", language),
            value: "LEAP \(OptionAnalyticsEngine.safeFormatCP(row.leapCPRatio))",
            subline: "\(pctLabel) P\(String(format: "%.1f", safePct90))  ·  \(farLabel) \(String(format: "%.1f%%", safeFarShare))",
            valueColor: ivoryInk,
            subColor: leapAccent,
            railColor: leapAccent
        )
    }

    private static func drawSymbolCardMetricTile(
        cg: CGContext,
        rect: CGRect,
        eyebrow: String,
        value: String,
        subline: String,
        valueColor: UIColor,
        subColor: UIColor,
        railColor: UIColor
    ) {
        let cardPath = UIBezierPath(roundedRect: rect, cornerRadius: 14.0)
        obsidianCard.setFill()
        cardPath.fill()
        obsidianHairline.setStroke()
        cardPath.lineWidth = 1.0
        cardPath.stroke()

        // Left clipped vertical semantic accent bar
        cg.saveGState()
        cardPath.addClip()
        let railRect = CGRect(x: rect.minX, y: rect.minY, width: 4.5, height: rect.height)
        fillRect(cg: cg, rect: railRect, color: railColor)
        cg.restoreGState()

        let innerX: CGFloat = rect.minX + 22.0
        let innerW: CGFloat = rect.width - 36.0
        drawText(
            eyebrow,
            in: CGRect(x: innerX, y: rect.minY + 14.0, width: innerW, height: 18.0),
            font: .systemFont(ofSize: 13.0, weight: .semibold),
            color: obsidianMuted,
            alignment: .left
        )
        drawText(
            value,
            in: CGRect(x: innerX, y: rect.minY + 38.0, width: innerW, height: 42.0),
            font: .monospacedDigitSystemFont(ofSize: 33.0, weight: .bold),
            color: valueColor,
            alignment: .left
        )
        drawText(
            subline,
            in: CGRect(x: innerX, y: rect.minY + 84.0, width: innerW, height: 22.0),
            font: .monospacedDigitSystemFont(ofSize: 15.5, weight: .semibold),
            color: subColor,
            alignment: .left
        )
    }

    private static func drawSymbolCardHottestContract(
        cg: CGContext,
        row: DailyOptionTickerRow,
        language: AppLanguage,
        margin: CGFloat,
        contentW: CGFloat,
        startY: CGFloat
    ) {
        let bandH: CGFloat = 88.0
        let bandRect = CGRect(x: margin, y: startY, width: contentW, height: bandH)
        let bandPath = UIBezierPath(roundedRect: bandRect, cornerRadius: 14.0)
        obsidianElevated.setFill()
        bandPath.fill()
        obsidianGoldHairline.setStroke()
        bandPath.lineWidth = 1.4
        bandPath.stroke()

        cg.saveGState()
        bandPath.addClip()
        let leftBar = CGRect(x: margin, y: startY, width: 5.0, height: bandH)
        fillRect(cg: cg, rect: leftBar, color: champagneGold)
        cg.restoreGState()

        let textX: CGFloat = margin + 24.0
        let textW: CGFloat = contentW - 190.0
        let eyebrow = L10n.t("当日最活跃合约", "HOTTEST CONTRACT", language)
        drawText(
            eyebrow,
            in: CGRect(x: textX, y: startY + 14.0, width: textW, height: 18.0),
            font: .systemFont(ofSize: 13.0, weight: .bold),
            color: champagneGold,
            alignment: .left
        )

        let strikeWord = L10n.t("行权价", "Strike", language)
        let strikeStr = formatStrike(row.topContractStrike)
        let contractLine = "\(row.topContract) · \(row.topContractDTE) · \(strikeWord) \(strikeStr)"
        drawText(
            contractLine,
            in: CGRect(x: textX, y: startY + 39.0, width: textW, height: 34.0),
            font: .monospacedSystemFont(ofSize: 23.0, weight: .bold),
            color: ivoryInk,
            alignment: .left
        )

        // Right Call/Put Side Pill + Lot Size Percentile
        let isCall = row.topContractSide == .call
        let sideColor = isCall ? obsidianTerracotta : obsidianCobalt
        let sideLabel = isCall
            ? L10n.t("CALL 看涨", "CALL", language)
            : L10n.t("PUT 看跌", "PUT", language)
        let sideFont = UIFont.systemFont(ofSize: 13.5, weight: .bold)
        let pillW: CGFloat = 112.0
        let pillX: CGFloat = margin + contentW - pillW - 20.0
        drawPillBadge(
            text: sideLabel,
            rect: CGRect(x: pillX, y: startY + 18.0, width: pillW, height: 28.0),
            font: sideFont,
            textColor: sideColor,
            fillColor: sideColor.withAlphaComponent(0.18),
            borderColor: sideColor.withAlphaComponent(0.50)
        )

        let safeLotPct = OptionAnalyticsEngine.clamped(row.lotSizePercentile, min: 0.0, max: 100.0)
        let lotCaption = "\(L10n.t("手数分位", "Lot Pct", language)) P\(Int(safeLotPct.rounded()))"
        drawText(
            lotCaption,
            in: CGRect(x: pillX - 28.0, y: startY + 53.0, width: pillW + 28.0, height: 20.0),
            font: .monospacedDigitSystemFont(ofSize: 13.0, weight: .medium),
            color: obsidianSecondary,
            alignment: .right
        )
    }

    private static func drawSymbolCardSparkline60D(
        cg: CGContext,
        row: DailyOptionTickerRow,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage,
        margin: CGFloat,
        contentW: CGFloat,
        startY: CGFloat
    ) {
        let isZH = language == .zhHans
        let panelH: CGFloat = 244.0
        let panelRect = CGRect(x: margin, y: startY, width: contentW, height: panelH)
        let panelPath = UIBezierPath(roundedRect: panelRect, cornerRadius: 14.0)
        obsidianCard.setFill()
        panelPath.fill()
        obsidianHairline.setStroke()
        panelPath.lineWidth = 1.0
        panelPath.stroke()

        // Sanitize 60-Session Volume Series & Compute 20D Rolling MA
        let safeCurrentVol = max(1.0, OptionAnalyticsEngine.finite(row.volumeTenK))
        let cleaned = row.sparkline60D.map { max(0.0, OptionAnalyticsEngine.finite($0)) }
        let series: [Double] = cleaned.count >= 2 ? cleaned : [safeCurrentVol * 0.92, safeCurrentVol]
        let ma20 = computeRollingMA20(series)
        let latestMA = ma20.last ?? safeCurrentVol
        let lineColor = row.isWarming ? obsidianTerracotta : obsidianCobalt

        // Panel Header & Legend
        let headerY: CGFloat = startY + 16.0
        let innerLeft: CGFloat = margin + 22.0
        let innerRight: CGFloat = margin + contentW - 22.0
        drawText(
            L10n.t("近 60 交易日成交量与 20 日均线", "60-SESSION VOLUME & 20D MA", language),
            in: CGRect(x: innerLeft, y: headerY, width: 480.0, height: 20.0),
            font: .systemFont(ofSize: 14.0, weight: .bold),
            color: obsidianSecondary,
            alignment: .left
        )

        // Legend Swatches on Right
        let maSwatchX: CGFloat = innerRight - 140.0
        drawColoredRule(cg: cg, x: maSwatchX, y: headerY + 9.0, width: 18.0, thickness: 2.5, color: champagneGold)
        drawText(
            L10n.t("20日均线", "20D MA", language),
            in: CGRect(x: maSwatchX + 24.0, y: headerY + 1.0, width: 116.0, height: 18.0),
            font: .systemFont(ofSize: 13.0, weight: .semibold),
            color: champagneGold,
            alignment: .left
        )
        let volSwatchX: CGFloat = maSwatchX - 134.0
        drawColoredRule(cg: cg, x: volSwatchX, y: headerY + 9.0, width: 18.0, thickness: 2.8, color: lineColor)
        drawText(
            L10n.t("日成交量", "Daily Vol", language),
            in: CGRect(x: volSwatchX + 24.0, y: headerY + 1.0, width: 106.0, height: 18.0),
            font: .systemFont(ofSize: 13.0, weight: .semibold),
            color: obsidianSecondary,
            alignment: .left
        )

        // Plot Bounds
        let plotLeft: CGFloat = innerLeft
        let plotTop: CGFloat = startY + 52.0
        let plotW: CGFloat = contentW - 44.0
        let plotH: CGFloat = 144.0
        let plotBottom: CGFloat = plotTop + plotH

        let allVals = series + ma20
        let rawMin = allVals.min() ?? 0.0
        let rawMax = allVals.max() ?? safeCurrentVol
        let lo = max(0.0, rawMin * 0.88)
        let hi = max(lo + 1.0, rawMax * 1.08)
        let span = hi - lo

        // Horizontal Dashed Gridlines (3 levels)
        cg.saveGState()
        obsidianHairline.setStroke()
        cg.setLineWidth(0.9)
        let gridDash: [CGFloat] = [4.0, 5.0]
        cg.setLineDash(phase: 0.0, lengths: gridDash)
        for step in 0...2 {
            let frac: CGFloat = CGFloat(step) * 0.5
            let gy: CGFloat = plotTop + frac * plotH
            cg.move(to: CGPoint(x: plotLeft, y: gy))
            cg.addLine(to: CGPoint(x: plotLeft + plotW, y: gy))
        }
        cg.strokePath()
        cg.restoreGState()

        // Build Sparkline & Gradient Fill Paths
        let countDenom: CGFloat = CGFloat(max(1, series.count - 1))
        let volPath = UIBezierPath()
        let areaPath = UIBezierPath()
        var lastPt = CGPoint(x: plotLeft, y: plotBottom)

        for (idx, v) in series.enumerated() {
            let xFrac: CGFloat = CGFloat(idx) / countDenom
            let normY: Double = (v - lo) / span
            let yFrac: CGFloat = CGFloat(1.0 - min(max(normY, 0.0), 1.0))
            let px: CGFloat = plotLeft + xFrac * plotW
            let py: CGFloat = plotTop + yFrac * plotH
            let pt = CGPoint(x: px, y: py)
            if idx == 0 {
                volPath.move(to: pt)
                areaPath.move(to: CGPoint(x: px, y: plotBottom))
                areaPath.addLine(to: pt)
            } else {
                volPath.addLine(to: pt)
                areaPath.addLine(to: pt)
            }
            lastPt = pt
        }
        areaPath.addLine(to: CGPoint(x: lastPt.x, y: plotBottom))
        areaPath.close()

        // Gradient Area Fill under Sparkline
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let areaColors = [
            lineColor.withAlphaComponent(0.30).cgColor,
            lineColor.withAlphaComponent(0.01).cgColor
        ] as CFArray
        let areaLocs: [CGFloat] = [0.0, 1.0]
        if let grad = CGGradient(colorsSpace: colorSpace, colors: areaColors, locations: areaLocs) {
            cg.saveGState()
            areaPath.addClip()
            cg.drawLinearGradient(
                grad,
                start: CGPoint(x: plotLeft, y: plotTop),
                end: CGPoint(x: plotLeft, y: plotBottom),
                options: []
            )
            cg.restoreGState()
        }

        // Stroke Volume Curve
        lineColor.setStroke()
        volPath.lineWidth = 3.0
        volPath.lineCapStyle = .round
        volPath.lineJoinStyle = .round
        volPath.stroke()

        // Stroke Dashed Burnished Gold 20D MA Curve
        if ma20.count >= 2 {
            let maPath = UIBezierPath()
            for (idx, mv) in ma20.enumerated() {
                let xFrac: CGFloat = CGFloat(idx) / countDenom
                let normY: Double = (mv - lo) / span
                let yFrac: CGFloat = CGFloat(1.0 - min(max(normY, 0.0), 1.0))
                let px: CGFloat = plotLeft + xFrac * plotW
                let py: CGFloat = plotTop + yFrac * plotH
                let pt = CGPoint(x: px, y: py)
                if idx == 0 {
                    maPath.move(to: pt)
                } else {
                    maPath.addLine(to: pt)
                }
            }
            cg.saveGState()
            champagneGold.setStroke()
            maPath.lineWidth = 2.4
            maPath.lineCapStyle = .round
            let maDash: [CGFloat] = [8.0, 5.0]
            maPath.setLineDash(maDash, count: maDash.count, phase: 0.0)
            maPath.stroke()
            cg.restoreGState()
        }

        // Glowing Latest Session Marker Dot
        let haloRect = CGRect(x: lastPt.x - 10.0, y: lastPt.y - 10.0, width: 20.0, height: 20.0)
        lineColor.withAlphaComponent(0.28).setFill()
        cg.fillEllipse(in: haloRect)
        let coreRect = CGRect(x: lastPt.x - 5.0, y: lastPt.y - 5.0, width: 10.0, height: 10.0)
        ivoryInk.setFill()
        cg.fillEllipse(in: coreRect)

        // Bottom Axis Labels
        let axisY: CGFloat = plotBottom + 14.0
        let leftTick = "T-\(max(1, series.count - 1))"
        drawText(
            leftTick,
            in: CGRect(x: plotLeft, y: axisY, width: 120.0, height: 18.0),
            font: .monospacedDigitSystemFont(ofSize: 13.0, weight: .regular),
            color: obsidianMuted,
            alignment: .left
        )
        let centerMA = "20D MA  \(OptionAnalyticsEngine.safeFormatVolumeTenK(latestMA, isChinese: isZH))"
        let centerX: CGFloat = plotLeft + plotW * 0.25
        let centerW: CGFloat = plotW * 0.50
        drawText(
            centerMA,
            in: CGRect(x: centerX, y: axisY, width: centerW, height: 18.0),
            font: .monospacedDigitSystemFont(ofSize: 13.5, weight: .semibold),
            color: champagneGold,
            alignment: .center
        )
        drawText(
            snapshot.dateISO,
            in: CGRect(x: innerRight - 140.0, y: axisY, width: 140.0, height: 18.0),
            font: .monospacedDigitSystemFont(ofSize: 13.0, weight: .bold),
            color: ivoryInk,
            alignment: .right
        )
    }

    private static func drawSymbolCardIntradayStrip(
        cg: CGContext,
        row: DailyOptionTickerRow,
        language: AppLanguage,
        margin: CGFloat,
        contentW: CGFloat,
        startY: CGFloat
    ) {
        let panelH: CGFloat = 200.0
        let panelRect = CGRect(x: margin, y: startY, width: contentW, height: panelH)
        let panelPath = UIBezierPath(roundedRect: panelRect, cornerRadius: 14.0)
        obsidianCard.setFill()
        panelPath.fill()
        obsidianHairline.setStroke()
        panelPath.lineWidth = 1.0
        panelPath.stroke()

        let innerLeft: CGFloat = margin + 22.0
        let innerW: CGFloat = contentW - 44.0
        let headerY: CGFloat = startY + 16.0

        drawText(
            L10n.t("13 时段日内成交节奏", "13-SLOT INTRADAY RHYTHM", language),
            in: CGRect(x: innerLeft, y: headerY, width: 380.0, height: 20.0),
            font: .systemFont(ofSize: 14.0, weight: .bold),
            color: obsidianSecondary,
            alignment: .left
        )

        let safeOpen = OptionAnalyticsEngine.clamped(row.openHourSharePct, min: 0.0, max: 100.0)
        let safeMid = OptionAnalyticsEngine.clamped(row.middaySharePct, min: 0.0, max: 100.0)
        let safeClose = OptionAnalyticsEngine.clamped(row.closeHourSharePct, min: 0.0, max: 100.0)
        let peakWord = L10n.t("峰值", "Peak", language)
        let omcWord = L10n.t("开/午/尾", "O/M/C", language)
        let rhythmMeta = "\(peakWord) \(row.peakSlotLabel)  ·  \(omcWord) \(String(format: "%.0f/%.0f/%.0f%%", safeOpen, safeMid, safeClose))"
        drawText(
            rhythmMeta,
            in: CGRect(x: innerLeft + 340.0, y: headerY, width: innerW - 340.0, height: 20.0),
            font: .monospacedDigitSystemFont(ofSize: 13.5, weight: .bold),
            color: champagneGold,
            alignment: .right
        )

        // Prepare 13 Clean Intraday Slots
        let slotLabels = IntradayBucketMetric.allSlots
        var slotValues: [Double] = []
        slotValues.reserveCapacity(slotLabels.count)
        for idx in 0..<slotLabels.count {
            let v = idx < row.intraday13Slots.count ? max(0.0, OptionAnalyticsEngine.finite(row.intraday13Slots[idx])) : 0.0
            slotValues.append(v)
        }
        let maxSlot = max(1.0, slotValues.max() ?? 1.0)
        let peakIdx = min(max(row.peakSlotIndex, 0), slotLabels.count - 1)

        let slotCountCG: CGFloat = CGFloat(max(1, slotLabels.count))
        let slotW: CGFloat = innerW / slotCountCG
        let barW: CGFloat = max(16.0, slotW * 0.62)
        let barAreaTop: CGFloat = startY + 64.0
        let barAreaH: CGFloat = 94.0
        let baselineY: CGFloat = barAreaTop + barAreaH
        let labelY: CGFloat = baselineY + 10.0

        drawColoredRule(cg: cg, x: innerLeft, y: baselineY, width: innerW, thickness: 0.9, color: obsidianHairline)

        for idx in 0..<slotLabels.count {
            let val = slotValues[idx]
            let ratio = min(max(val / maxSlot, 0.0), 1.0)
            let barH: CGFloat = max(6.0, CGFloat(ratio) * barAreaH)
            let slotX: CGFloat = innerLeft + CGFloat(idx) * slotW
            let barX: CGFloat = slotX + (slotW - barW) * 0.5
            let barY: CGFloat = baselineY - barH
            let isPeak = idx == peakIdx

            let ratioCG: CGFloat = CGFloat(ratio)
            let barColor: UIColor
            if isPeak {
                barColor = champagneGold
            } else if idx <= 1 || idx >= 11 {
                let edgeAlpha: CGFloat = 0.75 + ratioCG * 0.25
                barColor = obsidianCobalt.withAlphaComponent(edgeAlpha)
            } else {
                let midAlpha: CGFloat = 0.38 + ratioCG * 0.45
                barColor = obsidianCobalt.withAlphaComponent(midAlpha)
            }

            let barRect = CGRect(x: barX, y: barY, width: barW, height: barH)
            let barPath = UIBezierPath(
                roundedRect: barRect,
                byRoundingCorners: [.topLeft, .topRight],
                cornerRadii: CGSize(width: 5.0, height: 5.0)
            )
            barColor.setFill()
            barPath.fill()

            // Value readout above peak bar and prominent open/close bars
            if isPeak || idx == 0 || idx == 12 {
                let valY: CGFloat = max(startY + 42.0, barY - 19.0)
                drawText(
                    String(format: "%.1f", val),
                    in: CGRect(x: slotX, y: valY, width: slotW, height: 16.0),
                    font: .monospacedDigitSystemFont(ofSize: 11.5, weight: isPeak ? .bold : .semibold),
                    color: isPeak ? champagneGold : obsidianSecondary,
                    alignment: .center
                )
            }

            drawText(
                slotLabels[idx],
                in: CGRect(x: slotX, y: labelY, width: slotW, height: 16.0),
                font: .monospacedDigitSystemFont(ofSize: 11.5, weight: isPeak ? .bold : .regular),
                color: isPeak ? champagneGold : obsidianMuted,
                alignment: .center
            )
        }
    }

    private static func drawSymbolCardNoteAndFooter(
        cg: CGContext,
        snapshot: OptionUniverseSnapshot,
        language: AppLanguage,
        watermark: Bool,
        customNote: String?,
        margin: CGFloat,
        contentW: CGFloat
    ) {
        let isZH = language == .zhHans
        let cleanNote: String? = {
            guard let raw = customNote?.trimmingCharacters(in: .whitespacesAndNewlines), raw.isEmpty == false else {
                return nil
            }
            return raw
        }()

        // Commentary / Session Context Ribbon
        let ribbonY: CGFloat = 1184.0
        let ribbonH: CGFloat = 66.0
        let ribbonRect = CGRect(x: margin, y: ribbonY, width: contentW, height: ribbonH)
        let ribbonPath = UIBezierPath(roundedRect: ribbonRect, cornerRadius: 12.0)
        obsidianElevated.setFill()
        ribbonPath.fill()
        let borderColor = cleanNote == nil ? obsidianHairline : obsidianGoldHairline
        borderColor.setStroke()
        ribbonPath.lineWidth = 1.1
        ribbonPath.stroke()

        cg.saveGState()
        ribbonPath.addClip()
        let leftBar = CGRect(x: margin, y: ribbonY, width: 4.0, height: ribbonH)
        fillRect(cg: cg, rect: leftBar, color: champagneGold)
        cg.restoreGState()

        let innerX: CGFloat = margin + 20.0
        let innerW: CGFloat = contentW - 36.0
        if let note = cleanNote {
            drawText(
                L10n.t("简报批注", "ANALYST BRIEFING NOTE", language),
                in: CGRect(x: innerX, y: ribbonY + 10.0, width: innerW, height: 16.0),
                font: .systemFont(ofSize: 12.0, weight: .bold),
                color: champagneGold,
                alignment: .left
            )
            drawWrappedText(
                note,
                in: CGRect(x: innerX, y: ribbonY + 30.0, width: innerW, height: 28.0),
                font: .systemFont(ofSize: 16.5, weight: .medium),
                color: ivoryInk,
                alignment: .left
            )
        } else {
            let headline = isZH ? snapshot.digest.headlineZH : snapshot.digest.headlineEN
            let mktVol = OptionAnalyticsEngine.safeFormatVolumeTenK(snapshot.totalVolumeTenK, isChinese: isZH)
            let mktCP = OptionAnalyticsEngine.safeFormatCP(snapshot.overallCPRatio)
            let contextBody = "\(headline)  ·  \(L10n.t("全市场", "Market", language)) \(mktVol) · CP \(mktCP)"
            drawText(
                L10n.t("当日全市场脉络", "SESSION MARKET CONTEXT", language),
                in: CGRect(x: innerX, y: ribbonY + 10.0, width: innerW, height: 16.0),
                font: .systemFont(ofSize: 12.0, weight: .bold),
                color: champagneGold,
                alignment: .left
            )
            drawText(
                contextBody,
                in: CGRect(x: innerX, y: ribbonY + 31.0, width: innerW, height: 24.0),
                font: .systemFont(ofSize: 15.5, weight: .medium),
                color: obsidianSecondary,
                alignment: .left
            )
        }

        // Clean KZG Footer
        let footerRuleY: CGFloat = 1266.0
        drawColoredRule(cg: cg, x: margin, y: footerRuleY, width: contentW, thickness: 1.0, color: obsidianHairline)

        let footerTextY: CGFloat = 1280.0
        let leftFooter = watermark
            ? L10n.BrandText.curatedFooter(language)
            : "OptionBrief · US Options Microstructure Monograph"
        drawText(
            leftFooter,
            in: CGRect(x: margin, y: footerTextY, width: contentW * 0.56, height: 22.0),
            font: .systemFont(ofSize: 14.0, weight: .semibold),
            color: champagneGold,
            alignment: .left
        )
        let rightFooter = L10n.t("仅供微观结构统计研究 · 非投资建议", "Microstructure research only · Not investment advice", language)
        drawText(
            rightFooter,
            in: CGRect(x: margin + contentW * 0.54, y: footerTextY + 1.0, width: contentW * 0.46, height: 20.0),
            font: .systemFont(ofSize: 13.0, weight: .regular),
            color: obsidianMuted,
            alignment: .right
        )
    }

    // MARK: Symbol Card Utility Primitives

    private static func serifFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }

    private static func measureTextWidth(_ text: String, font: UIFont) -> CGFloat {
        let attrs: [NSAttributedString.Key: Any] = [.font: font]
        let size = NSString(string: text).size(withAttributes: attrs)
        return size.width.isFinite ? ceil(size.width) : 80.0
    }

    private static func drawPillBadge(
        text: String,
        rect: CGRect,
        font: UIFont,
        textColor: UIColor,
        fillColor: UIColor,
        borderColor: UIColor
    ) {
        let radius: CGFloat = min(10.0, rect.height * 0.45)
        let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
        fillColor.setFill()
        path.fill()
        borderColor.setStroke()
        path.lineWidth = 1.2
        path.stroke()

        let textHeight: CGFloat = font.lineHeight
        let textY: CGFloat = rect.minY + (rect.height - textHeight) * 0.5
        let textRect = CGRect(x: rect.minX + 6.0, y: textY, width: max(10.0, rect.width - 12.0), height: textHeight + 2.0)
        drawText(text, in: textRect, font: font, color: textColor, alignment: .center)
    }

    private static func drawColoredRule(
        cg: CGContext,
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        thickness: CGFloat,
        color: UIColor
    ) {
        color.setStroke()
        cg.setLineWidth(thickness)
        cg.move(to: CGPoint(x: x, y: y))
        cg.addLine(to: CGPoint(x: x + width, y: y))
        cg.strokePath()
    }

    private static func drawWrappedText(
        _ text: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment
    ) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        NSString(string: text).draw(
            with: rect,
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            attributes: attrs,
            context: nil
        )
    }

    private static func computeRollingMA20(_ values: [Double]) -> [Double] {
        guard values.isEmpty == false else { return [] }
        var result: [Double] = []
        result.reserveCapacity(values.count)
        var runningSum: Double = 0.0
        let window = 20
        for idx in 0..<values.count {
            let v = max(0.0, OptionAnalyticsEngine.finite(values[idx]))
            runningSum += v
            if idx >= window {
                let removed = max(0.0, OptionAnalyticsEngine.finite(values[idx - window]))
                runningSum -= removed
            }
            let denom = Double(min(idx + 1, window))
            result.append(runningSum / denom)
        }
        return result
    }

    private static func formatStrike(_ strike: Double) -> String {
        let safe = max(0.0, OptionAnalyticsEngine.finite(strike))
        let isWhole = abs(safe.truncatingRemainder(dividingBy: 1.0)) < 0.005
        return isWhole
            ? OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: 0)
            : OptionAnalyticsEngine.safeFormatCurrency(safe, decimals: 1)
    }

    private static func quadrantColor(for quadrant: RotationQuadrant) -> UIColor {
        switch quadrant {
        case .bothWarming: return obsidianTerracotta
        case .premiumFirst: return champagneGold
        case .volumeFirst: return obsidianEmerald
        case .bothCooling: return obsidianCobalt
        }
    }

    private static func symbolCardCPColor(for cpRatio: Double) -> UIColor {
        guard cpRatio.isFinite, cpRatio > 0.0 else { return obsidianSecondary }
        if cpRatio >= 1.60 {
            return obsidianTerracotta
        }
        if cpRatio <= 0.95 {
            return obsidianCobalt
        }
        return champagneGold
    }
}
