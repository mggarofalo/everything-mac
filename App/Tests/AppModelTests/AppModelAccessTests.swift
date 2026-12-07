import XCTest
import IndexCore

/// Scripted indexing service whose access flips when it is asked to rebuild.
private final class AccessScript: @unchecked Sendable {
    private let lock = NSLock()
    private var available: Bool
    private var operations: [ServiceOperation] = []

    init(available: Bool) { self.available = available }

    var sent: [ServiceOperation] { lock.withLock { operations } }

    func reply(to data: Data) throws -> Data {
        let request = try JSONDecoder().decode(ServiceRequest.self, from: data)
        let reply: ServiceReply = lock.withLock {
            operations.append(request.operation)
            switch request.operation {
            case .status:
                return .success(ServiceStatus(totalCount: 0, revision: 1, scanning: false,
                                              accessAvailable: available, ready: true))
            case .rebuild:
                available = true
                return .success(true)
            default:
                return .success(true)
            }
        }
        return try JSONEncoder().encode(reply)
    }
}

@MainActor
final class AppModelAccessTests: XCTestCase {
    private func makeModel(_ script: AccessScript) -> (AppModel, SearchClient, () -> Void) {
        let suite = "AppModelAccessTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        let client = SearchClient { try script.reply(to: $0) }
        return (AppModel(defaults: defaults, index: client), client,
                { defaults.removePersistentDomain(forName: suite) })
    }

    func testDeniedStatusStillObservesIndexChanges() async throws {
        let script = AccessScript(available: false)
        let (model, client, cleanup) = makeModel(script)
        defer { cleanup() }

        let state = await model.refreshServiceAccess()

        XCTAssertEqual(state, .denied)
        XCTAssertFalse(model.accessAvailable)
        var observing = await client.observesChanges
        for _ in 0..<100 where !observing {
            try await Task.sleep(for: .milliseconds(10))
            observing = await client.observesChanges
        }
        XCTAssertTrue(observing, "A recovering indexer must be able to wake a denied app")
    }

    func testRetryWhileDeniedAsksIndexerAndAdoptsRecoveredStatus() async throws {
        let script = AccessScript(available: false)
        let (model, _, cleanup) = makeModel(script)
        defer { cleanup() }
        _ = await model.refreshServiceAccess()

        model.retryAccessAndRebuild()
        for _ in 0..<200 where !model.accessAvailable {
            try await Task.sleep(for: .milliseconds(10))
        }

        XCTAssertTrue(model.accessAvailable)
        XCTAssertTrue(script.sent.contains(.rebuild))
    }
}
