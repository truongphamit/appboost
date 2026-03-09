import SwiftUI

struct KeywordSuggestionsView: View {
    @State private var viewModel = KeywordSuggestionsViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Input
            HStack(spacing: 12) {
                TextField("Enter a seed keyword", text: $viewModel.sourceKeyword)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 300)
                    .onSubmit { Task { await viewModel.search() } }

                Picker("Country", selection: $viewModel.selectedCountry) {
                    ForEach(Country.allCases) { country in
                        Text(country.label).tag(country)
                    }
                }
                .frame(width: 180)

                Button("Find Suggestions") {
                    Task { await viewModel.search() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canSearch)

                Spacer()
            }
            .padding()

            Divider()

            if let error = viewModel.errorMessage {
                ErrorBannerView(message: error, onDismiss: {
                    viewModel.errorMessage = nil
                }, onRetry: {
                    Task { await viewModel.search() }
                })
                .padding(.horizontal)
                .padding(.top, 8)
            }

            if viewModel.isSearching {
                Spacer()
                LoadingOverlay(message: viewModel.progressMessage)
                Spacer()
            } else if viewModel.suggestions.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Keyword Suggestions",
                    subtitle: "Enter a seed keyword to discover related keywords from competitor titles and AI analysis",
                    systemImage: "lightbulb"
                )
                Spacer()
            } else {
                suggestionsTable
            }
        }
        .navigationTitle("Keyword Suggestions")
    }

    private var suggestionsTable: some View {
        Table(viewModel.suggestions) {
            TableColumn("Keyword") { (s: KeywordSuggestionService.SuggestionOutput) in
                Text(s.keyword)
                    .fontWeight(.medium)
            }
            .width(min: 150, ideal: 250)

            TableColumn("Relevance") { (s: KeywordSuggestionService.SuggestionOutput) in
                HStack(spacing: 4) {
                    ProgressView(value: s.relevanceScore, total: 1.0)
                        .frame(width: 60)
                    Text("\(Int(s.relevanceScore * 100))%")
                        .font(.caption.monospacedDigit())
                }
            }
            .width(120)

            TableColumn("Source") { (s: KeywordSuggestionService.SuggestionOutput) in
                Text(sourceLabel(s.source))
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(sourceColor(s.source).opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                    .foregroundStyle(sourceColor(s.source))
            }
            .width(130)
        }
    }

    private func sourceLabel(_ source: String) -> String {
        switch source {
        case "competitor_mining": "Competitor Mining"
        case "nl_embedding": "AI Synonym"
        default: source
        }
    }

    private func sourceColor(_ source: String) -> Color {
        switch source {
        case "competitor_mining": .blue
        case "nl_embedding": .purple
        default: .gray
        }
    }
}
