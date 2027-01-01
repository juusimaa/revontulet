import Foundation
import Testing
@testable import Revontulet

@Suite struct MainScreenLayoutTests {
    /// iPhone 17 Pro, iPad mini in portrait, and just under the limit.
    @Test(arguments: [0, 402, 744, 799.5] as [CGFloat])
    func narrowWindowsKeepThePages(width: CGFloat) {
        #expect(MainScreenLayout(width: width, isAccessibilitySize: false) == .pages)
    }

    /// The limit, 11-inch iPad in portrait, and 13-inch iPad in landscape.
    @Test(arguments: [800, 834, 1376] as [CGFloat])
    func wideWindowsShowBoth(width: CGFloat) {
        #expect(MainScreenLayout(width: width, isAccessibilitySize: false) == .sideBySide)
    }

    @Test func accessibilityTextSizesKeepThePages() {
        #expect(MainScreenLayout(width: 1376, isAccessibilitySize: true) == .pages)
    }
}

@Suite struct TickLabelsTests {
    @Test func labelsAreCentredUnderTheirTicks() {
        #expect(TickLabels.offsets(widths: [100, 100], ticks: [0.25, 0.75], in: 400) == [50, 250])
    }

    /// A very high R moves both ticks to the left end; the labels stay apart.
    @Test func closeTicksPushTheLabelsApart() {
        #expect(TickLabels.offsets(widths: [100, 100], ticks: [0.05, 0.1], in: 400) == [0, 112])
    }

    @Test func labelsStayInsideANarrowCard() {
        #expect(TickLabels.offsets(widths: [140, 160], ticks: [0.4, 0.7], in: 320) == [8, 160])
    }
}
