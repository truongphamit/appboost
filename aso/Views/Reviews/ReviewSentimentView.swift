import SwiftUI
import SwiftData
import Charts

struct ReviewSentimentView: View {
    @State private var trackIdInput = ""
    @State private var selectedCountry: Country = .us
    @State private var reviews: [SentimentResult] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedTab: Tab = .reviews
    @State private var selectedApp: ASOApp?
    @Query private var apps: [ASOApp]

    private let reviewService = ReviewFetchService()

    enum Tab: String, CaseIterable {
        case reviews = "Reviews"
        case keywords = "Keywords from Reviews"
        case distribution = "Rating Distribution"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AppSelectorMenu(selectedApp: $selectedApp)

                TextField("App Store Track ID (e.g. 389801252)", text: $trackIdInput)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 300)

                Picker("Country", selection: $selectedCountry) {
                    ForEach(Country.allCases) { country in
                        Text(country.label).tag(country)
                    }
                }
                .frame(width: 180)

                Button("Analyze Reviews") {
                    Task { await fetchAndAnalyze() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(trackIdInput.isEmpty || isLoading)

                Spacer()
            }
            .padding()

            Divider()

            if let error = errorMessage {
                ErrorBannerView(message: error, onDismiss: { errorMessage = nil }, onRetry: {
                    Task { await fetchAndAnalyze() }
                })
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            if isLoading {
                Spacer()
                LoadingOverlay(message: "Fetching and analyzing reviews...")
                Spacer()
            } else if reviews.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Review Sentiment Analysis",
                    subtitle: "Enter an app's Track ID to analyze its reviews for sentiment and extract keywords",
                    systemImage: "text.bubble"
                )
                Spacer()
            } else {
                Picker("View", selection: $selectedTab) {
                    ForEach(Tab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 8)

                switch selectedTab {
                case .reviews: reviewsList
                case .keywords: keywordsView
                case .distribution: distributionChart
                }
            }
        }
        .navigationTitle("Review Sentiment")
        .onChange(of: selectedApp) { _, newApp in
            if let trackId = newApp?.trackId {
                trackIdInput = "\(trackId)"
            }
        }
    }

    private var reviewsList: some View {
        List(reviews) { result in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: result.sentiment.icon)
                        .foregroundStyle(sentimentColor(result.sentiment))
                    Text(result.title)
                        .fontWeight(.medium)
                    Spacer()
                    HStack(spacing: 2) {
                        ForEach(0..<result.rating, id: \.self) { _ in
                            Image(systemName: "star.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(.yellow)
                        }
                    }
                    .accessibilityLabel("Rating \(result.rating) stars")
                }

                Text(result.content)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)

                if !result.keywords.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(result.keywords.prefix(5), id: \.self) { kw in
                            Text(kw)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var keywordsView: some View {
        let aggregated = SentimentAnalyzer.aggregateKeywords(results: reviews)

        return List(aggregated.prefix(30), id: \.keyword) { item in
            HStack {
                Text(item.keyword)
                    .fontWeight(.medium)
                Spacer()
                Text("\(item.count)x")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(String(format: "%.2f", item.avgSentiment))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(item.avgSentiment > 0 ? .green : item.avgSentiment < 0 ? .red : .secondary)
            }
        }
    }

    private var distributionChart: some View {
        let distribution = Dictionary(grouping: reviews, by: \.rating)
            .mapValues(\.count)
            .sorted { $0.key < $1.key }

        return VStack(alignment: .leading, spacing: 8) {
            Text("Rating Distribution")
                .font(.headline)
                .padding(.horizontal)

            Chart(distribution, id: \.key) { rating, count in
                BarMark(
                    x: .value("Rating", "\(rating) stars"),
                    y: .value("Count", count)
                )
                .foregroundStyle(ratingColor(rating))
            }
            .frame(height: 250)
            .padding()

            HStack {
                let avgSentiment = reviews.reduce(0.0) { $0 + $1.sentimentScore } / Double(max(reviews.count, 1))
                Text("Average Sentiment: \(String(format: "%.2f", avgSentiment))")
                    .font(.caption)
                Text("(\(reviews.count) reviews analyzed)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal)
        }
    }

    private func fetchAndAnalyze() async {
        guard let trackId = Int(trackIdInput) else {
            errorMessage = "Invalid Track ID. Enter a number like 389801252"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let rawReviews = try await reviewService.fetchReviews(
                trackId: trackId,
                country: selectedCountry.rawValue
            )
            reviews = SentimentAnalyzer.analyze(reviews: rawReviews)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    private func sentimentColor(_ sentiment: SentimentResult.Sentiment) -> Color {
        ASOColors.forSentiment(sentiment.rawValue)
    }

    private func ratingColor(_ rating: Int) -> Color {
        switch rating {
        case 5: .green
        case 4: .mint
        case 3: .orange
        case 2: .red
        default: .purple
        }
    }
}
