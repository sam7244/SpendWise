import Combine
import SwiftUI

@MainActor
final class BudgetCoordinator: ObservableObject {
    @Published var showAddBudget: Bool = false

    let budgetRepository: BudgetRepository
    let transactionRepository: TransactionRepository
    let userId: String

    init(
        budgetRepository: BudgetRepository,
        transactionRepository: TransactionRepository,
        userId: String
    ) {
        self.budgetRepository = budgetRepository
        self.transactionRepository = transactionRepository
        self.userId = userId
    }
}
