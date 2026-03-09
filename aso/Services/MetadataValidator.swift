import Foundation

struct MetadataValidation {
    let duplicateWords: [String]
    let titleOverLimit: Bool
    let subtitleOverLimit: Bool
    let keywordFieldOverLimit: Bool
    let coveredKeywords: [String]
    let uncoveredKeywords: [String]
    let highOpportunityUncovered: [String]
    let score: Int

    var issues: [String] {
        var result: [String] = []
        if titleOverLimit {
            result.append("Title exceeds \(AppMetadata.titleLimit) characters")
        }
        if subtitleOverLimit {
            result.append("Subtitle exceeds \(AppMetadata.subtitleLimit) characters")
        }
        if keywordFieldOverLimit {
            result.append("Keyword field exceeds \(AppMetadata.keywordFieldLimit) characters")
        }
        if !duplicateWords.isEmpty {
            result.append("Duplicate words across fields: \(duplicateWords.joined(separator: ", "))")
        }
        return result
    }
}

struct MetadataValidator {
    static func validate(
        title: String,
        subtitle: String,
        keywordField: String,
        trackedKeywords: [String] = [],
        keywordOpportunities: [String: Int] = [:]
    ) -> MetadataValidation {
        let titleWords = extractWords(from: title)
        let subtitleWords = extractWords(from: subtitle)
        let keywordWords = extractWords(from: keywordField)

        // Find duplicates across fields
        let titleSet = Set(titleWords)
        let subtitleSet = Set(subtitleWords)
        let keywordSet = Set(keywordWords)

        var duplicates = Set<String>()
        duplicates.formUnion(titleSet.intersection(subtitleSet))
        duplicates.formUnion(titleSet.intersection(keywordSet))
        duplicates.formUnion(subtitleSet.intersection(keywordSet))

        // Check coverage of tracked keywords
        let allMetadataText = "\(title) \(subtitle) \(keywordField)".lowercased()
        var covered: [String] = []
        var uncovered: [String] = []
        for kw in trackedKeywords {
            if allMetadataText.contains(kw.lowercased()) {
                covered.append(kw)
            } else {
                uncovered.append(kw)
            }
        }

        // High opportunity uncovered
        let highOpp = uncovered.filter { kw in
            (keywordOpportunities[kw] ?? 0) >= 60
        }.sorted { (keywordOpportunities[$0] ?? 0) > (keywordOpportunities[$1] ?? 0) }

        // Score calculation
        var score = 100
        if title.count > AppMetadata.titleLimit { score -= 15 }
        if subtitle.count > AppMetadata.subtitleLimit { score -= 15 }
        if keywordField.count > AppMetadata.keywordFieldLimit { score -= 15 }
        score -= min(30, duplicates.count * 10)
        if !trackedKeywords.isEmpty {
            let coverageRate = Double(covered.count) / Double(trackedKeywords.count)
            score -= Int((1.0 - coverageRate) * 25)
        }
        score = max(0, min(100, score))

        return MetadataValidation(
            duplicateWords: duplicates.sorted(),
            titleOverLimit: title.count > AppMetadata.titleLimit,
            subtitleOverLimit: subtitle.count > AppMetadata.subtitleLimit,
            keywordFieldOverLimit: keywordField.count > AppMetadata.keywordFieldLimit,
            coveredKeywords: covered,
            uncoveredKeywords: uncovered,
            highOpportunityUncovered: highOpp,
            score: score
        )
    }

    private static func extractWords(from text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && $0.count > 1 }
    }
}
