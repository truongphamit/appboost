import Foundation
import SwiftData

@Observable
final class DashboardViewModel {
    var keywordInput: String = ""
    var selectedCountries: Set<Country> = [.us]
    var results: [SearchResult] = []
    var isSearching: Bool = false
    var progressMessage: String = ""
    var errorMessage: String?
    var selectedResult: SearchResult?
    var selectedApp: ASOApp?

    // Sort state
    var sortOrder: [KeyPathComparator<SearchResult>] = [
        .init(\.popularityScore, order: .reverse)
    ]

    private let analysisService = KeywordAnalysisService()

    var keywords: [String] {
        keywordInput
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var canSearch: Bool {
        !keywords.isEmpty && !selectedCountries.isEmpty && !isSearching
    }

    func search(modelContext: ModelContext) async {
        guard canSearch else { return }

        let keywordsToSearch = Array(keywords.prefix(20))
        let countries = Array(selectedCountries).map(\.rawValue)

        isSearching = true
        errorMessage = nil
        results = []

        do {
            let outputs = try await analysisService.analyzeBatch(
                keywords: keywordsToSearch,
                countries: countries,
                trackedAppId: selectedApp?.trackId
            ) { [weak self] message in
                self?.progressMessage = message
            }

            // Convert AnalysisOutput to SwiftData SearchResult on MainActor
            var newResults: [SearchResult] = []
            for output in outputs {
                // Find or create Keyword
                let keywordText = output.keywordText
                let descriptor = FetchDescriptor<Keyword>(
                    predicate: #Predicate { $0.keyword == keywordText }
                )
                let existingKeyword = try modelContext.fetch(descriptor).first

                let keywordModel: Keyword
                if let existing = existingKeyword {
                    keywordModel = existing
                } else {
                    keywordModel = Keyword(keyword: output.keywordText, app: selectedApp)
                    modelContext.insert(keywordModel)
                }

                let searchResult = SearchResult(
                    keyword: keywordModel,
                    keywordText: output.keywordText,
                    popularityScore: output.popularityScore,
                    difficultyScore: output.difficultyScore,
                    difficultyBreakdown: output.difficultyBreakdown,
                    competitorsData: output.competitors,
                    appRank: output.appRank,
                    country: output.country,
                    downloadEstimate: output.downloadEstimate
                )
                modelContext.insert(searchResult)
                newResults.append(searchResult)
            }

            try modelContext.save()
            results = newResults
        } catch {
            errorMessage = error.localizedDescription
        }

        isSearching = false
        progressMessage = ""
    }

    func clearResults() {
        results = []
        selectedResult = nil
    }
}
