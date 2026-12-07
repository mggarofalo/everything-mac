import Foundation
import IndexCore

actor SearchClient {
    private let requestTransport: (@Sendable (Data) async throws -> Data)?
    private var connection: NSXPCConnection?
    private var connectionRevision: UInt64 = 0
    private var onLiveChange: (@Sendable () -> Void)?
    private var onProgress: (@Sendable (Int) -> Void)?
    private nonisolated(unsafe) var notificationToken: NSObjectProtocol?
    private nonisolated(unsafe) var progressNotificationToken: NSObjectProtocol?

    init(requestTransport: (@Sendable (Data) async throws -> Data)? = nil) {
        self.requestTransport = requestTransport
        notificationToken = DistributedNotificationCenter.default().addObserver(
            forName: indexChangedNotification, object: nil, queue: nil
        ) { [weak self] _ in
            Task { await self?.indexChanged() }
        }
        progressNotificationToken = DistributedNotificationCenter.default().addObserver(
            forName: indexProgressNotification, object: nil, queue: nil
        ) { [weak self] notification in
            guard let value = notification.object as? String,
                  let count = Int(value) else { return }
            Task { await self?.indexProgressed(to: count) }
        }
    }

    func startUp(onLiveChange: @escaping @Sendable () -> Void,
                 onProgress: @escaping @Sendable (Int) -> Void,
                 accessGeneration: UInt64) async {
        observeChanges(onLiveChange: onLiveChange, onProgress: onProgress)
        _ = accessGeneration
    }

    /// Index-change callbacks, registered before access is known so that a service
    /// recovering on its own (a selected folder reappearing) still reaches the app.
    func observeChanges(onLiveChange: @escaping @Sendable () -> Void,
                        onProgress: @escaping @Sendable (Int) -> Void) {
        self.onLiveChange = onLiveChange
        self.onProgress = onProgress
    }

    var observesChanges: Bool { onLiveChange != nil }

    var totalCount: Int {
        get async { (try? await status().totalCount) ?? 0 }
    }

    func currentStatus() async -> ServiceStatus? { try? await status() }

    func scopeSettings() async throws -> IndexScopeSettings {
        try await call(.getScope, payload: Optional<Bool>.none, as: IndexScopeSettings.self)
    }

    func setScope(_ update: IndexScopeUpdate) async throws -> IndexScopeSettings {
        try await call(.setScope, payload: update, as: IndexScopeSettings.self)
    }

    func automationAccessEnabled() async throws -> Bool {
        try await call(.getAutomationAccess, payload: Optional<Bool>.none, as: Bool.self)
    }

    func setAutomationAccess(_ enabled: Bool) async throws {
        let saved: Bool = try await call(.setAutomationAccess, payload: enabled, as: Bool.self)
        guard saved else { throw ServiceErrorCode.internalError }
    }

    func resetConnection() {
        connectionRevision &+= 1
        let oldConnection = connection
        connection = nil
        oldConnection?.invalidate()
    }

    func currentRules() async -> ExcludeRules {
        (try? await call(.getRules, payload: Optional<Bool>.none, as: ExcludeRules.self)) ?? .defaults
    }

    func search(_ text: String, matchPath: Bool, caseInsensitive: Bool = true,
                wholeWord: Bool = false, usesRegularExpression: Bool = false,
                sort: QueryEngine.SortKey,
                ascending: Bool, limit: Int = 5000) async -> [FileRecord] {
        let request = SearchRequest(text: text, matchPath: matchPath,
                                    caseInsensitive: caseInsensitive, wholeWord: wholeWord,
                                    usesRegularExpression: usesRegularExpression,
                                    sort: sort, ascending: ascending,
                                    limit: limit, supersedeExisting: true)
        return (try? await call(.search, payload: request, as: SearchResponse.self).records) ?? []
    }

    // Cancel the request currently consuming the indexer's search actor.
    func cancelPendingSearch() async {
        _ = try? await call(.cancelSearch, payload: Optional<Bool>.none, as: Bool.self)
    }

    func rescanAll(accessGeneration: UInt64? = nil) async {
        _ = accessGeneration
        _ = try? await call(.rebuild, payload: Optional<Bool>.none, as: Bool.self)
    }

    func setRules(_ rules: ExcludeRules, accessGeneration: UInt64? = nil) async {
        _ = accessGeneration
        _ = try? await call(.setRules, payload: rules, as: Bool.self)
    }

    func flush(accessGeneration: UInt64? = nil) async { _ = accessGeneration }
    func sweepUserFolders() async {}
    func invalidateForAccessRevocation(generation: UInt64) async { _ = generation }

    private func status() async throws -> ServiceStatus {
        try await call(.status, payload: Optional<Bool>.none, as: ServiceStatus.self)
    }

    private func ping() async -> Bool {
        (try? await call(.ping, payload: Optional<Bool>.none, as: Bool.self)) == true
    }

    private func indexChanged() async {
        guard let status = try? await status() else { return }
        if status.scanning { onProgress?(status.totalCount) }
        onLiveChange?()
    }

    private func indexProgressed(to count: Int) async {
        guard let status = try? await status(), status.scanning else { return }
        onProgress?(count)
    }

    private func call<P: Encodable, R: Decodable>(_ operation: ServiceOperation,
                                                   payload: P?, as type: R.Type) async throws -> R {
        let payloadData = try payload.map { try JSONEncoder().encode($0) }
        let request = try JSONEncoder().encode(ServiceRequest(operation: operation, payload: payloadData))
        let (replyData, requestConnectionRevision) = try await send(request, operation: operation)
        let envelope = try JSONDecoder().decode(ServiceReply.self, from: replyData)
        if let error = envelope.error {
            if envelope.errorCode == .serviceUnavailable,
               operation != .ping, connectionRevision == requestConnectionRevision {
                resetConnection()
            }
            throw NSError(domain: "EverythingMac", code: 3,
                          userInfo: [NSLocalizedDescriptionKey: error])
        }
        guard let payload = envelope.payload else {
            throw NSError(domain: "EverythingMac", code: 4,
                          userInfo: [NSLocalizedDescriptionKey: "Empty service response"])
        }
        return try JSONDecoder().decode(type, from: payload)
    }

    /// Keep wire transport separate from request encoding and reply interpretation.
    /// Scoped clients can supply a transport without registering system services.
    private func send(_ request: Data, operation: ServiceOperation) async throws -> (Data, UInt64) {
        if let requestTransport { return (try await requestTransport(request), connectionRevision) }
        // The app delegate registers the launch agents during application launch.
        // Connect only when the first request is made so a brand-new installation
        // cannot permanently capture an unavailable service before registration.
        let connection = activeConnection()
        // Keep the XPC object inside the request setup; this value identifies
        // its lifetime after the continuation suspends the actor.
        let requestConnectionRevision = connectionRevision
        let replyData: Data
        do {
            replyData = try await withCheckedThrowingContinuation { continuation in
                let waiter = ServiceReplyWaiter { continuation.resume(with: $0) }
                if operation == .status {
                    waiter.onDeadline(after: 3) { [self] in
                        Task {
                            if !(await ping()) {
                                waiter.finish(.failure(ServiceReplyTimeout.elapsed))
                            }
                        }
                    }
                } else if operation == .ping {
                    waiter.timeOut(after: 2)
                }
                let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                    waiter.finish(.failure(error))
                }
                guard let service = proxy as? EverythingMacServiceProtocol else {
                    waiter.finish(.failure(NSError(
                        domain: "EverythingMac",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Search service unavailable"]
                    )))
                    return
                }
                service.perform(request) { waiter.finish(.success($0)) }
            }
        } catch {
            if operation != .ping && connectionRevision == requestConnectionRevision {
                resetConnection()
            }
            throw error
        }
        return (replyData, requestConnectionRevision)
    }

    private func activeConnection() -> NSXPCConnection {
        if let connection { return connection }
        let newConnection = NSXPCConnection(machServiceName: searchMachServiceName, options: [])
        newConnection.remoteObjectInterface = NSXPCInterface(with: EverythingMacServiceProtocol.self)
        newConnection.resume()
        connectionRevision &+= 1
        connection = newConnection
        return newConnection
    }
}
