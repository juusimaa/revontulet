import AuroraCore
import Foundation
import Testing
@testable import Revontulet

@Suite("Alert settings model")
@MainActor
struct AlertSettingsModelTests {
    /// Runs `whileAsking` while the system prompt is showing, then allows notifications.
    private struct SlowPermission: NotificationPermissionProviding {
        let whileAsking: @Sendable () async -> Void

        func status() async -> NotificationPermissionStatus { .allowed }
        func request() async -> Bool {
            await whileAsking()
            return true
        }
    }

    private struct NoPush: PushRegistering {
        func register() {}
    }

    private static func place(_ latitude: Double, _ longitude: Double) -> Place {
        Place(coordinate: Coordinate(latitude: latitude, longitude: longitude), municipalityCode: "", source: .currentLocation)
    }

    /// The location resolves to another area while the permission prompt is showing.
    @Test func turningOnUsesTheZoneResolvedDuringThePrompt() async throws {
        let sync = AlertSync(api: UITestAlertAPI(), store: InMemoryAlertSyncStore())
        let holder = Holder()
        let model = AlertSettingsModel(
            sync: sync, permission: SlowPermission { await holder.model?.placeResolved(Self.place(69.9, 27.0)) }, push: NoPush())
        holder.model = model
        await model.placeResolved(Self.place(64.5, 27.2))
        let before = try #require(model.syncState.zone)

        await model.turnOn()

        let after = try #require(model.syncState.zone)
        #expect(after != before)
        #expect(model.syncState.desired == .enabled(zone: after, threshold: model.threshold))
    }

    @MainActor private final class Holder { var model: AlertSettingsModel? }
}
