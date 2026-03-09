import Foundation

nonisolated struct DifficultyBreakdown: Codable, Sendable {
    let ratingVolumeScore: Double
    let dominantPlayersScore: Double
    let ratingQualityScore: Double
    let marketMaturityScore: Double
    let publisherDiversityScore: Double
    let appCountScore: Double
    let contentRelevanceScore: Double
    let totalScore: Int

    var factors: [(String, Double, Double)] {
        [
            ("Rating Volume", ratingVolumeScore, 0.30),
            ("Dominant Players", dominantPlayersScore, 0.20),
            ("Rating Quality", ratingQualityScore, 0.10),
            ("Market Maturity", marketMaturityScore, 0.10),
            ("Publisher Diversity", publisherDiversityScore, 0.10),
            ("App Count", appCountScore, 0.10),
            ("Content Relevance", contentRelevanceScore, 0.10),
        ]
    }
}
