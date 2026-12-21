import XCTest
import GRDB
@testable import SpendWise

// Covers the device <-> Supabase boundary of the CDC engine:
// snake_case mapping, null handling, delete tombstones and server writes with flag = 1
final class SyncMappingTests: XCTestCase {

    private var dbQueue: DatabaseQueue!

    override func setUp() async throws {
        dbQueue = try DatabaseQueue()
        try await dbQueue.write { db in
            try db.execute(sql: """
                CREATE TABLE transactions (
                    id               TEXT PRIMARY KEY,
                    userId           TEXT NOT NULL,
                    title            TEXT NOT NULL,
                    amount           REAL NOT NULL,
                    note             TEXT,
                    upiTransactionId TEXT,
                    transactionDate  TEXT NOT NULL,
                    changed          TEXT NOT NULL DEFAULT '{}',
                    flag             INTEGER NOT NULL DEFAULT 0,
                    timestamp        TEXT
                )
            """)
            try Migration_v3.migrateDeletionsOnly(db)
        }
        try TriggerBuilder(dbQueue: dbQueue).registerTriggers(
            tableName: "transactions",
            columns: ["userId", "title", "amount", "note", "upiTransactionId", "transactionDate"]
        )
    }

    func testColumnNameMapping() {
        XCTAssertEqual(ColumnNameMapper.snakeCase("upiTransactionId"), "upi_transaction_id")
        XCTAssertEqual(ColumnNameMapper.snakeCase("id"), "id")
        XCTAssertEqual(ColumnNameMapper.camelCase("transaction_date"), "transactionDate")
        XCTAssertEqual(ColumnNameMapper.camelCase("amount"), "amount")
    }

    func testPayloadUsesSnakeCaseKeys() async throws {
        try await insertLocal(id: "tx-1", title: "Lunch")

        let changes = try changes(in: PayloadGenerator(dbQueue: dbQueue).generatePushBatch())

        XCTAssertEqual(changes.first?["id"] as? String, "tx-1")
        XCTAssertEqual(changes.first?["user_id"] as? String, "user-1")
        XCTAssertEqual(changes.first?["transaction_date"] as? String, "2026-01-05T10:00:00Z")
        XCTAssertNil(changes.first?["userId"], "camelCase keys must not reach Postgres")
    }

    func testClearedColumnIsSentAsJSONNull() async throws {
        try await insertLocal(id: "tx-1", title: "Lunch", note: "team")
        try await dbQueue.write { db in
            try db.execute(sql: "UPDATE transactions SET changed = '{}'")
            try db.execute(sql: "UPDATE transactions SET note = NULL WHERE id = 'tx-1'")
        }

        let changes = try changes(in: PayloadGenerator(dbQueue: dbQueue).generatePushBatch())

        XCTAssertTrue(changes.first?["note"] is NSNull)
    }

    func testDeleteCreatesTombstoneInPayload() async throws {
        try await insertLocal(id: "tx-1", title: "Lunch")
        try await dbQueue.write { db in
            try db.execute(sql: "DELETE FROM transactions WHERE id = 'tx-1'")
        }

        let batch = try PayloadGenerator(dbQueue: dbQueue).generatePushBatch()
        let entry = batch.payload.first { $0["tablename"] as? String == "transactions" }

        XCTAssertEqual(entry?["deletes"] as? [String], ["tx-1"])
        XCTAssertEqual(batch.pushedDeletions.count, 1)
    }

    func testServerRowIsSavedWithoutBeingCaptured() async throws {
        let writer = ServerRowWriter(dbQueue: dbQueue)
        try writer.save(rows: [[
            "id": "tx-server",
            "user_id": "USER-1",
            "title": "Salary",
            "amount": 5000,
            "transaction_date": "2026-01-05T10:00:00.123456+00:00",
            "created_at": "2026-01-05T10:00:00+00:00"
        ]], into: "transactions")

        let row = try await dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT * FROM transactions WHERE id = 'tx-server'")
        }
        XCTAssertEqual(row?["changed"] as String?, "{}", "Server rows must not be pushed back up")
        XCTAssertEqual(row?["flag"] as Int?, 1)
        XCTAssertEqual(row?["userId"] as String?, "user-1")
        XCTAssertEqual(row?["transactionDate"] as String?, "2026-01-05T10:00:00Z")
    }

    func testServerRowDoesNotOverwritePendingLocalEdit() async throws {
        try await insertLocal(id: "tx-1", title: "Local title")

        try ServerRowWriter(dbQueue: dbQueue).save(rows: [[
            "id": "tx-1", "user_id": "user-1", "title": "Server title",
            "amount": 100, "transaction_date": "2026-01-05T10:00:00Z"
        ]], into: "transactions")

        let title = try await dbQueue.read { db in
            try String.fetchOne(db, sql: "SELECT title FROM transactions WHERE id = 'tx-1'")
        }
        XCTAssertEqual(title, "Local title")
    }

    func testServerDeleteIsNotPushedBack() async throws {
        let writer = ServerRowWriter(dbQueue: dbQueue)
        try writer.save(rows: [[
            "id": "tx-1", "user_id": "user-1", "title": "Coffee",
            "amount": 80, "transaction_date": "2026-01-05T10:00:00Z"
        ]], into: "transactions")

        try writer.delete(ids: ["tx-1"], from: "transactions")

        let batch = try PayloadGenerator(dbQueue: dbQueue).generatePushBatch()
        XCTAssertTrue(batch.isEmpty)
    }

    // MARK: - Helpers

    private func insertLocal(id: String, title: String, note: String? = nil) async throws {
        try await dbQueue.write { db in
            try db.execute(
                sql: """
                INSERT INTO transactions (id, userId, title, amount, note, transactionDate)
                VALUES (?, 'user-1', ?, 100, ?, '2026-01-05T10:00:00Z')
                """,
                arguments: [id, title, note]
            )
        }
    }

    private func changes(in batch: PushBatch) throws -> [[String: Any]] {
        let entry = try XCTUnwrap(batch.payload.first { $0["tablename"] as? String == "transactions" })
        return try XCTUnwrap(entry["changes"] as? [[String: Any]])
    }
}
