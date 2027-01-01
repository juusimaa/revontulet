import XCTest

/// The map page beside the main screen (issue #2).
final class StationMapUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(reset: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestStubs", "-uiTestLocation", "65.01,25.47", "-AppleLanguages", "(en)", "-AppleLocale", "en_FI"]
            + (reset ? ["-uiTestResetCache"] : [])
        app.launch()
        return app
    }

    /// Only the one-page layout has page dots; in a wide window the map is already on screen.
    @MainActor
    private func openMap(in app: XCUIApplication) {
        if app.element("pageDots").exists { app.swipeLeft() }
    }

    @MainActor
    func testTheMapShowsAStationWithItsThresholds() {
        let app = launch(reset: true)
        XCTAssertTrue(app.element("chanceHeadline").firstMatch.waitForExistence(timeout: 10))

        openMap(in: app)

        XCTAssertTrue(app.staticTexts["Auroras in Finland now"].waitForExistence(timeout: 5))
        // The station card reads as one element with the thresholds in words.
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Probable from R'"))
        XCTAssertTrue(card.firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Kevo"].exists)
    }

    @MainActor
    func testTappingAStationShowsIt() {
        let app = launch(reset: true)
        XCTAssertTrue(app.element("chanceHeadline").firstMatch.waitForExistence(timeout: 10))
        openMap(in: app)

        let pello = app.buttons["Pello"]
        XCTAssertTrue(pello.waitForExistence(timeout: 10))
        pello.tap()

        XCTAssertTrue(pello.isSelected)
    }

    /// Contrast is left out, as on the main screen: the audit samples the stars and aurora glow
    /// inside text frames.
    @MainActor
    func testMapPagePassesAccessibilityAudit() throws {
        let app = launch(reset: true)
        XCTAssertTrue(app.element("chanceHeadline").firstMatch.waitForExistence(timeout: 10))
        openMap(in: app)
        XCTAssertTrue(app.buttons["Kevo"].waitForExistence(timeout: 10))

        try app.performAccessibilityAudit(for: XCUIAccessibilityAuditType.all.subtracting(.contrast))
    }

    @MainActor
    func testTheMapPageIsRememberedAcrossLaunches() {
        var app = launch(reset: true)
        XCTAssertTrue(app.element("chanceHeadline").firstMatch.waitForExistence(timeout: 10))
        openMap(in: app)
        XCTAssertTrue(app.staticTexts["Auroras in Finland now"].waitForExistence(timeout: 5))
        app.terminate()

        app = launch(reset: false)

        XCTAssertTrue(app.staticTexts["Auroras in Finland now"].waitForExistence(timeout: 10))
    }
}
