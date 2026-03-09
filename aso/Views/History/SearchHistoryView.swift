import SwiftUI
import SwiftData

struct SearchHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = SearchHistoryViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Filter bar
            HStack(spacing: 12) {
                TextField("Filter by keyword", text: $viewModel.filterKeyword)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 200)

                Picker("Country", selection: $viewModel.filterCountry) {
                    Text("All Countries").tag("")
                    ForEach(Country.allCases) { country in
                        Text(country.label).tag(country.rawValue)
                    }
                }
                .frame(width: 180)

                Spacer()

                Text("\(viewModel.filteredResults.count) results")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()

            Divider()

            if viewModel.results.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "No Search History",
                    subtitle: "Your keyword search results will appear here",
                    systemImage: "clock"
                )
                Spacer()
            } else {
                historyTable
            }
        }
        .navigationTitle("Search History")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    CSVExporter.exportResults(viewModel.filteredResults)
                } label: {
                    Label("Export CSV", systemImage: "square.and.arrow.up")
                }
                .disabled(viewModel.filteredResults.isEmpty)
                .keyboardShortcut("e", modifiers: .command)
            }

            ToolbarItem {
                Button(role: .destructive) {
                    viewModel.clearAll(modelContext: modelContext)
                } label: {
                    Label("Clear All", systemImage: "trash")
                }
                .disabled(viewModel.results.isEmpty)
            }
        }
        .onAppear {
            viewModel.loadHistory(modelContext: modelContext)
        }
    }

    private var historyTable: some View {
        Table(viewModel.filteredResults, sortOrder: $viewModel.sortOrder) {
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

            TableColumn("Date", value: \.searchedAt) { result in
                Text(result.searchedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
            }
            .width(min: 120, ideal: 160)
        }
        .onChange(of: viewModel.sortOrder) { _, newOrder in
            viewModel.results.sort(using: newOrder)
        }
    }
}
