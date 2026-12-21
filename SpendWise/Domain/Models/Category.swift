import GRDB
import Foundation

nonisolated struct Category: Identifiable, Codable, Equatable {
    let id: String
    let userId: String?
    var name: String
    var icon: String       // SF Symbol name
    var color: String      // hex color string
    var isDefault: Bool

    init(
        id: String,
        userId: String? = nil,
        name: String,
        icon: String,
        color: String,
        isDefault: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.icon = icon
        self.color = color
        self.isDefault = isDefault
    }

}

nonisolated extension Category: FetchableRecord, PersistableRecord {
    static let databaseTableName = "categories"
}
