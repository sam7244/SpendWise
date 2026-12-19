import Combine
import SwiftUI

@MainActor
final class TransactionsCoordinator: ObservableObject {
    @Published var showAddTransaction: Bool = false
    @Published var showFilter: Bool = false

    let repository: TransactionRepository
    let userId: String

    init(repository: TransactionRepository, userId: String) {
        self.repository = repository
        self.userId = userId
    }
}
