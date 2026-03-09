import SwiftUI
import SwiftData
import Charts

struct CategoryRankingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedGenre = 6014
    @State private var selectedCountry: Country = .us
    @State private var rankings: [CategoryRankService.RankEntry] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var trackIdToFind = ""

    @Query(sort: \CategoryRank.recordedAt, order: .reverse) private var historicalRanks: [CategoryRank]

    private let rankService = CategoryRankService()

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Picker("Category", selection: $selectedGenre) {
                    ForEach(CategoryRankService.genres, id: \.id) { genre in
                        Text(genre.name).tag(genre.id)
                    }
                }
                .frame(width: 200)

                Picker("Country", selection: $selectedCountry) {
                    ForEach(Country.allCases) { country in
                        Text(country.label).tag(country)
                    }
                }
                .frame(width: 180)

                Button("Fetch Rankings") {
                    Task { await fetchRankings() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)

                Spacer()

                TextField("Find Track ID", text: $trackIdToFind)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 150)
            }
            .padding()

            Divider()

            if let error = errorMessage {
                ErrorBannerView(message: error, onDismiss: { errorMessage = nil }, onRetry: {
                    Task { await fetchRankings() }
                })
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            if isLoading {
                Spacer()
                LoadingOverlay(message: "Fetching category rankings...")
                Spacer()
            } else if rankings.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Category Rankings",
                    subtitle: "Select a category and country to view top free app rankings",
                    systemImage: "list.number"
                )
                Spacer()
            } else {
                rankingsList
            }
        }
        .navigationTitle("Category Rankings")
    }

    private var rankingsList: some View {
        let filteredRankings: [CategoryRankService.RankEntry]
        if let trackId = Int(trackIdToFind), !trackIdToFind.isEmpty {
            filteredRankings = rankings.filter { $0.trackId == trackId }
        } else {
            filteredRankings = rankings
        }

        return Table(filteredRankings) {
            TableColumn("#") { (entry: CategoryRankService.RankEntry) in
                Text("\(entry.rank)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(entry.rank <= 10 ? .green : .secondary)
            }
            .width(40)

            TableColumn("App") { (entry: CategoryRankService.RankEntry) in
                Text(entry.appName)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            .width(min: 200, ideal: 300)

            TableColumn("Track ID") { (entry: CategoryRankService.RankEntry) in
                Text("\(entry.trackId)")
                    .font(.caption.monospacedDigit())
            }
            .width(100)

            TableColumn("Category") { (entry: CategoryRankService.RankEntry) in
                Text(entry.genreName)
                    .font(.caption)
            }
            .width(120)
        }
    }

    private func fetchRankings() async {
        isLoading = true
        errorMessage = nil

        do {
            rankings = try await rankService.fetchRanking(
                genreId: selectedGenre,
                country: selectedCountry.rawValue
            )

            // Save to history
            for entry in rankings.prefix(50) {
                let rank = CategoryRank(
                    trackId: entry.trackId,
                    appName: entry.appName,
                    genreId: entry.genreId,
                    genreName: entry.genreName,
                    country: selectedCountry.rawValue,
                    rank: entry.rank
                )
                modelContext.insert(rank)
            }
            try? modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
