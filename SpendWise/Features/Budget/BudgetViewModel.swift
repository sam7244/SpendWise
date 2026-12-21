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
    @Published private(set) var categories: [Category] = []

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

            categories = try await budgetRepository.fetchCategories(userId: userId)
            let categoriesById = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            // totalSpend also counts uncategorised expenses, which spendByCategory leaves out
            let monthTotal = try await transactionRepository.totalSpend(userId: userId, month: month, year: year)
            let week = budgets.contains { $0.period == .weekly }
                ? try await weeklySpend(now: now, calendar: calendar)
                : (byCategory: [:], total: 0)

            budgetProgress = budgets.map { budget in
                let spent: Double
                switch budget.period {
                case .monthly:
                    // A budget without a category is an overall budget for all spending
                    spent = budget.categoryId.map { spendByCategory[$0] ?? 0 } ?? monthTotal
                case .weekly:
                    spent = budget.categoryId.map { week.byCategory[$0] ?? 0 } ?? week.total
                }
                return BudgetProgress(
                    id: budget.id,
                    budget: budget,
                    category: budget.categoryId.flatMap { categoriesById[$0] },
                    spent: spent
                )
            }
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Budget load failed: \(error.localizedDescription)")
        }
    }

    // Expenses in the current calendar week (Calendar's first weekday), by category and in total.
    // Uses SpendingCalculator so the week boundaries match the assistant's "this week".
    private func weeklySpend(now: Date, calendar: Calendar) async throws -> (byCategory: [String: Double], total: Double) {
        let week = SpendingPeriod.thisWeek.interval(now: now, calendar: calendar)
        // Widen the fetch by a day each side: stored dates are UTC strings, the week is local time
        let fetchStart = calendar.date(byAdding: .day, value: -1, to: week.start) ?? week.start
        let fetchEnd = calendar.date(byAdding: .day, value: 1, to: week.end) ?? week.end
        let candidates = try await transactionRepository.fetchByDateRange(userId: userId, from: fetchStart, to: fetchEnd)
        let expenses = SpendingCalculator(transactions: candidates, now: now, calendar: calendar)
            .matching(SpendingFilter(period: .thisWeek))

        var byCategory: [String: Double] = [:]
        for transaction in expenses {
            if let categoryId = transaction.categoryId {
                byCategory[categoryId, default: 0] += transaction.amount
            }
        }
        return (byCategory, expenses.reduce(0) { $0 + $1.amount })
    }

    func categoriesWithoutBudget() -> [Category] {
        let used = Set(budgetProgress.compactMap(\.budget.categoryId))
        return categories.filter { !used.contains($0.id) }
    }

    var hasOverallBudget: Bool {
        budgetProgress.contains { $0.budget.categoryId == nil }
    }

    // Saves locally with flag = 0 (the default), so the CDC trigger captures it for the next push
    func addBudget(categoryId: String?, amount: Double, period: Budget.BudgetPeriod) async -> Bool {
        guard amount > 0 else {
            errorMessage = "Enter an amount greater than zero."
            return false
        }
        let calendar = Calendar.current
        let now = Date()
        let budget = Budget(
            id: UUID().uuidString.lowercased(),
            userId: userId,
            categoryId: categoryId,
            amount: amount,
            period: period,
            month: period == .monthly ? calendar.component(.month, from: now) : nil,
            year: period == .monthly ? calendar.component(.year, from: now) : nil,
            createdAt: ISO8601DateFormatter().string(from: now)
        )
        do {
            try await budgetRepository.insert(budget)
            await loadBudgets()
            return true
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Budget save failed: \(error.localizedDescription)")
            return false
        }
    }
}
