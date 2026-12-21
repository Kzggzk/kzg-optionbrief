import UIKit
import XCTest

final class OptionBriefUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Launch, Capture & Adaptive Navigation Helpers

    @MainActor
    private func launchApp(arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()

        let brandButton = app.buttons["masthead_brand_btn"]
        XCTAssertTrue(
            brandButton.waitForExistence(timeout: 15),
            "OptionBrief masthead did not appear within timeout for args: \(arguments)"
        )
        return app
    }

    @MainActor
    private func settleUI(seconds: TimeInterval = 0.65) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }

    @MainActor
    private func capture(_ name: String, from app: XCUIApplication) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func isRunningOnPad(_ app: XCUIApplication) -> Bool {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return true
        }
        return app.windows.firstMatch.frame.width > 700
    }

    @MainActor
    private func waitForAnyElement(_ identifier: String, in app: XCUIApplication, timeout: TimeInterval = 10) -> Bool {
        let match = app.descendants(matching: .any)[identifier]
        return match.waitForExistence(timeout: timeout)
    }

    @MainActor
    private func tapLensTab(_ identifier: String, in app: XCUIApplication, scrollLeftFirst: Bool = true) {
        let target = app.buttons[identifier]
        XCTAssertTrue(target.waitForExistence(timeout: 10), "Lens tab '\(identifier)' should exist")

        if target.isHittable == false {
            let window = app.windows.firstMatch
            let winWidth = max(window.frame.width, 320.0)
            let winHeight = max(window.frame.height, 640.0)
            let anchorPill = app.buttons["focused_symbol_pill"]
            let barY = anchorPill.exists ? anchorPill.frame.midY : 132.0
            let normY = min(max(barY / winHeight, 0.08), 0.35)

            // Stay safely left of the pinned focused_symbol_pill on compact iPhone screens
            let rightX: CGFloat = min(0.56, max(0.45, (winWidth - 140.0) / winWidth))
            let leftX: CGFloat = 0.12

            for attempt in 0..<4 {
                if target.isHittable { break }
                let dragLeft = scrollLeftFirst ? (attempt < 3) : (attempt >= 3)
                let startCoord = window.coordinate(withNormalizedOffset: CGVector(dx: dragLeft ? rightX : leftX, dy: normY))
                let endCoord = window.coordinate(withNormalizedOffset: CGVector(dx: dragLeft ? leftX : rightX, dy: normY))
                startCoord.press(forDuration: 0.05, thenDragTo: endCoord)
                settleUI(seconds: 0.35)
            }
        }

        if target.isHittable {
            target.tap()
        } else {
            target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    // MARK: - 1. Light Ivory ZH — All 6 Lenses + Calendar + Symbol Focus (Real UI Navigation)

    @MainActor
    func test01LightIvoryZHSixLensesCalendarAndSymbolFocus() {
        let app = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-lens=overview",
            "--uitest-symbol=NVDA"
        ])

        // 01: Overview (Light Ivory ZH)
        XCTAssertTrue(waitForAnyElement("overview_session_tape_hero", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("01_overview_zh_light", from: app)

        // 02: Daily Report Sheet (real lens tap)
        tapLensTab("lens_tab_report", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["report_export_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("02_report_zh_light", from: app)

        // 03: Options Flow Tape (real lens tap)
        tapLensTab("lens_tab_flow", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["flow_tape_sort_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("03_flow_zh_light", from: app)

        // 04: Cross-Day Trends (real lens tap)
        tapLensTab("lens_tab_crossDay", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("crossday_flow_canvas", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("04_crossday_zh_light", from: app)

        // 05: Intraday Heatmap & Risk Radar (real lens tap)
        tapLensTab("lens_tab_intraday", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("intraday_heatmap_card", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("05_intraday_zh_light", from: app)

        // 06: 4-Quadrant Rotation (real lens tap)
        tapLensTab("lens_tab_rotation", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_scatter_canvas", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("06_rotation_zh_light", from: app)

        // 07: Trading Calendar Sheet (real masthead date tap)
        let dateBtn = app.buttons["masthead_date_btn"]
        XCTAssertTrue(dateBtn.waitForExistence(timeout: 8))
        dateBtn.tap()
        let calClose = app.buttons["calendar_close_btn"]
        XCTAssertTrue(calClose.waitForExistence(timeout: 10))
        settleUI(seconds: 0.65)
        capture("07_calendar_sheet", from: app)
        calClose.tap()
        settleUI(seconds: 0.5)

        // 08: Symbol Focus Sheet (real focused symbol pill tap)
        let focusPill = app.buttons["focused_symbol_pill"]
        XCTAssertTrue(focusPill.waitForExistence(timeout: 8))
        focusPill.tap()
        let focusClose = app.buttons["symbol_focus_close_btn"]
        XCTAssertTrue(focusClose.waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("08_symbol_focus", from: app)
        focusClose.tap()
    }

    // MARK: - 2. Light Ivory ZH — Option Chain, Payoff Lab, Export Studio & Massive Settings Sheets

    @MainActor
    func test02LightIvoryZHOptionChainAndPayoffLabSheets() {
        // 09: Option Chain & Black-Scholes Greeks Sheet
        let chainApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=chain"
        ])
        XCTAssertTrue(chainApp.buttons["chain_close_btn"].waitForExistence(timeout: 12))
        settleUI(seconds: 0.85)
        capture("09_option_chain", from: chainApp)
        chainApp.terminate()

        // 10: Strategy Payoff Lab Sheet
        let payoffApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=payoff"
        ])
        XCTAssertTrue(payoffApp.buttons["payoff_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(waitForAnyElement("payoff_curve_canvas", in: payoffApp, timeout: 8))
        settleUI(seconds: 0.85)
        capture("10_payoff_lab", from: payoffApp)
    }

    @MainActor
    func test03LightIvoryZHExportStudioAndMassiveSettingsSheets() {
        // 11: Native PNG / PDF Export Studio Sheet
        let exportApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-sheet=export"
        ])
        XCTAssertTrue(exportApp.buttons["export_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(exportApp.buttons["export_png_btn"].waitForExistence(timeout: 8))
        // Allow async Daily Sheet PNG preview render to settle
        settleUI(seconds: 1.4)
        capture("11_export_studio", from: exportApp)
        exportApp.terminate()

        // 12: Massive.com Live Settings & Preferences Sheet
        let settingsApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-sheet=settings"
        ])
        XCTAssertTrue(settingsApp.buttons["settings_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(settingsApp.buttons["settings_test_sync_btn"].waitForExistence(timeout: 8))
        settleUI(seconds: 0.75)
        capture("12_massive_settings", from: settingsApp)
    }

    // MARK: - 3. Dark Obsidian EN — Overview, Flow, Rotation & Symbol Duel

    @MainActor
    func test04DarkObsidianENOverviewFlowRotationAndSymbolDuel() {
        let app = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-lens=overview",
            "--uitest-symbol=SPY"
        ])

        // 13: Overview (Dark Obsidian EN)
        XCTAssertTrue(waitForAnyElement("overview_session_tape_hero", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("13_overview_en_dark", from: app)

        // 14: Options Flow (Dark Obsidian EN via real lens tap)
        tapLensTab("lens_tab_flow", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["flow_tape_sort_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("14_flow_en_dark", from: app)

        // 15: Rotation Quadrant (Dark Obsidian EN via real lens tap)
        tapLensTab("lens_tab_rotation", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_scatter_canvas", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("15_rotation_en_dark", from: app)
        app.terminate()

        // 16: Symbol Duel Head-to-Head Sheet (Dark Obsidian EN)
        let duelApp = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=duel"
        ])
        XCTAssertTrue(duelApp.buttons["duel_close_btn"].waitForExistence(timeout: 12))
        settleUI(seconds: 0.8)
        capture("16_symbol_duel", from: duelApp)
    }

    // MARK: - 4. iPad Pro Dual-Pane Workstation Suite

    @MainActor
    func test05IPadDualPaneWorkstationSuite() {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            return
        }

        // iPad 01: Dual-Pane Overview + Symbol Quick Inspector (Light Ivory ZH)
        let lightApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-lens=overview",
            "--uitest-symbol=NVDA"
        ])
        XCTAssertTrue(isRunningOnPad(lightApp))
        XCTAssertTrue(waitForAnyElement("overview_session_tape_hero", in: lightApp, timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: lightApp, timeout: 10))
        settleUI(seconds: 0.8)
        capture("ipad_01_overview_light", from: lightApp)
        lightApp.terminate()

        // iPad 02 & 03: Dual-Pane Flow & Rotation + Symbol Quick Inspector (Dark Obsidian EN)
        let darkApp = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-lens=flow",
            "--uitest-symbol=SPY"
        ])
        XCTAssertTrue(isRunningOnPad(darkApp))
        XCTAssertTrue(darkApp.buttons["flow_tape_sort_btn"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: darkApp, timeout: 10))
        settleUI(seconds: 0.8)
        capture("ipad_02_flow_dark", from: darkApp)

        // Real lens tap on iPad bar to switch left pane to Rotation while keeping right inspector mounted
        tapLensTab("lens_tab_rotation", in: darkApp, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_scatter_canvas", in: darkApp, timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: darkApp, timeout: 8))
        settleUI(seconds: 0.8)
        capture("ipad_03_rotation_dark", from: darkApp)
    }
}
