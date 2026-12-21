import Foundation
import SwiftUI
import UIKit

// MARK: - Safe Hex Color Initializer

public extension Color {
    /// Creates a SwiftUI `Color` from a 24-bit RGB hex integer (`0xRRGGBB`) with an optional finite alpha.
    init(hex: UInt, alpha: Double = 1.0) {
        let clampedAlpha: Double = alpha.isFinite ? min(max(alpha, 0.0), 1.0) : 1.0
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: clampedAlpha)
    }
}

// MARK: - Theme Mode

/// User-selectable color theme mode for OptionBrief (Editorial Warm Ivory Light vs. Obsidian Velvet Dark).
public enum OptionThemeMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    public var symbolName: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon.stars"
        }
    }

    public var zhTitle: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "暗色"
        }
    }

    public var enTitle: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    public func title(for language: AppLanguage) -> String {
        L10n.t(zhTitle, enTitle, language)
    }
}

// MARK: - OptionPalette (Exact DESIGN.md Token Catalog)

/// Complete immutable palette matching OptionBrief's Financial Monograph aesthetic in both Ivory Light and Obsidian Dark.
public struct OptionPalette: Sendable, Equatable {
    public let isDark: Bool

    // Surfaces
    public let canvas: Color
    public let card: Color
    public let surfaceElevated: Color
    public let surfaceSubtle: Color

    // Masthead & Inverted Hero Surfaces
    public let mastheadBackground: Color
    public let mastheadForeground: Color
    public let mastheadMuted: Color
    public let heroInkSurface: Color
    public let heroInkText: Color
    public let heroInkMuted: Color

    // Options Flow Tape Terminal Surface (high-contrast dark inlay in both themes)
    public let terminalSurface: Color
    public let terminalRowHighlight: Color
    public let terminalInk: Color
    public let terminalMuted: Color

    // Typography Inks
    public let inkPrimary: Color
    public let inkSecondary: Color
    public let inkMuted: Color

    // Brand & Semantic Functional Accents
    public let accentGold: Color
    public let accentGoldSoft: Color
    public let accentGoldInk: Color
    public let bullishTerracotta: Color
    public let bullishTint: Color
    public let bearishCobalt: Color
    public let bearishTint: Color
    public let positiveEmerald: Color
    public let warningAmber: Color
    public let negativeCrimson: Color

    // Hairlines, Gridlines & Shadows
    public let hairline: Color
    public let hairlineStrong: Color
    public let goldHairline: Color
    public let cardShadow: Color
    public let chartGridline: Color

    /// Editorial Warm Ivory Light Mode (`#F6F3EC` canvas, `#FFFFFF` paper card, `#131820` ink, `#A97C29` antique gold — WCAG AA verified).
    public static let ivoryLight = OptionPalette(
        isDark: false,
        canvas: Color(hex: 0xF6F3EC),
        card: Color(hex: 0xFFFFFF),
        surfaceElevated: Color(hex: 0xEFECE3),
        surfaceSubtle: Color(hex: 0xE7E2D6),
        mastheadBackground: Color(hex: 0x131820),
        mastheadForeground: Color(hex: 0xF4F0E8),
        mastheadMuted: Color(hex: 0x9CA4B2),
        heroInkSurface: Color(hex: 0x131820),
        heroInkText: Color(hex: 0xF4F0E8),
        heroInkMuted: Color(hex: 0x9CA4B2),
        terminalSurface: Color(hex: 0x11161F),
        terminalRowHighlight: Color(hex: 0x1A2230),
        terminalInk: Color(hex: 0xF4F0E8),
        terminalMuted: Color(hex: 0x8E97A8),
        inkPrimary: Color(hex: 0x131820),
        inkSecondary: Color(hex: 0x4E5563),
        inkMuted: Color(hex: 0x636A78),
        accentGold: Color(hex: 0xA97C29),
        accentGoldSoft: Color(hex: 0x8A631D),
        accentGoldInk: Color(hex: 0x131820),
        bullishTerracotta: Color(hex: 0xB84526),
        bullishTint: Color(hex: 0xFCF5F2),
        bearishCobalt: Color(hex: 0x3B638C),
        bearishTint: Color(hex: 0xF3F6FA),
        positiveEmerald: Color(hex: 0x267553),
        warningAmber: Color(hex: 0xA97C29),
        negativeCrimson: Color(hex: 0xB83B32),
        hairline: Color(hex: 0x131820, alpha: 0.10),
        hairlineStrong: Color(hex: 0x131820, alpha: 0.18),
        goldHairline: Color(hex: 0xA97C29, alpha: 0.36),
        cardShadow: Color(hex: 0x131820, alpha: 0.05),
        chartGridline: Color(hex: 0x131820, alpha: 0.08)
    )

