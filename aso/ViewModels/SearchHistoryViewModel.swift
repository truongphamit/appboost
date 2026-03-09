import Foundation
import SwiftData

@Observable
final class SearchHistoryViewModel {
    var results: [SearchResult] = []
    var filterKeyword: String = ""
    var filterCountry: String = ""
    var selectedResult: SearchResult?

    var sortOrder: [KeyPathComparator<SearchResult>] = [
        .init(\.searchedAt, order: .reverse)
    ]

    var filteredResults: [SearchResult] {
        var filtered = results
        if !filterKeyword.isEmpty {
            let term = filterKeyword.lowercased()
            filtered = filtered.filter { $0.keywordText.lowercased().contains(term) }
        }
        if !filterCountry.isEmpty {
            filtered = filtered.filter { $0.country == filterCountry }
        }
        return filtered
    }

    func loadHistory(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<SearchResult>(
            sortBy: [SortDescriptor(\.searchedAt, order: .reverse)]
        )
        results = (try? modelContext.fetch(descriptor)) ?? []
    }

    func deleteResult(_ result: SearchResult, modelContext: ModelContext) {
        modelContext.delete(result)
        try? modelContext.save()
        loadHistory(modelContext: modelContext)
    }

    func clearAll(modelContext: ModelContext) {
        for result in results {
            modelContext.delete(result)
        }
        try? modelContext.save()
        results = []
    }
}
