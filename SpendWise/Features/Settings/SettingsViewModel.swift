import Combine
import Foundation
import OSLog

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var currentUser: User?
    @Published var isSigningOut: Bool = false
    @Published var errorMessage: String?
    @Published var isSyncEnabled: Bool = true

    private let authRepository: AuthRepository
    var onSignOut: (() -> Void)?

    init(authRepository: AuthRepository = AuthRemoteRepository(), currentUser: User?) {
        self.authRepository = authRepository
        self.currentUser = currentUser
    }

    func signOut() async {
        isSigningOut = true
        errorMessage = nil
        defer { isSigningOut = false }

        do {
            await SyncManager.shared.stopSync()
            try await authRepository.signOut()
            Logger.auth.info("User signed out")
            onSignOut?()
        } catch {
            errorMessage = error.localizedDescription
            Logger.auth.error("Sign out failed: \(error.localizedDescription)")
        }
    }

    func syncNow() async {
        await SyncManager.shared.syncNow()
    }
}
