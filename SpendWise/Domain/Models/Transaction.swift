import GRDB
import Foundation

nonisolated struct Transaction: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    var categoryId: String?
    var title: String
    var amount: Double
    var type: TransactionType
    var paymentMethod: PaymentMethod?
    var upiTransactionId: String?
    var upiRefId: String?
    var status: TransactionStatus
    var note: String?
    var transactionDate: String
    let createdAt: String
    var updatedAt: String
    let clientId: String?

    // CDC columns — not sent over API but stored locally
    var changed: String?
    var flag: Int?
    var timestamp: String?

    nonisolated enum TransactionType: String, Codable, CaseIterable {
        case debit
        case credit
    }

    nonisolated enum PaymentMethod: String, Codable, CaseIterable {
        case upi
        case cash
        case card
        case netbanking
        case manual
    }

    nonisolated enum TransactionStatus: String, Codable {
        case pending
        case completed
        case failed
    }

}

nonisolated extension Transaction: FetchableRecord, PersistableRecord {
    static let databaseTableName = "transactions"

    // Write only the columns the app owns. `changed`, `flag` and `timestamp` belong to the CDC
    // triggers and the sync engine: encoding them as nil would insert NULL into NOT NULL columns
    // (instead of their defaults) and an update would wipe a pending diff.
    func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["userId"] = userId
        container["categoryId"] = categoryId
        container["title"] = title
        container["amount"] = amount
        container["type"] = type.rawValue
        container["paymentMethod"] = paymentMethod?.rawValue
        container["upiTransactionId"] = upiTransactionId
        container["upiRefId"] = upiRefId
        container["status"] = status.rawValue
        container["note"] = note
        container["transactionDate"] = transactionDate
        container["createdAt"] = createdAt
        container["updatedAt"] = updatedAt
        container["clientId"] = clientId
    }
}
