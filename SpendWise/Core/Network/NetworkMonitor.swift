import Network
import Foundation
import OSLog

actor NetworkMonitor {
    static let shared = NetworkMonitor()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.spendwise.network")
    private(set) var isConnected: Bool = false
    private var continuations: [UUID: CheckedContinuation<Void, Never>] = [:]

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { await self?.handlePathUpdate(path) }
        }
        monitor.start(queue: queue)
    }

    private func handlePathUpdate(_ path: NWPath) {
        isConnected = path.status == .satisfied
        Logger.network.info("Network status: \(self.isConnected ? "connected" : "disconnected")")
        if isConnected {
            for (_, continuation) in continuations { continuation.resume() }
            continuations.removeAll()
        }
    }

    // Suspend caller until network available — same pattern as Sclera reconnect logic
    func waitForConnection() async {
        guard !isConnected else { return }
        let id = UUID()
        await withCheckedContinuation { continuation in
            continuations[id] = continuation
        }
    }
}
