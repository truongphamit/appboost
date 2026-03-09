import Foundation

struct KeywordPlacement: Identifiable {
    let id = UUID()
    let keyword: String
    let titlePercentage: Double
    let subtitlePercentage: Double
    let descriptionPercentage: Double
    let recommendation: PlacementRecommendation
    let topAppsWithKeywordInTitle: Int
    let totalTopApps: Int

    enum PlacementRecommendation: String {
        case title = "Place in Title"
        case subtitle = "Place in Subtitle"
        case keywordField = "Place in Keyword Field"

        var detail: String {
            switch self {
            case .title: "Most top apps include this keyword in their title - high importance"
            case .subtitle: "Some top apps use this in subtitle - moderate importance"
            case .keywordField: "Rarely in titles - keyword field is sufficient"
            }
        }
    }
}

struct RelevanceAnalyzer {
    static func analyze(keyword: String, competitors: [CompetitorInfo]) -> KeywordPlacement {
        let kw = keyword.lowercased()
        let total = min(competitors.count, 10)
        guard total > 0 else {
            return KeywordPlacement(
                keyword: keyword,
                titlePercentage: 0,
                subtitlePercentage: 0,
                descriptionPercentage: 0,
                recommendation: .keywordField,
                topAppsWithKeywordInTitle: 0,
                totalTopApps: 0
            )
        }

        let titleMatches = competitors.prefix(10).filter {
            $0.name.lowercased().contains(kw)
        }.count

        let titlePct = Double(titleMatches) / Double(total) * 100

        let recommendation: KeywordPlacement.PlacementRecommendation
        if titlePct >= 60 {
            recommendation = .title
        } else if titlePct >= 30 {
            recommendation = .subtitle
        } else {
            recommendation = .keywordField
        }

        return KeywordPlacement(
            keyword: keyword,
            titlePercentage: titlePct,
            subtitlePercentage: max(0, 100 - titlePct) * 0.4,
            descriptionPercentage: 100,
            recommendation: recommendation,
            topAppsWithKeywordInTitle: titleMatches,
            totalTopApps: total
        )
    }

    static func analyzeAll(results: [SearchResult]) -> [KeywordPlacement] {
        var seen = Set<String>()
        var placements: [KeywordPlacement] = []

        for result in results {
            let kw = result.keywordText
            guard !seen.contains(kw) else { continue }
            seen.insert(kw)

            let placement = analyze(keyword: kw, competitors: result.competitorsData)
            placements.append(placement)
        }

        return placements.sorted { $0.titlePercentage > $1.titlePercentage }
    }
}
