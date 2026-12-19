import Foundation
@testable import SpendWise

// Test double for NetworkMonitor actor
actor MockNetworkMonitor {
    var isConnected: Bool

    init(isConnected: Bool = true) {
        self.isConnected = isConnected
    }

    func setConnected(_ connected: Bool) {
        isConnected = connected
    }

    func waitForConnection() async {
        // In tests, return immediately if connected; otherwise suspend
        guard !isConnected else { return }
        // Tests should not call this when disconnected unless explicitly testing it
    }
}
