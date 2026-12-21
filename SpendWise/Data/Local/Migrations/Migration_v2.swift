import GRDB

// v2: Add upi_payments table

nonisolated enum Migration_v2 {
    static func migrate(_ db: Database) throws {
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS upi_payments (
                id                TEXT PRIMARY KEY,
                userId            TEXT NOT NULL,
                transactionId     TEXT,
                amount            REAL NOT NULL,
                payeeUpi          TEXT NOT NULL,
                upiTransactionId  TEXT,
                upiRefId          TEXT,
                callbackStatus    TEXT,
                verifiedStatus    TEXT NOT NULL DEFAULT 'pending',
                initiatedAt       TEXT NOT NULL,
                verifiedAt        TEXT,
                rawCallbackParams TEXT,
                changed           TEXT NOT NULL DEFAULT '{}',
                flag              INTEGER NOT NULL DEFAULT 0,
                timestamp         TEXT
            )
        """)
    }
}
