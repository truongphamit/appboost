import Foundation
import NaturalLanguage

actor KeywordSuggestionService {
    private let itunesService = ITunesSearchService()

    struct SuggestionOutput: Sendable, Identifiable {
        let id = UUID()
        let keyword: String
        let relevanceScore: Double
        let source: String
    }

    func suggest(
        for keyword: String,
        country: String = "US",
        progressCallback: @Sendable @MainActor (String) -> Void = { _ in }
    ) async throws -> [SuggestionOutput] {
        await progressCallback("Mining competitor titles for '\(keyword)'...")

        let results = try await itunesService.searchApps(term: keyword, country: country, limit: 20)

        // 1. Competitor title mining - extract bigrams/trigrams
        var ngramCounts: [String: Int] = [:]
        for app in results {
            let title = app.trackName.lowercased()
            let words = title.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty && $0.count > 1 }

            // Bigrams
            for i in 0..<max(0, words.count - 1) {
                let bigram = "\(words[i]) \(words[i + 1])"
                if bigram.lowercased() != keyword.lowercased() {
                    ngramCounts[bigram, default: 0] += 1
                }
            }

            // Trigrams
            for i in 0..<max(0, words.count - 2) {
                let trigram = "\(words[i]) \(words[i + 1]) \(words[i + 2])"
                if trigram.lowercased() != keyword.lowercased() {
                    ngramCounts[trigram, default: 0] += 1
                }
            }

            // Individual words (less common ones)
            for word in words {
                if word.count > 3 && word.lowercased() != keyword.lowercased() {
                    ngramCounts[word, default: 0] += 1
                }
            }
        }

        // Filter to ngrams appearing in 2+ apps
        let frequentNgrams = ngramCounts.filter { $0.value >= 2 }
            .sorted { $0.value > $1.value }
            .prefix(20)

        var suggestions: [SuggestionOutput] = frequentNgrams.map { ngram, count in
            let relevance = min(1.0, Double(count) / Double(max(results.count, 1)))
            return SuggestionOutput(keyword: ngram, relevanceScore: relevance, source: "competitor_mining")
        }

        // 2. NaturalLanguage synonyms (on-device)
        await progressCallback("Finding related words using AI...")

        if let embedding = NLEmbedding.wordEmbedding(for: .english) {
            let words = keyword.lowercased().split(separator: " ").map(String.init)
            for word in words {
                embedding.enumerateNeighbors(for: word, maximumCount: 5) { neighbor, distance in
                    let relevance = max(0, 1.0 - distance)
                    if relevance > 0.3 && neighbor != word {
                        suggestions.append(SuggestionOutput(
                            keyword: neighbor,
                            relevanceScore: relevance,
                            source: "nl_embedding"
                        ))
                    }
                    return true
                }
            }
        }

        // Deduplicate and sort by relevance
        var seen = Set<String>()
        suggestions = suggestions.filter { s in
            let key = s.keyword.lowercased()
            guard !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
        suggestions.sort { $0.relevanceScore > $1.relevanceScore }

        return Array(suggestions.prefix(30))
    }
}
