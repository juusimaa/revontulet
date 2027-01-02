import UIKit
import XCTest

/// The moon, the "soon" line and the outlook with stubbed FMI and NOAA data
/// (`-uiTestOutlook <scenario>`, specs/003-aurora-outlook quickstart §3).
final class OutlookUITests: XCTestCase {
    /// Oulu, inside the Oulujärvi zone (band Central).
    private static let oulu = "65.01,25.47"

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ scenario: String, time: String, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestStubs", "-uiTestResetCache", "-uiTestOutlook", scenario, "-uiTestTime", time,
            "-uiTestLocation", Self.oulu, "-AppleLanguages", "(en)", "-AppleLocale", "en_FI",
        ] + extra
        app.launch()
        return app
    }

    /// Strong activity, a dark, clear sky and the full moon high in the south.
    @MainActor
    func testBrightMoonLowersTheHeadline() throws {
        let app = launch("moon", time: "2026-11-24T21:00:00Z")

        let headline = app.element("chanceHeadline").firstMatch
        XCTAssertTrue(headline.waitForExistence(timeout: 15))
        XCTAssertEqual(headline.value as? String, "Moderate, Bright moon")

        app.buttons["detailsToggle"].tap()
        let moon = app.element("moonDetail")
        XCTAssertTrue(moon.waitForExistence(timeout: 5))
        XCTAssertTrue(moon.label.contains("full moon"), moon.label)
        XCTAssertTrue(moon.label.contains(", up"), moon.label)
        // The bright-moon line is part of the label too, so VoiceOver reads all that is shown.
        XCTAssertTrue(moon.label.hasSuffix("Bright enough to hide faint aurora"), moon.label)
        XCTAssertTrue(moon.label.contains("Limits"), moon.label)
    }

    // MARK: Soon (US2)

    /// 21:00 in Finland on a new-moon night.
    private static let darkNight = "2026-11-09T19:00:00Z"

    @MainActor
    func testStormShowsTheSoonLineAndLeavesTheHeadline() throws {
        let app = launch("storm", time: Self.darkNight)

        let soon = app.element("soonLine")
        XCTAssertTrue(soon.waitForExistence(timeout: 15))
        XCTAssertTrue(soon.label.hasPrefix("Forecast: Activity likely to rise within about"), soon.label)
        // The stubs' activity is Possible at Oulujärvi: the headline is the measurement, unchanged.
        XCTAssertEqual(app.element("chanceHeadline").value as? String, "Moderate, Some activity")
    }

    @MainActor
    func testQuietHasNoSoonLine() throws {
        let app = launch("quiet", time: Self.darkNight)

        XCTAssertTrue(app.element("chanceHeadline").waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("outlookTonight").waitForExistence(timeout: 10))
        XCTAssertFalse(app.element("soonLine").exists)
        app.buttons["detailsToggle"].tap()
        let solarWind = app.element("solarWindDetail")
        XCTAssertTrue(solarWind.waitForExistence(timeout: 5))
        XCTAssertTrue(solarWind.label.contains("No sign of rising activity"), solarWind.label)
    }

    @MainActor
    func testNoaaDownHidesTheSoonLineAndKeepsTheHeadline() throws {
        let app = launch("noaa-down", time: Self.darkNight)

        let headline = app.element("chanceHeadline")
        XCTAssertTrue(headline.waitForExistence(timeout: 15))
        XCTAssertEqual(headline.value as? String, "Moderate, Some activity")
        XCTAssertTrue(app.element("outlookUnavailable").waitForExistence(timeout: 10))
        XCTAssertFalse(app.element("soonLine").exists)
        app.buttons["detailsToggle"].tap()
        let solarWind = app.element("solarWindDetail")
        XCTAssertTrue(solarWind.waitForExistence(timeout: 5))
        XCTAssertTrue(solarWind.label.contains("Solar wind data unavailable"), solarWind.label)
    }

    // MARK: Outlook (US3)

    @MainActor
    func testStormWatchRaisesTonight() throws {
        let app = launch("storm", time: Self.darkNight)

        let tonight = app.element("outlookTonight")
        XCTAssertTrue(tonight.waitForExistence(timeout: 15))
        XCTAssertEqual(tonight.label, "Forecast for the rest of tonight: High, Geomagnetic storm watch")
    }

    @MainActor
    func testSummerIsTooLightForBothNights() throws {
        let app = launch("summer", time: "2026-06-21T12:00:00Z")

        // One row for both nights, with when dark nights return (late July in Oulu).
        let row = app.element("outlookTooLight")
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        XCTAssertTrue(row.label.hasPrefix(
            "Forecast for tonight and tomorrow night: None, Too light. Dark nights return around"), row.label)
        XCTAssertTrue(row.label.contains("July"), row.label)
        XCTAssertFalse(app.element("outlookTonight").exists)
    }

    @MainActor
    func testNoaaDownShowsOutlookUnavailable() throws {
        let app = launch("noaa-down", time: Self.darkNight)

        XCTAssertTrue(app.element("outlookUnavailable").waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("chanceHeadline").exists)
        XCTAssertFalse(app.element("outlookTonight").exists)
        // Nothing more to show, so tapping the card opens no details.
        app.element("outlookSection").tap()
        XCTAssertFalse(app.staticTexts["This is a forecast, not a measurement"].waitForExistence(timeout: 2))
    }

    @MainActor
    func testOutlookDetailsOpen() throws {
        let app = launch("storm", time: Self.darkNight)

        let tonight = app.element("outlookTonight")
        XCTAssertTrue(tonight.waitForExistence(timeout: 15))
        tonight.tap()
        XCTAssertTrue(app.staticTexts["This is a forecast, not a measurement"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["G2 (moderate)"].exists)
        // The watch is marked as helping, so it does not read as a warning about the weather.
        XCTAssertTrue(app.staticTexts["Geomagnetic storm watch"].exists)
        XCTAssertTrue(app.staticTexts["Helps"].exists)
    }

    /// Tapping tomorrow night opens the details at tomorrow night, not at the top.
    @MainActor
    func testTomorrowOpensItsOwnDetails() throws {
        let app = launch("storm", time: Self.darkNight)

        let tomorrow = app.element("outlookTomorrow")
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 15))
        tomorrow.tap()
        let title = app.element("outlookDetailsTomorrow")
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        // The sheet scrolls to it once it has appeared: just under the navigation bar, or to the end
        // of the content on a large iPad, where the rest is too short to scroll further.
        let end = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Source: Finnish'")).firstMatch
        let bar = app.navigationBars["Outlook details"].firstMatch
        let scrolledIntoPlace = NSPredicate { element, _ in
            guard let title = element as? XCUIElement else { return false }
            return title.frame.minY - bar.frame.maxY <= 100 || end.isHittable
        }
        let expectation = XCTNSPredicateExpectation(predicate: scrolledIntoPlace, object: title)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 5), .completed, "\(title.frame) \(bar.frame)")
    }

    /// An iPad mini changes layout every time it turns; what the user opened stays open.
    @MainActor
    func testTurningAnIPadMiniKeepsTheSheetAndDetailsOpen() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPhone stays in portrait")
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launch("storm", time: Self.darkNight)
        let tonight = app.element("outlookTonight")
        XCTAssertTrue(tonight.waitForExistence(timeout: 15))
        try XCTSkipUnless(app.element("pageDots").exists, "Larger iPads are side by side in portrait too")
        app.buttons["detailsToggle"].tap()
        tonight.tap()
        let note = app.staticTexts["This is a forecast, not a measurement"]
        XCTAssertTrue(note.waitForExistence(timeout: 5))

        XCUIDevice.shared.orientation = .landscapeLeft

        // Long enough for the turn to finish and a closing sheet to be gone.
        XCTAssertFalse(note.waitForNonExistence(timeout: 3))
        app.navigationBars["Outlook details"].buttons.firstMatch.tap()
        XCTAssertTrue(note.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.element("pageDots").exists)
        XCTAssertEqual(app.buttons["detailsToggle"].value as? String, "Expanded")
    }

    /// A stubbed run, then a relaunch with every request failing: the outlook comes from cache.
    /// 23:00 local, the night under way: strong measured activity, but NOAA forecasts Kp 2.
    @MainActor
    func testMeasurementAboveTheForecastIsNotedForTheRestOfTonight() throws {
        let app = launch("moon", time: "2026-11-24T21:00:00Z")

        let tonight = app.element("outlookTonight")
        XCTAssertTrue(tonight.waitForExistence(timeout: 15))
        XCTAssertEqual(
            tonight.label,
            "Forecast for the rest of tonight: None, Low activity. Activity now is higher than forecast")
        XCTAssertEqual(app.element("outlookTomorrow").label, "Forecast for tomorrow night: None, Low activity")
    }

    @MainActor
    func testOfflineRelaunchShowsTheCachedOutlook() throws {
        let first = launch("storm", time: Self.darkNight)
        XCTAssertTrue(first.element("outlookTonight").waitForExistence(timeout: 15))
        first.terminate()

        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestOffline", "-uiTestTime", Self.darkNight, "-uiTestLocation", Self.oulu,
            "-AppleLanguages", "(en)", "-AppleLocale", "en_FI",
        ]
        app.launch()
        let tonight = app.element("outlookTonight")
        XCTAssertTrue(tonight.waitForExistence(timeout: 15))
        XCTAssertEqual(tonight.label, "Forecast for the rest of tonight: High, Geomagnetic storm watch")
    }
}
