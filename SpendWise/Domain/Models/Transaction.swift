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
}