    /// Calibrated Obsidian Velvet Dark Mode (`#0C0F15` canvas, `#131822` card, `#1B2230` surface 2, `#F4F0E8` ivory ink, `#D8A84E` champagne gold — WCAG AA verified).
    public static let obsidianDark = OptionPalette(
        isDark: true,
        canvas: Color(hex: 0x0C0F15),
        card: Color(hex: 0x131822),
        surfaceElevated: Color(hex: 0x1B2230),
        surfaceSubtle: Color(hex: 0x232C3D),
        mastheadBackground: Color(hex: 0x0E121A),
        mastheadForeground: Color(hex: 0xF4F0E8),
        mastheadMuted: Color(hex: 0x949DAE),
        heroInkSurface: Color(hex: 0x10151F),
        heroInkText: Color(hex: 0xF4F0E8),
        heroInkMuted: Color(hex: 0x9CA4B2),
        terminalSurface: Color(hex: 0x0F141D),
        terminalRowHighlight: Color(hex: 0x192131),
        terminalInk: Color(hex: 0xF4F0E8),
        terminalMuted: Color(hex: 0x8E97A8),
        inkPrimary: Color(hex: 0xF4F0E8),
        inkSecondary: Color(hex: 0x9CA4B2),
        inkMuted: Color(hex: 0x858E9E),
        accentGold: Color(hex: 0xD8A84E),
        accentGoldSoft: Color(hex: 0xB88B3A),
        accentGoldInk: Color(hex: 0x0C0F15),
        bullishTerracotta: Color(hex: 0xE3724E),
        bullishTint: Color(hex: 0x261816),
        bearishCobalt: Color(hex: 0x679BD0),
        bearishTint: Color(hex: 0x141E2B),
        positiveEmerald: Color(hex: 0x3FB07E),
        warningAmber: Color(hex: 0xD8A84E),
        negativeCrimson: Color(hex: 0xDF5C52),
        hairline: Color(hex: 0xF4F0E8, alpha: 0.09),
        hairlineStrong: Color(hex: 0xF4F0E8, alpha: 0.16),
        goldHairline: Color(hex: 0xD8A84E, alpha: 0.34),
        cardShadow: Color(hex: 0x06080C, alpha: 0.35),
        chartGridline: Color(hex: 0xF4F0E8, alpha: 0.08)
    )

    public static func forColorScheme(_ scheme: ColorScheme) -> OptionPalette {
        scheme == .dark ? .obsidianDark : .ivoryLight
    }

    public static func resolved(mode: OptionThemeMode, systemScheme: ColorScheme) -> OptionPalette {
        switch mode {
        case .system:
            return forColorScheme(systemScheme)
        case .light:
            return .ivoryLight
        case .dark:
            return .obsidianDark
        }
    }
}

// MARK: - SwiftUI Environment Integration

private struct OptionPaletteOverrideKey: EnvironmentKey {
    static let defaultValue: OptionPalette? = nil
}

public extension EnvironmentValues {
    /// Active OptionBrief monograph palette. Falls back cleanly to `.ivoryLight` when uninjected.
    var optionPalette: OptionPalette {
        get { self[OptionPaletteOverrideKey.self] ?? .ivoryLight }
        set { self[OptionPaletteOverrideKey.self] = newValue }
    }

