import Combine
import SwiftUI

@MainActor
final class DashboardCoordinator: ObservableObject {
    let currentUser: User
    let transactionRepository: TransactionRepository

    init(currentUser: User, transactionRepository: TransactionRepository) {
        self.currentUser = currentUser
        self.transactionRepository = transactionRepository
    }
}
