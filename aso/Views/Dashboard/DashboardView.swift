import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = DashboardViewModel()
    @State private var showingHistory = false

    var body: some View {
        VStack(spacing: 0) {
            // Search input area
            KeywordInputView(viewModel: viewModel)
                .padding()

            Divider()

            // Error banner
            if let error = viewModel.errorMessage {
                ErrorBannerView(message: error, onDismiss: {
                    viewModel.errorMessage = nil
                }, onRetry: {
                    Task { await viewModel.search(modelContext: modelContext) }
                })
                .padding(.horizontal)
                .padding(.top, 8)
            }

            // Results or empty state
            if viewModel.isSearching {
                Spacer()
                LoadingOverlay(message: viewModel.progressMessage)
                Spacer()
            } else if viewModel.results.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Search Keywords",
                    subtitle: "Enter keywords above and select countries to analyze App Store competition",
                    systemImage: "magnifyingglass"
                )
                Spacer()
            } else {
                SearchResultsTableView(viewModel: viewModel)
            }
        }
        .navigationTitle("Keyword Research")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task {
                        await viewModel.search(modelContext: modelContext)
                    }
                } label: {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(!viewModel.canSearch)
            }

            ToolbarItem {
                Button {
                    showingHistory = true
                } label: {
                    Label("History", systemImage: "clock")
                }
            }
        }
        .sheet(isPresented: $showingHistory) {
            SearchHistoryView()
                .frame(minWidth: 700, minHeight: 500)
        }
    }
}

struct KeywordInputView: View {
    @Bindable var viewModel: DashboardViewModel

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Keywords")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $viewModel.keywordInput)
                    .font(.body)
                    .frame(height: 80)
                    .padding(4)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.3), lineWidth: 1))
                    .scrollContentBackground(.hidden)
                Text("\(viewModel.keywords.count)/20 keywords")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Countries")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                CountryPicker(selectedCountries: $viewModel.selectedCountries)

                Text("App (optional)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                AppSelectorMenu(selectedApp: $viewModel.selectedApp)
            }
            .frame(width: 200)
        }
    }
}

struct AppSelectorMenu: View {
    @Binding var selectedApp: ASOApp?
    @Query private var apps: [ASOApp]

    var body: some View {
        Menu {
            Button("None") {
                selectedApp = nil
            }
            Divider()
            ForEach(apps) { app in
                Button(app.name) {
                    selectedApp = app
                }
            }
        } label: {
            HStack {
                Image(systemName: "apps.iphone")
                Text(selectedApp?.name ?? "No app selected")
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2)
            }
        }
    }
}

struct SearchResultsTableView: View {
    @Bindable var viewModel: DashboardViewModel
    @State private var selectedID: PersistentIdentifier?
    @State private var isDetailExpanded = true

