import GRDB
import Foundation

final class BudgetLocalRepository: BudgetRepository {
    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    func fetchAll(userId: String) async throws -> [Budget] {
        try await dbQueue.read { db in
            try Budget
                .filter(Column("userId") == userId)
                .fetchAll(db)
        }
    }

    func fetch(id: String) async throws -> Budget? {
        try await dbQueue.read { db in
            try Budget.fetchOne(db, key: id)
        }
    }

    func fetchCurrent(userId: String, month: Int, year: Int) async throws -> [Budget] {
        try await dbQueue.read { db in
            try Budget
                .filter(Column("userId") == userId)
                .filter(Column("month") == month || Column("month") == nil)
                .filter(Column("year") == year || Column("year") == nil)
                .fetchAll(db)
        }
    }

    func insert(_ budget: Budget) async throws {
        try await dbQueue.write { db in
            try budget.insert(db)
        }
    }

    func update(_ budget: Budget) async throws {
        try await dbQueue.write { db in
            try budget.update(db)
        }
    }

    func delete(id: String) async throws {
        try await dbQueue.write { db in
            try Budget.deleteOne(db, key: id)
        }
    }

    func fetchCategories(userId: String) async throws -> [Category] {
        try await dbQueue.read { db in
            try Category
                .filter(Column("userId") == nil || Column("userId") == userId)
                .order(Column("name"))
                .fetchAll(db)
        }
    }
}
