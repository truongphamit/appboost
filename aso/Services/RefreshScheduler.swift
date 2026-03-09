import Foundation
import SwiftData

@Observable
final class RefreshScheduler {
    var isAutoRefreshEnabled = false
    var refreshIntervalHours: Int = 24
    var lastRefreshDate: Date?
    var isRefreshing = false
    var progressMessage: String = ""

    private var timer: Timer?
    private let analysisService = KeywordAnalysisService()

    var nextRefreshDate: Date? {
        lastRefreshDate?.addingTimeInterval(TimeInterval(refreshIntervalHours * 3600))
    }

    func startAutoRefresh(modelContext: ModelContext) {
        stopAutoRefresh()
        isAutoRefreshEnabled = true

        let interval = TimeInterval(refreshIntervalHours * 3600)
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                await self.refreshAll(modelContext: modelContext)
            }
        }
    }

    func stopAutoRefresh() {
        timer?.invalidate()
        timer = nil
        isAutoRefreshEnabled = false
    }

    func refreshAll(modelContext: ModelContext) async {
        guard !isRefreshing else { return }
        isRefreshing = true

        let descriptor = FetchDescriptor<Keyword>()
        guard let keywords = try? modelContext.fetch(descriptor), !keywords.isEmpty else {
            isRefreshing = false
            return
        }

        for keyword in keywords {
            let countries = Set(keyword.searchResults.map(\.country))
            if countries.isEmpty { continue }

            let trackedAppId = keyword.app?.trackId

            do {
                for country in countries {
                    progressMessage = "Refreshing '\(keyword.keyword)' in \(country)..."

                    let output = try await analysisService.analyze(
                        keyword: keyword.keyword,
                        country: country,
                        trackedAppId: trackedAppId
                    )

                    let result = SearchResult(
                        keyword: keyword,
                        keywordText: output.keywordText,
                        popularityScore: output.popularityScore,
                        difficultyScore: output.difficultyScore,
                        difficultyBreakdown: output.difficultyBreakdown,
                        competitorsData: output.competitors,
                        appRank: output.appRank,
                        country: output.country,
                        downloadEstimate: output.downloadEstimate
                    )
                    modelContext.insert(result)
                }
            } catch {
                progressMessage = "Error refreshing '\(keyword.keyword)': \(error.localizedDescription)"
            }
        }

        try? modelContext.save()
        lastRefreshDate = Date()
        isRefreshing = false
        progressMessage = ""
    }
}
