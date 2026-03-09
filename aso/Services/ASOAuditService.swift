import Foundation

struct AuditReport: Identifiable {
    let id = UUID()
    let appName: String
    let overallScore: Int
    let titleAnalysis: TitleAnalysis
    let ratingHealth: RatingHealth
    let updateRecency: UpdateRecency
    let competitivePosition: CompetitivePosition
    let recommendations: [String]
    let createdAt = Date()

    struct TitleAnalysis {
        let length: Int
        let hasKeywords: Bool
        let score: Int
    }

    struct RatingHealth {
        let ratingCount: Int
        let averageRating: Double
        let level: Level
        let score: Int

        enum Level: String {
            case critical = "Critical"
            case needsWork = "Needs Improvement"
            case healthy = "Healthy"
            case excellent = "Excellent"
        }
    }

    struct UpdateRecency {
        let daysSinceUpdate: Int?
        let isStale: Bool
        let score: Int
    }

    struct CompetitivePosition {
        let avgCompetitorRating: Double
        let avgCompetitorRatingCount: Int
        let positionScore: Int
    }
}

actor ASOAuditService {
    private let itunesService = ITunesSearchService()

    func audit(
        trackId: Int,
        keywords: [String],
        country: String = "US",
        searchResults: [AnalysisOutput] = [],
        progressCallback: @Sendable @MainActor (String) -> Void = { _ in }
    ) async throws -> AuditReport {
        await progressCallback("Looking up app details...")

        guard let app = try await itunesService.lookupById(trackId, country: country) else {
            throw ITunesError.noResults
        }

        // 1. Title Analysis
        await progressCallback("Analyzing title...")
        let titleLength = app.trackName.count
        let titleHasKeywords = keywords.contains { kw in
            app.trackName.lowercased().contains(kw.lowercased())
        }
        var titleScore = 50
        if titleLength <= 30 { titleScore += 20 }
        if titleHasKeywords { titleScore += 30 }
        titleScore = min(100, titleScore)

        let titleAnalysis = AuditReport.TitleAnalysis(
            length: titleLength,
            hasKeywords: titleHasKeywords,
            score: titleScore
        )

        // 2. Rating Health
        await progressCallback("Checking rating health...")
        let ratingCount = app.ratingCount
        let avgRating = app.rating

        let ratingLevel: AuditReport.RatingHealth.Level
        let ratingScore: Int
        switch ratingCount {
        case 0..<50:
            ratingLevel = .critical
            ratingScore = 15
        case 50..<500:
            ratingLevel = .needsWork
            ratingScore = 40
        case 500..<5000:
            ratingLevel = .healthy
            ratingScore = 70
        default:
            ratingLevel = .excellent
            ratingScore = 90
        }

        let ratingHealth = AuditReport.RatingHealth(
            ratingCount: ratingCount,
            averageRating: avgRating,
            level: ratingLevel,
            score: ratingScore
        )

        // 3. Update Recency
        await progressCallback("Checking update recency...")
        var daysSinceUpdate: Int? = nil
        if let releaseDateStr = app.currentVersionReleaseDate {
            let formatter = ISO8601DateFormatter()
            if let releaseDate = formatter.date(from: releaseDateStr) {
                daysSinceUpdate = Calendar.current.dateComponents([.day], from: releaseDate, to: Date()).day
            }
        }

        let isStale = (daysSinceUpdate ?? 999) > 90
        let updateScore: Int
        switch daysSinceUpdate ?? 999 {
        case 0..<14: updateScore = 100
        case 14..<30: updateScore = 85
        case 30..<60: updateScore = 65
        case 60..<90: updateScore = 45
        default: updateScore = 20
        }

        let updateRecency = AuditReport.UpdateRecency(
            daysSinceUpdate: daysSinceUpdate,
            isStale: isStale,
            score: updateScore
        )

        // 4. Competitive Position
        await progressCallback("Analyzing competitive position...")
        let allCompetitors = searchResults.flatMap(\.competitors)
        let avgCompRating: Double
        let avgCompCount: Int
        if allCompetitors.isEmpty {
            avgCompRating = 0
            avgCompCount = 0
        } else {
            avgCompRating = allCompetitors.reduce(0.0) { $0 + $1.averageRating } / Double(allCompetitors.count)
            avgCompCount = allCompetitors.reduce(0) { $0 + $1.ratingCount } / allCompetitors.count
        }

        var posScore = 50
        if avgRating >= avgCompRating { posScore += 25 }
        if ratingCount >= avgCompCount { posScore += 25 }
        posScore = min(100, posScore)

        let competitivePosition = AuditReport.CompetitivePosition(
            avgCompetitorRating: avgCompRating,
            avgCompetitorRatingCount: avgCompCount,
            positionScore: posScore
        )

        // Overall score
        let overall = (titleScore * 25 + ratingScore * 30 + updateScore * 20 + posScore * 25) / 100

        // Recommendations
        var recommendations: [String] = []
        if !titleHasKeywords {
            recommendations.append("Add your main keyword to the app title for better visibility")
        }
        if titleLength > 30 {
            recommendations.append("Shorten your title to 30 characters or less")
        }
        if ratingLevel == .critical {
            recommendations.append("Focus on getting more ratings - consider using SKStoreReviewController")
        }
        if ratingLevel == .needsWork {
            recommendations.append("Increase rating volume by prompting satisfied users for reviews")
        }
        if isStale {
            recommendations.append("Update your app - Apple favors recently updated apps in search")
        }
        if avgRating < 4.0 {
            recommendations.append("Improve app quality to increase average rating above 4.0")
        }
        if avgRating < avgCompRating {
            recommendations.append("Your rating (\(String(format: "%.1f", avgRating))) is below competitor average (\(String(format: "%.1f", avgCompRating)))")
        }

        return AuditReport(
            appName: app.trackName,
            overallScore: overall,
            titleAnalysis: titleAnalysis,
            ratingHealth: ratingHealth,
            updateRecency: updateRecency,
            competitivePosition: competitivePosition,
            recommendations: recommendations
        )
    }
}
