import Combine
import Foundation
import OSLog

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let authRepository: AuthRepository

    init(authRepository: AuthRepository = AuthRemoteRepository()) {
        self.authRepository = authRepository
    }

    func signIn() async -> User? {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter your email and password"
            return nil
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authRepository.signIn(email: trimmedEmail, password: password)
            Logger.auth.info("Login successful: \(user.id)")
            return user
        } catch {
            errorMessage = error.localizedDescription
            Logger.auth.error("Login failed: \(error.localizedDescription)")
            return nil
        }
    }
}
