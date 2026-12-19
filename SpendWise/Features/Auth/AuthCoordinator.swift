import Combine
import SwiftUI

@MainActor
final class AuthCoordinator: ObservableObject {
    enum Route {
        case login
        case signUp
    }

    @Published var route: Route = .login
    var onAuthenticated: ((User) -> Void)?

    func showSignUp() { route = .signUp }
    func showLogin() { route = .login }

    func handleAuthentication(_ user: User) {
        onAuthenticated?(user)
    }
}
