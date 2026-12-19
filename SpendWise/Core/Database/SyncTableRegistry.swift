import GRDB
import Foundation

// Defines which tables participate in CDC sync and which columns to track
// Replaces Sclera's globalTimestampTable

struct SyncTableConfig {
    let tableName: String
    let columns: [String]                        // columns to include in changed JSON
    let columnTypes: [String: ColumnType]        // mark JSON columns for recursive diff
}

final class SyncTableRegistry {

    static let shared = SyncTableRegistry()

    // Tables that participate in CDC push sync
    // categories is NOT here — it is pull-only from server
    let syncTables: [SyncTableConfig] = [
        SyncTableConfig(
            tableName: "transactions",
            columns: [
                "userId", "categoryId", "title", "amount", "type",
                "paymentMethod", "upiTransactionId", "upiRefId",
                "status", "note", "transactionDate", "updatedAt", "clientId"
            ],
            columnTypes: [:]
        ),
        SyncTableConfig(
            tableName: "budgets",
            columns: ["userId", "categoryId", "amount", "period", "month", "year"],
            columnTypes: [:]
        ),
        SyncTableConfig(
            tableName: "upi_payments",
            columns: [
                "userId", "transactionId", "amount", "payeeUpi",
                "upiTransactionId", "upiRefId", "callbackStatus",
                "verifiedStatus", "initiatedAt", "verifiedAt", "rawCallbackParams"
            ],
            columnTypes: ["rawCallbackParams": .json]
        )
    ]

    // Table names as array — used by PayloadGenerator
    var tableNames: [String] {
        syncTables.map { $0.tableName }
    }

    private init() {}
}
