import Foundation

protocol AuthRepository {
    func signIn(email: String, password: String) async throws -> User
    func signUp(email: String, password: String, displayName: String) async throws -> User
    func signOut() async throws
    func currentUser() async throws -> User?
    func refreshSession() async throws
}
