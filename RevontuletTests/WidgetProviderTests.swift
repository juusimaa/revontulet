import AuroraCore
import Foundation
import Testing
import WidgetKit
@testable import Revontulet

/// The provider builds entries from injected stores. The "no network request" part of T036 arrives with
/// the data loader in phase 6: the provider has no HTTP client yet.
@Suite("Widget provider")
struct WidgetProviderTests {
    private static let now = Date(timeIntervalSince1970: 1_790_000_000)
    private static let station = Station(
        id: "KEV", name: "Kevo", latitude: 69.761, longitude: 27.01, yellowThreshold: 55, redThreshold: 165)

    private static func result(
        code: String, r: Double? = 120, ageMin: Double, source: PlaceSource = .manual
    ) -> AuroraResult {
        let measured = now.addingTimeInterval(-ageMin * 60)
        return AuroraResult(
            place: Place(coordinate: Coordinate(latitude: 65.0, longitude: 25.5), municipalityCode: code, source: source),
            chance: Chance(level: .moderate, limitingFactor: nil, cloudsIncluded: true),
            reading: StationReading(station: station, r: r, measuredAt: measured, activity: .probable),
            distanceToStationKm: 16.4, usedMoreDistantStation: false, darkness: .dark,
            clouds: CloudCover(condition: .clear),
            moon: MoonState(altitude: -10, illuminatedFraction: 0.2, phase: .waxingCrescent, isBright: false),
            computedAt: measured)
    }

    private static func isStale(_ entry: AuroraEntry) -> Bool {
        if case .stale = entry.state { true } else { false }
    }

