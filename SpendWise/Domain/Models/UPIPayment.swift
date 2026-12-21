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
}
