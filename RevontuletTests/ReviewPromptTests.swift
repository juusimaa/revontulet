import Foundation
import Testing
@testable import Revontulet

@Suite struct ReviewPromptTests {
    private let defaults = UserDefaults(suiteName: "test-\(UUID().uuidString)")!
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    private func prompt(version: String = "5.2") -> ReviewPrompt {
        ReviewPrompt(defaults: defaults, version: version)
    }

    private func use(days: Range<Int>) {
        for day in days {
            prompt().recordUse(on: calendar.date(byAdding: .day, value: day, to: start)!, calendar: calendar)
        }
    }

    @Test func sameDayCountsOnce() {
        for _ in 0..<10 { use(days: 0..<1) }
        #expect(!prompt().isDue)
    }

    @Test func dueOnTheFifthDay() {
        use(days: 0..<4)
        #expect(!prompt().isDue)
        use(days: 4..<5)
        #expect(prompt().isDue)
    }

    @Test func neverAsksTwiceForTheSameVersion() {
        use(days: 0..<5)
        prompt().markAsked()
        use(days: 5..<20)
        #expect(!prompt().isDue)
    }

    @Test func newVersionNeedsFiveMoreDays() {
        use(days: 0..<5)
        prompt().markAsked()
        use(days: 5..<9)
        #expect(!prompt(version: "5.3").isDue)
        use(days: 9..<10)
        #expect(prompt(version: "5.3").isDue)
    }
}
