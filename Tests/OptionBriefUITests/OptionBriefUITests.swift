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
        let match = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        return match.waitForExistence(timeout: timeout)
    }

    @MainActor
    private func findElement(_ identifier: String, in app: XCUIApplication, timeout: TimeInterval = 8) -> XCUIElement {
        let button = app.buttons[identifier]
        if button.exists {
            return button
        }
        let anyMatch = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        _ = anyMatch.waitForExistence(timeout: timeout)
        if button.exists {
            return button
        }
        return anyMatch
    }

    @MainActor
    private func scrollMainPaneUp(in app: XCUIApplication, distanceFraction: CGFloat = 0.50) {
        let window = app.windows.firstMatch
        // x = 0.32 stays safely inside the main lens pane on both iPhone and iPad Dual-Pane
        let startY: CGFloat = 0.78
        let endY: CGFloat = max(0.24, startY - distanceFraction)
        let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.32, dy: startY))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.32, dy: endY))
        start.press(forDuration: 0.05, thenDragTo: end)
        settleUI(seconds: 0.35)
    }

    @MainActor
    private func scrollSheetUp(in app: XCUIApplication, distanceFraction: CGFloat = 0.42) {
        let window = app.windows.firstMatch
        // x = 0.50 stays safely centered inside presented sheets on both iPhone and iPad Pro
        let startY: CGFloat = 0.74
        let endY: CGFloat = max(0.24, startY - distanceFraction)
        let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: startY))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.50, dy: endY))
        start.press(forDuration: 0.05, thenDragTo: end)
        settleUI(seconds: 0.35)
    }

    @MainActor
    private func safeTap(_ element: XCUIElement) {
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }

    @MainActor
    private func tapLensTab(_ identifier: String, in app: XCUIApplication, scrollLeftFirst: Bool = true) {
        let target = app.buttons[identifier]
        XCTAssertTrue(target.waitForExistence(timeout: 10), "Lens tab '\(identifier)' should exist")

        let window = app.windows.firstMatch
        let winWidth = max(window.frame.width, 320.0)
        let winHeight = max(window.frame.height, 640.0)
        let anchorPill = app.buttons["focused_symbol_pill"]
        let maxAllowedX = anchorPill.exists ? (anchorPill.frame.minX - 8.0) : (winWidth - 12.0)

        func isClearlyHittable() -> Bool {
            guard target.isHittable else { return false }
            let frame = target.frame
            guard frame.width > 1.0, frame.height > 1.0 else { return false }
            return frame.minX >= 4.0 && frame.maxX <= maxAllowedX
        }

        if isClearlyHittable() == false {
            let barY = anchorPill.exists ? anchorPill.frame.midY : 132.0
            let normY = min(max(barY / winHeight, 0.08), 0.35)

            // Stay safely left of the pinned focused_symbol_pill on compact iPhone screens
            let rightX: CGFloat = min(0.56, max(0.45, (winWidth - 140.0) / winWidth))
            let leftX: CGFloat = 0.12

            for attempt in 0..<6 {
                if isClearlyHittable() { break }
                let frame = target.frame
                let dragLeft: Bool
                if frame.width > 1.0 && frame.maxX > maxAllowedX {
                    dragLeft = true
                } else if frame.width > 1.0 && frame.minX < 4.0 {
                    dragLeft = false
                } else {
                    dragLeft = scrollLeftFirst ? (attempt < 4) : (attempt >= 4)
                }
                let startCoord = window.coordinate(withNormalizedOffset: CGVector(dx: dragLeft ? rightX : leftX, dy: normY))
                let endCoord = window.coordinate(withNormalizedOffset: CGVector(dx: dragLeft ? leftX : rightX, dy: normY))
                startCoord.press(forDuration: 0.05, thenDragTo: endCoord)
                settleUI(seconds: 0.35)
            }
        }

        safeTap(target)
    }

    // MARK: - 1. Light Ivory ZH — All 6 Lenses + Rotation Trails + Calendar + Symbol Focus (Real UI Navigation)

    @MainActor
    func test01LightIvoryZHSixLensesCalendarAndSymbolFocus() {
        let app = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-lens=overview",
            "--uitest-symbol=NVDA"
        ])

        // 01: Overview (Light Ivory ZH) — assert above-the-fold KPI tile inside LazyVStack Section 2
        XCTAssertTrue(app.buttons["overview_kpi_current_day"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("01_overview_zh_light", from: app)

        // 02: Daily Report Sheet (real lens tap) — Section 1 header button
        tapLensTab("lens_tab_report", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["report_export_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("02_report_zh_light", from: app)

        // 03: Options Flow Hero & Signal Filter (real lens tap) — Section 1 Hero button (above the fold)
        tapLensTab("lens_tab_flow", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["flow_history_jump_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("03_flow_zh_light", from: app)

        // 03b: Scroll down to reveal and capture the deep-charcoal Options Flow Tape (Section 6)
        let flowTapeSortBtn = app.buttons["flow_tape_sort_btn"]
        for _ in 0..<7 {
            if flowTapeSortBtn.exists { break }
            scrollMainPaneUp(in: app)
        }
        if flowTapeSortBtn.waitForExistence(timeout: 2) {
            let winHeight = max(app.windows.firstMatch.frame.height, 640.0)
            if flowTapeSortBtn.frame.minY > winHeight * 0.45 {
                scrollMainPaneUp(in: app, distanceFraction: 0.25)
            }
            settleUI(seconds: 0.45)
            capture("03b_flow_tape_zh_light", from: app)
        }

        // 04: Cross-Day Trends (real lens tap) — Section 1 Hero card (above the fold)
        tapLensTab("lens_tab_crossDay", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("crossday_hero_card", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("04_crossday_zh_light", from: app)

        // 05: Intraday Heatmap & Risk Radar (real lens tap) — Section 1 Heatmap card (above the fold)
        tapLensTab("lens_tab_intraday", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("intraday_heatmap_card", in: app, timeout: 10))
        settleUI(seconds: 0.7)
        capture("05_intraday_zh_light", from: app)

        // 06: 4-Quadrant Rotation (real lens tap) — Root scroll & Section 1 lane chip (above the fold)
        tapLensTab("lens_tab_rotation", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_view_root", in: app, timeout: 10))
        XCTAssertTrue(app.buttons["rotation_lane_all"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("06_rotation_zh_light", from: app)

        // 06b: 1 bounded swipeUp to visually inspect collision-repelled Rotation Scatter velocity trails & centroids
        scrollMainPaneUp(in: app, distanceFraction: isRunningOnPad(app) ? 0.38 : 0.54)
        let scatterCanvas = app.descendants(matching: .any).matching(identifier: "rotation_scatter_canvas").firstMatch
        let winHeight = max(app.windows.firstMatch.frame.height, 640.0)
        if scatterCanvas.exists == false || scatterCanvas.frame.maxY > winHeight * 0.96 {
            scrollMainPaneUp(in: app, distanceFraction: 0.24)
        }
        settleUI(seconds: 0.55)
        capture("06b_rotation_scatter_trails", from: app)

        // 07: Trading Calendar Sheet (real masthead date tap) — verify iOS 26 calendar_close_btn discoverability
        let dateBtn = app.buttons["masthead_date_btn"]
        XCTAssertTrue(dateBtn.waitForExistence(timeout: 8))
        safeTap(dateBtn)
        let calClose = app.buttons["calendar_close_btn"]
        XCTAssertTrue(calClose.waitForExistence(timeout: 10), "calendar_close_btn must be discoverable in TradingCalendarSheet")
        settleUI(seconds: 0.65)
        capture("07_calendar_sheet", from: app)
        safeTap(calClose)
        for _ in 0..<12 {
            if calClose.exists == false { break }
            settleUI(seconds: 0.15)
        }
        settleUI(seconds: 0.35)

        // 08: Symbol Focus Sheet (real focused symbol pill tap) — inspect Symbol Lens 2.0 + Peer Rank card
        let focusPill = app.buttons["focused_symbol_pill"]
        XCTAssertTrue(focusPill.waitForExistence(timeout: 8))
        safeTap(focusPill)
        let focusClose = app.buttons["symbol_focus_close_btn"]
        XCTAssertTrue(focusClose.waitForExistence(timeout: 10), "symbol_focus_close_btn must be discoverable in SymbolFocusSheet")
        settleUI(seconds: 0.7)
        capture("08_symbol_focus", from: app)
        safeTap(focusClose)
        for _ in 0..<12 {
            if focusClose.exists == false { break }
            settleUI(seconds: 0.15)
        }
    }

    // MARK: - 2. Light Ivory ZH — Option Chain, Payoff Lab, Export Studio & Massive Settings Sheets

    @MainActor
    func test02LightIvoryZHOptionChainAndPayoffLabSheets() {
        // 09: Option Chain & Market-Maker Surface Sheet (OI Walls / Net GEX / IV Smile)
        let chainApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=chain"
        ])
        XCTAssertTrue(chainApp.buttons["chain_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(waitForAnyElement("chain_surface_card", in: chainApp, timeout: 8))
        settleUI(seconds: 0.75)
        capture("09_option_chain", from: chainApp)

        // Switch Market-Maker Surface Canvas to Net GEX & IV Smile modes
        let gexTab = findElement("chain_surface_gex", in: chainApp, timeout: 6)
        XCTAssertTrue(gexTab.exists, "chain_surface_gex mode button must exist in OptionChainSheet")
        safeTap(gexTab)
        settleUI(seconds: 0.45)
        capture("09b_option_chain_gex", from: chainApp)

        let ivTab = findElement("chain_surface_iv", in: chainApp, timeout: 6)
        XCTAssertTrue(ivTab.exists, "chain_surface_iv mode button must exist in OptionChainSheet")
        safeTap(ivTab)
        settleUI(seconds: 0.45)
        capture("09c_option_chain_iv", from: chainApp)
        chainApp.terminate()

        // 10: Strategy Payoff Lab Sheet + IV Shift & Days Elapsed Scenario Sliders
        let payoffApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=payoff"
        ])
        XCTAssertTrue(payoffApp.buttons["payoff_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(waitForAnyElement("payoff_curve_canvas", in: payoffApp, timeout: 8))
        settleUI(seconds: 0.75)
        capture("10_payoff_lab", from: payoffApp)

        let ivSlider = payoffApp.descendants(matching: .any).matching(identifier: "payoff_iv_slider").firstMatch
        let dteSlider = payoffApp.descendants(matching: .any).matching(identifier: "payoff_dte_slider").firstMatch
        let winHeight = max(payoffApp.windows.firstMatch.frame.height, 640.0)
        for _ in 0..<3 {
            if ivSlider.exists && dteSlider.exists && dteSlider.frame.maxY > 0 && dteSlider.frame.maxY <= winHeight * 0.94 {
                break
            }
            scrollSheetUp(in: payoffApp, distanceFraction: isRunningOnPad(payoffApp) ? 0.30 : 0.42)
        }
        XCTAssertTrue(ivSlider.waitForExistence(timeout: 6), "payoff_iv_slider must exist in PayoffLabSheet")
        XCTAssertTrue(dteSlider.waitForExistence(timeout: 6), "payoff_dte_slider must exist in PayoffLabSheet")
        settleUI(seconds: 0.45)
        capture("10b_payoff_lab_scenarios", from: payoffApp)
    }

    @MainActor
    func test03LightIvoryZHExportStudioAndMassiveSettingsSheets() {
        // 11: Export Studio 2.0 — 3-Mode Preview Switcher (Daily PNG / 3-Page PDF / Obsidian-Gold Symbol Card)
        let exportApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-sheet=export"
        ])
        XCTAssertTrue(exportApp.buttons["export_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(exportApp.buttons["export_png_btn"].waitForExistence(timeout: 8))
        let sheetTab = findElement("export_preview_sheet", in: exportApp, timeout: 6)
        XCTAssertTrue(sheetTab.exists, "export_preview_sheet tab must exist in ExportStudioSheet")
        // Allow async Daily Sheet PNG preview render to settle
        settleUI(seconds: 1.25)
        capture("11_export_studio", from: exportApp)

        // Switch to 3-Page PDF visual summary preview
        let pdfTab = findElement("export_preview_pdf", in: exportApp, timeout: 6)
        XCTAssertTrue(pdfTab.exists, "export_preview_pdf tab must exist in ExportStudioSheet")
        safeTap(pdfTab)
        settleUI(seconds: 0.55)
        capture("11b_export_pdf_preview", from: exportApp)

        // Switch to 1080x1350 Single-Symbol Monograph Share Card preview
        let cardTab = findElement("export_preview_card", in: exportApp, timeout: 6)
        XCTAssertTrue(cardTab.exists, "export_preview_card tab must exist in ExportStudioSheet")
        safeTap(cardTab)
        XCTAssertTrue(exportApp.buttons["export_symbol_card_btn"].waitForExistence(timeout: 8))
        settleUI(seconds: 1.25)
        capture("11c_export_symbol_card", from: exportApp)
        exportApp.terminate()

        // 12: Massive.com Live Settings & Preferences Sheet — assert above-the-fold mode card
        let settingsApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-sheet=settings"
        ])
        XCTAssertTrue(settingsApp.buttons["settings_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(settingsApp.buttons["settings_mode_baseline"].waitForExistence(timeout: 8))
        settleUI(seconds: 0.75)
        capture("12_massive_settings", from: settingsApp)
        settingsApp.terminate()

        // 17: Watchlist Desks 2.0 (Light Ivory ZH) — Live Desk Aggregate Telemetry & Trading Journal MD
        let desksApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-sheet=desks"
        ])
        XCTAssertTrue(desksApp.buttons["desks_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(desksApp.buttons["desks_export_journal_btn"].waitForExistence(timeout: 8))
        settleUI(seconds: 0.75)
        capture("17_watchlist_desks_v108", from: desksApp)
    }

    // MARK: - 3. Dark Obsidian EN — Overview, Flow, Rotation, Symbol Duel & v1.10 Changelog

    @MainActor
    func test04DarkObsidianENOverviewFlowRotationAndSymbolDuel() {
        let app = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-lens=overview",
            "--uitest-symbol=SPY"
        ])

        // 13: Overview (Dark Obsidian EN) — above-the-fold KPI tile
        XCTAssertTrue(app.buttons["overview_kpi_current_day"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("13_overview_en_dark", from: app)

        // 14: Options Flow (Dark Obsidian EN via real lens tap) — Section 1 Hero button
        tapLensTab("lens_tab_flow", in: app, scrollLeftFirst: true)
        XCTAssertTrue(app.buttons["flow_history_jump_btn"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("14_flow_en_dark", from: app)

        // 15: Rotation Quadrant (Dark Obsidian EN via real lens tap) — Root scroll & Section 1 lane chip
        tapLensTab("lens_tab_rotation", in: app, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_view_root", in: app, timeout: 10))
        XCTAssertTrue(app.buttons["rotation_lane_all"].waitForExistence(timeout: 10))
        settleUI(seconds: 0.7)
        capture("15_rotation_en_dark", from: app)
        app.terminate()

        // 16: Symbol Duel Head-to-Head Sheet (Dark Obsidian EN) — toolbar & above-the-fold swap button
        let duelApp = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-symbol=NVDA",
            "--uitest-sheet=duel"
        ])
        XCTAssertTrue(duelApp.buttons["duel_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(duelApp.buttons["duel_swap_btn"].waitForExistence(timeout: 8))
        settleUI(seconds: 0.8)
        capture("16_symbol_duel", from: duelApp)
        duelApp.terminate()

        // 18: Full 10-Iteration v1.10 Changelog Sheet (Dark Obsidian EN)
        let changelogApp = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-sheet=changelog"
        ])
        XCTAssertTrue(changelogApp.buttons["changelog_close_btn"].waitForExistence(timeout: 12))
        XCTAssertTrue(waitForAnyElement("changelog_sheet", in: changelogApp, timeout: 8))
        settleUI(seconds: 0.75)
        capture("18_changelog_v110", from: changelogApp)
    }

    // MARK: - 4. iPad Pro Dual-Pane Workstation Suite

    @MainActor
    func test05IPadDualPaneWorkstationSuite() {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            return
        }

        // iPad 01: Dual-Pane Overview + Multi-Tab Symbol Quick Inspector (Light Ivory ZH)
        let lightApp = launchApp(arguments: [
            "--uitest-light",
            "--uitest-zh",
            "--uitest-lens=overview",
            "--uitest-symbol=NVDA"
        ])
        XCTAssertTrue(isRunningOnPad(lightApp))
        XCTAssertTrue(lightApp.buttons["overview_kpi_current_day"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: lightApp, timeout: 10))
        let summaryTab = findElement("inspector_tab_summary", in: lightApp, timeout: 6)
        XCTAssertTrue(summaryTab.exists, "inspector_tab_summary must exist in iPad Dual-Pane Inspector")
        settleUI(seconds: 0.75)
        capture("ipad_01_overview_light", from: lightApp)

        // Cycle through Chain Surface, Mini Payoff, and Inline Notes tabs in the iPad right inspector pane
        let chainTab = findElement("inspector_tab_chain", in: lightApp, timeout: 6)
        XCTAssertTrue(chainTab.exists, "inspector_tab_chain must exist in iPad Dual-Pane Inspector")
        safeTap(chainTab)
        settleUI(seconds: 0.55)
        capture("ipad_01b_inspector_chain", from: lightApp)

        let payoffTab = findElement("inspector_tab_payoff", in: lightApp, timeout: 6)
        XCTAssertTrue(payoffTab.exists, "inspector_tab_payoff must exist in iPad Dual-Pane Inspector")
        safeTap(payoffTab)
        settleUI(seconds: 0.55)
        capture("ipad_01c_inspector_payoff", from: lightApp)

        let notesTab = findElement("inspector_tab_notes", in: lightApp, timeout: 6)
        XCTAssertTrue(notesTab.exists, "inspector_tab_notes must exist in iPad Dual-Pane Inspector")
        safeTap(notesTab)
        settleUI(seconds: 0.50)
        capture("ipad_01d_inspector_notes", from: lightApp)
        lightApp.terminate()

        // iPad 02 & 03: Dual-Pane Flow & Rotation + Symbol Quick Inspector (Dark Obsidian EN)
        let darkApp = launchApp(arguments: [
            "--uitest-dark",
            "--uitest-en",
            "--uitest-lens=flow",
            "--uitest-symbol=SPY"
        ])
        XCTAssertTrue(isRunningOnPad(darkApp))
        XCTAssertTrue(darkApp.buttons["flow_history_jump_btn"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: darkApp, timeout: 10))
        settleUI(seconds: 0.8)
        capture("ipad_02_flow_dark", from: darkApp)

        // Real lens tap on iPad bar to switch left pane to Rotation while keeping right inspector mounted
        tapLensTab("lens_tab_rotation", in: darkApp, scrollLeftFirst: true)
        XCTAssertTrue(waitForAnyElement("rotation_view_root", in: darkApp, timeout: 10))
        XCTAssertTrue(darkApp.buttons["rotation_lane_all"].waitForExistence(timeout: 10))
        XCTAssertTrue(waitForAnyElement("ipad_symbol_inspector_pane", in: darkApp, timeout: 8))
        settleUI(seconds: 0.8)
        capture("ipad_03_rotation_dark", from: darkApp)
    }
}
