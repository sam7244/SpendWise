import Foundation
@testable import SpendWise

final class MockTransactionRepository: TransactionRepository {
    var stubbedTransactions: [SpendWise.Transaction] = []
    var insertedTransactions: [SpendWise.Transaction] = []
    var updatedTransactions: [SpendWise.Transaction] = []
    var deletedIds: [String] = []

    func fetchAll(userId: String) async throws -> [SpendWise.Transaction] {
        stubbedTransactions
    }

    func fetch(id: String) async throws -> SpendWise.Transaction? {
        stubbedTransactions.first { $0.id == id }
    }

    func fetchRecent(userId: String, limit: Int) async throws -> [SpendWise.Transaction] {
        Array(stubbedTransactions.prefix(limit))
    }

    func fetchByCategory(userId: String, categoryId: String) async throws -> [SpendWise.Transaction] {
        stubbedTransactions.filter { $0.categoryId == categoryId }
    }

    func fetchByDateRange(userId: String, from: Date, to: Date) async throws -> [SpendWise.Transaction] {
        stubbedTransactions
    }

    func insert(_ transaction: SpendWise.Transaction) async throws {
        insertedTransactions.append(transaction)
    }

    func update(_ transaction: SpendWise.Transaction) async throws {
        updatedTransactions.append(transaction)
    }

    func delete(id: String) async throws {
        deletedIds.append(id)
    }

    func totalSpend(userId: String, month: Int, year: Int) async throws -> Double {
        stubbedTransactions
            .filter { $0.type == .debit }
            .reduce(0) { $0 + $1.amount }
    }

    func spendByCategory(userId: String, month: Int, year: Int) async throws -> [String: Double] {
        var result: [String: Double] = [:]
        for tx in stubbedTransactions where tx.type == .debit {
            result[tx.categoryId ?? "other", default: 0] += tx.amount
        }
        return result
    }

    func observeAll(userId: String) -> AsyncThrowingStream<[SpendWise.Transaction], Error> {
        let transactions = stubbedTransactions
        return AsyncThrowingStream { continuation in
            continuation.yield(transactions)
            continuation.finish()
        }
    }
}
