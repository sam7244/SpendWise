import XCTest
@testable import SpendWise

@MainActor
final class TransactionsViewModelTests: XCTestCase {

    func testFilterByType() async throws {
        let mockRepo = MockTransactionRepository()
        let now = ISO8601DateFormatter().string(from: Date())

        mockRepo.stubbedTransactions = [
            SpendWise.Transaction(
                id: "tx-1", userId: "user-1", categoryId: nil,
                title: "Coffee", amount: 100, type: .debit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            ),
            SpendWise.Transaction(
                id: "tx-2", userId: "user-1", categoryId: nil,
                title: "Salary", amount: 5000, type: .credit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            )
        ]

        let viewModel = TransactionsViewModel(repository: mockRepo, userId: "user-1")
        await viewModel.loadTransactions()

        XCTAssertEqual(viewModel.filteredTransactions.count, 2)

        viewModel.selectedType = .debit
        XCTAssertEqual(viewModel.filteredTransactions.count, 1)
        XCTAssertEqual(viewModel.filteredTransactions.first?.title, "Coffee")

        viewModel.selectedType = .credit
        XCTAssertEqual(viewModel.filteredTransactions.count, 1)
        XCTAssertEqual(viewModel.filteredTransactions.first?.title, "Salary")
    }

    func testSearchFilter() async throws {
        let mockRepo = MockTransactionRepository()
        let now = ISO8601DateFormatter().string(from: Date())

        mockRepo.stubbedTransactions = [
            SpendWise.Transaction(
                id: "tx-1", userId: "user-1", categoryId: nil,
                title: "Coffee at Starbucks", amount: 150, type: .debit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            ),
            SpendWise.Transaction(
                id: "tx-2", userId: "user-1", categoryId: nil,
                title: "Grocery Shopping", amount: 800, type: .debit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            )
        ]

        let viewModel = TransactionsViewModel(repository: mockRepo, userId: "user-1")
        await viewModel.loadTransactions()

        viewModel.searchText = "coffee"
        XCTAssertEqual(viewModel.filteredTransactions.count, 1)
        XCTAssertEqual(viewModel.filteredTransactions.first?.id, "tx-1")
    }
}
