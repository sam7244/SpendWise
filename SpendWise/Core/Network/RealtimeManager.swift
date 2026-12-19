import Foundation
import Supabase
import OSLog
import GRDB

actor RealtimeManager {
    static let shared = RealtimeManager()

    private var channel: RealtimeChannelV2?
    private var subscriptions: [RealtimeSubscription] = []
    private let dbQueue = DatabaseManager.shared.dbQueue

    func subscribe(userId: String) async {
        let client = SupabaseManager.shared.client
        let channel = await client.realtimeV2.channel("db-changes:\(userId)")

        // Listen for server-inserted transactions
        let insertSub = channel.onPostgresChange(
            InsertAction.self,
            schema: "public",
            table: "transactions",
            filter: "user_id=eq.\(userId)"
        ) { action in
            Task { await self.handleIncomingRecord(action.record) }
        }

        // Listen for server-updated transactions (e.g. UPI verification)
        let updateSub = channel.onPostgresChange(
            UpdateAction.self,
            schema: "public",
            table: "transactions",
            filter: "user_id=eq.\(userId)"
        ) { action in
            Task { await self.handleIncomingRecord(action.record) }
        }

        subscriptions = [insertSub, updateSub]
        await channel.subscribe()
        self.channel = channel
        Logger.network.info("Realtime subscribed for userId: \(userId)")
    }

    func unsubscribe() async {
        subscriptions.forEach { $0.cancel() }
        subscriptions = []
        await channel?.unsubscribe()
        channel = nil
        Logger.network.info("Realtime unsubscribed")
    }

    // Save server-originated row with flag = 1
    // CDC trigger condition will NOT fire — no sync loop
    private func handleIncomingRecord(_ record: [String: AnyJSON]) async {
        do {
            let data = try JSONEncoder().encode(record)
            let transaction = try JSONDecoder().decode(Transaction.self, from: data)

            try await dbQueue.write { db in
                try db.execute(
                    sql: """
                    INSERT OR REPLACE INTO transactions
                      (id, userId, categoryId, title, amount, type, paymentMethod,
                       upiTransactionId, upiRefId, status, note, transactionDate,
                       createdAt, updatedAt, clientId, flag)
                    VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,1)
                    """,
                    arguments: [
                        transaction.id, transaction.userId, transaction.categoryId,
                        transaction.title, transaction.amount, transaction.type.rawValue,
                        transaction.paymentMethod?.rawValue, transaction.upiTransactionId,
                        transaction.upiRefId, transaction.status.rawValue, transaction.note,
                        transaction.transactionDate, transaction.createdAt,
                        transaction.updatedAt, transaction.clientId
                        // flag = 1 hardcoded — trigger will not fire
                    ]
                )
            }
            Logger.network.info("Realtime: received transaction update \(transaction.id)")
        } catch {
            Logger.network.error("Realtime: failed to handle incoming change: \(error.localizedDescription)")
        }
    }
}