    internal var optionPaletteOverride: OptionPalette? {
        get { self[OptionPaletteOverrideKey.self] }
        set { self[OptionPaletteOverrideKey.self] = newValue }
    }
}

public extension View {
    /// Injects an explicit `OptionPalette` into the view hierarchy.
    func optionPalette(_ palette: OptionPalette) -> some View {
        environment(\.optionPalette, palette)
    }

    /// Applies `OptionThemeMode` and injects the matching `OptionPalette` automatically.
    func optionTheme(mode: OptionThemeMode, systemScheme: ColorScheme) -> some View {
        let resolved = OptionPalette.resolved(mode: mode, systemScheme: systemScheme)
        return self
            .environment(\.optionPalette, resolved)
            .preferredColorScheme(mode.preferredColorScheme)
    }
}

// MARK: - OptionTheme Namespace (Adaptive Tokens, Motion & Layout Constants)

public enum OptionTheme: Sendable {
    public static func palette(for colorScheme: ColorScheme) -> OptionPalette {
        OptionPalette.forColorScheme(colorScheme)
    }

    public static func palette(mode: OptionThemeMode, systemScheme: ColorScheme) -> OptionPalette {
        OptionPalette.resolved(mode: mode, systemScheme: systemScheme)
    }

    /// Dynamic trait-aware color matching Light Ivory and Dark Obsidian without manual scheme plumbing.
    public static func adaptiveColor(
        lightHex: UInt,
        darkHex: UInt,
        lightAlpha: CGFloat = 1.0,
        darkAlpha: CGFloat = 1.0
    ) -> Color {
        Color(uiColor: UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let hex = isDark ? darkHex : lightHex
            let alpha = isDark ? darkAlpha : lightAlpha
            let safeAlpha = alpha.isFinite ? min(max(alpha, 0.0), 1.0) : 1.0
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0,
                alpha: safeAlpha
            )
        })
    }

    // Adaptive Surface & Ink Shorthands
    public static let canvas = adaptiveColor(lightHex: 0xF6F3EC, darkHex: 0x0C0F15)
    public static let card = adaptiveColor(lightHex: 0xFFFFFF, darkHex: 0x131822)
    public static let surfaceElevated = adaptiveColor(lightHex: 0xEFECE3, darkHex: 0x1B2230)
    public static let surfaceSubtle = adaptiveColor(lightHex: 0xE7E2D6, darkHex: 0x232C3D)
    public static let inkPrimary = adaptiveColor(lightHex: 0x131820, darkHex: 0xF4F0E8)
    public static let inkSecondary = adaptiveColor(lightHex: 0x4E5563, darkHex: 0x9CA4B2)
    public static let inkMuted = adaptiveColor(lightHex: 0x636A78, darkHex: 0x858E9E)
    public static let accentGold = adaptiveColor(lightHex: 0xA97C29, darkHex: 0xD8A84E)
    public static let bullishTerracotta = adaptiveColor(lightHex: 0xB84526, darkHex: 0xE3724E)
    public static let bearishCobalt = adaptiveColor(lightHex: 0x3B638C, darkHex: 0x679BD0)
    public static let positiveEmerald = adaptiveColor(lightHex: 0x267553, darkHex: 0x3FB07E)
    public static let hairline = adaptiveColor(lightHex: 0x131820, darkHex: 0xF4F0E8, lightAlpha: 0.10, darkAlpha: 0.09)
    public static let hairlineStrong = adaptiveColor(lightHex: 0x131820, darkHex: 0xF4F0E8, lightAlpha: 0.18, darkAlpha: 0.16)
    public static let goldHairline = adaptiveColor(lightHex: 0xA97C29, darkHex: 0xD8A84E, lightAlpha: 0.36, darkAlpha: 0.34)
    public static let chartGridline = adaptiveColor(lightHex: 0x131820, darkHex: 0xF4F0E8, lightAlpha: 0.08, darkAlpha: 0.08)

    // Fixed Archival Sheet Tokens (for PNG / PDF Daily Sheet Export)
    public static let sheetPaper = Color(hex: 0xFFFFFF)
    public static let sheetInk = Color(hex: 0x131820)
    public static let sheetSecondary = Color(hex: 0x555C68)
    public static let sheetRule = Color(hex: 0xE6E2D8)
    public static let sheetCobaltBar = Color(hex: 0x3B638C)

    // Calibrated Editorial Spring Motion
    public static var editorialSpring: Animation {
        .spring(response: 0.35, dampingFraction: 0.84)
    }

    public static var snappySpring: Animation {
        .spring(response: 0.24, dampingFraction: 0.88)
    }

    public static var scrubSpring: Animation {
        .interactiveSpring(response: 0.18, dampingFraction: 0.90)
    }

    // Layout Metrics
    public static let minHitTarget: CGFloat = 44
    public static let cardCornerRadius: CGFloat = 12
    public static let compactCornerRadius: CGFloat = 8
    public static let accentRailWidth: CGFloat = 3
    public static let horizontalPadding: CGFloat = 16
    public static let compactHorizontalPadding: CGFloat = 12
}

