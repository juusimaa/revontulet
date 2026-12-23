import APNS
import AsyncHTTPClient
import AuroraCore
import Crypto
import Foundation
import Hummingbird
import HummingbirdTesting
import Synchronization
import Testing
@testable import AlertServer

/// A server that accepts a request and then goes silent must not hold up the evaluation loop.
@Suite("Timeouts")
struct TimeoutTests {
    private static let stall: Duration = .seconds(5)

    private final class Requests: Sendable {
        private let value = Mutex(0)
        var count: Int { value.withLock { $0 } }
        func hit() { value.withLock { $0 += 1 } }
    }

    /// Runs `body` with the URL of a local server; the test framework binds it to `localhost`.
    private func withServer(
        _ router: Router<BasicRequestContext>, _ body: @escaping @Sendable (_ host: String, _ port: Int) async throws -> Void
    ) async throws {
        try await Application(router: router).test(.ahc(.http)) { try await body("http://localhost", try #require($0.port)) }
    }

    @Test func aBodyThatStopsArrivingFails() async throws {
        let requests = Requests()
        let router = Router()
        router.get("fmi") { _, _ in
            requests.hit()
            return Response(status: .ok, body: ResponseBody { writer in
                try await writer.write(ByteBuffer(string: "<wfs:"))
                try await Task.sleep(for: Self.stall)
                try await writer.finish(nil)
            })
        }
        try await withServer(router) { host, port in
            let client = AsyncHTTPClientFMI.makeClient(readTimeout: .milliseconds(500))
            let start = ContinuousClock.now

            await #expect(throws: HTTPClientError.readTimeout) {
                try await AsyncHTTPClientFMI(client: client).get(URL(string: "\(host):\(port)/fmi")!)
            }

            #expect(ContinuousClock.now - start < .seconds(3))
            #expect(requests.count == 1)
            try await client.shutdown()
        }
    }

    @Test func aPushThatIsNeverAnsweredIsRetryable() async throws {
        let requests = Requests()
        let router = Router()
        router.post("3/device/:token") { _, _ -> HTTPResponse.Status in
            requests.hit()
            try await Task.sleep(for: Self.stall)
            return .ok
        }
        try await withServer(router) { host, port in
            let client = APNSClient(
                configuration: APNSClientConfiguration(
                    authenticationMethod: .jwt(
                        privateKey: P256.Signing.PrivateKey(), keyIdentifier: "KEY", teamIdentifier: "TEAM"),
                    environment: .custom(url: host, port: port)),
                eventLoopGroupProvider: .shared(HTTPClient.defaultEventLoopGroup),
                responseDecoder: JSONDecoder(), requestEncoder: JSONEncoder())
            let sender = APNSPushSender(
                client: client, topic: "topic", logger: makeLogger(), timeout: .milliseconds(500))
            let start = ContinuousClock.now

            let result = await sender.send(
                PushRequest(token: testToken(1), message: .test, expiration: nil, collapseID: nil))

            #expect(result == .retryable)
            #expect(ContinuousClock.now - start < .seconds(3))
            #expect(requests.count == 1)
            try await sender.shutdown()
        }
    }
}
