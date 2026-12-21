import Foundation

// Remote side of the sync engine — all calls go through the Alamofire APIClient.
// Rows are returned as raw snake_case JSON objects; ServerRowWriter maps them onto
// the local tables, so there is one code path for pull and Realtime.

nonisolated protocol SyncRemoteDataSource: Sendable {
    func push(payload: [[String: Any]]) async throws
    func fetchAllRows(table: String) async throws -> [[String: Any]]
    func fetchCategories() async throws -> [[String: Any]]
}

nonisolated final class SupabaseSyncRemoteDataSource: SyncRemoteDataSource {

    private static let categoriesCacheMaxAge: TimeInterval = 60 * 60   // categories rarely change

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    // POST the CDC payload to the sync-push Edge Function — throws unless 2xx
    func push(payload: [[String: Any]]) async throws {
        _ = try await apiClient.callFunction("sync-push", body: payload)
    }

    func fetchAllRows(table: String) async throws -> [[String: Any]] {
        try await apiClient.fetchAllRows(table: table)
    }

    // Default + user categories, served from URLCache for an hour (stale copy when offline)
    func fetchCategories() async throws -> [[String: Any]] {
        try await apiClient.fetchRowsCached(
            table: "categories",
            query: [URLQueryItem(name: "select", value: "*")],
            maxAge: Self.categoriesCacheMaxAge
        )
    }
}
