import Combine
import SwiftUI

@MainActor
final class SettingsCoordinator: ObservableObject {
    let currentUser: User?
    var onSignOut: (() -> Void)?

    init(currentUser: User?, onSignOut: (() -> Void)? = nil) {
        self.currentUser = currentUser
        self.onSignOut = onSignOut
    }
}
