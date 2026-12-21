import Foundation

protocol TransactionRepository {
    func fetchAll(userId: String) async throws -> [Transaction]
    func fetch(id: String) async throws -> Transaction?
    func fetchRecent(userId: String, limit: Int) async throws -> [Transaction]
    func fetchByCategory(userId: String, categoryId: String) async throws -> [Transaction]
    func fetchByDateRange(userId: String, from: Date, to: Date) async throws -> [Transaction]
    func insert(_ transaction: Transaction) async throws
    func update(_ transaction: Transaction) async throws
    func delete(id: String) async throws
    func totalSpend(userId: String, month: Int, year: Int) async throws -> Double
    func spendByCategory(userId: String, month: Int, year: Int) async throws -> [String: Double]

    // Emits the user's transactions (newest first) now and again after every change to the
    // table — local writes, the initial pull and Realtime events alike
    func observeAll(userId: String) -> AsyncThrowingStream<[Transaction], Error>
}
