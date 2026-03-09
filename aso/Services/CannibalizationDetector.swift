import Foundation

struct CannibalizationResult: Identifiable {
    let id = UUID()
    let keyword1: String
    let keyword2: String
    let overlapPercentage: Double
    let sharedCompetitors: [String]
    let recommendation: Recommendation

    enum Recommendation {
        case keepFirst
        case keepSecond
        case keepBoth

        var description: String {
            switch self {
            case .keepFirst: "Keep first keyword (higher opportunity)"
            case .keepSecond: "Keep second keyword (higher opportunity)"
            case .keepBoth: "Low overlap - keep both"
            }
        }
    }
}

struct CannibalizationDetector {
    static func detect(
        results: [SearchResult],
        threshold: Double = 0.7
    ) -> [CannibalizationResult] {
        // Group results by keyword
        var keywordCompetitors: [String: Set<Int>] = [:]
        var keywordOpportunity: [String: Int] = [:]
        var keywordCompetitorNames: [String: [String]] = [:]

        for result in results {
            let kw = result.keywordText
            let competitorIds = Set(result.competitorsData.map(\.trackId))
            let existing = keywordCompetitors[kw] ?? Set()
            keywordCompetitors[kw] = existing.union(competitorIds)

            let names = result.competitorsData.map(\.name)
            keywordCompetitorNames[kw] = names

            let opp = Int(Double(result.popularityScore) * 0.6 + Double(100 - result.difficultyScore) * 0.4)
            keywordOpportunity[kw] = max(keywordOpportunity[kw] ?? 0, opp)
        }

        let keywords = Array(keywordCompetitors.keys).sorted()
        var cannibalized: [CannibalizationResult] = []

        for i in 0..<keywords.count {
            for j in (i + 1)..<keywords.count {
                let kw1 = keywords[i]
                let kw2 = keywords[j]
                guard let set1 = keywordCompetitors[kw1],
                      let set2 = keywordCompetitors[kw2],
                      !set1.isEmpty, !set2.isEmpty else { continue }

                let intersection = set1.intersection(set2)
                let union = set1.union(set2)
                let jaccard = Double(intersection.count) / Double(union.count)

                let sharedNames = keywordCompetitorNames[kw1]?.filter { name in
                    keywordCompetitorNames[kw2]?.contains(name) == true
                } ?? []

                let recommendation: CannibalizationResult.Recommendation
                if jaccard < threshold {
                    recommendation = .keepBoth
                } else {
                    let opp1 = keywordOpportunity[kw1] ?? 0
                    let opp2 = keywordOpportunity[kw2] ?? 0
                    recommendation = opp1 >= opp2 ? .keepFirst : .keepSecond
                }

                if jaccard >= threshold * 0.5 {
                    cannibalized.append(CannibalizationResult(
                        keyword1: kw1,
                        keyword2: kw2,
                        overlapPercentage: jaccard * 100,
                        sharedCompetitors: sharedNames,
                        recommendation: recommendation
                    ))
                }
            }
        }

        return cannibalized.sorted { $0.overlapPercentage > $1.overlapPercentage }
    }
}
