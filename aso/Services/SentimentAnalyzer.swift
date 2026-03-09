import Foundation
import NaturalLanguage

struct SentimentResult: Identifiable {
    let id = UUID()
    let reviewId: String
    let title: String
    let content: String
    let rating: Int
    let sentiment: Sentiment
    let sentimentScore: Double
    let keywords: [String]

    enum Sentiment: String {
        case positive = "Positive"
        case negative = "Negative"
        case neutral = "Neutral"

        var icon: String {
            switch self {
            case .positive: "hand.thumbsup.fill"
            case .negative: "hand.thumbsdown.fill"
            case .neutral: "minus.circle.fill"
            }
        }
    }
}

struct SentimentAnalyzer {
    static func analyze(reviews: [ReviewFetchService.Review]) -> [SentimentResult] {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])

        return reviews.map { review in
            let text = "\(review.title) \(review.content)"
            tagger.string = text

            let (sentimentTag, _) = tagger.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore)
            let score = Double(sentimentTag?.rawValue ?? "0") ?? 0

            let sentiment: SentimentResult.Sentiment
            if score > 0.1 {
                sentiment = .positive
            } else if score < -0.1 {
                sentiment = .negative
            } else {
                sentiment = .neutral
            }

            let keywords = extractKeywords(from: text)

            return SentimentResult(
                reviewId: review.id,
                title: review.title,
                content: review.content,
                rating: review.rating,
                sentiment: sentiment,
                sentimentScore: score,
                keywords: keywords
            )
        }
    }

    static func extractKeywords(from text: String) -> [String] {
        let tagger = NLTagger(tagSchemes: [.lexicalClass])
        tagger.string = text

        var keywords: [String] = []
        let options: NLTagger.Options = [.omitPunctuation, .omitWhitespace, .omitOther]

        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: options) { tag, range in
            if let tag = tag, (tag == .noun || tag == .adjective) {
                let word = String(text[range]).lowercased()
                if word.count > 2 {
                    keywords.append(word)
                }
            }
            return true
        }

        // Count and return top keywords
        var counts: [String: Int] = [:]
        for kw in keywords {
            counts[kw, default: 0] += 1
        }

        return counts.sorted { $0.value > $1.value }
            .prefix(10)
            .map(\.key)
    }

    static func aggregateKeywords(results: [SentimentResult]) -> [(keyword: String, count: Int, avgSentiment: Double)] {
        var keywordData: [String: (count: Int, totalSentiment: Double)] = [:]

        for result in results {
            for kw in result.keywords {
                let existing = keywordData[kw] ?? (0, 0)
                keywordData[kw] = (existing.count + 1, existing.totalSentiment + result.sentimentScore)
            }
        }

        return keywordData.map { kw, data in
            (keyword: kw, count: data.count, avgSentiment: data.totalSentiment / Double(data.count))
        }
        .sorted { $0.count > $1.count }
    }
}
