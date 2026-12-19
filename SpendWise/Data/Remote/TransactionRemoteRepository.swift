import Foundation
import Supabase
import OSLog

// Remote Supabase implementation of TransactionRepository
// Used for initial data pull and as fallback when local is empty

final class TransactionRemoteRepository: TransactionRepository {
    private let client = SupabaseManager.shared.client

    func fetchAll(userId: String) async throws -> [Transaction] {
        let response = try await client
            .from("transactions")
            .select()
            .eq("user_id", value: userId)
            .order("transaction_date", ascending: false)
            .execute()

        return try JSONDecoder().decode([Transaction].self, from: response.data)
    }

    func fetch(id: String) async throws -> Transaction? {
        let response = try await client
            .from("transactions")
            .select()
            .eq("id", value: id)
            .single()
            .execute()

        return try? JSONDecoder().decode(Transaction.self, from: response.data)
    }

    func fetchRecent(userId: String, limit: Int) async throws -> [Transaction] {
        let response = try await client
            .from("transactions")
            .select()
            .eq("user_id", value: userId)
            .order("transaction_date", ascending: false)
            .limit(limit)
            .execute()

        return try JSONDecoder().decode([Transaction].self, from: response.data)
    }

    func fetchByCategory(userId: String, categoryId: String) async throws -> [Transaction] {
        let response = try await client
            .from("transactions")
            .select()
            .eq("user_id", value: userId)
            .eq("category_id", value: categoryId)
            .execute()

        return try JSONDecoder().decode([Transaction].self, from: response.data)
    }

    func fetchByDateRange(userId: String, from: Date, to: Date) async throws -> [Transaction] {
        let formatter = ISO8601DateFormatter()
        let response = try await client
            .from("transactions")
            .select()
            .eq("user_id", value: userId)
            .gte("transaction_date", value: formatter.string(from: from))
            .lte("transaction_date", value: formatter.string(from: to))
            .execute()

        return try JSONDecoder().decode([Transaction].self, from: response.data)
    }

    func insert(_ transaction: Transaction) async throws {
        try await client
            .from("transactions")
            .insert(transaction)
            .execute()
    }

    func update(_ transaction: Transaction) async throws {
        try await client
            .from("transactions")
            .update(transaction)
            .eq("id", value: transaction.id)
            .execute()
    }

    func delete(id: String) async throws {
        try await client
            .from("transactions")
            .delete()
            .eq("id", value: id)
            .execute()
    }

    func totalSpend(userId: String, month: Int, year: Int) async throws -> Double {
        // Computed locally — remote doesn't need this
        Logger.network.warning("totalSpend called on remote repository — use local")
        return 0
    }

    func spendByCategory(userId: String, month: Int, year: Int) async throws -> [String: Double] {
        Logger.network.warning("spendByCategory called on remote repository — use local")
        return [:]
    }
}
