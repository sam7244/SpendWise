import XCTest
import GRDB
@testable import SpendWise

final class PayloadGeneratorTests: XCTestCase {

    var dbQueue: DatabaseQueue!
    var generator: PayloadGenerator!

    override func setUp() async throws {
        dbQueue = try DatabaseQueue()
        generator = PayloadGenerator(dbQueue: dbQueue)

        // Create schema matching production
        try await dbQueue.write { db in
            try db.execute(sql: """
                CREATE TABLE IF NOT EXISTS transactions (
                    id      TEXT PRIMARY KEY,
                    userId  TEXT NOT NULL,
                    title   TEXT NOT NULL,
                    amount  REAL NOT NULL,
                    changed TEXT NOT NULL DEFAULT '{}',
                    flag    INTEGER NOT NULL DEFAULT 0,
                    timestamp TEXT
                )
            """)
        }
    }

    func testGeneratePayloadWithPendingChanges() async throws {
        // Insert a row with changed != '{}'
        try await dbQueue.write { db in
            try db.execute(
                sql: """
                INSERT INTO transactions (id, userId, title, amount, changed)
                VALUES (?, ?, ?, ?, ?)
                """,
                arguments: ["tx-1", "user-1", "Dinner", 500.0, #"{"title":"Dinner","amount":500.0}"#]
            )
        }

        let payload = generator.generatePushPayload()

        XCTAssertFalse(payload.isEmpty, "Payload should not be empty when there are pending changes")

        let tablePayload = payload.first { $0["tablename"] as? String == "transactions" }
        XCTAssertNotNil(tablePayload)

        let changes = tablePayload?["changes"] as? [[String: Any]]
        XCTAssertEqual(changes?.count, 1)
        XCTAssertEqual(changes?.first?["id"] as? String, "tx-1")
        XCTAssertEqual(changes?.first?["title"] as? String, "Dinner")
    }

    func testGeneratePayloadExcludesCleanRows() async throws {
        // Insert a row with changed = '{}' (clean — already synced)
        try await dbQueue.write { db in
            try db.execute(
                sql: "INSERT INTO transactions (id, userId, title, amount) VALUES (?, ?, ?, ?)",
                arguments: ["tx-clean", "user-1", "Coffee", 50.0]
            )
        }

        let payload = generator.generatePushPayload()
        let changes = payload.first { $0["tablename"] as? String == "transactions" }?["changes"] as? [[String: Any]]

        XCTAssertNil(changes, "Clean rows (changed='{}') should NOT be included in payload")
    }

    func testEmptyPayloadWhenNoChanges() async throws {
        let payload = generator.generatePushPayload()
        XCTAssertTrue(payload.isEmpty, "Payload should be empty when no tables have changes")
    }
}
