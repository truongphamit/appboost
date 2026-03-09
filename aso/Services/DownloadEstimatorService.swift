import Foundation

nonisolated struct DownloadEstimatorService: Sendable {

    func estimate(popularityScore: Int, difficultyScore: Int, appRank: Int?) -> DownloadEstimate {
        // Base daily downloads from popularity
        let baseDaily: Double
        switch popularityScore {
        case 0..<10: baseDaily = 5
        case 10..<20: baseDaily = 20
        case 20..<30: baseDaily = 60
        case 30..<40: baseDaily = 150
        case 40..<50: baseDaily = 400
        case 50..<60: baseDaily = 1_000
        case 60..<70: baseDaily = 2_500
        case 70..<80: baseDaily = 6_000
        case 80..<90: baseDaily = 15_000
        default: baseDaily = 40_000
        }

        // Rank multiplier - higher rank = more downloads captured
        let rankMultiplier: Double
        if let rank = appRank {
            switch rank {
            case 1: rankMultiplier = 0.30
            case 2: rankMultiplier = 0.18
            case 3: rankMultiplier = 0.12
            case 4...5: rankMultiplier = 0.08
            case 6...10: rankMultiplier = 0.04
            case 11...25: rankMultiplier = 0.015
            default: rankMultiplier = 0.005
            }
        } else {
            // No rank means not in top 50, estimate low
            rankMultiplier = 0.002
        }

        // Difficulty adjustment - harder keywords have more established competition
        let difficultyMultiplier: Double
        switch difficultyScore {
        case 0..<20: difficultyMultiplier = 1.2
        case 20..<40: difficultyMultiplier = 1.0
        case 40..<60: difficultyMultiplier = 0.85
        case 60..<80: difficultyMultiplier = 0.7
        default: difficultyMultiplier = 0.5
        }

        let estimatedDaily = baseDaily * rankMultiplier * difficultyMultiplier
        let dailyLow = max(0, Int(estimatedDaily * 0.6))
        let dailyHigh = max(1, Int(estimatedDaily * 1.5))

        return DownloadEstimate(
            dailyLow: dailyLow,
            dailyHigh: dailyHigh,
            monthlyLow: dailyLow * 30,
            monthlyHigh: dailyHigh * 30
        )
    }
}
