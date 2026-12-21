import XCTest
import GRDB
@testable import SpendWise

final class TriggerBuilderTests: XCTestCase {

    var dbQueue: DatabaseQueue!
    var triggerBuilder: TriggerBuilder!

    override func setUp() async throws {
        // Use in-memory database for tests
        dbQueue = try DatabaseQueue()
        triggerBuilder = TriggerBuilder(dbQueue: dbQueue)

        // Create minimal test table
        try await dbQueue.write { db in
            try db.execute(sql: """
                CREATE TABLE IF NOT EXISTS test_items (
                    id      TEXT PRIMARY KEY,
                    title   TEXT NOT NULL,
                    amount  REAL NOT NULL,
                    changed TEXT NOT NULL DEFAULT '{}',
                    flag    INTEGER NOT NULL DEFAULT 0,
                    timestamp TEXT
                )
            """)
        }
    }

    override func tearDown() async throws {
        dbQueue = nil
    }

    func testInsertTriggerFiresOnLocalWrite() async throws {
        // Register triggers
        try triggerBuilder.registerTriggers(
            tableName: "test_items",
            columns: ["title", "amount"]
        )

        // LOCAL write — flag = 0 (default)
        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO test_items (id, title, amount) VALUES (?, ?, ?)",
                arguments: ["id-1", "Groceries", 500.0]
            )
        }

        // changed should now contain the inserted data
        let row = try await dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT changed FROM test_items WHERE id = 'id-1'")
        }

        let changedStr = row?["changed"] as? String ?? "{}"
        XCTAssertNotEqual(changedStr, "{}", "Trigger should have populated changed column")

        let data = changedStr.data(using: .utf8)!
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        XCTAssertEqual(json["title"] as? String, "Groceries")
        XCTAssertEqual(json["amount"] as? Double, 500.0)
    }

    func testInsertTriggerDoesNotFireOnServerWrite() async throws {
        try triggerBuilder.registerTriggers(
            tableName: "test_items",
            columns: ["title", "amount"]
        )

        // SERVER write — flag = 1
        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO test_items (id, title, amount, flag) VALUES (?, ?, ?, 1)",
                arguments: ["id-2", "Server Item", 200.0]
            )
        }

        let row = try await dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT changed FROM test_items WHERE id = 'id-2'")
        }

        let changedStr = row?["changed"] as? String ?? "{}"
        XCTAssertEqual(changedStr, "{}", "Trigger should NOT fire for server writes (flag=1)")
    }

    func testUpdateTriggerCapturesDiff() async throws {
        try triggerBuilder.registerTriggers(
            tableName: "test_items",
            columns: ["title", "amount"]
        )

        // Insert with flag = 1 (server write — no trigger)
        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO test_items (id, title, amount, flag) VALUES (?, ?, ?, 1)",
                arguments: ["id-3", "Original Title", 100.0]
            )
        }

        // Local edit of a server row — the app never touches `flag`, so OLD.flag = NEW.flag
        // and the UPDATE trigger fires
        try await dbQueue.write { db in
            try db.execute(
                sql: "UPDATE test_items SET title = ? WHERE id = ?",
                arguments: ["Updated Title", "id-3"]
            )
        }

        let row = try await dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT changed FROM test_items WHERE id = 'id-3'")
        }

        let changedStr = row?["changed"] as? String ?? "{}"
        let data = try XCTUnwrap(changedStr.data(using: .utf8))
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        // Title changed, amount did not — only title should be in changed
        XCTAssertEqual(json?["title"] as? String, "Updated Title")
        XCTAssertNil(json?["amount"], "Unchanged columns must not be captured")
    }

    func testUpdateTriggerSkipsServerWrite() async throws {
        try triggerBuilder.registerTriggers(
            tableName: "test_items",
            columns: ["title", "amount"]
        )

        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO test_items (id, title, amount) VALUES (?, ?, ?)",
                arguments: ["id-4", "Local", 50.0]
            )
            try db.execute(sql: "UPDATE test_items SET changed = '{}' WHERE id = 'id-4'")
            // Sync engine marks the write as server-originated: flag 0 -> 1
            try db.execute(sql: "UPDATE test_items SET title = 'From server', flag = 1 WHERE id = 'id-4'")
        }

        let changed = try await dbQueue.read { db in
            try String.fetchOne(db, sql: "SELECT changed FROM test_items WHERE id = 'id-4'")
        }
        XCTAssertEqual(changed, "{}")
    }

    func testTimestampIsSetOnInsert() async throws {
        try triggerBuilder.registerTriggers(
            tableName: "test_items",
            columns: ["title", "amount"]
        )

        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO test_items (id, title, amount) VALUES (?, ?, ?)",
                arguments: ["id-4", "Test", 50.0]
            )
        }

        let row = try await dbQueue.read { db in
            try Row.fetchOne(db, sql: "SELECT timestamp FROM test_items WHERE id = 'id-4'")
        }

        let timestamp = row?["timestamp"] as? String
        XCTAssertNotNil(timestamp, "Timestamp should be set by trigger")
        XCTAssertFalse(timestamp?.isEmpty ?? true)
    }
}
