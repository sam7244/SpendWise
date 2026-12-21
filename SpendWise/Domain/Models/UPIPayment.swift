import GRDB
import Foundation

nonisolated struct UPIPayment: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    var transactionId: String?
    var amount: Double
    var payeeUpi: String
    var upiTransactionId: String?
    var upiRefId: String?
    var callbackStatus: String?
    var verifiedStatus: VerifiedStatus
    var initiatedAt: String
    var verifiedAt: String?
    var rawCallbackParams: String?   // JSON string

    // CDC columns
    var changed: String?
    var flag: Int?
    var timestamp: String?

    nonisolated enum VerifiedStatus: String, Codable {
        case pending
        case success
        case failed
    }

}

nonisolated extension UPIPayment: FetchableRecord, PersistableRecord {
    static let databaseTableName = "upi_payments"

    // Write only the columns the app owns. `changed`, `flag` and `timestamp` belong to the CDC
    // triggers and the sync engine: encoding them as nil would insert NULL into NOT NULL columns
    // (instead of their defaults) and an update would wipe a pending diff.
    func encode(to container: inout PersistenceContainer) throws {
        container["id"] = id
        container["userId"] = userId
        container["transactionId"] = transactionId
        container["amount"] = amount
        container["payeeUpi"] = payeeUpi
        container["upiTransactionId"] = upiTransactionId
        container["upiRefId"] = upiRefId
        container["callbackStatus"] = callbackStatus
        container["verifiedStatus"] = verifiedStatus.rawValue
        container["initiatedAt"] = initiatedAt
        container["verifiedAt"] = verifiedAt
        container["rawCallbackParams"] = rawCallbackParams
    }
}
