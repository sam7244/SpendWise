import GRDB
import Foundation
import OSLog

// GRDB database setup with migrations
// Called once at app launch via DatabaseManager.shared

nonisolated final class DatabaseManager: Sendable {

    static let shared = DatabaseManager()

    let dbQueue: DatabaseQueue

    private init() {
        do {
            let fileManager = FileManager.default
            let folderURL = try fileManager
                .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent("SpendWise", isDirectory: true)

            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)

            let dbURL = folderURL.appendingPathComponent("spendwise.sqlite")
            dbQueue = try DatabaseQueue(path: dbURL.path)

            try runMigrations()
            Logger.db.info("Database initialized at \(dbURL.path)")
        } catch {
            Logger.db.critical("Database initialization failed: \(error.localizedDescription)")
            // Fatal at app launch — no DB means the app cannot function
            fatalError("Database initialization failed: \(error)") // swiftlint:disable:this fatal_error_message
        }
    }

    private func runMigrations() throws {
        var migrator = DatabaseMigrator()

        // v1: Initial schema with CDC columns
        migrator.registerMigration("v1_initial_schema") { db in
            try Migration_v1.migrate(db)
        }

        // v2: Add upi_payments table
        migrator.registerMigration("v2_upi_payments") { db in
            try Migration_v2.migrate(db)
        }

        // v3: Delete tombstones for CDC + lowercase user ids to match Supabase UUIDs
        migrator.registerMigration("v3_sync_deletions") { db in
            try Migration_v3.migrate(db)
        }

        try migrator.migrate(dbQueue)
    }
}

nonisolated extension Logger {
    static let db = Logger(subsystem: "com.spendwise", category: "Database")
    static let sync = Logger(subsystem: "com.spendwise", category: "Sync")
    static let payment = Logger(subsystem: "com.spendwise", category: "Payment")
    static let network = Logger(subsystem: "com.spendwise", category: "Network")
    static let auth = Logger(subsystem: "com.spendwise", category: "Auth")
}