    var body: some View {
        VStack(spacing: 0) {
            resultTable
            if let selected = viewModel.selectedResult {
                if isDetailExpanded {
                    SearchResultDetailView(result: selected)
                        .frame(minHeight: 150, idealHeight: 220, maxHeight: 300)
                        .background(.regularMaterial)
                }
                HStack {
                    Spacer()
                    Button {
                        withAnimation { isDetailExpanded.toggle() }
                    } label: {
                        Label(isDetailExpanded ? "Hide Details" : "Show Details",
                              systemImage: isDetailExpanded ? "chevron.down" : "chevron.up")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    .padding(.trailing, 8)
                    .padding(.vertical, 2)
                }
                .background(.regularMaterial)
            }
        }
        .onChange(of: selectedID) { _, newID in
            viewModel.selectedResult = newID.flatMap { id in
                viewModel.results.first { $0.persistentModelID == id }
            }
        }
    }

    private var resultTable: some View {
        Table(viewModel.results, selection: $selectedID, sortOrder: $viewModel.sortOrder) {
            TableColumn("Keyword", value: \.keywordText) { result in
                Text(result.keywordText)
                    .fontWeight(.medium)
            }
            .width(min: 120, ideal: 180)

            TableColumn("Country", value: \.country) { result in
                Text(Country(rawValue: result.country)?.flag ?? result.country)
            }
            .width(50)

            TableColumn("Popularity", value: \.popularityScore) { result in
                ScoreBadge(result.popularityScore, semantics: .higherIsBetter)
            }
            .width(80)

            TableColumn("Difficulty", value: \.difficultyScore) { result in
                ScoreBadge(result.difficultyScore)
            }
            .width(80)

            TableColumn("Rank") { (result: SearchResult) in
                Text(result.appRank.map { "#\($0)" } ?? "-")
                    .foregroundStyle(result.appRank != nil && result.appRank! <= 10 ? .green : .secondary)
            }
            .width(50)

            TableColumn("Downloads/day") { (result: SearchResult) in
                Text(result.downloadEstimate?.dailyRange ?? "-")
                    .font(.caption)
            }
            .width(min: 100, ideal: 130)
        }
        .onChange(of: viewModel.sortOrder) { _, newOrder in
            viewModel.results.sort(using: newOrder)
        }
    }
}

struct SearchResultDetailView: View {
    let result: SearchResult

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Divider()
            HStack {
                Text("Details: \(result.keywordText)")
                    .font(.headline)
                if let country = Country(rawValue: result.country) {
                    Text(country.label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("Searched: \(result.searchedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            HStack(alignment: .top, spacing: 20) {
                // Scores
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Popularity:")
                        ScoreBadge(result.popularityScore, semantics: .higherIsBetter)
                    }
                    HStack {
                        Text("Difficulty:")
                        ScoreBadge(result.difficultyScore)
                    }
                    if let estimate = result.downloadEstimate {
                        VStack(alignment: .leading) {
                            Text("Est. Downloads/day: \(estimate.dailyRange)")
                            Text("Est. Downloads/month: \(estimate.monthlyRange)")
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 200)

                Divider()

                // Difficulty breakdown
                if let breakdown = result.difficultyBreakdown {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Difficulty Breakdown")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ForEach(breakdown.factors, id: \.0) { name, score, weight in
                            HStack {
                                Text(name)
                                    .font(.caption)
                                Spacer()
                                Text("\(Int(score))")
                                    .font(.caption.monospacedDigit())
                                Text("(\(Int(weight * 100))%)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(width: 200)

                    Divider()
                }

                // Top competitors
                CompetitorsListView(competitors: result.competitorsData)

                Divider()

                // Keyword placement recommendation
                let placement = RelevanceAnalyzer.analyze(keyword: result.keywordText, competitors: result.competitorsData)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Placement Advice")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(placement.recommendation.rawValue)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.blue)
                    Text("\(placement.topAppsWithKeywordInTitle)/\(placement.totalTopApps) top apps have this in title")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(placement.recommendation.detail)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 160)
            }
            .padding()
        }
    }
}

struct CompetitorsListView: View {
    let competitors: [CompetitorInfo]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Top Competitors")
                .font(.caption)
                .foregroundStyle(.secondary)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    ForEach(competitors.prefix(10)) { competitor in
                        HStack(spacing: 8) {
                            Text("#\(competitor.position)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 24, alignment: .trailing)

                            AsyncImage(url: URL(string: competitor.iconUrl)) { image in
                                image.resizable()
                            } placeholder: {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(.quaternary)
                            }
                            .frame(width: 20, height: 20)
                            .clipShape(RoundedRectangle(cornerRadius: 4))

                            Text(competitor.name)
                                .font(.caption)
                                .lineLimit(1)

                            Spacer()

                            HStack(spacing: 2) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.yellow)
                                Text(String(format: "%.1f", competitor.averageRating))
                                    .font(.caption2)
                            }
                            .accessibilityLabel("Rating \(String(format: "%.1f", competitor.averageRating)) stars")

                            Text("\(competitor.ratingCount.formatted()) ratings")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }
}
