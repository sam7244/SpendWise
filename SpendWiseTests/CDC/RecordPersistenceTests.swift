import XCTest
import GRDB
@testable import SpendWise

// Saves the real domain models through GRDB against the real migrations and CDC triggers,
// the same way the app's local repositories do
final class RecordPersistenceTests: XCTestCase {

    private var dbQueue: DatabaseQueue!

    override func setUp() async throws {
        dbQueue = try DatabaseQueue()
        try await dbQueue.write { db in
            try Migration_v1.migrate(db)
            try Migration_v2.migrate(db)
            try Migration_v3.migrate(db)
        }
        let builder = TriggerBuilder(dbQueue: dbQueue)
        for config in SyncTableRegistry.shared.syncTables {
            try builder.registerTriggers(
                tableName: config.tableName,
                columns: config.columns,
                columnTypes: config.columnTypes
            )
        }
    }

    private func makeTransaction() -> SpendWise.Transaction {
        SpendWise.Transaction(
            id: "tx-1", userId: "user-1", categoryId: nil, title: "lunch", amount: 100,
            type: .debit, paymentMethod: .cash, upiTransactionId: nil, upiRefId: nil,
            status: .completed, note: nil, transactionDate: "2026-12-21T10:00:00Z",
            createdAt: "2026-12-21T10:00:00Z", updatedAt: "2026-12-21T10:00:00Z", clientId: "client-1",
            changed: nil, flag: nil, timestamp: nil
        )
    }

    private func cdcColumns(_ table: String, id: String) async throws -> (changed: String, flag: Int) {
        try await dbQueue.read { db in
            let row = try XCTUnwrap(Row.fetchOne(db, sql: "SELECT changed, flag FROM \(table) WHERE id = ?", arguments: [id]))
            return (row["changed"], row["flag"])
        }
    }

    func testInsertTransactionUsesDefaultsAndTriggerFires() async throws {
        let transaction = makeTransaction()
        try await dbQueue.write { db in try transaction.insert(db) }

        let stored = try await cdcColumns("transactions", id: "tx-1")
        XCTAssertEqual(stored.flag, 0)
        XCTAssertTrue(stored.changed.contains("\"title\":\"lunch\""), stored.changed)
    }

    func testUpdateTransactionKeepsPendingDiff() async throws {
        var transaction = makeTransaction()
        try await dbQueue.write { db in try transaction.insert(db) }

        transaction.title = "dinner"
        try await dbQueue.write { db in try transaction.update(db) }

        let stored = try await cdcColumns("transactions", id: "tx-1")
        XCTAssertTrue(stored.changed.contains("\"title\":\"dinner\""), stored.changed)
        XCTAssertTrue(stored.changed.contains("\"amount\":100"), "insert diff must survive the update: \(stored.changed)")
    }

    func testInsertBudgetAndUPIPayment() async throws {
        let budget = Budget(
            id: "b-1", userId: "user-1", categoryId: nil, amount: 5000, period: .monthly,
            month: 12, year: 2026, createdAt: "2026-12-21T10:00:00Z",
            changed: nil, flag: nil, timestamp: nil
        )
        let payment = UPIPayment(
            id: "u-1", userId: "user-1", transactionId: nil, amount: 100, payeeUpi: "shop@upi",
            upiTransactionId: nil, upiRefId: nil, callbackStatus: nil, verifiedStatus: .pending,
            initiatedAt: "2026-12-21T10:00:00Z", verifiedAt: nil, rawCallbackParams: nil,
            changed: nil, flag: nil, timestamp: nil
        )
        try await dbQueue.write { db in
            try budget.insert(db)
            try payment.insert(db)
        }

        let storedBudget = try await cdcColumns("budgets", id: "b-1")
        let storedPayment = try await cdcColumns("upi_payments", id: "u-1")
        XCTAssertNotEqual(storedBudget.changed, "{}")
        XCTAssertNotEqual(storedPayment.changed, "{}")
    }
}
