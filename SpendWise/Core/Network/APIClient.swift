import Alamofire
import Supabase
import Foundation
import OSLog

// Alamofire-based HTTP layer for everything that is not Auth or Realtime
// (those stay on the Supabase SDK):
//   • Edge Functions — sync-push, create-upi-order, verify-upi-payment
//   • PostgREST reads — initial pull, UPI status polling, categories
//
// Every request gets the Supabase access token + apikey headers. A 401 refreshes the
// session once and retries. Transient network failures on GETs are retried by
// Alamofire's RetryPolicy.
//
// Response caching uses a dedicated on-disk URLCache:
//   • GETs made with `cachePolicy: .returnCacheDataElseLoad` semantics through `getCached`
//     are served from URLCache while fresh (TTL), and from a stale copy when offline
//   • everything else always goes to the network (`.reloadIgnoringLocalCacheData`)

nonisolated enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int, message: String?)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL"
        case .invalidResponse:
            return "The server returned an unexpected response"
        case .httpStatus(let code, let message):
            return message ?? "Request failed with status \(code)"
        }
    }
}

nonisolated enum APIConstants {
    static let memoryCacheBytes = 10 * 1024 * 1024
    static let diskCacheBytes = 50 * 1024 * 1024
    static let requestTimeout: TimeInterval = 30
    static let pageSize = 1000
    static let cachedAtKey = "spendwise.cachedAt"
}

nonisolated final class APIClient: Sendable {

    static let shared = APIClient()

    let urlCache: URLCache
    private let session: Alamofire.Session

    init(urlCache: URLCache? = nil) {
        let cacheDirectory = FileManager.default
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("SpendWiseHTTPCache", isDirectory: true)

        let cache = urlCache ?? URLCache(
            memoryCapacity: APIConstants.memoryCacheBytes,
            diskCapacity: APIConstants.diskCacheBytes,
            directory: cacheDirectory
        )
        self.urlCache = cache

        let configuration = URLSessionConfiguration.af.default
        configuration.urlCache = cache
        configuration.requestCachePolicy = .useProtocolCachePolicy
        configuration.timeoutIntervalForRequest = APIConstants.requestTimeout

        session = Alamofire.Session(configuration: configuration, interceptor: RetryPolicy())
    }

    // MARK: - Edge Functions

    // POST JSON to /functions/v1/<name> and return the decoded JSON object
    func callFunction(_ name: String, body: Any) async throws -> [String: Any] {
        let data = try await send(
            path: "functions/v1/\(name)",
            method: .post,
            body: body
        )
        guard !data.isEmpty else { return [:] }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.invalidResponse
        }
        return json
    }

    // MARK: - PostgREST reads

    // Always hits the network
    func fetchRows(table: String, query: [URLQueryItem]) async throws -> [[String: Any]] {
        let data = try await send(path: "rest/v1/\(table)", method: .get, query: query)
        return try Self.decodeRows(data)
    }

    // Every row of a table visible to the signed-in user (RLS), paged
    func fetchAllRows(table: String) async throws -> [[String: Any]] {
        var allRows: [[String: Any]] = []
        var offset = 0
        while true {
            let page = try await fetchRows(table: table, query: [
                URLQueryItem(name: "select", value: "*"),
                URLQueryItem(name: "order", value: "id"),
                URLQueryItem(name: "limit", value: String(APIConstants.pageSize)),
                URLQueryItem(name: "offset", value: String(offset))
            ])
            allRows.append(contentsOf: page)
            guard page.count == APIConstants.pageSize else { break }
            offset += APIConstants.pageSize
        }
        return allRows
    }

    // Served from URLCache while younger than `maxAge`; falls back to a stale cached copy
    // when the network request fails (offline)
    func fetchRowsCached(
        table: String,
        query: [URLQueryItem],
        maxAge: TimeInterval
    ) async throws -> [[String: Any]] {
        let request = try await makeRequest(path: "rest/v1/\(table)", method: .get, query: query)

        if let cached = urlCache.cachedResponse(for: request),
           let cachedAt = cached.userInfo?[APIConstants.cachedAtKey] as? Date,
           Date().timeIntervalSince(cachedAt) < maxAge {
            Logger.network.debug("URLCache hit: \(table)")
            return try Self.decodeRows(cached.data)
        }

        do {
            let (data, response) = try await perform(request)
            urlCache.storeCachedResponse(
                CachedURLResponse(
                    response: response,
                    data: data,
                    userInfo: [APIConstants.cachedAtKey: Date()],
                    storagePolicy: .allowed
                ),
                for: request
            )
            return try Self.decodeRows(data)
        } catch {
            if let stale = urlCache.cachedResponse(for: request) {
                Logger.network.warning("Serving stale cache for \(table): \(error.localizedDescription)")
                return try Self.decodeRows(stale.data)
            }
            throw error
        }
    }

    // Call on sign-out — cached responses belong to the previous user
    func clearCache() {
        urlCache.removeAllCachedResponses()
    }

    // MARK: - Request plumbing

    private func send(
        path: String,
        method: HTTPMethod,
        query: [URLQueryItem] = [],
        body: Any? = nil
    ) async throws -> Data {
        let request = try await makeRequest(path: path, method: method, query: query, body: body)
        do {
            return try await perform(request).0
        } catch APIError.httpStatus(let statusCode, _) where statusCode == 401 {
            // Access token expired between reading it and the server checking it — refresh once
            _ = try await SupabaseManager.shared.client.auth.refreshSession()
            let retried = try await makeRequest(path: path, method: method, query: query, body: body)
            return try await perform(retried).0
        }
    }

    private func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let response = await session.request(request)
            .serializingData(emptyResponseCodes: [200, 201, 204])
            .response

        guard let httpResponse = response.response else {
            throw response.error ?? APIError.invalidResponse
        }
        let data = response.data ?? Data()
        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? String
            throw APIError.httpStatus(httpResponse.statusCode, message: message)
        }
        return (data, httpResponse)
    }

    private func makeRequest(
        path: String,
        method: HTTPMethod,
        query: [URLQueryItem] = [],
        body: Any? = nil
    ) async throws -> URLRequest {
        guard var components = URLComponents(string: "\(SupabaseConfig.url)/\(path)") else {
            throw APIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else { throw APIError.invalidURL }

        let accessToken = try await SupabaseManager.shared.client.auth.session.accessToken

        var request = try URLRequest(url: url, method: method)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.headers.add(.authorization(bearerToken: accessToken))
        request.headers.add(name: "apikey", value: SupabaseConfig.anonKey)
        request.headers.add(.accept("application/json"))

        if let body {
            request.headers.add(.contentType("application/json"))
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return request
    }

    private static func decodeRows(_ data: Data) throws -> [[String: Any]] {
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            throw APIError.invalidResponse
        }
        return rows
    }
}
