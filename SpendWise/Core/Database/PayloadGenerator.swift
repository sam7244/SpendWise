import GRDB
import Foundation

// Reads all rows WHERE changed != '{}' (plus delete tombstones) from each sync table
// and builds the push payload for the Supabase `sync-push` Edge Function.
// Direct port of Sclera's generatePushPayload(), adapted for a Postgres target:
//   • keys are converted to snake_case so they match the Supabase columns
//   • a removed value ('null' written by the UPDATE trigger) becomes JSON null
//   • the `changed` snapshot of every pushed row is kept, so SyncManager only clears
//     rows that were not edited again while the request was in flight

nonisolated struct PushedRow {
    let tableName: String
    let primaryKey: String
    let rowId: String
    let changedSnapshot: String
}

nonisolated struct PushedDeletion {
    let tableName: String
    let rowId: String
}

nonisolated struct PushBatch {
    let payload: [[String: Any]]
    let pushedRows: [PushedRow]
    let pushedDeletions: [PushedDeletion]

    var isEmpty: Bool { payload.isEmpty }
}

nonisolated final class PayloadGenerator: Sendable {

    static let deletionsTable = "sync_deletions"

    private let dbQueue: DatabaseQueue
    private let registry: SyncTableRegistry

    init(dbQueue: DatabaseQueue, registry: SyncTableRegistry = .shared) {
        self.dbQueue = dbQueue
        self.registry = registry
    }

    // Payload shape:
    // [{ "tablename": "transactions",
    //    "changes": [{ "id": "...", "title": "...", "upi_ref_id": "..." }],
    //    "deletes": ["id-1", "id-2"] }]
    func generatePushPayload() -> [[String: Any]] {
        (try? generatePushBatch().payload) ?? []
    }

    func generatePushBatch() throws -> PushBatch {
        try dbQueue.read { db in
            var payload: [[String: Any]] = []
            var pushedRows: [PushedRow] = []
            var pushedDeletions: [PushedDeletion] = []

            for config in registry.syncTables {
                guard try db.tableExists(config.tableName) else { continue }
                guard let primaryKey = try Self.primaryKey(of: config.tableName, in: db) else { continue }

                let (changes, rows) = try fetchChanges(
                    tableName: config.tableName,
                    primaryKey: primaryKey,
                    in: db
                )
                let deletedIds = try fetchDeletions(tableName: config.tableName, in: db)

                guard !changes.isEmpty || !deletedIds.isEmpty else { continue }

                var tableEntry: [String: Any] = [
                    "tablename": config.tableName,
                    "changes": changes
                ]
                if !deletedIds.isEmpty {
                    tableEntry["deletes"] = deletedIds
                }
                payload.append(tableEntry)
                pushedRows.append(contentsOf: rows)
                pushedDeletions.append(contentsOf: deletedIds.map {
                    PushedDeletion(tableName: config.tableName, rowId: $0)
                })
            }

            return PushBatch(payload: payload, pushedRows: pushedRows, pushedDeletions: pushedDeletions)
        }
    }

    // MARK: - Changes

    // Each change object contains the primary key + only the changed fields (snake_case)
    private func fetchChanges(
        tableName: String,
        primaryKey: String,
        in db: Database
    ) throws -> ([[String: Any]], [PushedRow]) {
        let rows = try Row.fetchAll(
            db,
            sql: "SELECT \(primaryKey) AS rowId, changed FROM \(tableName) WHERE changed != '{}'"
        )

        var changes: [[String: Any]] = []
        var pushedRows: [PushedRow] = []

        for row in rows {
            guard let rowId = row["rowId"] as String?,
                  let changedString = row["changed"] as String?,
                  let data = changedString.data(using: .utf8),
                  let changedFields = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                continue
            }

            var changeObject: [String: Any] = [ColumnNameMapper.snakeCase(primaryKey): rowId]
            for (column, value) in changedFields {
                changeObject[ColumnNameMapper.snakeCase(column)] = Self.normalize(value)
            }

            changes.append(changeObject)
            pushedRows.append(PushedRow(
                tableName: tableName,
                primaryKey: primaryKey,
                rowId: rowId,
                changedSnapshot: changedString
            ))
        }

        return (changes, pushedRows)
    }

    // The UPDATE trigger writes the string 'null' when a column is cleared — send a real JSON null
    private static func normalize(_ value: Any) -> Any {
        if let string = value as? String, string == "null" {
            return NSNull()
        }
        return value
    }

    // MARK: - Deletes

    private func fetchDeletions(tableName: String, in db: Database) throws -> [String] {
        guard try db.tableExists(Self.deletionsTable) else { return [] }
        return try String.fetchAll(
            db,
            sql: "SELECT rowId FROM \(Self.deletionsTable) WHERE tableName = ? ORDER BY deletedAt",
            arguments: [tableName]
        )
    }

    // MARK: - Helpers

    static func primaryKey(of tableName: String, in db: Database) throws -> String? {
        try db.primaryKey(tableName).columns.first
    }
}
