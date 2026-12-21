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

    // One-shot load — used by tests and as the first paint before the observation emits
    func loadData() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            apply(try await transactionRepository.fetchAll(userId: currentUser.id))
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Dashboard load failed: \(error.localizedDescription)")
        }
    }

    // Live updates — runs for the lifetime of the view (.task cancels it on disappear).
    // Every local write, pulled row and Realtime event re-emits, so the balance card
    // updates the moment a UPI payment is verified on the server.
    func observeTransactions() async {
        do {
            for try await latest in transactionRepository.observeAll(userId: currentUser.id) {
                apply(latest)
            }
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Dashboard observation failed: \(error.localizedDescription)")
        }
    }

    func refreshSync() async {
        isSyncing = true
        await SyncManager.shared.performFullSync()
        isSyncing = false
    }

    // MARK: - Derived values

    private func apply(_ allTransactions: [Transaction]) {
        transactions = allTransactions

        // Failed payments never moved money
        let settled = allTransactions.filter { $0.status != .failed }

        totalBalance = settled.reduce(0) { sum, transaction in
            transaction.type == .credit ? sum + transaction.amount : sum - transaction.amount
        }

        let calendar = Calendar.current
        let now = Date()
        monthlySpend = settled
            .filter { transaction in
                guard transaction.type == .debit,
                      let date = Date.from(isoString: transaction.transactionDate) else { return false }
                return calendar.isDate(date, equalTo: now, toGranularity: .month)
            }
            .reduce(0) { $0 + $1.amount }

        recentTransactions = Array(allTransactions.prefix(DashboardConstants.recentTransactionCount))
    }
}

enum DashboardConstants {
    static let recentTransactionCount = 5
}
