import Foundation
import SwiftData

@Model
final class KeywordGroup {
    var name: String
    var color: String
    var createdAt: Date
    var isSmartGroup: Bool
    var smartRule: String?

    @Relationship(deleteRule: .nullify)
    var keywords: [Keyword] = []

    init(
        name: String,
        color: String = "blue",
        isSmartGroup: Bool = false,
        smartRule: String? = nil
    ) {
        self.name = name
        self.color = color
        self.isSmartGroup = isSmartGroup
        self.smartRule = smartRule
        self.createdAt = Date()
    }

    static let availableColors = ["blue", "red", "green", "orange", "purple", "pink", "yellow", "indigo"]
}
