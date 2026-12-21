import Supabase
import Foundation

// Supabase configuration — read from environment / build settings
nonisolated enum SupabaseConfig {
    static var url: String {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_URL") as? String ?? ""
    }
    static var anonKey: String {
        Bundle.main.object(forInfoDictionaryKey: "SUPABASE_ANON_KEY") as? String ?? ""
    }
}

// Singleton Supabase client — used by remote repositories and SyncManager
nonisolated final class SupabaseManager: Sendable {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        guard let url = URL(string: SupabaseConfig.url), !SupabaseConfig.anonKey.isEmpty else {
            fatalError("SUPABASE_URL and SUPABASE_ANON_KEY must be set in Info.plist") // swiftlint:disable:this fatal_error_message
        }
        client = SupabaseClient(supabaseURL: url, supabaseKey: SupabaseConfig.anonKey)
    }
}
