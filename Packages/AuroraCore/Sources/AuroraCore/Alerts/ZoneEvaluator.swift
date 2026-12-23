import Foundation

/// Computes every zone's chance with exactly the app's rules (contracts/alert-rules.md §1).
///
/// Fetches what is due, as `AuroraService` does: magnetometer data about every 5 minutes and
/// cloud cover about every 10 minutes (see `fetchSlack`), all of Finland in one request each, for all users
/// together. Adds no calculation of its own, so an alert and the app's result always agree.
public actor ZoneEvaluator {
    /// The service loop runs every 5 minutes; a cycle a little early (clock adjustments) still
    /// fetches, instead of reusing data from the previous cycle.
    static let fetchSlack: TimeInterval = 30

    /// How long the last cloud data stands in for failed fetches. Unknown clouds can alert under an
    /// overcast sky, so one failed request must not cause them.
    static let cloudsKeptFor: TimeInterval = 30 * 60

    private let client: FMIClient
    private let stations: [Station]
    private var magnetometer: (fetchedAt: Date, samples: [MagnetometerSample])?
    private var clouds: (fetchedAt: Date, observations: [CloudObservation])?

    public init(http: any HTTPClient) throws {
        self.init(http: http, stations: try ReferenceData.loadStations())
    }

    init(http: any HTTPClient, stations: [Station]) {
        client = FMIClient(http: http, stations: stations)
        self.stations = stations
    }

    /// One condition per zone whose activity can be computed. Throws
    /// `AuroraServiceError.offline` when magnetometer data cannot be fetched. A failed cloud fetch
    /// is retried on the next evaluation; clouds are unknown once the last ones are over 30 minutes old.
    public func evaluate(at date: Date) async throws -> [ZoneCondition] {
        let magnetometerDue = magnetometer.map {
            date.timeIntervalSince($0.fetchedAt) >= AuroraService.magnetometerInterval - Self.fetchSlack
        } ?? true
        let cloudsDue = clouds.map {
            date.timeIntervalSince($0.fetchedAt) >= AuroraService.cloudsInterval - Self.fetchSlack
        } ?? true

        async let cloudsFetch: [CloudObservation]? = cloudsDue ? try? client.cloudObservations(now: date) : nil
        if magnetometerDue {
            do {
                magnetometer = (date, try await client.magnetometerSamples(now: date))
            } catch {
                _ = await cloudsFetch
                throw AuroraServiceError.offline
            }
        }
        if cloudsDue {
            if let fetched = await cloudsFetch {
                clouds = (date, fetched)
            } else if let last = clouds, date.timeIntervalSince(last.fetchedAt) > Self.cloudsKeptFor {
                clouds = nil
            }
        }

        let readings = AuroraService.readings(stations: stations, samples: magnetometer?.samples ?? [], now: date)
        return stations.compactMap { station in
            let place = Place(coordinate: station.coordinate, municipalityCode: "", source: .manual)
            guard let selection = StationSelector.select(for: place, readings: readings, previous: nil),
                  let activity = selection.reading.activity
            else { return nil }
            let darkness = SolarPosition.darkness(latitude: station.latitude, longitude: station.longitude, at: date)
            let cloudCover = CloudSelector.select(for: station.coordinate, observations: clouds?.observations ?? [])
            let moon = MoonPosition.state(latitude: station.latitude, longitude: station.longitude, at: date)
            let chance = ChanceCalculator.chance(
                activity: activity, darkness: darkness, moonBright: moon.isBright, clouds: cloudCover.condition)
            return ZoneCondition(
                zoneID: station.id,
                chance: chance,
                reason: ChanceCalculator.reason(for: chance, activity: activity, clouds: cloudCover.condition),
                activityStationID: selection.reading.station.id,
                dataTime: selection.reading.measuredAt)
        }
    }
}