// MARK: - Typography Architecture (New York Serif × SF Pro × SF Mono Tabular)

public enum OptionTypography: Sendable {
    // New York Serif — Masthead, Session Tape Headline, Symbol Heroes & Section Titles
    public static let mastheadTitle = Font.system(size: 19, weight: .bold, design: .serif)
    public static let sessionHeadline = Font.system(size: 25, weight: .bold, design: .serif)
    public static let sessionHeadlineCompact = Font.system(size: 21, weight: .bold, design: .serif)
    public static let symbolHero = Font.system(size: 24, weight: .bold, design: .serif)
    public static let sectionTitle = Font.system(size: 18, weight: .semibold, design: .serif)
    public static let sheetTitle = Font.system(size: 17, weight: .bold, design: .serif)

    // SF Pro — Clean UI Labels & Metadata
    public static let cardTitle = Font.system(size: 14, weight: .semibold, design: .default)
    public static let eyebrow = Font.system(size: 11, weight: .semibold, design: .default)
    public static let body = Font.system(size: 13, weight: .regular, design: .default)
    public static let bodyMedium = Font.system(size: 13, weight: .medium, design: .default)
    public static let caption = Font.system(size: 12, weight: .regular, design: .default)
    public static let micro = Font.system(size: 11, weight: .medium, design: .default)

    // SF Mono — All Quantitative Metrics (Pair with .monospacedDigit())
    public static let kpiHero = Font.system(size: 25, weight: .bold, design: .monospaced)
    public static let kpiFigure = Font.system(size: 21, weight: .bold, design: .monospaced)
    public static let kpiCompact = Font.system(size: 16, weight: .bold, design: .monospaced)
    public static let monoMetric = Font.system(size: 14, weight: .semibold, design: .monospaced)
    public static let monoTable = Font.system(size: 12, weight: .medium, design: .monospaced)
    public static let monoTableBold = Font.system(size: 12, weight: .bold, design: .monospaced)
    public static let monoContract = Font.system(size: 11, weight: .medium, design: .monospaced)
    public static let monoMicro = Font.system(size: 11, weight: .regular, design: .monospaced)
}

public extension View {
    /// Enforces tabular monospaced digits for jitter-free financial figures.
    func optionTabularDigits() -> some View {
        monospacedDigit()
    }
}

// MARK: - Editorial Accent Bar & Card Modifier

/// Leading 3pt vertical accent strip matching OptionBrief's signature monograph card polarity.
public enum EditorialAccentBarStyle: Sendable, Equatable {
    case none
    case gold
    case terracotta
    case cobalt
    case emerald
    case custom(Color)

    public func color(in palette: OptionPalette) -> Color? {
        switch self {
        case .none: return nil
        case .gold: return palette.accentGold
        case .terracotta: return palette.bullishTerracotta
        case .cobalt: return palette.bearishCobalt
        case .emerald: return palette.positiveEmerald
        case .custom(let color): return color
        }
    }
}

