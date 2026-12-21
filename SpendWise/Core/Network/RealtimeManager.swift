import Foundation
import Supabase
import OSLog

// Supabase Realtime — pulls server changes DOWN to the device.
//
// One channel per user with postgres_changes subscriptions for every synced table.
// Rows are saved through ServerRowWriter with flag = 1, so the CDC triggers do not
// capture them and server data is never pushed back up. The GRDB ValueObservation in
// the repositories then refreshes the UI — e.g. a verified UPI payment updates the
// dashboard balance live.

actor RealtimeManager {
    static let shared = RealtimeManager()

    private var channel: RealtimeChannelV2?
    private var subscriptions: [RealtimeSubscription] = []
    private let rowWriter: ServerRowWriter
    private let registry: SyncTableRegistry

    init(
        rowWriter: ServerRowWriter = ServerRowWriter(),
        registry: SyncTableRegistry = .shared
    ) {
        self.rowWriter = rowWriter
        self.registry = registry
    }

    func subscribe(userId: String) async {
        guard channel == nil else { return }

        let client = SupabaseManager.shared.client
        let channel = client.realtimeV2.channel("db-changes:\(userId)")
        var newSubscriptions: [RealtimeSubscription] = []

        for tableName in registry.tableNames {
            let userFilter = "user_id=eq.\(userId)"

            newSubscriptions.append(channel.onPostgresChange(
                InsertAction.self, schema: "public", table: tableName, filter: userFilter
            ) { action in
                Task { await self.handleUpsert(action.record, table: tableName) }
            })

            newSubscriptions.append(channel.onPostgresChange(
                UpdateAction.self, schema: "public", table: tableName, filter: userFilter
            ) { action in
                Task { await self.handleUpsert(action.record, table: tableName) }
            })

            // DELETE events cannot be filtered and only carry the primary key under RLS;
            // deleting an id the device does not have is a no-op
            newSubscriptions.append(channel.onPostgresChange(
                DeleteAction.self, schema: "public", table: tableName
            ) { action in
                Task { await self.handleDelete(action.oldRecord, table: tableName) }
            })
        }

        subscriptions = newSubscriptions
        self.channel = channel

        do {
            try await channel.subscribeWithError()
            Logger.network.info("Realtime subscribed for \(self.registry.tableNames.count) tables")
        } catch {
            Logger.network.error("Realtime subscribe failed: \(error.localizedDescription)")
        }
    }

    func unsubscribe() async {
        subscriptions.forEach { $0.cancel() }
        subscriptions = []
        await channel?.unsubscribe()
        channel = nil
        Logger.network.info("Realtime unsubscribed")
    }

    // MARK: - Incoming changes

    private func handleUpsert(_ record: [String: AnyJSON], table: String) {
        do {
            let row = try Self.jsonObject(from: record)
            try rowWriter.save(rows: [row], into: table)
            Logger.network.info("Realtime: saved \(table) row \(String(describing: row["id"] ?? ""))")
        } catch {
            Logger.network.error("Realtime: failed to save \(table) row: \(error.localizedDescription)")
        }
    }

    private func handleDelete(_ oldRecord: [String: AnyJSON], table: String) {
        guard let rowId = oldRecord["id"]?.stringValue else { return }
        do {
            try rowWriter.delete(ids: [rowId], from: table)
        } catch {
            Logger.network.error("Realtime: failed to delete \(table) row: \(error.localizedDescription)")
        }
    }

    // AnyJSON -> Foundation JSON object, the same shape PostgREST responses decode to
    private static func jsonObject(from record: [String: AnyJSON]) throws -> [String: Any] {
        let data = try JSONEncoder().encode(record)
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return object
    }
}
