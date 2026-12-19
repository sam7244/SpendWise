import XCTest
@testable import SpendWise

@MainActor
final class DashboardViewModelTests: XCTestCase {

    func testLoadDataPopulatesTransactions() async throws {
        let mockRepo = MockTransactionRepository()
        let user = SpendWise.User(id: "user-1", email: "test@test.com")

        let now = ISO8601DateFormatter().string(from: Date())
        mockRepo.stubbedTransactions = [
            SpendWise.Transaction(
                id: "tx-1",
                userId: "user-1",
                categoryId: nil,
                title: "Coffee",
                amount: 100,
                type: .debit,
                paymentMethod: .cash,
                upiTransactionId: nil,
                upiRefId: nil,
                status: .completed,
                note: nil,
                transactionDate: now,
                createdAt: now,
                updatedAt: now,
                clientId: "client-1"
            )
        ]

        let viewModel = DashboardViewModel(
            transactionRepository: mockRepo,
            currentUser: user
        )

        await viewModel.loadData()

        XCTAssertFalse(viewModel.transactions.isEmpty)
        XCTAssertEqual(viewModel.transactions.first?.title, "Coffee")
        XCTAssertEqual(viewModel.monthlySpend, 100)
    }

    func testBalanceCalculation() async throws {
        let mockRepo = MockTransactionRepository()
        let user = SpendWise.User(id: "user-1", email: "test@test.com")
        let now = ISO8601DateFormatter().string(from: Date())

        mockRepo.stubbedTransactions = [
            SpendWise.Transaction(
                id: "tx-1", userId: "user-1", categoryId: nil,
                title: "Salary", amount: 10000, type: .credit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            ),
            SpendWise.Transaction(
                id: "tx-2", userId: "user-1", categoryId: nil,
                title: "Rent", amount: 5000, type: .debit,
                paymentMethod: nil, upiTransactionId: nil, upiRefId: nil,
                status: .completed, note: nil, transactionDate: now,
                createdAt: now, updatedAt: now, clientId: nil
            )
        ]

        let viewModel = DashboardViewModel(
            transactionRepository: mockRepo,
            currentUser: user
        )

        await viewModel.loadData()

        XCTAssertEqual(viewModel.totalBalance, 5000, "Balance should be credit - debit = 5000")
    }
}
