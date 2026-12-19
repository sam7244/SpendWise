import Combine
import Foundation
import OSLog

@MainActor
final class SignUpViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var displayName: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let authRepository: AuthRepository

    init(authRepository: AuthRepository = AuthRemoteRepository()) {
        self.authRepository = authRepository
    }

    func signUp() async -> User? {
        guard !email.isEmpty, !password.isEmpty, !displayName.isEmpty else {
            errorMessage = "Please fill in all fields"
            return nil
        }
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters"
            return nil
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authRepository.signUp(
                email: email,
                password: password,
                displayName: displayName
            )
            Logger.auth.info("Sign up successful: \(user.id)")
            return user
        } catch {
            errorMessage = error.localizedDescription
            Logger.auth.error("Sign up failed: \(error.localizedDescription)")
            return nil
        }
    }
}
