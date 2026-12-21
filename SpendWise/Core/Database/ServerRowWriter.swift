import GRDB
import Foundation
import OSLog

// Writes server-originated rows (initial pull + Realtime events) into the local tables.
//
// • snake_case server keys are mapped to the camelCase local columns
// • rows are saved with flag = 1, so the CDC INSERT trigger (WHEN NEW.flag = 0) does not fire
//   and server data is never pushed back up
// • INSERT OR REPLACE is a delete + insert, so the UPDATE trigger never sees the write
// • a row with local changes that have not been pushed yet (changed != '{}') or a pending
//   delete tombstone is left alone — the local edit wins until the next push, and the
//   Realtime echo of that push brings the server copy back down

nonisolated final class ServerRowWriter: Sendable {

    private static let cdcColumns: Set<String> = ["changed", "flag", "timestamp"]
    private static let timestampColumns: Set<String> = [
        "transactionDate", "createdAt", "updatedAt", "initiatedAt", "verifiedAt"
    ]

    nonisolated(unsafe) private static let fractionalFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    nonisolated(unsafe) private static let plainFormatter = ISO8601DateFormatter()

    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue) {
        self.dbQueue = dbQueue
    }

    // MARK: - Upsert

    // Returns the number of rows written
    @discardableResult
    func save(rows: [[String: Any]], into tableName: String) throws -> Int {
        guard !rows.isEmpty else { return 0 }

        return try dbQueue.write { db in
            guard let primaryKey = try PayloadGenerator.primaryKey(of: tableName, in: db) else { return 0 }
            let localColumns = try db.columns(in: tableName).map(\.name)
            let writableColumns = Set(localColumns).subtracting(Self.cdcColumns)
            let tracksChanges = localColumns.contains("flag")
            let hasTombstones = try db.tableExists(PayloadGenerator.deletionsTable)

            var written = 0
            for serverRow in rows {
                var values: [String: DatabaseValue] = [:]
                for (key, value) in serverRow {
                    let column = ColumnNameMapper.camelCase(key)
                    guard writableColumns.contains(column) else { continue }
                    values[column] = Self.databaseValue(from: value, column: column)
                }

                guard let rowId = values[primaryKey], !rowId.isNull else { continue }

                if tracksChanges {
                    let hasPendingChanges = try Bool.fetchOne(
                        db,
                        sql: "SELECT changed != '{}' FROM \(tableName) WHERE \(primaryKey) = ?",
                        arguments: [rowId]
                    ) ?? false
                    if hasPendingChanges { continue }

                    if hasTombstones {
                        let isPendingDelete = try Bool.fetchOne(
                            db,
                            sql: "SELECT 1 FROM \(PayloadGenerator.deletionsTable) WHERE tableName = ? AND rowId = ?",
                            arguments: [tableName, rowId]
                        ) ?? false
                        if isPendingDelete { continue }
                    }
                }

                var columns = Array(values.keys)
                var arguments = columns.compactMap { values[$0] }
                if tracksChanges {
                    columns.append("flag")
                    arguments.append(1.databaseValue)   // flag = 1 — server write, trigger will not fire
                }

                let placeholders = Array(repeating: "?", count: columns.count).joined(separator: ", ")
                do {
                    try db.execute(
                        sql: """
                        INSERT OR REPLACE INTO \(tableName) (\(columns.joined(separator: ", ")))
                        VALUES (\(placeholders))
                        """,
                        arguments: StatementArguments(arguments)
                    )
                    written += 1
                } catch {
                    Logger.sync.error("Failed to save server row into \(tableName): \(error.localizedDescription)")
                }
            }
            return written
        }
    }

    // MARK: - Delete

    // Server-originated delete: remove the row and the tombstone the DELETE trigger just wrote,
    // in the same transaction, so the delete is not pushed back up
    func delete(ids: [String], from tableName: String) throws {
        guard !ids.isEmpty else { return }

        try dbQueue.write { db in
            guard let primaryKey = try PayloadGenerator.primaryKey(of: tableName, in: db) else { return }
            let hasTombstones = try db.tableExists(PayloadGenerator.deletionsTable)

            for rowId in ids {
                try db.execute(
                    sql: "DELETE FROM \(tableName) WHERE \(primaryKey) = ?",
                    arguments: [rowId]
                )
                if hasTombstones {
                    try db.execute(
                        sql: "DELETE FROM \(PayloadGenerator.deletionsTable) WHERE tableName = ? AND rowId = ?",
                        arguments: [tableName, rowId]
                    )
                }
            }
        }
    }

    // MARK: - Value conversion

    static func databaseValue(from value: Any, column: String) -> DatabaseValue {
        switch value {
        case is NSNull:
            return .null
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return (number.boolValue ? 1 : 0).databaseValue
            }
            return CFNumberIsFloatType(number)
                ? number.doubleValue.databaseValue
                : number.int64Value.databaseValue
        case let string as String:
            if column == "userId" {
                return string.lowercased().databaseValue
            }
            if timestampColumns.contains(column) {
                return normalizedTimestamp(string).databaseValue
            }
            return string.databaseValue
        case let object as [String: Any]:
            return jsonString(object).databaseValue
        case let array as [Any]:
            return jsonString(array).databaseValue
        default:
            return String(describing: value).databaseValue
        }
    }

    // Postgres returns "2026-01-05T10:00:00.123456+00:00"; the app stores "2026-01-05T10:00:00Z"
    // so string sorting and the `LIKE 'yyyy-MM%'` month filters keep working
    static func normalizedTimestamp(_ string: String) -> String {
        guard let date = fractionalFormatter.date(from: string) ?? plainFormatter.date(from: string) else {
            return string
        }
        return plainFormatter.string(from: date)
    }

    private static func jsonString(_ object: Any) -> String {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }
}
