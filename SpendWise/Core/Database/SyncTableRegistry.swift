import GRDB
import Foundation

// Defines which tables participate in CDC sync and which columns to track
// Replaces Sclera's globalTimestampTable

nonisolated struct SyncTableConfig: Sendable {
    let tableName: String
    let columns: [String]                        // columns to include in changed JSON
    let columnTypes: [String: ColumnType]        // mark JSON columns for recursive diff
}

nonisolated final class SyncTableRegistry: Sendable {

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

    // Tables that are pulled from the server but never pushed
    let pullOnlyTables: [String] = ["categories"]

    func config(for tableName: String) -> SyncTableConfig? {
        syncTables.first { $0.tableName == tableName }
    }

    private init() {}
}
