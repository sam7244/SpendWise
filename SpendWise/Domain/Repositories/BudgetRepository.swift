import Foundation

protocol BudgetRepository {
    func fetchAll(userId: String) async throws -> [Budget]
    func fetch(id: String) async throws -> Budget?
    func fetchCurrent(userId: String, month: Int, year: Int) async throws -> [Budget]
    func insert(_ budget: Budget) async throws
    func update(_ budget: Budget) async throws
    func delete(id: String) async throws
    // Categories a budget can be set for (seeded defaults plus the user's own)
    func fetchCategories(userId: String) async throws -> [Category]
}
