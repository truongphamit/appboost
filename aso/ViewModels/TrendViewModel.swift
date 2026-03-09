import Foundation
import SwiftData

struct TrendDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
    let keyword: String
}

struct TrendDelta {
    let current: Int
    let previous: Int?

    var change: Int? {
        guard let prev = previous else { return nil }
        return current - prev
    }

    var changeText: String {
        guard let c = change else { return "" }
        if c > 0 { return "+\(c)" }
        if c < 0 { return "\(c)" }
        return "0"
    }

    var isPositive: Bool { (change ?? 0) > 0 }
    var isNegative: Bool { (change ?? 0) < 0 }
}

@Observable
final class TrendViewModel {
    var selectedKeywords: Set<String> = []
    var availableKeywords: [String] = []
    var trendType: TrendType = .popularity
    var timeRange: TimeRange = .month

    var popularityData: [TrendDataPoint] = []
    var difficultyData: [TrendDataPoint] = []
    var deltas: [String: TrendDelta] = [:]

    enum TrendType: String, CaseIterable {
        case popularity = "Popularity"
        case difficulty = "Difficulty"
        case opportunity = "Opportunity"
        case downloads = "Downloads"
    }

    enum TimeRange: String, CaseIterable {
        case week = "7 Days"
        case month = "30 Days"
        case quarter = "90 Days"
        case all = "All Time"

        var days: Int {
            switch self {
            case .week: 7
            case .month: 30
            case .quarter: 90
            case .all: 3650
            }
        }
    }

    func loadData(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<SearchResult>(
            sortBy: [SortDescriptor(\.searchedAt)]
        )
        guard let allResults = try? modelContext.fetch(descriptor) else { return }

        // Get available keywords
        availableKeywords = Array(Set(allResults.map(\.keywordText))).sorted()

        if selectedKeywords.isEmpty, let first = availableKeywords.first {
            selectedKeywords = [first]
        }

        let cutoffDate = Calendar.current.date(byAdding: .day, value: -timeRange.days, to: Date()) ?? .distantPast

        let filtered = allResults.filter {
            selectedKeywords.contains($0.keywordText) && $0.searchedAt >= cutoffDate
        }

        // Build trend data points
        popularityData = filtered.map {
            TrendDataPoint(date: $0.searchedAt, value: Double($0.popularityScore), keyword: $0.keywordText)
        }
        difficultyData = filtered.map {
            TrendDataPoint(date: $0.searchedAt, value: Double($0.difficultyScore), keyword: $0.keywordText)
        }

        // Calculate deltas (7 day comparison)
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()

        for kw in selectedKeywords {
            let kwResults = filtered.filter { $0.keywordText == kw }.sorted { $0.searchedAt > $1.searchedAt }
            guard let latest = kwResults.first else { continue }

            let older = kwResults.first { $0.searchedAt <= sevenDaysAgo }
            let currentValue: Int
            let previousValue: Int?

            switch trendType {
            case .popularity:
                currentValue = latest.popularityScore
                previousValue = older?.popularityScore
            case .difficulty:
                currentValue = latest.difficultyScore
                previousValue = older?.difficultyScore
            case .opportunity:
                currentValue = Int(Double(latest.popularityScore) * 0.6 + Double(100 - latest.difficultyScore) * 0.4)
                previousValue = older.map { Int(Double($0.popularityScore) * 0.6 + Double(100 - $0.difficultyScore) * 0.4) }
            case .downloads:
                currentValue = latest.downloadEstimate?.dailyHigh ?? 0
                previousValue = older?.downloadEstimate?.dailyHigh
            }

            deltas[kw] = TrendDelta(current: currentValue, previous: previousValue)
        }
    }

    var currentData: [TrendDataPoint] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -timeRange.days, to: Date()) ?? .distantPast
        switch trendType {
        case .popularity: return popularityData.filter { $0.date >= cutoff }
        case .difficulty: return difficultyData.filter { $0.date >= cutoff }
        case .opportunity:
            return popularityData.filter { $0.date >= cutoff }.map { point in
                // Find matching difficulty
                let diff = difficultyData.first { d in d.keyword == point.keyword && d.date == point.date }?.value ?? 50
                let opp = point.value * 0.6 + (100 - diff) * 0.4
                return TrendDataPoint(date: point.date, value: opp, keyword: point.keyword)
            }
        case .downloads:
            return [] // Downloads don't have fine-grained time data
        }
    }
}
