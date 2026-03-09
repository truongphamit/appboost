import Foundation
import SwiftData

@Observable
final class OpportunityFinderViewModel {
    var keyword: String = ""
    var results: [AnalysisOutput] = []
    var isSearching = false
    var progressMessage: String = ""
    var errorMessage: String?
    var selectedApp: ASOApp?

    var sortOrder: [KeyPathComparator<AnalysisOutput>] = [
        .init(\.opportunityScore, order: .reverse)
    ]

    private let analysisService = KeywordAnalysisService()

    var canSearch: Bool {
        !keyword.trimmingCharacters(in: .whitespaces).isEmpty && !isSearching
    }

    func search() async {
        guard canSearch else { return }

        isSearching = true
        errorMessage = nil
        results = []

        let countries = Country.allCases.map(\.rawValue)

        do {
            results = try await analysisService.analyzeMultiCountry(
                keyword: keyword.trimmingCharacters(in: .whitespaces),
                countries: countries,
                trackedAppId: selectedApp?.trackId
            ) { [weak self] message in
                self?.progressMessage = message
            }
            results.sort(using: sortOrder)
        } catch {
            errorMessage = error.localizedDescription
        }

        isSearching = false
        progressMessage = ""
    }
}

extension AnalysisOutput {
    var opportunityScore: Int {
        // High popularity + low difficulty = best opportunity
        let raw = Double(popularityScore) * 0.6 + Double(100 - difficultyScore) * 0.4
        return max(1, min(100, Int(raw)))
    }
}
