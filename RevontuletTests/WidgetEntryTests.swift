import Foundation
import Testing
@testable import Revontulet

@Suite("Widget entry")
struct WidgetEntryTests {
    @Test func refreshShowsOnlyWhenAFetchCanHelp() {
        let now = Date(timeIntervalSince1970: 1_790_000_000)
        let snapshot = AuroraEntry.sample(at: now).snapshot!
        #expect(AuroraEntry(date: now, state: .current(snapshot), placeName: "Oulu").showsRefresh)
        #expect(AuroraEntry(date: now, state: .stale(snapshot), placeName: "Oulu").showsRefresh)
        #expect(AuroraEntry(date: now, state: .noData, placeName: "Oulu").showsRefresh)
        #expect(!AuroraEntry(date: now, state: .noPlace, placeName: "").showsRefresh)
        #expect(!AuroraEntry.sample(at: now).showsRefresh)
    }
}