/// Applies OptionBrief's archival paper / obsidian card frame with optional 3pt left-edge accent bar and hairline border.
public struct EditorialCardModifier: ViewModifier {
    @Environment(\.optionPaletteOverride) private var injectedPalette
    @Environment(\.colorScheme) private var colorScheme

    public let accent: EditorialAccentBarStyle
    public let padding: CGFloat
    public let cornerRadius: CGFloat
    public let isInvertedHero: Bool
    public let isSelected: Bool
    public let backgroundOverride: Color?

    public init(
        accent: EditorialAccentBarStyle = .none,
        padding: CGFloat = 14,
        cornerRadius: CGFloat = OptionTheme.cardCornerRadius,
        isInvertedHero: Bool = false,
        isSelected: Bool = false,
        backgroundOverride: Color? = nil
    ) {
        self.accent = accent
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.isInvertedHero = isInvertedHero
        self.isSelected = isSelected
        self.backgroundOverride = backgroundOverride
    }

    private var palette: OptionPalette {
        injectedPalette ?? OptionPalette.forColorScheme(colorScheme)
    }

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let fillColor: Color = backgroundOverride ?? (isInvertedHero ? palette.heroInkSurface : palette.card)
        let strokeColor: Color = isSelected ? palette.accentGold : (isInvertedHero ? palette.goldHairline : palette.hairline)
        let strokeWidth: CGFloat = isSelected ? 1.25 : 1.0
        let railColor = accent.color(in: palette)

        content
            .padding(padding)
            .padding(.leading, railColor == nil ? 0 : OptionTheme.accentRailWidth)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack(alignment: .leading) {
                    fillColor
                    if let railColor {
                        Rectangle()
                            .fill(railColor)
                            .frame(width: OptionTheme.accentRailWidth)
                    }
                }
                .clipShape(shape)
            )
            .overlay(
                shape.strokeBorder(strokeColor, lineWidth: strokeWidth)
            )
            .shadow(
                color: palette.isDark || isInvertedHero ? .clear : palette.cardShadow,
                radius: 8,
                x: 0,
                y: 2
            )
    }
}

public extension View {
    /// Styles any view as an OptionBrief Financial Monograph editorial card.
    func editorialCard(
        accent: EditorialAccentBarStyle = .none,
        padding: CGFloat = 14,
        cornerRadius: CGFloat = OptionTheme.cardCornerRadius,
        isInvertedHero: Bool = false,
        isSelected: Bool = false,
        backgroundOverride: Color? = nil
    ) -> some View {
        modifier(
            EditorialCardModifier(
                accent: accent,
                padding: padding,
                cornerRadius: cornerRadius,
                isInvertedHero: isInvertedHero,
                isSelected: isSelected,
                backgroundOverride: backgroundOverride
            )
        )
    }
}

// MARK: - Editorial Badge

/// Compact, high-legibility monograph badge with calibrated semantic tinting and zero neon glow.
public struct EditorialBadge: View {
    public enum BadgeTone: Sendable, Equatable {
        case neutral
        case gold
        case bullish
        case bearish
        case positive
        case outlined
    }

    @Environment(\.optionPaletteOverride) private var injectedPalette
    @Environment(\.colorScheme) private var colorScheme

    public let text: String
    public let tone: BadgeTone
    public let systemImage: String?
    public let isMonospaced: Bool

    public init(
        _ text: String,
        tone: BadgeTone = .neutral,
        systemImage: String? = nil,
        isMonospaced: Bool = false
    ) {
        self.text = text
        self.tone = tone
        self.systemImage = systemImage
        self.isMonospaced = isMonospaced
    }

    private var palette: OptionPalette {
        injectedPalette ?? OptionPalette.forColorScheme(colorScheme)
    }

    private var foregroundColor: Color {
        switch tone {
        case .neutral: return palette.inkSecondary
        case .gold: return palette.isDark ? palette.accentGold : palette.accentGoldSoft
        case .bullish: return palette.bullishTerracotta
        case .bearish: return palette.bearishCobalt
        case .positive: return palette.positiveEmerald
        case .outlined: return palette.inkPrimary
        }
    }

