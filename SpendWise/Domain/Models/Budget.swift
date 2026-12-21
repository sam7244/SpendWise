import GRDB
import Foundation

nonisolated struct Budget: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    var categoryId: String?
    var amount: Double
    var period: BudgetPeriod
    var month: Int?
    var year: Int?
    let createdAt: String

    // CDC columns
    var changed: String?
    var flag: Int?
    var timestamp: String?

    nonisolated enum BudgetPeriod: String, Codable, CaseIterable {
        case monthly
        case weekly
    }

}

nonisolated extension Budget: FetchableRecord, PersistableRecord {
    static let databaseTableName = "budgets"

    // Write only the columns the app owns. `changed`, `flag` and `timestamp` belong to the CDC
    // triggers and the sync engine: encoding them as nil would insert NULL into NOT NULL columns
    // (instead of their defaults) and an update would wipe a pending diff.
    func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["userId"] = userId
        container["categoryId"] = categoryId
        container["amount"] = amount
        container["period"] = period.rawValue
        container["month"] = month
        container["year"] = year
        container["createdAt"] = createdAt
    }
}
