import Foundation
import SwiftData

@Model
final class Keyword {
    var keyword: String
    var app: ASOApp?
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \SearchResult.keyword)
    var searchResults: [SearchResult] = []

    var groups: [KeywordGroup] = []
    var tags: [String] = []

    init(keyword: String, app: ASOApp? = nil) {
        self.keyword = keyword
        self.app = app
        self.createdAt = Date()
    }
}
