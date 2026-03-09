import Foundation
import SwiftData

@Observable
final class KeywordSuggestionsViewModel {
    var sourceKeyword: String = ""
    var selectedCountry: Country = .us
    var suggestions: [KeywordSuggestionService.SuggestionOutput] = []
    var isSearching = false
    var progressMessage: String = ""
    var errorMessage: String?

    private let suggestionService = KeywordSuggestionService()

    var canSearch: Bool {
        !sourceKeyword.trimmingCharacters(in: .whitespaces).isEmpty && !isSearching
    }

    func search() async {
        guard canSearch else { return }
        isSearching = true
        errorMessage = nil
        suggestions = []

        do {
            suggestions = try await suggestionService.suggest(
                for: sourceKeyword.trimmingCharacters(in: .whitespaces),
                country: selectedCountry.rawValue
            ) { [weak self] message in
                self?.progressMessage = message
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isSearching = false
        progressMessage = ""
    }
}
