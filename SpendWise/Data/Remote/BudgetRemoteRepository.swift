import Foundation
import Supabase
import OSLog

final class BudgetRemoteRepository: BudgetRepository {
    private let client = SupabaseManager.shared.client

    func fetchAll(userId: String) async throws -> [Budget] {
        let response = try await client
            .from("budgets")
            .select()
            .eq("user_id", value: userId)
            .execute()

        return try JSONDecoder().decode([Budget].self, from: response.data)
    }

    func fetch(id: String) async throws -> Budget? {
        let response = try await client
            .from("budgets")
            .select()
            .eq("id", value: id)
            .single()
            .execute()

        return try? JSONDecoder().decode(Budget.self, from: response.data)
    }

    func fetchCurrent(userId: String, month: Int, year: Int) async throws -> [Budget] {
        let response = try await client
            .from("budgets")
            .select()
            .eq("user_id", value: userId)
            .eq("month", value: month)
            .eq("year", value: year)
            .execute()

        return try JSONDecoder().decode([Budget].self, from: response.data)
    }

    func insert(_ budget: Budget) async throws {
        try await client
            .from("budgets")
            .insert(budget)
            .execute()
    }

    func update(_ budget: Budget) async throws {
        try await client
            .from("budgets")
            .update(budget)
            .eq("id", value: budget.id)
            .execute()
    }

    func delete(id: String) async throws {
        try await client
            .from("budgets")
            .delete()
            .eq("id", value: id)
            .execute()
    }
}
