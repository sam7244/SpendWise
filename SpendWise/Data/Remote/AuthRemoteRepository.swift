import Foundation
import Supabase
import OSLog

final class AuthRemoteRepository: AuthRepository {
    private let client = SupabaseManager.shared.client

    func signIn(email: String, password: String) async throws -> User {
        let session = try await client.auth.signIn(email: email, password: password)
        Logger.auth.info("Sign in successful: \(session.user.id)")
        return mapUser(session.user)
    }

    func signUp(email: String, password: String, displayName: String) async throws -> User {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            data: ["display_name": .string(displayName)],
            redirectTo: URL(string: "spendwise://auth-callback")
        )
        Logger.auth.info("Sign up successful: \(response.user.id)")
        return mapUser(response.user)
    }

    func signOut() async throws {
        try await client.auth.signOut()
        Logger.auth.info("Sign out successful")
    }

    func currentUser() async throws -> User? {
        guard let supabaseUser = try? await client.auth.user() else { return nil }
        return mapUser(supabaseUser)
    }

    func refreshSession() async throws {
        try await client.auth.refreshSession()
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
