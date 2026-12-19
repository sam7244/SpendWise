import Combine
import Foundation
import OSLog

struct BudgetProgress: Identifiable {
    let id: String
    let budget: Budget
    let category: Category?
    let spent: Double

    var percentage: Double {
        guard budget.amount > 0 else { return 0 }
        return min(spent / budget.amount, 1.0)
    }

    var isOverBudget: Bool { spent > budget.amount }
}

@MainActor
final class BudgetViewModel: ObservableObject {
    @Published var budgetProgress: [BudgetProgress] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let budgetRepository: BudgetRepository
    private let transactionRepository: TransactionRepository
    private let userId: String

    init(
        budgetRepository: BudgetRepository,
        transactionRepository: TransactionRepository,
        userId: String
    ) {
        self.budgetRepository = budgetRepository
        self.transactionRepository = transactionRepository
        self.userId = userId
    }

    func loadBudgets() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let calendar = Calendar.current
        let now = Date()
        let month = calendar.component(.month, from: now)
        let year = calendar.component(.year, from: now)

        do {
            let budgets = try await budgetRepository.fetchCurrent(userId: userId, month: month, year: year)
            let spendByCategory = try await transactionRepository.spendByCategory(
                userId: userId,
                month: month,
                year: year
            )

            budgetProgress = budgets.map { budget in
                let spent = spendByCategory[budget.categoryId ?? ""] ?? 0
                return BudgetProgress(
                    id: budget.id,
                    budget: budget,
                    category: nil,
                    spent: spent
                )
            }
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Budget load failed: \(error.localizedDescription)")
        }
    }
}