    private final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var value = 0
        var count: Int { lock.withLock { value } }
        func hit() { lock.withLock { value += 1 } }
    }

    private static func build(
        _ selection: PlaceSelection, _ cached: AuroraResult?, family: WidgetFamily = .systemSmall,
        fetched: AuroraResult? = nil, fetchDelay: Duration = .zero, budget: TimeInterval = 8,
        results: Counter = Counter(), outlooks: Counter = Counter(), cancels: Counter = Counter()
    ) async -> (entries: [AuroraEntry], nextReload: Date) {
        await AuroraProvider(
            loadResult: { cached }, loadOutlook: { nil },
            fetchResult: { _, _ in
                results.hit()
                try? await Task.sleep(for: fetchDelay)
                return fetched
            },
            fetchOutlook: { _, _ in outlooks.hit(); return nil },
            cancelFetch: { cancels.hit() },
            fetchBudget: budget,
            readSelection: { selection },
            now: { now }, prefersSwedish: false
        ).build(family: family)
    }

    @Test("no place never fetches")
    func noPlaceNoFetch() async {
        let results = Counter()
        _ = await Self.build(.currentLocation, nil, results: results)
        #expect(results.count == 0)
    }

    @Test("a fetched fresh result replaces the stale cache")
    func fetchedWins() async throws {
        let fresh = Self.result(code: "564", ageMin: 2)
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "564", ageMin: 31), fetched: fresh)
        guard case .current(let s) = built.entries[0].state else { throw Failure() }
        #expect(!s.isStale)
    }

    @Test("a failed fetch falls back to the stale cache")
    func fetchFailsUsesCache() async throws {
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "564", ageMin: 31))
        guard case .stale = built.entries[0].state else { throw Failure() }
    }

    @Test("the outlook is fetched only for the medium widget")
    func outlookOnlyMedium() async {
        for (family, expected) in [(WidgetFamily.systemSmall, 0), (.accessoryInline, 0), (.systemMedium, 1)] {
            let outlooks = Counter()
            _ = await Self.build(.municipality(code: "564"), Self.result(code: "564", ageMin: 5),
                                 family: family, outlooks: outlooks)
            #expect(outlooks.count == expected)
        }
    }

    @Test("a slow fetch is cancelled at the budget and the cache is used")
    func budget() async throws {
        let cancels = Counter()
        let start = Date()
        let built = await Self.build(
            .municipality(code: "564"), Self.result(code: "564", ageMin: 31),
            fetched: Self.result(code: "564", ageMin: 2), fetchDelay: .seconds(5), budget: 0.1, cancels: cancels)
        #expect(Date().timeIntervalSince(start) < 2)
        #expect(cancels.count == 1)
        guard case .stale = built.entries[0].state else { throw Failure() }
    }

    /// A server that accepts the request and then says nothing, until URLSession is cancelled.
    private struct StalledHTTPClient: HTTPClient {
        func get(_ url: URL) async throws -> (Data, Int) {
            try await Task.sleep(for: .seconds(20))
            throw URLError(.timedOut)
        }
    }

    /// With the real loader, whose shared fetch does not see the provider's cancellation by itself.
    @Test("a stalled server never holds the widget past the budget", arguments: [
        (WidgetFamily.systemSmall, 31.0), (.systemMedium, 31.0), (.systemMedium, 2.0),
    ])
    func stalledServer(family: WidgetFamily, ageMin: Double) async throws {
        let cached = Self.result(code: "564", ageMin: ageMin)
        let loader = WidgetDataLoader(
            http: StalledHTTPClient(), resultCache: InMemoryResultCache(cached), outlookCache: InMemoryOutlookCache())
        let start = ContinuousClock.now

        let built = await AuroraProvider(
            loadResult: { cached }, loadOutlook: { nil },
            fetchResult: { await loader.result(for: $0, at: $1) },
            fetchOutlook: { await loader.outlook(for: $0, at: $1) },
            cancelFetch: { await loader.cancel() },
            fetchBudget: 0.2,
            readSelection: { .municipality(code: "564") },
            now: { Self.now }, prefersSwedish: false
        ).build(family: family)

        #expect(ContinuousClock.now - start < .seconds(5))
        #expect(built.entries[0].snapshot?.measuredAt == cached.reading.measuredAt)
    }

    @Test("current location with no cache is noPlace (also outside Finland, where nothing is stored)")
    func noCacheCurrentLocation() async {
        let built = await Self.build(.currentLocation, nil)
        #expect(built.entries.count == 1)
        #expect(built.entries[0].state == .noPlace)
        #expect(built.nextReload == Self.now.addingTimeInterval(AuroraProvider.noPlaceDelay))
    }

    @Test("unknown municipality code is noPlace")
    func unknownMunicipality() async {
        let built = await Self.build(.municipality(code: "999999"), nil)
        #expect(built.entries.map(\.state) == [.noPlace])
    }

    @Test("result older than 30 min is stale")
    func staleResult() async throws {
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "564", ageMin: 31))
        guard case .stale(let s) = built.entries[0].state else { throw Failure() }
        #expect(s.isStale)
        #expect(built.entries.allSatisfy { $0.snapshot?.isStale == true })
    }

    @Test("result without R is noData with a place name")
    func noR() async {
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "564", r: nil, ageMin: 5))
        #expect(built.entries.count == 1)
        #expect(built.entries[0].state == .noData)
        #expect(!built.entries[0].placeName.isEmpty)
    }

    @Test("another place's cached result is never shown")
    func otherPlace() async {
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "698", ageMin: 5))
        #expect(built.entries.map(\.state) == [.noData])
    }

    @Test("later entries keep the age up to date and turn stale at measuredAt + 30 min")
    func freshThenStale() async throws {
        let cached = Self.result(code: "564", ageMin: 10)
        let built = await Self.build(.municipality(code: "564"), cached)
        let measured = cached.reading.measuredAt
        #expect(built.entries.map(\.date)
            == [Self.now] + WidgetRefreshPolicy.laterEntries(after: Self.now, measuredAt: measured))
        #expect(built.entries.count > 5)
        let staleAt = measured.addingTimeInterval(30 * 60)
        #expect(built.entries.contains { $0.date == staleAt })
        for entry in built.entries {
            #expect(entry.snapshot?.isStale == (entry.date >= staleAt))
            #expect(Self.isStale(entry) == (entry.date >= staleAt))
        }
    }

    @Test("exactly 30 min old is still current; every later entry is stale")
    func exactlyThirty() async throws {
        let built = await Self.build(.municipality(code: "564"), Self.result(code: "564", ageMin: 30))
        guard case .current = built.entries[0].state else { throw Failure() }
        #expect(built.entries.dropFirst().allSatisfy(Self.isStale))
    }

    @Test("current location uses the cached result's place")
    func currentLocationWithCache() async throws {
        let built = await Self.build(.currentLocation, Self.result(code: "698", ageMin: 5, source: .currentLocation))
        guard case .current = built.entries[0].state else { throw Failure() }
        #expect(!built.entries[0].placeName.isEmpty)
    }

    @Test("current location never shows a place chosen by hand earlier")
    func currentLocationIgnoresManualPlace() async {
        let results = Counter()
        let built = await Self.build(.currentLocation, Self.result(code: "698", ageMin: 5), results: results)
        #expect(built.entries.map(\.state) == [.noPlace])
        #expect(results.count == 0)
    }

    private struct Failure: Error {}
}
