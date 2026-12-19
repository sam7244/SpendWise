import Combine
import Foundation
import OSLog

@MainActor
final class TransactionsViewModel: ObservableObject {
    @Published var transactions: [Transaction] = []
    @Published var filteredTransactions: [Transaction] = []
    @Published var searchText: String = "" {
        didSet { applyFilter() }
    }
    @Published var selectedType: Transaction.TransactionType? = nil {
        didSet { applyFilter() }
    }
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let repository: TransactionRepository
    private let userId: String

    init(repository: TransactionRepository, userId: String) {
        self.repository = repository
        self.userId = userId
    }

    func loadTransactions() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            transactions = try await repository.fetchAll(userId: userId)
            applyFilter()
        } catch {
            errorMessage = error.localizedDescription
            Logger.sync.error("Transactions load failed: \(error.localizedDescription)")
        }
    }

    func deleteTransaction(_ transaction: Transaction) async {
        do {
            try await repository.delete(id: transaction.id)
            transactions.removeAll { $0.id == transaction.id }
            applyFilter()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func applyFilter() {
        var result = transactions

        if let type = selectedType {
            result = result.filter { $0.type == type }
        }

        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                ($0.note?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        filteredTransactions = result
    }
}
