import Foundation
import SwiftData
import AppKit
import UniformTypeIdentifiers

struct ImportExportService {
    // MARK: - Import

    static func importKeywordsFromFile(modelContext: ModelContext, app: ASOApp?) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.commaSeparatedText, .plainText]
        panel.allowsMultipleSelection = false
        panel.title = "Import Keywords"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return }

        let keywords: [String]
        if url.pathExtension == "csv" {
            keywords = content.components(separatedBy: CharacterSet.newlines)
                .flatMap { $0.components(separatedBy: ",") }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "\"")) }
                .filter { !$0.isEmpty }
        } else {
            keywords = content.components(separatedBy: CharacterSet.newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }

        for kw in keywords {
            let descriptor = FetchDescriptor<Keyword>(
                predicate: #Predicate { $0.keyword == kw }
            )
            if (try? modelContext.fetch(descriptor))?.isEmpty == true {
                let keyword = Keyword(keyword: kw, app: app)
                modelContext.insert(keyword)
            }
        }
        try? modelContext.save()
    }

    // MARK: - JSON Export/Import

    struct ExportData: Codable {
        let version: Int
        let exportDate: Date
        let apps: [ExportApp]
        let keywords: [ExportKeyword]
        let results: [ExportResult]

        struct ExportApp: Codable {
            let trackId: Int
            let name: String
            let bundleId: String
            let storeUrl: String
            let iconUrl: String
            let sellerName: String
        }

        struct ExportKeyword: Codable {
            let keyword: String
            let appTrackId: Int?
        }

        struct ExportResult: Codable {
            let keywordText: String
            let popularityScore: Int
            let difficultyScore: Int
            let country: String
            let searchedAt: Date
            let appRank: Int?
        }
    }

    static func exportJSON(modelContext: ModelContext) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "aso_backup_\(dateString()).json"
        panel.title = "Export Full Backup"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let apps = (try? modelContext.fetch(FetchDescriptor<ASOApp>())) ?? []
        let keywords = (try? modelContext.fetch(FetchDescriptor<Keyword>())) ?? []
        let results = (try? modelContext.fetch(FetchDescriptor<SearchResult>())) ?? []

        let exportData = ExportData(
            version: 1,
            exportDate: Date(),
            apps: apps.map { ExportData.ExportApp(trackId: $0.trackId, name: $0.name, bundleId: $0.bundleId, storeUrl: $0.storeUrl, iconUrl: $0.iconUrl, sellerName: $0.sellerName) },
            keywords: keywords.map { ExportData.ExportKeyword(keyword: $0.keyword, appTrackId: $0.app?.trackId) },
            results: results.map { ExportData.ExportResult(keywordText: $0.keywordText, popularityScore: $0.popularityScore, difficultyScore: $0.difficultyScore, country: $0.country, searchedAt: $0.searchedAt, appRank: $0.appRank) }
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        if let data = try? encoder.encode(exportData) {
            try? data.write(to: url)
        }
    }

    static func importJSON(modelContext: ModelContext) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.title = "Import Backup"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url) else { return }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        guard let exportData = try? decoder.decode(ExportData.self, from: data) else { return }

        // Import apps
        for appData in exportData.apps {
            let descriptor = FetchDescriptor<ASOApp>(predicate: #Predicate { $0.trackId == appData.trackId })
            if (try? modelContext.fetch(descriptor))?.isEmpty == true {
                let app = ASOApp(trackId: appData.trackId, name: appData.name, bundleId: appData.bundleId, storeUrl: appData.storeUrl, iconUrl: appData.iconUrl, sellerName: appData.sellerName)
                modelContext.insert(app)
            }
        }

        // Import keywords
        for kwData in exportData.keywords {
            let kw = kwData.keyword
            let descriptor = FetchDescriptor<Keyword>(predicate: #Predicate { $0.keyword == kw })
            if (try? modelContext.fetch(descriptor))?.isEmpty == true {
                var app: ASOApp? = nil
                if let trackId = kwData.appTrackId {
                    let appDescriptor = FetchDescriptor<ASOApp>(predicate: #Predicate { $0.trackId == trackId })
                    app = try? modelContext.fetch(appDescriptor).first
                }
                let keyword = Keyword(keyword: kwData.keyword, app: app)
                modelContext.insert(keyword)
            }
        }

        try? modelContext.save()
    }

    // MARK: - Enhanced CSV

    static func exportEnhancedCSV(results: [SearchResult], columns: Set<String>) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "aso_enhanced_\(dateString()).csv"
        panel.title = "Export Enhanced CSV"

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let allColumns = ["Keyword", "Country", "Popularity", "Difficulty", "Opportunity", "Rank", "Downloads/Day Low", "Downloads/Day High", "Downloads/Month Low", "Downloads/Month High", "Top Competitor", "Searched At"]

        let selectedCols = allColumns.filter { columns.contains($0) }
        var csv = selectedCols.joined(separator: ",") + "\n"

        for result in results {
            var row: [String] = []
            for col in selectedCols {
                switch col {
                case "Keyword": row.append(CSVExporter.escapeCSVValue(result.keywordText))
                case "Country": row.append(result.country)
                case "Popularity": row.append("\(result.popularityScore)")
                case "Difficulty": row.append("\(result.difficultyScore)")
                case "Opportunity":
                    let opp = Int(Double(result.popularityScore) * 0.6 + Double(100 - result.difficultyScore) * 0.4)
                    row.append("\(opp)")
                case "Rank": row.append(result.appRank.map { "\($0)" } ?? "")
                case "Downloads/Day Low": row.append(result.downloadEstimate.map { "\($0.dailyLow)" } ?? "")
                case "Downloads/Day High": row.append(result.downloadEstimate.map { "\($0.dailyHigh)" } ?? "")
                case "Downloads/Month Low": row.append(result.downloadEstimate.map { "\($0.monthlyLow)" } ?? "")
                case "Downloads/Month High": row.append(result.downloadEstimate.map { "\($0.monthlyHigh)" } ?? "")
                case "Top Competitor": row.append(CSVExporter.escapeCSVValue(result.competitorsData.first?.name ?? ""))
                case "Searched At": row.append(result.searchedAt.formatted(date: .numeric, time: .shortened))
                default: row.append("")
                }
            }
            csv += row.joined(separator: ",") + "\n"
        }

        try? csv.write(to: url, atomically: true, encoding: .utf8)
    }

    private static func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