    private var backgroundColor: Color {
        switch tone {
        case .neutral: return palette.surfaceElevated
        case .gold: return palette.accentGold.opacity(palette.isDark ? 0.16 : 0.13)
        case .bullish: return palette.bullishTerracotta.opacity(palette.isDark ? 0.16 : 0.11)
        case .bearish: return palette.bearishCobalt.opacity(palette.isDark ? 0.16 : 0.11)
        case .positive: return palette.positiveEmerald.opacity(palette.isDark ? 0.16 : 0.12)
        case .outlined: return .clear
        }
    }

    private var borderColor: Color {
        switch tone {
        case .neutral: return palette.hairline
        case .gold: return palette.goldHairline
        case .bullish: return palette.bullishTerracotta.opacity(0.32)
        case .bearish: return palette.bearishCobalt.opacity(0.34)
        case .positive: return palette.positiveEmerald.opacity(0.32)
        case .outlined: return palette.hairlineStrong
        }
    }

    public var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(text)
                .font(isMonospaced ? OptionTypography.monoContract : OptionTypography.eyebrow)
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 0.9)
        )
    }
}

// MARK: - KZG Monogram Seal

/// Iconic square serif `KZG` monogram seal matching OptionBrief's masthead and exported Daily Sheet PNG.
public struct KZGMonogramSeal: View {
    public enum SealStyle: Sendable, Equatable {
        /// Warm ivory tile with deep charcoal serif lettering for the dark obsidian masthead.
        case masthead
        /// White archival box with hairline ink border for the printable Daily Sheet PNG.
        case paperSheet
        /// Compact subtle emblem for widgets and secondary sheets.
        case compact
    }

    public let style: SealStyle
    public let size: CGFloat

    public init(style: SealStyle = .masthead, size: CGFloat = 34) {
        self.style = style
        self.size = max(size, 22)
    }

    private var background: Color {
        switch style {
        case .masthead: return Color(hex: 0xF6F3EC)
        case .paperSheet: return Color(hex: 0xFFFFFF)
        case .compact: return Color(hex: 0x131820)
        }
    }

    private var foreground: Color {
        switch style {
        case .masthead, .paperSheet: return Color(hex: 0x131820)
        case .compact: return Color(hex: 0xF4F0E8)
        }
    }

    private var borderColor: Color {
        switch style {
        case .masthead: return Color(hex: 0xD8A84E, alpha: 0.35)
        case .paperSheet: return Color(hex: 0x131820, alpha: 0.24)
        case .compact: return Color(hex: 0xD8A84E, alpha: 0.45)
        }
    }

    public var body: some View {
        let radius = max(4, size * 0.18)
        let fontSize = max(9, size * 0.32)

        Text("KZG")
            .font(.system(size: fontSize, weight: .bold, design: .serif))
            .tracking(0.4)
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            )
            .accessibilityLabel("KZG Option House")
    }
}

// MARK: - Hairline Divider

/// Crisp 1px editorial hairline rule (horizontal or vertical) supporting standard and antique-gold variants.
public struct HairlineDivider: View {
    public enum DividerOrientation: Sendable {
        case horizontal
        case vertical
    }

    @Environment(\.optionPaletteOverride) private var injectedPalette
    @Environment(\.colorScheme) private var colorScheme

    public let axis: DividerOrientation
    public let isGold: Bool
    public let isStrong: Bool

    public init(axis: DividerOrientation = .horizontal, isGold: Bool = false, isStrong: Bool = false) {
        self.axis = axis
        self.isGold = isGold
        self.isStrong = isStrong
    }

    private var palette: OptionPalette {
        injectedPalette ?? OptionPalette.forColorScheme(colorScheme)
    }

    private var lineColor: Color {
        if isGold { return palette.goldHairline }
        return isStrong ? palette.hairlineStrong : palette.hairline
    }

