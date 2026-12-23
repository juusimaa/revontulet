import AuroraCore
import Foundation
import Observation
import WidgetKit

/// Drives the main screen (contracts/main-screen-states.md). Core work runs off the main actor:
/// `AuroraService` and `OutlookService` are actors and place resolution runs in a detached task.
///
/// The outlook ("soon" line and the nights ahead, spec 003) refreshes next to the headline on the
/// same triggers, but neither waits for the other.
///
/// The cached result is shown before any location or network work; while the app is active the
/// result is refreshed every 5 minutes, and the service fetches only the data that is due.
/// A municipality chosen by the user replaces the device's position until the user switches back.
@Observable
@MainActor
final class MainScreenModel {
    enum State: Equatable {
        /// No result yet; data is being fetched.
        case loading
        /// Waiting for the first location fix.
        case determiningLocation
        case result(AuroraResult, placeName: String)
        /// No result could be computed (no data, or the fetch failed with nothing to show).
        case noData
        case locationDenied
        case outsideCoverage
    }

    /// How current a shown result is.
    enum Freshness: Equatable {
        case current
        /// The measurement is more than 30 minutes old (FR-006).
        case outdated
        /// The last refresh could not fetch data; the result shown is the last known one.
        case offline
    }

    static let foregroundRefreshInterval: Duration = .seconds(5 * 60)
    /// Manual refreshes closer together than this do not force new fetches.
    static let manualRefreshDebounce: TimeInterval = 30

    private(set) var state: State = .determiningLocation
    private(set) var isRefreshing = false
    /// true when the last refresh failed to fetch data from FMI.
    private(set) var isOffline = false
    private(set) var selection: PlaceSelection
    /// Counts refreshes asked for by the user that ended with a fresh result.
    private(set) var userRefreshesCompleted = 0
    /// The bundled municipalities, once loaded; the place picker searches them.
    private(set) var placeResolver: PlaceResolver?
    /// The last outlook snapshot for the current place, cached or fresh.
    private(set) var outlookSnapshot: OutlookSnapshot?
    /// The latest reading of every station, for the map page (issue #2); nil until first fetched.
    private(set) var stationReadings: [StationReading]?
    /// How the last station refresh went, for the map page.
    enum StationMapStatus: Equatable {
        /// Nothing has finished yet.
        case loading
        /// The last refresh gave readings.
        case current
        /// The last refresh could not fetch data from FMI.
        case offline
        /// The last refresh fetched data, but no station had a valid reading.
        case noData
    }

    /// How the last station refresh went; the map page shows the readings with this.
    private(set) var stationMapStatus: StationMapStatus = .loading
    /// true when the last station refresh could not fetch data from FMI.
    var isStationMapOffline: Bool { stationMapStatus == .offline }

    private let service: AuroraService
    private let outlookService: OutlookService?
    /// The place the last refresh resolved, so the outlook can be shown even without a headline.
    private var currentPlace: Place?
    private let zones = (try? AlertZones.all()) ?? []
    private let location: any LocationProviding
    private let placeStore: PlaceSelectionStore
    private let resolver: Task<PlaceResolver?, Never>
    /// The current time; UI tests can shift it.
    let now: @Sendable () -> Date
    /// Told about every place a result is computed for, so the alert zone follows it (FR-004).
    private let onPlaceResolved: @MainActor (Place) -> Void
    /// Tells the widgets to reload; injected so tests can count the calls.
    private let widgetReload: @MainActor () -> Void
    private var widgetReloadCount = 0
    private var lastForcedRefresh: Date?
    private var refreshTask: Task<Void, Never>?
    /// Numbers refreshes, so a refresh replaced by a place change leaves the new one's state alone.
    private var refreshCount = 0
    /// Whether the running refresh forces new fetches.
    private var isRefreshForced = false
    /// Whether the running refresh has asked the service for a headline, which fetches FMI data.
    private var didRefreshHeadline = false

    init(
        service: AuroraService,
        outlookService: OutlookService? = nil,
        location: any LocationProviding,
        placeStore: PlaceSelectionStore = PlaceSelectionStore(),
        loadResolver: @escaping @Sendable () throws -> PlaceResolver = { try PlaceResolver() },
        now: @escaping @Sendable () -> Date = { Date() },
        onPlaceResolved: @escaping @MainActor (Place) -> Void = { _ in },
        widgetReload: @escaping @MainActor () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.widgetReload = widgetReload
        self.service = service
        self.outlookService = outlookService
        self.onPlaceResolved = onPlaceResolved
        self.location = location
        self.placeStore = placeStore
        selection = placeStore.selection
        // Loading the municipality boundaries takes a moment; start it right away, off the main actor.
        let resolver = Task.detached(priority: .userInitiated) { try? loadResolver() }
        self.resolver = resolver
        self.now = now
        Task { [weak self] in self?.placeResolver = await resolver.value }
    }

