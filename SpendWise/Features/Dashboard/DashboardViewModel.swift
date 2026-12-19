import Combine
import Foundation
import OSLog

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var transactions: [Transaction] = []
    @Published var recentTransactions: [Transaction] = []
    @Published var totalBalance: Double = 0
    @Published var monthlySpend: Double = 0
    @Published var isLoading: Bool = false
    @Published var isSyncing: Bool = false
    @Published var isOffline: Bool = false
    @Published var errorMessage: String?

    private let transactionRepository: TransactionRepository
    private let currentUser: User

    init(transactionRepository: TransactionRepository, currentUser: User) {
        self.transactionRepository = transactionRepository
        self.currentUser = currentUser
    }

    func loadData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let allTransactions = transactionRepository.fetchAll(userId: currentUser.id)
            async let recent = transactionRepository.fetchRecent(userId: currentUser.id, limit: 5)

            let calendar = Calendar.current
            let now = Date()
            let month = calendar.component(.month, from: now)
            let year = calendar.component(.year, from: now)

            async let spend = transactionRepository.totalSpend(
                userId: currentUser.id,
                month: month,
                year: year
            )

            transactions = try await allTransactions
            recentTransactions = try await recent
            monthlySpend = try await spend

            totalBalance = transactions.reduce(0) { sum, tx in
                tx.type == .credit ? sum + tx.amount : sum - tx.amount
            }
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Dashboard load failed: \(error.localizedDescription)")
        }
    }

    func refreshSync() async {
        isSyncing = true
        await SyncManager.shared.syncNow()
        await loadData()
        isSyncing = false
    }
}
