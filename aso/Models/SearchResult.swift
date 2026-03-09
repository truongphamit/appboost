import Foundation
import SwiftData

@Model
final class SearchResult {
    var keyword: Keyword?
    var keywordText: String
    var popularityScore: Int
    var difficultyScore: Int
    var difficultyBreakdown: DifficultyBreakdown?
    var competitorsData: [CompetitorInfo]
    var appRank: Int?
    var country: String
    var downloadEstimate: DownloadEstimate?
    var searchedAt: Date

    init(
        keyword: Keyword? = nil,
        keywordText: String,
        popularityScore: Int,
        difficultyScore: Int,
        difficultyBreakdown: DifficultyBreakdown? = nil,
        competitorsData: [CompetitorInfo] = [],
        appRank: Int? = nil,
        country: String,
        downloadEstimate: DownloadEstimate? = nil
    ) {
        self.keyword = keyword
        self.keywordText = keywordText
        self.popularityScore = popularityScore
        self.difficultyScore = difficultyScore
        self.difficultyBreakdown = difficultyBreakdown
        self.competitorsData = competitorsData
        self.appRank = appRank
        self.country = country
        self.downloadEstimate = downloadEstimate
        self.searchedAt = Date()
    }
}
