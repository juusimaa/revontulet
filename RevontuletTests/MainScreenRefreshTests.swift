import AuroraCore
import Foundation
import Synchronization
import Testing
@testable import Revontulet

/// Opening an alert must show newly fetched data, even while a normal refresh is running (issue #10).
@Suite("Main screen refresh")
@MainActor
struct MainScreenRefreshTests {
    /// Serves the UI-test stubs and counts magnetometer requests. While `isHolding`, the first
    /// magnetometer request waits until `release()`, so a refresh can be kept in flight.
    final class GatedHTTPClient: HTTPClient {
        private let stubs = UITestHTTPClient()
        private let state = Mutex<(count: Int, isHolding: Bool, waiter: CheckedContinuation<Void, Never>?)>(
            (0, false, nil))
        let entered: AsyncStream<Void>
        private let enteredContinuation: AsyncStream<Void>.Continuation

        init() {
            (entered, enteredContinuation) = AsyncStream.makeStream()
        }

        var magnetometerRequests: Int { state.withLock { $0.count } }

        func hold() { state.withLock { $0.isHolding = true } }

        func release() {
            let waiter = state.withLock { state in
                state.isHolding = false
                defer { state.waiter = nil }
                return state.waiter
            }
            waiter?.resume()
        }

        func get(_ url: URL) async throws -> (Data, Int) {
            if url.absoluteString.contains("magnetometer") {
                let isHeld = state.withLock { state in
                    state.count += 1
                    return state.isHolding
                }
                if isHeld {
                    await withCheckedContinuation { continuation in
                        state.withLock { $0.waiter = continuation }
                        enteredContinuation.yield()
                    }
                }
            }
            return try await stubs.get(url)
        }
    }

    final class NoLocation: LocationProviding {
        func currentLocation() async -> LocationOutcome { .unavailable }
    }

    private func model(_ http: GatedHTTPClient) throws -> MainScreenModel {
        let suite = "MainScreenRefreshTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let store = PlaceSelectionStore(defaults: defaults)
        // Rovaniemi, chosen by hand, so no location fix is needed.
        store.selection = .municipality(code: "698")
        return MainScreenModel(
            service: try AuroraService(http: http, cache: InMemoryResultCache()),
            location: NoLocation(), placeStore: store)
    }

    @Test func normalRefreshReusesRecentData() async throws {
        let http = GatedHTTPClient()
        let model = try model(http)

        await model.refresh()
        await model.refresh()

        #expect(model.hasResult)
        #expect(http.magnetometerRequests == 1)
    }

    @Test func openingAnAlertFetchesNewData() async throws {
        let http = GatedHTTPClient()
        let model = try model(http)

        await model.refresh()
        await model.alertOpened()

        #expect(http.magnetometerRequests == 2)
    }

    /// The app comes to the foreground and starts a normal refresh just as the alert is opened.
    @Test func alertOpenedDuringANormalRefreshFetchesAfterIt() async throws {
        let http = GatedHTTPClient()
        let model = try model(http)
        http.hold()

        let normal = Task { await model.refresh() }
        var entered = http.entered.makeAsyncIterator()
        await entered.next()
        let alert = Task { await model.alertOpened() }
        // Let the alert's refresh reach the running one before it ends.
        for _ in 0..<5 { await Task.yield() }
        http.release()
        await normal.value
        await alert.value

        #expect(http.magnetometerRequests == 2)
        #expect(model.hasResult)
        #expect(!model.isRefreshing)
    }

    /// Without a location fix nothing refreshes the stored outlook, so it must not look current.
    @Test func oldOutlookIsNotShownAsCurrent() async throws {
        let computed = Date(timeIntervalSince1970: 1_790_000_000)
        let end = computed.addingTimeInterval(8 * 3_600)
        func night(_ which: NightKind, end: Date?) -> NightOutlook {
            NightOutlook(which: which, night: Night(start: computed, end: end, relevantStart: nil, relevantEnd: nil,
                                                    reachesDark: true), availability: .available)
        }
        let stored = OutlookSnapshot(
            place: Place(coordinate: Coordinate(latitude: 66.5, longitude: 25.7), municipalityCode: "698",
                         source: .currentLocation),
            zoneID: "PEL", computedAt: computed,
            soon: SoonSignal(state: .likely, arrivalMinutes: 15, dataTime: computed, showsOnMainScreen: true),
            outlook: Outlook(tonight: night(.tonight, end: end), tomorrow: night(.tomorrow, end: nil), computedAt: computed))

        func shown(at now: Date) async throws -> OutlookSnapshot? {
            let suite = "MainScreenRefreshTests.\(UUID().uuidString)"
            let model = MainScreenModel(
                service: try AuroraService(http: UITestHTTPClient(), cache: InMemoryResultCache()),
                outlookService: OutlookService(http: UITestHTTPClient(), cache: InMemoryOutlookCache(stored)),
                location: NoLocation(), placeStore: PlaceSelectionStore(defaults: try #require(UserDefaults(suiteName: suite))),
                now: { now })
            await model.showCachedResult()
            await model.refresh()
            return model.outlook
        }

        #expect(try await shown(at: computed.addingTimeInterval(60)) == stored)
        let later = try #require(await shown(at: computed.addingTimeInterval(4 * 3_600)))
        #expect(later.soon.state == .unknown)
        #expect(later.outlook == stored.outlook)
        #expect(try await shown(at: end)?.outlook == nil)
    }

    // MARK: - Map page (issue #2)

    @Test func refreshFillsTheMapWithoutAnotherFetch() async throws {
        let http = GatedHTTPClient()
        let model = try model(http)

        await model.refresh()

        let readings = try #require(model.stationReadings)
        #expect(readings.count == (try ReferenceData.loadStations()).count)
        #expect(http.magnetometerRequests == 1)
        #expect(!model.isStationMapOffline)
    }

    /// The map needs no place, so it fills even when the headline cannot be computed.
    @Test func mapFillsWithoutAPlace() async throws {
        let http = GatedHTTPClient()
        let defaults = try #require(UserDefaults(suiteName: "MainScreenRefreshTests.noPlace"))
        defaults.removePersistentDomain(forName: "MainScreenRefreshTests.noPlace")
        let model = MainScreenModel(
            service: try AuroraService(http: http, cache: InMemoryResultCache()),
            location: NoLocation(), placeStore: PlaceSelectionStore(defaults: defaults))

        await model.refresh()

        #expect(!model.hasResult)
        #expect(model.stationReadings != nil)
        #expect(http.magnetometerRequests == 1)
    }
}
