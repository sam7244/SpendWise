import GRDB

// v1: Initial schema
// All synced tables include: changed TEXT, flag INTEGER, timestamp TEXT

nonisolated enum Migration_v1 {
    static func migrate(_ db: Database) throws {
        // transactions
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS transactions (
                id              TEXT PRIMARY KEY,
                userId          TEXT NOT NULL,
                categoryId      TEXT,
                title           TEXT NOT NULL,
                amount          REAL NOT NULL,
                type            TEXT NOT NULL,
                paymentMethod   TEXT,
                upiTransactionId TEXT,
                upiRefId        TEXT,
                status          TEXT NOT NULL DEFAULT 'completed',
                note            TEXT,
                transactionDate TEXT NOT NULL,
                createdAt       TEXT NOT NULL,
                updatedAt       TEXT NOT NULL,
                clientId        TEXT UNIQUE,
                changed         TEXT NOT NULL DEFAULT '{}',
                flag            INTEGER NOT NULL DEFAULT 0,
                timestamp       TEXT
            )
        """)

        // budgets
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS budgets (
                id          TEXT PRIMARY KEY,
                userId      TEXT NOT NULL,
                categoryId  TEXT,
                amount      REAL NOT NULL,
                period      TEXT NOT NULL,
                month       INTEGER,
                year        INTEGER,
                createdAt   TEXT NOT NULL,
                changed     TEXT NOT NULL DEFAULT '{}',
                flag        INTEGER NOT NULL DEFAULT 0,
                timestamp   TEXT
            )
        """)

        // categories — pull-only from server, no CDC columns
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS categories (
                id        TEXT PRIMARY KEY,
                userId    TEXT,
                name      TEXT NOT NULL,
                icon      TEXT NOT NULL,
                color     TEXT NOT NULL,
                isDefault INTEGER NOT NULL DEFAULT 0
            )
        """)

        // sync_table_registry
        try db.execute(sql: """
            CREATE TABLE IF NOT EXISTS sync_table_registry (
                id     INTEGER PRIMARY KEY AUTOINCREMENT,
                tables TEXT NOT NULL
            )
        """)

        // Seed default categories
        let defaultCategories: [(String, String, String, String)] = [
            ("cat-food",        "Food & Dining",    "fork.knife",                    "#FF6B6B"),
            ("cat-transport",   "Transport",         "car.fill",                      "#4ECDC4"),
            ("cat-shopping",    "Shopping",          "bag.fill",                      "#45B7D1"),
            ("cat-entertain",   "Entertainment",     "tv.fill",                       "#96CEB4"),
            ("cat-bills",       "Bills & Utilities", "bolt.fill",                     "#FFEAA7"),
            ("cat-health",      "Healthcare",        "heart.fill",                    "#DDA0DD"),
            ("cat-education",   "Education",         "book.fill",                     "#98D8C8"),
            ("cat-investment",  "Investment",        "chart.line.uptrend.xyaxis",     "#F7DC6F"),
            ("cat-income",      "Income",            "indianrupeesign.circle.fill",   "#82E0AA"),
            ("cat-other",       "Other",             "ellipsis.circle.fill",          "#AEB6BF")
        ]

        for (id, name, icon, color) in defaultCategories {
            try db.execute(
                sql: """
                INSERT OR IGNORE INTO categories (id, userId, name, icon, color, isDefault)
                VALUES (?, NULL, ?, ?, ?, 1)
                """,
                arguments: [id, name, icon, color]
            )
        }
    }
}
