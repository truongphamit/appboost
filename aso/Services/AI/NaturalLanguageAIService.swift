import Foundation
import NaturalLanguage

struct NaturalLanguageAIService {
    // MARK: - Synonym Discovery

    static func findSynonyms(for word: String, language: NLLanguage = .english, maxCount: Int = 10) -> [(word: String, distance: Double)] {
        guard let embedding = NLEmbedding.wordEmbedding(for: language) else { return [] }

        var results: [(word: String, distance: Double)] = []

        embedding.enumerateNeighbors(for: word.lowercased(), maximumCount: maxCount) { neighbor, distance in
            results.append((word: neighbor, distance: distance))
            return true
        }

        return results
    }

    // MARK: - Keyword Clustering

    static func clusterKeywords(_ keywords: [String], language: NLLanguage = .english) -> [[String]] {
        guard let embedding = NLEmbedding.wordEmbedding(for: language) else {
            return [keywords]
        }

        let threshold = 0.5
        var clusters: [[String]] = []
        var assigned = Set<Int>()

        for i in 0..<keywords.count {
            guard !assigned.contains(i) else { continue }

            var cluster = [keywords[i]]
            assigned.insert(i)

            for j in (i + 1)..<keywords.count {
                guard !assigned.contains(j) else { continue }

                // Calculate similarity between keyword phrases
                let words1 = keywords[i].lowercased().split(separator: " ").map(String.init)
                let words2 = keywords[j].lowercased().split(separator: " ").map(String.init)

                var maxSimilarity = 0.0
                for w1 in words1 {
                    for w2 in words2 {
                        let distance = embedding.distance(between: w1, and: w2)
                        let similarity = max(0, 1.0 - distance)
                        maxSimilarity = max(maxSimilarity, similarity)
                    }
                }

                if maxSimilarity >= threshold {
                    cluster.append(keywords[j])
                    assigned.insert(j)
                }
            }

            clusters.append(cluster)
        }

        return clusters.sorted { $0.count > $1.count }
    }

    // MARK: - Keyword Extraction from Text

    static func extractKeywords(from text: String, topN: Int = 20) -> [(keyword: String, count: Int)] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = text

        var wordCounts: [String: Int] = [:]
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther]

        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: options) { tag, range in
            guard let tag = tag else { return true }
            if tag == .noun || tag == .adjective || tag == .verb {
                let word = String(text[range]).lowercased()
                if word.count > 2 {
                    wordCounts[word, default: 0] += 1
                }
            }
            return true
        }

        // Also extract bigrams
        let words = text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { $0.count > 2 }
        for i in 0..<max(0, words.count - 1) {
            let bigram = "\(words[i]) \(words[i + 1])"
            wordCounts[bigram, default: 0] += 1
        }

        return wordCounts
            .sorted { $0.value > $1.value }
            .prefix(topN)
            .map { (keyword: $0.key, count: $0.value) }
    }

    // MARK: - Competitor Description Mining

    static func mineCompetitorDescriptions(_ descriptions: [String], topN: Int = 30) -> [(keyword: String, frequency: Int)] {
        var allCounts: [String: Int] = [:]

        for description in descriptions {
            let keywords = extractKeywords(from: description, topN: 50)
            for kw in keywords {
                allCounts[kw.keyword, default: 0] += kw.count
            }
        }

        // Filter common English stop words
        let stopWords: Set<String> = ["the", "and", "for", "with", "your", "this", "that", "from", "have", "are", "was", "were", "will", "can", "all", "not", "you", "but", "our", "has", "more", "app", "use", "new"]

        return allCounts
            .filter { !stopWords.contains($0.key) }
            .sorted { $0.value > $1.value }
            .prefix(topN)
            .map { (keyword: $0.key, frequency: $0.value) }
    }

    // MARK: - Semantic Similarity

    static func semanticSimilarity(between word1: String, and word2: String, language: NLLanguage = .english) -> Double? {
        guard let embedding = NLEmbedding.wordEmbedding(for: language) else { return nil }
        let distance = embedding.distance(between: word1.lowercased(), and: word2.lowercased())
        return max(0, 1.0 - distance)
    }
}
