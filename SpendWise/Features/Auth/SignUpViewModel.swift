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
    /// Set when the account was created but the email must be confirmed before signing in
    @Published var pendingConfirmationEmail: String?

    private let authRepository: AuthRepository

    init(authRepository: AuthRepository = AuthRemoteRepository()) {
        self.authRepository = authRepository
    }

    func signUp() async -> User? {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty, !trimmedName.isEmpty else {
            errorMessage = "Please fill in all fields"
            return nil
        }
        guard password.count >= SignUpConstants.minimumPasswordLength else {
            errorMessage = "Password must be at least \(SignUpConstants.minimumPasswordLength) characters"
            return nil
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await authRepository.signUp(
                email: trimmedEmail,
                password: password,
                displayName: trimmedName
            )
            switch result {
            case .signedIn(let user):
                Logger.auth.info("Sign up successful: \(user.id)")
                return user
            case .confirmationRequired(let confirmationEmail):
                pendingConfirmationEmail = confirmationEmail
                return nil
            }
        } catch {
            errorMessage = error.localizedDescription
            Logger.auth.error("Sign up failed: \(error.localizedDescription)")
            return nil
        }
    }
}

enum SignUpConstants {
    static let minimumPasswordLength = 8
}
