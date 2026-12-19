import Foundation

final class FetchTransactionsUseCase {
    private let repository: TransactionRepository

    init(repository: TransactionRepository) {
        self.repository = repository
    }

    func execute(userId: String) async throws -> [Transaction] {
        try await repository.fetchAll(userId: userId)
    }

    func executeRecent(userId: String, limit: Int = 5) async throws -> [Transaction] {
        try await repository.fetchRecent(userId: userId, limit: limit)
    }

    func executeByDateRange(userId: String, from: Date, to: Date) async throws -> [Transaction] {
        try await repository.fetchByDateRange(userId: userId, from: from, to: to)
    }
}
