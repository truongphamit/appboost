import Foundation
import SwiftData

@Model
final class KeywordTag {
    @Attribute(.unique) var name: String
    var color: String
    var createdAt: Date

    init(name: String, color: String = "blue") {
        self.name = name
        self.color = color
        self.createdAt = Date()
    }

    static let availableColors = ["blue", "red", "green", "orange", "purple", "pink", "yellow", "indigo", "mint", "teal"]
}
