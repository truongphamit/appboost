import Foundation

nonisolated struct DifficultyCalculator: Sendable {

    struct Input: Sendable {
        let results: [ITunesSearchService.AppResult]
        let keyword: String
    }

    func calculate(_ input: Input) -> DifficultyBreakdown {
        let results = input.results
        let keyword = input.keyword.lowercased()
        let top10 = Array(results.prefix(10))

        // 1. Rating volume (weight: 30%) - higher ratings = harder to compete
        let avgRatings = top10.isEmpty ? 0 : top10.reduce(0) { $0 + $1.ratingCount } / max(top10.count, 1)
        let ratingVolumeScore: Double
        switch avgRatings {
        case 0..<100: ratingVolumeScore = 10
        case 100..<1_000: ratingVolumeScore = 30
        case 1_000..<10_000: ratingVolumeScore = 55
        case 10_000..<100_000: ratingVolumeScore = 80
        default: ratingVolumeScore = 95
        }

        // 2. Dominant players (weight: 20%) - big players harder to compete
        let bigPlayers = top10.filter { $0.ratingCount > 50_000 }.count
        let dominantPlayersScore: Double
        switch bigPlayers {
        case 0: dominantPlayersScore = 10
        case 1: dominantPlayersScore = 35
        case 2: dominantPlayersScore = 55
        case 3: dominantPlayersScore = 75
        default: dominantPlayersScore = 95
        }

        // 3. Rating quality (weight: 10%) - high avg ratings = harder
        let avgRating = top10.isEmpty ? 0.0 : top10.reduce(0.0) { $0 + $1.rating } / Double(max(top10.count, 1))
        let ratingQualityScore: Double
        switch avgRating {
        case 0..<2.0: ratingQualityScore = 10
        case 2.0..<3.0: ratingQualityScore = 25
        case 3.0..<3.5: ratingQualityScore = 40
        case 3.5..<4.0: ratingQualityScore = 55
        case 4.0..<4.5: ratingQualityScore = 75
        default: ratingQualityScore = 90
        }

        // 4. Market maturity (weight: 10%) - how established are the apps
        let matureApps = top10.filter { $0.ratingCount > 5_000 && $0.rating > 4.0 }.count
        let marketMaturityScore = min(100.0, Double(matureApps) * 15.0 + 10.0)

        // 5. Publisher diversity (weight: 10%) - same publishers = harder
        let uniquePublishers = Set(top10.map { $0.sellerName }).count
        let publisherDiversityScore: Double
        if top10.isEmpty {
            publisherDiversityScore = 10
        } else {
            let diversityRatio = Double(uniquePublishers) / Double(top10.count)
            publisherDiversityScore = diversityRatio < 0.5 ? 80 : diversityRatio < 0.7 ? 55 : 30
        }

        // 6. App count (weight: 10%) - more apps = more competition
        let appCountScore: Double
        switch results.count {
        case 0..<5: appCountScore = 10
        case 5..<15: appCountScore = 30
        case 15..<30: appCountScore = 55
        default: appCountScore = 80
        }

        // 7. Content relevance (weight: 10%) - title match = more intentional competition
        let titleMatches = top10.filter { $0.trackName.lowercased().contains(keyword) }.count
        let contentRelevanceScore = min(100.0, Double(titleMatches) * 12.0 + 10.0)

        let totalRaw =
            ratingVolumeScore * 0.30 +
            dominantPlayersScore * 0.20 +
            ratingQualityScore * 0.10 +
            marketMaturityScore * 0.10 +
            publisherDiversityScore * 0.10 +
            appCountScore * 0.10 +
            contentRelevanceScore * 0.10

        let totalScore = max(1, min(100, Int(totalRaw)))

        return DifficultyBreakdown(
            ratingVolumeScore: ratingVolumeScore,
            dominantPlayersScore: dominantPlayersScore,
            ratingQualityScore: ratingQualityScore,
            marketMaturityScore: marketMaturityScore,
            publisherDiversityScore: publisherDiversityScore,
            appCountScore: appCountScore,
            contentRelevanceScore: contentRelevanceScore,
            totalScore: totalScore
        )
    }
}
