import GRDB

// v3: CDC delete support + user id normalisation
//
// sync_deletions holds a tombstone for every row deleted locally. The DELETE trigger
// (TriggerBuilder) writes it; PayloadGenerator sends it as "deletes" and SyncManager
// removes it after the server confirms with 200.
//
// Supabase returns auth user ids as lowercase UUID strings while Swift's
// UUID.uuidString is uppercase — rows written before this migration used the
// uppercase form and would never match rows pulled from the server.

nonisolated enum Migration_v3 {
    static func migrate(_ db: Database) throws {
        try migrateDeletionsOnly(db)

        for table in ["transactions", "budgets", "upi_payments", "categories"] {
            guard try db.tableExists(table) else { continue }
            try db.execute(sql: "UPDATE \(table) SET userId = lower(userId) WHERE userId IS NOT NULL")
        }
    }

    static func migrateDeletionsOnly(_ db: Database) throws {
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS sync_deletions (
                tableName TEXT NOT NULL,
                rowId     TEXT NOT NULL,
                deletedAt TEXT NOT NULL,
                PRIMARY KEY (tableName, rowId)
            )
        """)
    }
}
