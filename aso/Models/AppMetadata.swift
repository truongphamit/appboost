import Foundation
import SwiftData

@Model
final class AppMetadata {
    var app: ASOApp?
    var title: String
    var subtitle: String
    var keywordField: String
    var version: Int
    var createdAt: Date
    var notes: String

    init(
        app: ASOApp? = nil,
        title: String = "",
        subtitle: String = "",
        keywordField: String = "",
        version: Int = 1,
        notes: String = ""
    ) {
        self.app = app
        self.title = title
        self.subtitle = subtitle
        self.keywordField = keywordField
        self.version = version
        self.notes = notes
        self.createdAt = Date()
    }

    static let titleLimit = 30
    static let subtitleLimit = 30
    static let keywordFieldLimit = 100
}
