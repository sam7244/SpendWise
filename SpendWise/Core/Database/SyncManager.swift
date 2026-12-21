import Foundation
import GRDB
import OSLog

// Orchestrates the full CDC sync cycle:
// 1. Wait for network (NetworkMonitor)
// 2. Push local changes (changed != '{}') and delete tombstones to the sync-push Edge Function
// 3. On 200: clear `changed` — only on rows that were not edited again while the push was in flight
// 4. Pull: fetch every row the user owns and save it with flag = 1 (once per sign-in and on manual refresh)
// 5. Live server changes arrive through RealtimeManager

nonisolated enum SyncConstants {
    static let backgroundSyncInterval: Duration = .seconds(30)
    static let pollingInterval: Duration = .seconds(10)
    static let callbackTimeout: Duration = .seconds(180)
    static let maxPollAttempts = 5
}

actor SyncManager {
    static let shared = SyncManager()

    private let dbQueue: DatabaseQueue
    private let networkMonitor = NetworkMonitor.shared
    private let payloadGenerator: PayloadGenerator
    private let remoteDataSource: SyncRemoteDataSource
    private let rowWriter: ServerRowWriter
    private let registry: SyncTableRegistry
    private var syncTask: Task<Void, Never>?
    private(set) var isSyncing: Bool = false
    private(set) var lastSyncError: String?

    init(
        dbQueue: DatabaseQueue = DatabaseManager.shared.dbQueue,
        remoteDataSource: SyncRemoteDataSource = SupabaseSyncRemoteDataSource(),
        registry: SyncTableRegistry = .shared
    ) {
        self.dbQueue = dbQueue
        self.payloadGenerator = PayloadGenerator(dbQueue: dbQueue, registry: registry)
        self.remoteDataSource = remoteDataSource
        self.rowWriter = ServerRowWriter(dbQueue: dbQueue)
        self.registry = registry
    }

    func startBackgroundSync() {
        guard syncTask == nil else { return }
        syncTask = Task(priority: .utility) {
            await networkMonitor.waitForConnection()
            await performFullSync()     // push pending offline work, then pull the server state

            while !Task.isCancelled {
                try? await Task.sleep(for: SyncConstants.backgroundSyncInterval)
                guard !Task.isCancelled else { break }
                await networkMonitor.waitForConnection()
                await performPushSync()
            }
        }
    }

    func stopSync() {
        syncTask?.cancel()
        syncTask = nil
    }

    // Immediate push — called after UPI verification and local writes that should go up now
    func syncNow() async {
        await performPushSync()
    }

    // Push then pull — pull-to-refresh / manual sync button
    func performFullSync() async {
        await performPushSync()
        await performPull()
    }

    // MARK: - Push cycle

    private func performPushSync() async {
        guard await networkMonitor.isConnected, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let batch = try payloadGenerator.generatePushBatch()
            guard !batch.isEmpty else { return }

            Logger.sync.info("Push payload generated: \(batch.payload.count) tables, \(batch.pushedRows.count) rows")
            try await remoteDataSource.push(payload: batch.payload)
            try clearPushedChanges(batch)
            lastSyncError = nil
            Logger.sync.info("Sync push completed successfully")
        } catch {
            // Network failed mid-push — changes stay in `changed` and are retried next cycle
            lastSyncError = error.localizedDescription
            Logger.sync.error("Push failed: \(error.localizedDescription) — will retry")
        }
    }

    // Called only after a confirmed 2xx from the server.
    // `changed` is compared with the pushed snapshot: if the user edited the row while the
    // request was in flight, the trigger merged the new diff into `changed` and the row is
    // left pending for the next cycle instead of losing that edit.
    private func clearPushedChanges(_ batch: PushBatch) throws {
        try dbQueue.write { db in
            for row in batch.pushedRows {
                try db.execute(
                    sql: """
                    UPDATE \(row.tableName) SET changed = '{}'
                    WHERE \(row.primaryKey) = ? AND changed = ?
                    """,
                    arguments: [row.rowId, row.changedSnapshot]
                )
            }
            for deletion in batch.pushedDeletions {
                try db.execute(
                    sql: "DELETE FROM \(PayloadGenerator.deletionsTable) WHERE tableName = ? AND rowId = ?",
                    arguments: [deletion.tableName, deletion.rowId]
                )
            }
        }
    }

    // MARK: - Pull

    private func performPull() async {
        guard await networkMonitor.isConnected else { return }

        for tableName in registry.tableNames {
            do {
                let rows = try await remoteDataSource.fetchAllRows(table: tableName)
                let written = try rowWriter.save(rows: rows, into: tableName)
                Logger.sync.info("Pulled \(written) rows into \(tableName)")
            } catch {
                Logger.sync.error("Pull failed for \(tableName): \(error.localizedDescription)")
            }
        }

        do {
            let categories = try await remoteDataSource.fetchCategories()
            try rowWriter.save(rows: categories, into: "categories")
        } catch {
            Logger.sync.error("Category pull failed: \(error.localizedDescription)")
        }
    }
}
