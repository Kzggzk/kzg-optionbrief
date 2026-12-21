import Foundation
import UIKit

/// Pure UIKit tactile feedback manager for OptionBrief.
/// Deliberately avoids `CoreHaptics` to prevent XPC audio-session faults across background transitions and Simulator runs.
@MainActor
public final class HapticsManager {
    public static let shared = HapticsManager()

    private static let enabledDefaultsKey = "optionbrief.haptics.enabled"

    /// Persisted global switch enabling instant silencing of all tactile feedback.
    public var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledDefaultsKey)
            if !isEnabled {
                pauseForBackground()
            }
        }
    }

    private var isPrepared: Bool = false
    private var lastDetentTime: TimeInterval = 0
    private var lastScrubTime: TimeInterval = 0

    private lazy var lightImpact = UIImpactFeedbackGenerator(style: .light)
    private lazy var mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private lazy var rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private lazy var selectionGenerator = UISelectionFeedbackGenerator()
    private lazy var notificationGenerator = UINotificationFeedbackGenerator()

    private init() {
        if UserDefaults.standard.object(forKey: Self.enabledDefaultsKey) == nil {
            self.isEnabled = true
        } else {
            self.isEnabled = UserDefaults.standard.bool(forKey: Self.enabledDefaultsKey)
        }
    }

    /// Strict active-foreground and Low Power Mode gate.
    private var canFireHaptics: Bool {
        isEnabled
            && UIApplication.shared.applicationState == .active
            && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// Releases prepared state when the app leaves active foreground.
    public func pauseForBackground() {
        isPrepared = false
    }

    /// Lazily prepares UIKit feedback generators while strictly active in the foreground.
    public func warmUpIfSupported() {
        guard canFireHaptics, !isPrepared else { return }
        lightImpact.prepare()
        mediumImpact.prepare()
        rigidImpact.prepare()
        selectionGenerator.prepare()
        notificationGenerator.prepare()
        isPrepared = true
    }

    /// Rate-limited watch-crown selection tick while scrubbing the 576-day trading timeline.
    public func playTimelineScrubTick() {
        guard canFireHaptics else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastScrubTime >= 0.028 else { return }
        lastScrubTime = now

        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
        isPrepared = true
    }

    /// High-precision selection tick when dragging across Cross-Day charts or Intraday heatmap slots.
    public func playChartScrubTick() {
        guard canFireHaptics else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastScrubTime >= 0.025 else { return }
        lastScrubTime = now

        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
        isPrepared = true
    }

    /// Crisp mechanical detent used on Strategy Payoff Lab sliders and parameter faders.
    public func playSliderDetent(intensity: Float = 0.55) {
        guard canFireHaptics else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastDetentTime >= 0.032 else { return }
        lastDetentTime = now

        let safeIntensity: Float = intensity.isFinite ? intensity : 0.55
        let clamped = CGFloat(min(max(safeIntensity, 0.2), 1.0))
        lightImpact.impactOccurred(intensity: clamped)
        lightImpact.prepare()
        isPrepared = true
    }

    /// Distinct firm detent when snapping onto breakeven or zero-change baselines.
    public func playZeroDetent() {
        guard canFireHaptics else { return }
        lastDetentTime = ProcessInfo.processInfo.systemUptime
        rigidImpact.impactOccurred(intensity: 0.85)
        rigidImpact.prepare()
        isPrepared = true
    }

    /// Light editorial tap when switching among the 6 OptionBrief lenses or theme/language toggles.
    public func playLensSwitch() {
        guard canFireHaptics else { return }
        lightImpact.impactOccurred(intensity: 0.55)
        lightImpact.prepare()
        isPrepared = true
    }

    /// Subtle click when toggling Flow Tape strategy chips or expiry filter pills.
    public func playFilterToggle() {
        guard canFireHaptics else { return }
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
        isPrepared = true
    }

    /// Tactile anchor when selecting a ticker symbol across Overview, Heatmap, Flow, or Rotation.
    public func playTickerFocus() {
        guard canFireHaptics else { return }
        mediumImpact.impactOccurred(intensity: 0.68)
        mediumImpact.prepare()
        isPrepared = true
    }

    /// Generic selection tick for pickers and calendar day cells.
    public func playSelection() {
        guard canFireHaptics else { return }
        selectionGenerator.selectionChanged()
        isPrepared = true
    }

    /// Celebratory confirmation when exporting a Daily Sheet PNG/PDF or saving a Watchlist Desk.
    public func playExportSuccess() {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
        isPrepared = true
    }

    /// Tactile feedback when a Massive.com refresh completes (`isLive`) or falls back to baseline.
    public func playRefreshComplete(isLive: Bool) {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(isLive ? .success : .warning)
        notificationGenerator.prepare()
        isPrepared = true
    }

    /// Gentle warning haptic for validation errors or rate-limit notices.
    public func playWarning() {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(.warning)
        notificationGenerator.prepare()
        isPrepared = true
    }

    /// Error notification haptic for failed network tests or invalid input.
    public func playError() {
        guard canFireHaptics else { return }
        notificationGenerator.notificationOccurred(.error)
        notificationGenerator.prepare()
        isPrepared = true
    }
}
