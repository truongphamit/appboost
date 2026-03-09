import Foundation

/// Sendable output that bridges between actor services and MainActor ViewModels
nonisolated struct AnalysisOutput: Sendable, Identifiable {
    let id = UUID()
    let keywordText: String
    let country: String
    let popularityScore: Int
    let difficultyScore: Int
    let difficultyBreakdown: DifficultyBreakdown
    let competitors: [CompetitorInfo]
    let appRank: Int?
    let downloadEstimate: DownloadEstimate
}

actor KeywordAnalysisService {
    private let itunesService = ITunesSearchService()
    private let popularityEstimator = PopularityEstimator()
    private let difficultyCalculator = DifficultyCalculator()
    private let downloadEstimator = DownloadEstimatorService()

    func analyze(
        keyword: String,
        country: String,
        trackedAppId: Int? = nil,
        progressCallback: @Sendable @MainActor (String) -> Void = { _ in }
    ) async throws -> AnalysisOutput {
        await progressCallback("Searching '\(keyword)' in \(country)...")

        let results = try await itunesService.searchApps(term: keyword, country: country, limit: 50)

        await progressCallback("Analyzing popularity...")

        let popularityInput = PopularityEstimator.Input(
            results: results,
            keyword: keyword,
            resultCount: results.count
        )
        let popularity = popularityEstimator.estimate(popularityInput)

        await progressCallback("Calculating difficulty...")

        let difficultyInput = DifficultyCalculator.Input(
            results: results,
            keyword: keyword
        )
        let difficulty = difficultyCalculator.calculate(difficultyInput)

        // Find app rank if tracking
        var appRank: Int? = nil
        if let trackId = trackedAppId {
            appRank = results.firstIndex(where: { $0.trackId == trackId }).map { $0 + 1 }
        }

        // Build competitors list (top 10)
        let competitors = results.prefix(10).enumerated().map { index, app in
            CompetitorInfo(
                trackId: app.trackId,
                name: app.trackName,
                bundleId: app.bundleId,
                sellerName: app.sellerName,
                averageRating: app.rating,
                ratingCount: app.ratingCount,
                price: app.price ?? 0,
                iconUrl: app.iconUrl,
                storeUrl: app.trackViewUrl,
                position: index + 1
            )
        }

        // Download estimate
        let downloadEstimate = downloadEstimator.estimate(
            popularityScore: popularity.score,
            difficultyScore: difficulty.totalScore,
            appRank: appRank
        )

        return AnalysisOutput(
            keywordText: keyword,
            country: country,
            popularityScore: popularity.score,
            difficultyScore: difficulty.totalScore,
            difficultyBreakdown: difficulty,
            competitors: competitors,
            appRank: appRank,
            downloadEstimate: downloadEstimate
        )
    }

    /// Analyze one keyword across multiple countries
    func analyzeMultiCountry(
        keyword: String,
        countries: [String],
        trackedAppId: Int? = nil,
        progressCallback: @Sendable @MainActor (String) -> Void = { _ in }
    ) async throws -> [AnalysisOutput] {
        var results: [AnalysisOutput] = []
        for country in countries {
            let output = try await analyze(
                keyword: keyword,
                country: country,
                trackedAppId: trackedAppId,
                progressCallback: progressCallback
            )
            results.append(output)
        }
        return results
    }

    /// Analyze multiple keywords across multiple countries (sequential to respect rate limits)
    func analyzeBatch(
        keywords: [String],
        countries: [String],
        trackedAppId: Int? = nil,
        progressCallback: @Sendable @MainActor (String) -> Void = { _ in }
    ) async throws -> [AnalysisOutput] {
        var results: [AnalysisOutput] = []
        for keyword in keywords {
            for country in countries {
                let output = try await analyze(
                    keyword: keyword,
                    country: country,
                    trackedAppId: trackedAppId,
                    progressCallback: progressCallback
                )
                results.append(output)
            }
        }
        return results
    }
}
