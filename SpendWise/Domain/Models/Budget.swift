import GRDB
import Foundation

struct Budget: Identifiable, Codable, Equatable {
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

    enum BudgetPeriod: String, Codable, CaseIterable {
        case monthly
        case weekly
    }

}

extension Budget: FetchableRecord, PersistableRecord {
    static let databaseTableName = "budgets"
}