    public var body: some View {
        switch axis {
        case .horizontal:
            Rectangle()
                .fill(lineColor)
                .frame(height: 1)
                .frame(maxWidth: .infinity)
        case .vertical:
            Rectangle()
                .fill(lineColor)
                .frame(width: 1)
                .frame(maxHeight: .infinity)
        }
    }
}

// MARK: - HeatColorScale (Calibrated Heatmap, CP Ratio & Rotation Tinting)

/// Finite-guarded color scales reproducing OptionBrief's intraday heatmap, archival daily sheet ramp, and CP/delta polarity.
public enum HeatColorScale: Sendable {
    /// Safely clamps a value into `0...1`, returning `0` on `NaN` or non-finite inputs.
    public static func clampUnit(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }

    // MARK: Printable Archival Daily Sheet Ramp (Exact 6-step Slate Cobalt from optionbrief.com PNG)

    private static let sheetRampHex: [UInt] = [
        0xEDF2F7,
        0xD5E1EC,
        0xB2C8DC,
        0x84A6C5,
        0x48749D,
        0x264F77
    ]

    /// Archival light-paper cell fill for the exported `US Options Minute Sheet` Top-15 Intraday Heatmap.
    public static func sheetHeatmapFill(ratio: Double) -> Color {
        let t = clampUnit(ratio)
        let idx = min(sheetRampHex.count - 1, Int((t * Double(sheetRampHex.count - 1)).rounded()))
        return Color(hex: sheetRampHex[idx])
    }

    /// Legible archival foreground text color for `sheetHeatmapFill(ratio:)`.
    public static func sheetHeatmapForeground(ratio: Double) -> Color {
        clampUnit(ratio) >= 0.72 ? Color(hex: 0xFFFFFF) : Color(hex: 0x131820)
    }

    /// Archival slate-cobalt fill for CP Ratio and LEAP* Ratio cells on the printable Daily Sheet.
    public static func sheetCPRatioFill(cpRatio: Double) -> Color {
        guard cpRatio.isFinite, cpRatio > 0 else { return Color(hex: 0xF4F6F9) }
        // Log-compressed intensity so both 1.34 and extreme 17.14 distribute gracefully
        let normalized = clampUnit(log1p(cpRatio) / log1p(10.0))
        return sheetHeatmapFill(ratio: normalized)
    }

    public static func sheetCPRatioForeground(cpRatio: Double) -> Color {
        guard cpRatio.isFinite, cpRatio > 0 else { return Color(hex: 0x131820) }
        let normalized = clampUnit(log1p(cpRatio) / log1p(10.0))
        return normalized >= 0.72 ? Color(hex: 0xFFFFFF) : Color(hex: 0x131820)
    }

    // MARK: Live Interactive Dashboard Heat Scales (Light Ivory & Obsidian Dark)

    /// Intraday 13-slot heatmap cell fill adapting cleanly across Ivory Light and Obsidian Dark.
    public static func intradaySlotFill(ratio: Double, palette: OptionPalette) -> Color {
        let t = clampUnit(ratio)
        if palette.isDark {
            if t < 0.08 { return palette.surfaceElevated }
            return palette.bearishCobalt.opacity(0.16 + t * 0.64)
        } else {
            return sheetHeatmapFill(ratio: t)
        }
    }

    /// High-contrast foreground color paired with `intradaySlotFill(ratio:palette:)`.
    public static func intradaySlotForeground(ratio: Double, palette: OptionPalette) -> Color {
        let t = clampUnit(ratio)
        if palette.isDark {
            return t >= 0.45 ? Color(hex: 0xFFFFFF) : palette.inkPrimary
        } else {
            return sheetHeatmapForeground(ratio: t)
        }
    }

