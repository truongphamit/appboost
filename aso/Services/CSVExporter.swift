import Foundation
import AppKit
import UniformTypeIdentifiers

struct CSVExporter {

    static func exportResults(_ results: [SearchResult]) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "aso_results_\(dateString()).csv"
        panel.title = "Export Search Results"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let header = "Keyword,Country,Popularity,Difficulty,Rank,Downloads/Day Low,Downloads/Day High,Downloads/Month Low,Downloads/Month High,Searched At\n"

        var csv = header
        for result in results {
            let rank = result.appRank.map { String($0) } ?? ""
            let dlLow = result.downloadEstimate.map { String($0.dailyLow) } ?? ""
            let dlHigh = result.downloadEstimate.map { String($0.dailyHigh) } ?? ""
            let mlLow = result.downloadEstimate.map { String($0.monthlyLow) } ?? ""
            let mlHigh = result.downloadEstimate.map { String($0.monthlyHigh) } ?? ""
            let date = result.searchedAt.formatted(date: .numeric, time: .shortened)

            let row = "\(escapeCSV(result.keywordText)),\(result.country),\(result.popularityScore),\(result.difficultyScore),\(rank),\(dlLow),\(dlHigh),\(mlLow),\(mlHigh),\(date)\n"
            csv += row
        }

        try? csv.write(to: url, atomically: true, encoding: .utf8)
    }

    static func exportOpportunityResults(_ results: [AnalysisOutput]) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "aso_opportunities_\(dateString()).csv"
        panel.title = "Export Opportunity Results"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let header = "Keyword,Country,Opportunity,Popularity,Difficulty,Rank,Downloads/Day Low,Downloads/Day High,Top Competitor\n"

        var csv = header
        for result in results {
            let rank = result.appRank.map { String($0) } ?? ""
            let topApp = result.competitors.first?.name ?? ""

            let row = "\(escapeCSV(result.keywordText)),\(result.country),\(result.opportunityScore),\(result.popularityScore),\(result.difficultyScore),\(rank),\(result.downloadEstimate.dailyLow),\(result.downloadEstimate.dailyHigh),\(escapeCSV(topApp))\n"
            csv += row
        }

        try? csv.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func escapeCSV(_ value: String) -> String {
        escapeCSVValue(value)
    }

    static func escapeCSVValue(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return value
    }

    private static func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
