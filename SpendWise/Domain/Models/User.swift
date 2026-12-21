import Foundation

nonisolated struct User: Identifiable, Codable, Equatable {
    let id: String
    let email: String
    var displayName: String?
    var avatarURL: String?
}
