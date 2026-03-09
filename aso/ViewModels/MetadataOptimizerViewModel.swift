import Foundation
import SwiftData

@Observable
final class MetadataOptimizerViewModel {
    var title: String = ""
    var subtitle: String = ""
    var keywordField: String = ""
    var selectedApp: ASOApp?
    var validation: MetadataValidation?
    var history: [AppMetadata] = []
    var notes: String = ""

    var trackedKeywords: [String] {
        guard let app = selectedApp else { return [] }
        return app.keywords.map(\.keyword)
    }

    func validate(searchResults: [SearchResult] = []) {
        var opportunities: [String: Int] = [:]
        for result in searchResults {
            let opp = Int(Double(result.popularityScore) * 0.6 + Double(100 - result.difficultyScore) * 0.4)
            let existing = opportunities[result.keywordText] ?? 0
            opportunities[result.keywordText] = max(existing, opp)
        }

        validation = MetadataValidator.validate(
            title: title,
            subtitle: subtitle,
            keywordField: keywordField,
            trackedKeywords: trackedKeywords,
            keywordOpportunities: opportunities
        )
    }

    func saveVersion(modelContext: ModelContext) {
        let nextVersion = (history.map(\.version).max() ?? 0) + 1
        let metadata = AppMetadata(
            app: selectedApp,
            title: title,
            subtitle: subtitle,
            keywordField: keywordField,
            version: nextVersion,
            notes: notes
        )
        modelContext.insert(metadata)
        try? modelContext.save()
        loadHistory(modelContext: modelContext)
    }

    func loadHistory(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<AppMetadata>(
            sortBy: [SortDescriptor(\.version, order: .reverse)]
        )
        history = (try? modelContext.fetch(descriptor)) ?? []
    }

    func loadVersion(_ metadata: AppMetadata) {
        title = metadata.title
        subtitle = metadata.subtitle
        keywordField = metadata.keywordField
        notes = metadata.notes
    }
}
