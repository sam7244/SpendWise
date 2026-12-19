import Supabase
import Foundation
import GRDB
import OSLog

// Orchestrates the full CDC sync cycle:
// 1. Wait for network
// 2. Push local changes (changed != '{}')
// 3. On 200: clear changed = '{}'
// 4. Pull server changes via Realtime (handled separately by RealtimeManager)

actor SyncManager {
    static let shared = SyncManager()

    private let dbQueue = DatabaseManager.shared.dbQueue
    private let networkMonitor = NetworkMonitor.shared
    private let payloadGenerator: PayloadGenerator
    private var syncTask: Task<Void, Never>?
    private(set) var isSyncing: Bool = false

    private init() {
        self.payloadGenerator = PayloadGenerator(dbQueue: DatabaseManager.shared.dbQueue)
    }

    func startBackgroundSync() {
        syncTask = Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.networkMonitor.waitForConnection()
                await self.performPushSync()
                try? await Task.sleep(nanoseconds: 30_000_000_000) // 30s interval
            }
        }
    }

    func stopSync() {
        syncTask?.cancel()
        syncTask = nil
    }

    // Trigger immediate sync — call after UPI payment verification
    func syncNow() async {
        await performPushSync()
    }

    // MARK: - Push cycle

    private func performPushSync() async {
        guard await networkMonitor.isConnected, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let payload = payloadGenerator.generatePushPayload()
        guard !payload.isEmpty else { return }

        do {
            Logger.sync.info("Push payload generated: \(payload.count) tables")
            try await pushToSupabase(payload: payload)
            clearChangedColumns(for: payload)
            Logger.sync.info("Sync push completed successfully")
        } catch {
            // Network failed mid-push — changes remain in changed column
            // Will retry on next sync cycle automatically
            Logger.network.error("Push failed: \(error.localizedDescription) — will retry")
        }
    }

    // POST payload to Supabase Edge Function
    private func pushToSupabase(payload: [[String: Any]]) async throws {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/sync-push") else { return }

        let session = try await SupabaseManager.shared.client.auth.session
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SyncError.pushFailed
        }
    }

    // Clear changed = '{}' on all rows that were pushed
    // Called only after confirmed 200 from server
    private func clearChangedColumns(for payload: [[String: Any]]) {
        try? dbQueue.write { db in
            for tablePayload in payload {
                guard let tableName = tablePayload["tablename"] as? String,
                      let changes = tablePayload["changes"] as? [[String: Any]] else { continue }

                // Get primary key for this table
                let pkRows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
                let primaryKeys = pkRows
                    .filter { $0["pk"] as Int > 0 }
                    .map { $0["name"] as String }

                guard let pk = primaryKeys.first else { continue }

                // Clear changed column for each pushed row
                for change in changes {
                    guard let pkValue = change[pk] as? String else { continue }
                    try db.execute(
                        sql: "UPDATE \(tableName) SET changed = '{}' WHERE \(pk) = ?",
                        arguments: [pkValue]
                    )
                }
            }
        }
    }

    enum SyncError: Error {
        case pushFailed
    }
}
