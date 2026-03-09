import SwiftUI
import SwiftData

struct OpportunityFinderView: View {
    @State private var viewModel = OpportunityFinderViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Input area
            HStack(spacing: 12) {
                TextField("Enter a keyword", text: $viewModel.keyword)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 300)
                    .onSubmit {
                        Task { await viewModel.search() }
                    }

                AppSelectorMenu(selectedApp: $viewModel.selectedApp)

                Button("Analyze 30 Countries") {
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
            } else if viewModel.results.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Opportunity Finder",
                    subtitle: "Enter a keyword to analyze it across all 30 countries and find the best opportunities",
                    systemImage: "globe"
                )
                Spacer()
            } else {
                opportunityTable
            }
        }
        .navigationTitle("Opportunity Finder")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    CSVExporter.exportOpportunityResults(viewModel.results)
                } label: {
                    Label("Export CSV", systemImage: "square.and.arrow.up")
                }
                .disabled(viewModel.results.isEmpty)
            }
        }
    }

    private var opportunityTable: some View {
        Table(viewModel.results, sortOrder: $viewModel.sortOrder) {
            TableColumn("Country") { (result: AnalysisOutput) in
                if let country = Country(rawValue: result.country) {
                    HStack(spacing: 4) {
                        Text(country.flag)
                        Text(country.displayName)
                            .lineLimit(1)
                    }
                } else {
                    Text(result.country)
                }
            }
            .width(min: 120, ideal: 160)

            TableColumn("Opportunity", value: \.opportunityScore) { result in
                ScoreBadge(result.opportunityScore, label: "OPP", semantics: .higherIsBetter)
            }
            .width(100)

            TableColumn("Popularity", value: \.popularityScore) { result in
                ScoreBadge(result.popularityScore, semantics: .higherIsBetter)
            }
            .width(80)

            TableColumn("Difficulty", value: \.difficultyScore) { result in
                ScoreBadge(result.difficultyScore)
            }
            .width(80)

            TableColumn("Rank") { (result: AnalysisOutput) in
                Text(result.appRank.map { "#\($0)" } ?? "-")
                    .foregroundStyle(result.appRank != nil && result.appRank! <= 10 ? .green : .secondary)
            }
            .width(50)

            TableColumn("Downloads/day") { (result: AnalysisOutput) in
                Text(result.downloadEstimate.dailyRange)
                    .font(.caption)
            }
            .width(min: 100, ideal: 130)

            TableColumn("Top App") { (result: AnalysisOutput) in
                if let top = result.competitors.first {
                    Text(top.name)
                        .font(.caption)
                        .lineLimit(1)
                } else {
                    Text("-")
                        .foregroundStyle(.secondary)
                }
            }
            .width(min: 100, ideal: 150)
        }
        .onChange(of: viewModel.sortOrder) { _, newOrder in
            viewModel.results.sort(using: newOrder)
        }
    }
}
