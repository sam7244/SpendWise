import Foundation

protocol AuthRepository {
    func signIn(email: String, password: String) async throws -> User
    func signUp(email: String, password: String, displayName: String) async throws -> SignUpResult
    func signOut() async throws
    func currentUser() async throws -> User?
    func refreshSession() async throws
}

/// Outcome of a sign-up. When the project requires email confirmation, Supabase creates the
/// account but returns no session, so the user cannot enter the app until they confirm.
nonisolated enum SignUpResult: Equatable {
    case signedIn(User)
    case confirmationRequired(email: String)
}

nonisolated enum AuthenticationError: LocalizedError, Equatable {
    case emailNotConfirmed
    case emailAlreadyRegistered
    case invalidCredentials
    case invalidEmail
    case weakPassword(reason: String)
    case emailRateLimited
    case signUpDisabled
    case server(message: String)

    var errorDescription: String? {
        switch self {
        case .emailNotConfirmed:
            return "Confirm your email first. Open the link we sent to your inbox, then sign in."
        case .emailAlreadyRegistered:
            return "An account with this email already exists. Sign in instead."
        case .invalidCredentials:
            return "Incorrect email or password."
        case .invalidEmail:
            return "Enter a valid email address."
        case .weakPassword(let reason):
            return reason
        case .emailRateLimited:
            return "Too many sign-up emails were sent. Wait a few minutes and try again."
        case .signUpDisabled:
            return "New sign-ups are turned off for this app."
        case .server(let message):
            return message
        }
    }
}