    var hasResult: Bool {
        if case .result = state { true } else { false }
    }

    /// The outlook to show: for the current place only, without what no longer holds, and never when
    /// location is denied or the place is outside coverage (contracts/main-screen-additions.md, States).
    var outlook: OutlookSnapshot? {
        switch state {
        case .locationDenied, .outsideCoverage, .determiningLocation: return nil
        case .loading, .noData, .result: break
        }
        guard let outlookSnapshot, matchesCurrentPlace(outlookSnapshot.place) else { return nil }
        return outlookSnapshot.current(at: now())
    }

    /// A new location fix moves the place a little; the outlook stays while the municipality does.
    private func matchesCurrentPlace(_ place: Place) -> Bool {
        matchesSelection(place) && (currentPlace.map { $0.municipalityCode == place.municipalityCode } ?? true)
    }

    func freshness(of result: AuroraResult, at date: Date) -> Freshness {
        if isOffline { .offline } else if result.isOutdated(now: date) { .outdated } else { .current }
    }

    /// Runs while the scene is active: shows the cached result, refreshes, then refreshes every
    /// 5 minutes until the task is cancelled (the app leaves the foreground).
    func runWhileActive() async {
        await showCachedResult()
        await refresh()
        while !Task.isCancelled {
            do {
                try await Task.sleep(for: Self.foregroundRefreshInterval)
            } catch {
                return
            }
            await refresh()
        }
    }

    /// Shows the last stored result and outlook, if nothing is shown yet. No location or network
    /// work (FR-008).
    func showCachedResult() async {
        async let cachedOutlook = outlookService?.cachedSnapshot()
        await showCachedHeadline()
        showCachedOutlook(await cachedOutlook)
    }

    private func showCachedHeadline() async {
        guard !hasResult, let cached = await service.cachedResult(), matchesSelection(cached.place) else { return }
        let name = await resolver.value?.municipality(code: cached.place.municipalityCode)?
            .displayName(preferSwedish: Self.prefersSwedish)
        guard !hasResult, matchesSelection(cached.place), let name else { return }
        state = .result(cached, placeName: name)
    }

    private func showCachedOutlook(_ cached: OutlookSnapshot?) {
        guard outlookSnapshot == nil, let cached, matchesSelection(cached.place) else { return }
        outlookSnapshot = cached
    }

    /// Switches to another place, remembers it across launches and computes its result. Data
    /// fetched in the last few minutes is reused, so a switch usually needs no network.
    func choose(_ newSelection: PlaceSelection) async {
        guard newSelection != selection else { return }
        selection = newSelection
        placeStore.selection = newSelection
        // The result shown is for the previous place.
        if case .result(let result, _) = state, !matchesSelection(result.place) {
            state = newSelection == .currentLocation ? .determiningLocation : .loading
        }
        // A refresh for the previous place, e.g. one waiting for a location fix, is abandoned.
        refreshTask?.cancel()
        refreshTask = nil
        let reloadsBefore = widgetReloadCount
        await refresh()
        // A new result has told the widgets already; otherwise the place change still has to.
        if widgetReloadCount == reloadsBefore { reloadWidgets() }
    }

    private func reloadWidgets() {
        widgetReloadCount += 1
        widgetReload()
    }

    /// Widgets redraw only when the result differs in level, reason, municipality or measured time
    /// (research R11).
    static func isSameForWidgets(_ a: AuroraResult, _ b: AuroraResult) -> Bool {
        a.chance.level == b.chance.level && a.chance.limitingFactor == b.chance.limitingFactor
            && a.place.municipalityCode == b.place.municipalityCode
            && a.reading.measuredAt == b.reading.measuredAt
    }

    private func matchesSelection(_ place: Place) -> Bool {
        switch selection {
        case .currentLocation: place.source == .currentLocation
        case .municipality(let code): place.source == .manual && place.municipalityCode == code
        }
    }

    /// Refresh asked for by the user: forces new fetches, at most once per 30 seconds. A refresh
    /// within that time still re-locates and fetches whatever is due, so the user sees an outcome.
    func userRefresh() async {
        let date = now()
        let force = lastForcedRefresh.map { date.timeIntervalSince($0) >= Self.manualRefreshDebounce } ?? true
        if force { lastForcedRefresh = date }
        await refresh(force: force)
        if hasResult, !isOffline { userRefreshesCompleted += 1 }
    }

    /// Opening an aurora alert forces new fetches: data fetched a few minutes ago can predate the
    /// alert, and the screen must not show a lower chance than the alert did (issue #10).
    func alertOpened() async {
        await refresh(force: true)
    }

