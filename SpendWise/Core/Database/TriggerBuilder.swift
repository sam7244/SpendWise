import GRDB
import Foundation

// Column type hint for JSON-aware trigger generation
nonisolated enum ColumnType: Sendable {
    case standard
    case json
}

nonisolated final class TriggerBuilder: Sendable {

    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue) {
        self.dbQueue = dbQueue
    }

    // Call once per table during app launch after migrations
    func registerTriggers(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType] = [:],
        batchIndex: Int = 0
    ) throws {
        let insertSQL = buildInsertTrigger(
            tableName: tableName,
            columns: columns,
            columnTypes: columnTypes,
            batchIndex: batchIndex
        )
        let updateSQL = buildUpdateTrigger(
            tableName: tableName,
            columns: columns,
            columnTypes: columnTypes,
            batchIndex: batchIndex
        )

        // Built outside the write block — getPrimaryKeys reads the database and GRDB is not reentrant
        let deleteSQL = buildDeleteTrigger(tableName: tableName, batchIndex: batchIndex)

        try dbQueue.write { db in
            try db.execute(sql: insertSQL)
            try db.execute(sql: updateSQL)

            // Delete tombstones need the sync_deletions table (Migration_v3)
            if let deleteSQL, try db.tableExists(PayloadGenerator.deletionsTable) {
                try db.execute(sql: deleteSQL)
            }
        }
    }

    // MARK: - DELETE trigger
    // Fires AFTER DELETE and records a tombstone in sync_deletions.
    // Server-originated deletes (Realtime) remove the tombstone inside the same
    // write transaction, so they are never pushed back up.
    // INSERT OR REPLACE does not fire this trigger (recursive_triggers is off).

    private func buildDeleteTrigger(tableName: String, batchIndex: Int) -> String? {
        guard let primaryKey = getPrimaryKeys(for: tableName).first else { return nil }
        let triggerName = "delete_\(tableName)_batch\(batchIndex)"

        var sql = "DROP TRIGGER IF EXISTS \(triggerName);\n"
        sql += "CREATE TRIGGER IF NOT EXISTS \(triggerName)\n"
        sql += "AFTER DELETE ON \(tableName)\n"
        sql += "FOR EACH ROW\n"
        sql += "BEGIN\n"
        sql += "  INSERT OR REPLACE INTO \(PayloadGenerator.deletionsTable) (tableName, rowId, deletedAt)\n"
        sql += "  VALUES ('\(tableName)', OLD.\(primaryKey), "
        sql += "(strftime('%s', 'now') || substr(strftime('%f', 'now'), 4)));\n"
        sql += "END;"
        return sql
    }

    // MARK: - INSERT trigger
    // Fires AFTER INSERT WHEN NEW.flag = 0
    // Captures all columns as JSON into changed column
    // Stamps millisecond timestamp

    private func buildInsertTrigger(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType],
        batchIndex: Int
    ) -> String {
        let primaryKeys = getPrimaryKeys(for: tableName)
        let triggerName = "insert_\(tableName)_batch\(batchIndex)"

        var sql = "DROP TRIGGER IF EXISTS \(triggerName);\n"
        sql += "CREATE TRIGGER IF NOT EXISTS \(triggerName)\n"
        sql += "AFTER INSERT ON \(tableName)\n"
        sql += "FOR EACH ROW\n"
        sql += "WHEN NEW.flag = 0\n"
        sql += "BEGIN\n"
        sql += "  UPDATE \(tableName)\n"
        sql += "  SET changed = json_patch(COALESCE(changed, '{}'), json_object(\n"

        for (index, column) in columns.enumerated() {
            if columnTypes[column] == .json {
                sql += "    '\(column)', CASE\n"
                sql += "      WHEN json_valid(NEW.\(column)) THEN (\n"
                sql += "        SELECT json_group_object(key, value)\n"
                sql += "        FROM (\n"
                sql += "          SELECT key, json_extract(NEW.\(column), '$.' || key) AS value\n"
                sql += "          FROM json_each(NEW.\(column))\n"
                sql += "        )\n"
                sql += "      )\n"
                sql += "      ELSE NEW.\(column)\n"
                sql += "    END"
            } else {
                sql += "    '\(column)', NEW.\(column)"
            }
            sql += index < columns.count - 1 ? ",\n" : "\n"
        }

        sql += "  )),\n"
        sql += "  timestamp = (strftime('%s', 'now') || substr(strftime('%f', 'now'), 4))\n"
        sql += "  WHERE \(primaryKeys.map { "\($0) = NEW.\($0)" }.joined(separator: " AND "));\n"
        sql += "END;"
        return sql
    }

    // MARK: - UPDATE trigger
    // Fires AFTER UPDATE WHEN OLD.flag = NEW.flag
    // Captures only changed fields as JSON diff
    // Handles JSON column recursive diffing

    private func buildUpdateTrigger(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType],
        batchIndex: Int
    ) -> String {
        let primaryKeys = getPrimaryKeys(for: tableName)
        let triggerName = "update_\(tableName)_batch\(batchIndex)"

        var sql = "DROP TRIGGER IF EXISTS \(triggerName);\n"
        sql += "CREATE TRIGGER IF NOT EXISTS \(triggerName)\n"
        sql += "AFTER UPDATE ON \(tableName)\n"
        sql += "FOR EACH ROW\n"
        sql += "WHEN OLD.flag = NEW.flag\n"   // only fires on local writes — not server writes
        sql += "BEGIN\n"
        sql += "  UPDATE \(tableName)\n"
        sql += "  SET changed = json_patch(\n"
        sql += "    COALESCE(changed, '{}'),\n"
        sql += "    json_object(\n"

        for (index, column) in columns.enumerated() {
            if columnTypes[column] == .json {
                // Recursive JSON diff — captures only changed keys within the JSON object
                sql += "      '\(column)', CASE\n"
                sql += "        WHEN json_valid(NEW.\(column)) AND json_valid(OLD.\(column)) AND NEW.\(column) != OLD.\(column) THEN (\n"
                sql += "          SELECT json_group_object(key, CASE WHEN json_valid(value) THEN json(value) ELSE value END)\n"
                sql += "          FROM (\n"
                sql += "            SELECT key, json_extract(NEW.\(column), '$.' || key) AS value\n"
                sql += "            FROM json_each(NEW.\(column))\n"
                sql += "            WHERE json_extract(OLD.\(column), '$.' || key) IS NULL\n"
                sql += "               OR json_extract(NEW.\(column), '$.' || key) != json_extract(OLD.\(column), '$.' || key)\n"
                sql += "            UNION ALL\n"
                sql += "            SELECT key, '\"null\"' AS value\n"
                sql += "            FROM json_each(OLD.\(column))\n"
                sql += "            WHERE json_extract(NEW.\(column), '$.' || key) IS NULL\n"
                sql += "          )\n"
                sql += "        )\n"
                sql += "        WHEN NEW.\(column) IS NOT NULL AND OLD.\(column) IS NULL THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NULL AND OLD.\(column) IS NOT NULL THEN 'null'\n"
                sql += "        ELSE json_extract(COALESCE(changed, '{}'), '$.\(column)')\n"
                sql += "      END"
            } else {
                // Standard column — only include if value actually changed
                sql += "      '\(column)', CASE\n"
                sql += "        WHEN NEW.\(column) != OLD.\(column) THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NOT NULL AND OLD.\(column) IS NULL THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NULL AND OLD.\(column) IS NOT NULL THEN 'null'\n"
                sql += "        ELSE json_extract(COALESCE(changed, '{}'), '$.\(column)')\n"
                sql += "      END"
            }
            sql += index < columns.count - 1 ? ",\n" : "\n"
        }

        sql += "    )\n"
        sql += "  ),\n"
        sql += "  timestamp = (strftime('%s', 'now') || substr(strftime('%f', 'now'), 4))\n"
        sql += "  WHERE \(primaryKeys.map { "\($0) = NEW.\($0)" }.joined(separator: " AND "));\n"
        sql += "END;"
        return sql
    }

    // Read primary key column names directly from SQLite table_info pragma
    private func getPrimaryKeys(for tableName: String) -> [String] {
        var keys: [String] = []
        try? dbQueue.read { db in
            let rows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
            keys = rows
                .filter { $0["pk"] as Int > 0 }
                .sorted { ($0["pk"] as Int) < ($1["pk"] as Int) }
                .map { $0["name"] as String }
        }
        return keys
    }
}
