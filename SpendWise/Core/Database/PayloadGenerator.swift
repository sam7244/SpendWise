import GRDB
import Foundation

// Reads all rows WHERE changed != '{}' from each sync table
// Builds the push payload for the Supabase Edge Function
// Direct port of Sclera's generatePushPayload()

final class PayloadGenerator {

    private let dbQueue: DatabaseQueue
    private let registry: SyncTableRegistry

    init(dbQueue: DatabaseQueue, registry: SyncTableRegistry = .shared) {
        self.dbQueue = dbQueue
        self.registry = registry
    }

    func generatePushPayload() -> [[String: Any]] {
        var finalPayload: [[String: Any]] = []

        for config in registry.syncTables {
            let changes = fetchChanges(for: config.tableName)
            if !changes.isEmpty {
                finalPayload.append([
                    "tablename": config.tableName,
                    "changes": changes
                ])
            }
        }

        return finalPayload
    }

    // Returns all changed row objects for a table
    // Each object contains: primaryKey + changed fields only
    private func fetchChanges(for tableName: String) -> [[String: Any]] {
        var results: [[String: Any]] = []

        try? dbQueue.read { db in
            // Fetch primary key column name for this table
            let pkRows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
            let primaryKeys = pkRows
                .filter { $0["pk"] as Int > 0 }
                .map { $0["name"] as String }

            // Select only rows with pending changes
            let rows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM \(tableName) WHERE changed != '{}'"
            )

            for row in rows {
                var changeObject: [String: Any] = [:]

                // Always include primary key(s)
                for pk in primaryKeys {
                    changeObject[pk] = row[pk] as String? ?? ""
                }

                // Parse changed JSON and merge into changeObject
                if let changedStr = row["changed"] as String?,
                   let data = changedStr.data(using: .utf8),
                   let jsonObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    for (key, value) in jsonObj {
                        changeObject[key] = value
                    }
                }

                results.append(changeObject)
            }
        }

        return results
    }
}
