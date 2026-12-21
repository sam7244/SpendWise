import Foundation
import Supabase
import OSLog

final class AuthRemoteRepository: AuthRepository {
    private let client = SupabaseManager.shared.client

    func signIn(email: String, password: String) async throws -> User {
        do {
            let session = try await client.auth.signIn(email: email, password: password)
            Logger.auth.info("Sign in successful: \(session.user.id)")
            return mapUser(session.user)
        } catch {
            throw Self.authenticationError(from: error)
        }
    }

    func signUp(email: String, password: String, displayName: String) async throws -> SignUpResult {
        let response: AuthResponse
        do {
            response = try await client.auth.signUp(
                email: email,
                password: password,
                data: ["display_name": .string(displayName)],
                redirectTo: URL(string: "spendwise://auth-callback")
            )
        } catch {
            throw Self.authenticationError(from: error)
        }

        // With email confirmation on, Supabase hides an already-registered address by returning
        // a placeholder user with no identities instead of an error
        if response.session == nil, response.user.identities?.isEmpty == true {
            throw AuthenticationError.emailAlreadyRegistered
        }
        guard response.session != nil else {
            Logger.auth.info("Sign up needs email confirmation: \(response.user.id)")
            return .confirmationRequired(email: email)
        }
        Logger.auth.info("Sign up successful: \(response.user.id)")
        return .signedIn(mapUser(response.user))
    }

    func signOut() async throws {
        try await client.auth.signOut()
        Logger.auth.info("Sign out successful")
    }

    func currentUser() async throws -> User? {
        // The saved session is read from the keychain without a network round trip;
        // `session` refreshes the token only if it has expired
        guard let session = try? await client.auth.session else { return nil }
        return mapUser(session.user)
    }

    func refreshSession() async throws {
        try await client.auth.refreshSession()
    }

    // Translate Supabase auth errors into messages a user can act on
    private static func authenticationError(from error: Error) -> Error {
        guard let authError = error as? Auth.AuthError else { return error }
        switch authError.errorCode {
        case .emailNotConfirmed:
            return AuthenticationError.emailNotConfirmed
        case .userAlreadyExists, .emailExists:
            return AuthenticationError.emailAlreadyRegistered
        case .invalidCredentials:
            return AuthenticationError.invalidCredentials
        case .weakPassword:
            return AuthenticationError.weakPassword(reason: authError.message)
        case .overEmailSendRateLimit:
            return AuthenticationError.emailRateLimited
        case .signupDisabled:
            return AuthenticationError.signUpDisabled
        case ErrorCode(rawValue: "email_address_invalid"):
            return AuthenticationError.invalidEmail
        default:
            return AuthenticationError.server(message: authError.message)
        }
    }

    private func mapUser(_ supabaseUser: Supabase.User) -> User {
        User(
            id: supabaseUser.id.uuidString.lowercased(),   // Postgres returns lowercase UUIDs
            email: supabaseUser.email ?? "",
            displayName: supabaseUser.userMetadata["display_name"]?.stringValue,
            avatarURL: nil
        )
    }
}