    /// Locates the user (or takes the chosen municipality) and computes a fresh result. A valid
    /// result is never replaced by an empty state when a later step fails.
    /// A refresh asked for while one is running waits for that one instead of starting another.
    /// A forced refresh asked for while an unforced one runs starts after it, since the running
    /// one may reuse data fetched minutes ago.
    func refresh(force: Bool = false) async {
        if let running = refreshTask {
            let isCovered = !force || isRefreshForced
            await running.value
            if isCovered { return }
            return await refresh(force: true)
        }
        refreshCount += 1
        let id = refreshCount
        isRefreshForced = force
        isRefreshing = true
        // The task clears its own state, so whoever waits on it sees it gone once it ends.
        let task = Task {
            didRefreshHeadline = false
            await refreshOnce(force: force)
            // After the headline, so both share one magnetometer fetch. A refresh that never got to
            // the headline (no location, say) still updates the map, forcing a fetch if asked to.
            if !Task.isCancelled { await refreshStations(force: force && !didRefreshHeadline) }
            // A place change may have replaced this refresh with a new one.
            if refreshCount == id {
                refreshTask = nil
                isRefreshing = false
            }
        }
        refreshTask = task
        await task.value
    }

    private func refreshOnce(force: Bool) async {
        let selection = self.selection
        // The user may pick another place while this refresh waits; its outcome is then dropped.
        var isStale: Bool { Task.isCancelled || selection != self.selection }

        guard let resolver = await resolver.value else {
            if !hasResult { state = .noData }
            return
        }
        let place: Place
        let municipality: Municipality
        if case .municipality(let code) = selection, let chosen = resolver.municipality(code: code) {
            municipality = chosen
            place = Place(manual: chosen)
        } else {
            if !hasResult { state = .determiningLocation }
            let position: (latitude: Double, longitude: Double)
            let outcome = await location.currentLocation()
            guard !isStale else { return }
            switch outcome {
            case .location(let latitude, let longitude):
                position = (latitude, longitude)
            case .denied:
                state = .locationDenied
                return
            case .unavailable:
                if !hasResult { state = .noData }
                return
            }
            let resolution = await Task.detached {
                resolver.resolve(latitude: position.latitude, longitude: position.longitude)
            }.value
            guard !isStale else { return }
            guard case .inside(let found) = resolution else {
                state = .outsideCoverage
                return
            }
            municipality = found
            place = Place(
                coordinate: Coordinate(latitude: position.latitude, longitude: position.longitude),
                municipalityCode: found.code, source: .currentLocation)
        }

        currentPlace = place
        refreshOutlook(for: place, force: force)

        if !hasResult { state = .loading }
        didRefreshHeadline = true
        do {
            let result = try await service.refresh(for: place, at: now(), force: force)
            guard !isStale else { return }
            isOffline = false
            var previous: AuroraResult?
            if case .result(let shown, _) = state { previous = shown }
            state = .result(result, placeName: municipality.displayName(preferSwedish: Self.prefersSwedish))
            if previous.map({ !Self.isSameForWidgets($0, result) }) ?? true { reloadWidgets() }
            onPlaceResolved(place)
        } catch AuroraServiceError.offline {
            guard !isStale else { return }
            isOffline = true
            if !hasResult { state = .noData }
        } catch {
            guard !isStale else { return }
            isOffline = false
            if !hasResult { state = .noData }
        }
    }

    /// Updates the map's readings; fetches only when the headline did not just do so.
    private func refreshStations(force: Bool) async {
        do {
            stationReadings = try await service.stationReadings(at: now(), force: force)
            stationMapStatus = .current
        } catch AuroraServiceError.offline {
            stationMapStatus = .offline
        } catch {
            // No station has a valid R: the last readings stay, and the map says how old they are.
            stationMapStatus = .noData
        }
    }

    /// Refreshes the outlook in its own task, so the headline never waits for NOAA (FR-020).
    private func refreshOutlook(for place: Place, force: Bool) {
        guard let outlookService, !zones.isEmpty else { return }
        let zoneID = AlertZones.zone(for: place.coordinate, previous: outlookSnapshot?.zoneID, in: zones).id
        let date = now()
        Task {
            let snapshot = await outlookService.refresh(for: place, zoneID: zoneID, at: date, force: force)
            // The user may have moved on to another place meanwhile.
            guard matchesCurrentPlace(snapshot.place) else { return }
            outlookSnapshot = snapshot
        }
    }

    /// Swedish municipality names are shown when the app runs in Swedish.
    static var prefersSwedish: Bool {
        Bundle.main.preferredLocalizations.first == "sv"
    }
}