    /// Semantic CP Ratio fill: Call-heavy (`>= 1.6`) warms toward terracotta; Put-heavy (`<= 0.9`) cools toward cobalt.
    public static func cpRatioFill(cpRatio: Double, palette: OptionPalette) -> Color {
        guard cpRatio.isFinite, cpRatio > 0 else { return palette.surfaceElevated }
        if cpRatio >= 1.60 {
            let strength = clampUnit((cpRatio - 1.50) / 5.0)
            let alpha = palette.isDark ? (0.14 + strength * 0.28) : (0.09 + strength * 0.20)
            return palette.bullishTerracotta.opacity(alpha)
        } else if cpRatio <= 0.95 {
            let strength = clampUnit((1.0 - cpRatio) / 0.85)
            let alpha = palette.isDark ? (0.16 + strength * 0.28) : (0.10 + strength * 0.20)
            return palette.bearishCobalt.opacity(alpha)
        } else {
            return palette.surfaceElevated
        }
    }

    /// Semantic CP Ratio accent color for text, borders, and leading rails.
    public static func cpRatioAccent(cpRatio: Double, palette: OptionPalette) -> Color {
        guard cpRatio.isFinite, cpRatio > 0 else { return palette.inkSecondary }
        if cpRatio >= 1.60 {
            return palette.bullishTerracotta
        } else if cpRatio <= 0.95 {
            return palette.bearishCobalt
        } else {
            return palette.accentGold
        }
    }

    /// Intraday vs. 20D average bucket tile background tint (`+17%`..`+63%` warm terracotta; negative cool cobalt).
    public static func deltaVs20DFill(deltaPct: Double, palette: OptionPalette) -> Color {
        guard deltaPct.isFinite else { return palette.surfaceElevated }
        if deltaPct >= 5.0 {
            let intensity = clampUnit(deltaPct / 70.0)
            let alpha = palette.isDark ? (0.10 + intensity * 0.26) : (0.07 + intensity * 0.18)
            return palette.bullishTerracotta.opacity(alpha)
        } else if deltaPct <= -5.0 {
            let intensity = clampUnit(abs(deltaPct) / 70.0)
            let alpha = palette.isDark ? (0.10 + intensity * 0.26) : (0.07 + intensity * 0.18)
            return palette.bearishCobalt.opacity(alpha)
        } else {
            return palette.surfaceElevated
        }
    }

    /// Accent color for `Intraday vs 20D Avg` progress bars and deltas.
    public static func deltaVs20DAccent(deltaPct: Double, palette: OptionPalette) -> Color {
        guard deltaPct.isFinite else { return palette.inkMuted }
        if deltaPct >= 5.0 {
            return palette.bullishTerracotta
        } else if deltaPct <= -5.0 {
            return palette.bearishCobalt
        } else {
            return palette.accentGold
        }
    }

    /// 576-session percentile accent (`>= P80` terracotta hot, `<= P30` cobalt cool, middle gold).
    public static func percentileAccent(percentile: Double, palette: OptionPalette) -> Color {
        guard percentile.isFinite else { return palette.inkSecondary }
        if percentile >= 80.0 {
            return palette.bullishTerracotta
        } else if percentile <= 30.0 {
            return palette.bearishCobalt
        } else {
            return palette.accentGold
        }
    }

    /// 4-Quadrant Symbol Rotation dot & card accent based on (Volume Δ% vs 20D, Premium Δ% vs 20D).
    public static func quadrantAccent(volDeltaPct: Double, premDeltaPct: Double, palette: OptionPalette) -> Color {
        let vol = volDeltaPct.isFinite ? volDeltaPct : 0
        let prem = premDeltaPct.isFinite ? premDeltaPct : 0
        if vol >= 0 && prem >= 0 {
            return palette.bullishTerracotta     // Both warming
        } else if vol < 0 && prem >= 0 {
            return palette.accentGold            // Premium first
        } else if vol >= 0 && prem < 0 {
            return palette.positiveEmerald       // Volume first
        } else {
            return palette.bearishCobalt         // Both cooling
        }
    }

    /// Intraday Risk Radar (`0...100`) accent color.
    public static func riskScoreAccent(score: Double, palette: OptionPalette) -> Color {
        guard score.isFinite else { return palette.inkSecondary }
        if score >= 65 {
            return palette.bullishTerracotta
        } else if score >= 40 {
            return palette.accentGold
        } else {
            return palette.bearishCobalt
        }
    }
}
