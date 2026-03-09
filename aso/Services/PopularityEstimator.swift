import Foundation

nonisolated struct PopularityEstimator: Sendable {

    struct Input: Sendable {
        let results: [ITunesSearchService.AppResult]
        let keyword: String
        let resultCount: Int
    }

    struct Output: Sendable {
        let score: Int
        let resultCountPoints: Double
        let leaderStrengthPoints: Double
        let titleMatchPoints: Double
        let marketDepthPoints: Double
        let specificityPenalty: Double
        let exactMatchBonus: Double
    }

    func estimate(_ input: Input) -> Output {
        let results = input.results
        let keyword = input.keyword.lowercased()
        let count = input.resultCount

        // 1. Result count (0-25 pts) - more results = more popular
        let resultCountPoints: Double
        switch count {
        case 0: resultCountPoints = 0
        case 1...5: resultCountPoints = 5
        case 6...15: resultCountPoints = 10
        case 16...30: resultCountPoints = 18
        default: resultCountPoints = 25
        }

        // 2. Leader strength - top app reviews (0-30 pts)
        let leaderStrengthPoints: Double
        if let topApp = results.first {
            let ratings = topApp.ratingCount
            switch ratings {
            case 0..<100: leaderStrengthPoints = 3
            case 100..<1_000: leaderStrengthPoints = 8
            case 1_000..<10_000: leaderStrengthPoints = 15
            case 10_000..<100_000: leaderStrengthPoints = 22
            default: leaderStrengthPoints = 30
            }
        } else {
            leaderStrengthPoints = 0
        }

        // 3. Title match density (0-20 pts)
        let titleMatchCount = results.prefix(10).filter { app in
            app.trackName.lowercased().contains(keyword)
        }.count
        let titleMatchPoints = min(20, Double(titleMatchCount) * 2)

        // 4. Market depth - median reviews of top 10 (0-10 pts)
        let top10Ratings = results.prefix(10).map { $0.ratingCount }.sorted()
        let medianRatings: Int
        if top10Ratings.isEmpty {
            medianRatings = 0
        } else {
            medianRatings = top10Ratings[top10Ratings.count / 2]
        }
        let marketDepthPoints: Double
        switch medianRatings {
        case 0..<50: marketDepthPoints = 1
        case 50..<500: marketDepthPoints = 4
        case 500..<5_000: marketDepthPoints = 7
        default: marketDepthPoints = 10
        }

        // 5. Keyword specificity penalty (-5 to -30 pts)
        let words = keyword.split(separator: " ")
        let specificityPenalty: Double
        if words.count >= 4 {
            specificityPenalty = -20
        } else if words.count == 3 {
            specificityPenalty = -10
        } else if words.count == 2 {
            specificityPenalty = -5
        } else {
            specificityPenalty = 0
        }

        // 6. Exact phrase match bonus (0-15 pts)
        let exactMatchCount = results.prefix(10).filter { app in
            app.trackName.lowercased() == keyword
        }.count
        let exactMatchBonus = exactMatchCount > 0 ? 15.0 : 0.0

        let raw = resultCountPoints + leaderStrengthPoints + titleMatchPoints + marketDepthPoints + specificityPenalty + exactMatchBonus
        let score = max(1, min(100, Int(raw)))

        return Output(
            score: score,
            resultCountPoints: resultCountPoints,
            leaderStrengthPoints: leaderStrengthPoints,
            titleMatchPoints: titleMatchPoints,
            marketDepthPoints: marketDepthPoints,
            specificityPenalty: specificityPenalty,
            exactMatchBonus: exactMatchBonus
        )
    }
}
