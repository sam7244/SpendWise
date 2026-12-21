import GRDB
import Foundation

final class TransactionLocalRepository: TransactionRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll(userId: String) async throws -> [Transaction] {
        try await dbQueue.read { db in
            try Transaction
                .filter(Column("userId") == userId)
                .order(Column("transactionDate").desc)
                .fetchAll(db)
        }
    }

    // GRDB ValueObservation — re-fetches whenever the transactions table changes,
    // including rows written by RealtimeManager (flag = 1), so balances update live
    func observeAll(userId: String) -> AsyncThrowingStream<[Transaction], Error> {
        let observation = ValueObservation.tracking { db in
            try Transaction
                .filter(Column("userId") == userId)
                .order(Column("transactionDate").desc)
                .fetchAll(db)
        }
        let dbQueue = self.dbQueue

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    for try await transactions in observation.values(in: dbQueue) {
                        continuation.yield(transactions)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func fetch(id: String) async throws -> Transaction? {
        try await dbQueue.read { db in
            try Transaction.fetchOne(db, key: id)
        }
    }

    func fetchRecent(userId: String, limit: Int) async throws -> [Transaction] {
        try await dbQueue.read { db in
            try Transaction
                .filter(Column("userId") == userId)
                .order(Column("transactionDate").desc)
                .limit(limit)
                .fetchAll(db)
        }
    }

    func fetchByCategory(userId: String, categoryId: String) async throws -> [Transaction] {
        try await dbQueue.read { db in
            try Transaction
                .filter(Column("userId") == userId)
                .filter(Column("categoryId") == categoryId)
                .order(Column("transactionDate").desc)
                .fetchAll(db)
        }
    }

    func fetchByDateRange(userId: String, from: Date, to: Date) async throws -> [Transaction] {
        let formatter = ISO8601DateFormatter()
        let fromStr = formatter.string(from: from)
        let toStr = formatter.string(from: to)

        return try await dbQueue.read { db in
            try Transaction
                .filter(Column("userId") == userId)
                .filter(Column("transactionDate") >= fromStr)
                .filter(Column("transactionDate") <= toStr)
                .order(Column("transactionDate").desc)
                .fetchAll(db)
        }
    }

    func insert(_ transaction: Transaction) async throws {
        try await dbQueue.write { db in
            try transaction.insert(db)
        }
    }

    func update(_ transaction: Transaction) async throws {
        try await dbQueue.write { db in
            try transaction.update(db)
        }
    }

    func delete(id: String) async throws {
        try await dbQueue.write { db in
            try Transaction.deleteOne(db, key: id)
        }
    }

    func totalSpend(userId: String, month: Int, year: Int) async throws -> Double {
        try await dbQueue.read { db in
            let monthStr = String(format: "%04d-%02d", year, month)
            let rows = try Row.fetchAll(
                db,
                sql: """
                SELECT COALESCE(SUM(amount), 0) as total
                FROM transactions
                WHERE userId = ? AND type = 'debit'
                AND transactionDate LIKE ?
                """,
                arguments: [userId, "\(monthStr)%"]
            )
            return rows.first?["total"] as Double? ?? 0
        }
    }

    func spendByCategory(userId: String, month: Int, year: Int) async throws -> [String: Double] {
        try await dbQueue.read { db in
            let monthStr = String(format: "%04d-%02d", year, month)
            let rows = try Row.fetchAll(
                db,
                sql: """
                SELECT categoryId, SUM(amount) as total
                FROM transactions
                WHERE userId = ? AND type = 'debit'
                AND transactionDate LIKE ?
                GROUP BY categoryId
                """,
                arguments: [userId, "\(monthStr)%"]
            )
            var result: [String: Double] = [:]
            for row in rows {
                if let categoryId = row["categoryId"] as String?,
                   let total = row["total"] as Double? {
                    result[categoryId] = total
                }
            }
            return result
        }
    }
}
