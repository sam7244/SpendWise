import Combine
import Foundation
import OSLog

@MainActor
final class AnalyticsViewModel: ObservableObject {
    @Published var monthlyData: [MonthlyChartData] = []
    @Published var categoryData: [CategorySpendData] = []
    @Published var selectedPeriod: Int = 6
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isExporting: Bool = false

    private let transactionRepository: TransactionRepository
    private let userId: String

    init(transactionRepository: TransactionRepository, userId: String) {
        self.transactionRepository = transactionRepository
        self.userId = userId
    }

    func loadAnalytics() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let calendar = Calendar.current
            let now = Date()
            guard let startDate = calendar.date(
                byAdding: .month,
                value: -selectedPeriod,
                to: now
            ) else { return }

            let transactions = try await transactionRepository.fetchByDateRange(
                userId: userId,
                from: startDate,
                to: now
            )

            buildMonthlyData(from: transactions, calendar: calendar)
            buildCategoryData(from: transactions)
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Analytics load failed: \(error.localizedDescription)")
        }
    }

    private func buildMonthlyData(from transactions: [SpendWise.Transaction], calendar: Calendar) {
        var grouped: [Date: (debit: Double, credit: Double)] = [:]

        for transaction in transactions {
            guard let date = Date.from(isoString: transaction.transactionDate),
                  let monthStart = calendar.date(
                    from: calendar.dateComponents([.year, .month], from: date)
                  ) else { continue }

            if transaction.type == .debit {
                grouped[monthStart, default: (0, 0)].debit += transaction.amount
            } else {
                grouped[monthStart, default: (0, 0)].credit += transaction.amount
            }
        }

        monthlyData = grouped.flatMap { date, amounts -> [MonthlyChartData] in
            [
                MonthlyChartData(month: date, amount: amounts.debit, type: .debit),
                MonthlyChartData(month: date, amount: amounts.credit, type: .credit)
            ]
        }.sorted { $0.month < $1.month }
    }

    private func buildCategoryData(from transactions: [SpendWise.Transaction]) {
        var grouped: [String: Double] = [:]
        for transaction in transactions where transaction.type == .debit {
            let key = transaction.categoryId ?? "Other"
            grouped[key, default: 0] += transaction.amount
        }
        categoryData = grouped.map { categoryId, total in
            CategorySpendData(
                categoryName: categoryId,
                icon: "ellipsis.circle.fill",
                color: "#AEB6BF",
                amount: total
            )
        }.sorted { $0.amount > $1.amount }
    }

    func exportPDF() async {
        isExporting = true
        defer { isExporting = false }
        await PDFExportManager.shared.exportTransactions(userId: userId, repository: transactionRepository)
    }
}
