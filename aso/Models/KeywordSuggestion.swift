import Foundation
import SwiftData

@Model
final class KeywordSuggestion {
    var sourceKeyword: String
    var suggestedKeyword: String
    var relevanceScore: Double
    var source: String
    var validated: Bool
    var popularityScore: Int?
    var difficultyScore: Int?
    var createdAt: Date

    init(
        sourceKeyword: String,
        suggestedKeyword: String,
        relevanceScore: Double,
        source: String = "competitor_mining",
        validated: Bool = false,
        popularityScore: Int? = nil,
        difficultyScore: Int? = nil
    ) {
        self.sourceKeyword = sourceKeyword
        self.suggestedKeyword = suggestedKeyword
        self.relevanceScore = relevanceScore
        self.source = source
        self.validated = validated
        self.popularityScore = popularityScore
        self.difficultyScore = difficultyScore
        self.createdAt = Date()
    }
}
