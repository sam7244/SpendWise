import Foundation

// Local SQLite columns are camelCase (they mirror the Swift models), while the
// Supabase Postgres columns are snake_case. Every row that crosses the wire —
// pushed CDC changes, pulled rows and Realtime events — goes through this mapper.

nonisolated enum ColumnNameMapper {

    // "upiTransactionId" -> "upi_transaction_id"
    static func snakeCase(_ name: String) -> String {
        var result = ""
        for character in name {
            if character.isUppercase {
                if !result.isEmpty { result.append("_") }
                result.append(contentsOf: character.lowercased())
            } else {
                result.append(character)
            }
        }
        return result
    }

    // "upi_transaction_id" -> "upiTransactionId"
    static func camelCase(_ name: String) -> String {
        let parts = name.split(separator: "_")
        guard let first = parts.first else { return name }
        return parts.dropFirst().reduce(String(first)) { result, part in
            result + part.prefix(1).uppercased() + part.dropFirst()
        }
    }
}
