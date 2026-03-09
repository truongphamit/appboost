import SwiftUI
import Charts
import SwiftData

struct VisualChartsDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SearchResult.searchedAt, order: .reverse) private var allResults: [SearchResult]
    @State private var selectedChart: ChartType = .scatter

    enum ChartType: String, CaseIterable {
        case scatter = "Opportunity Map"
        case radar = "Difficulty Factors"
        case countryHeat = "Country Heatmap"
        case comparison = "Keyword Comparison"
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Chart Type", selection: $selectedChart) {
                ForEach(ChartType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            if allResults.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "No Data",
                    subtitle: "Search keywords first to visualize results",
                    systemImage: "chart.xyaxis.line"
                )
                Spacer()
            } else {
                ScrollView {
                    switch selectedChart {
                    case .scatter: scatterChart
                    case .radar: radarChart
                    case .countryHeat: countryHeatmap
                    case .comparison: comparisonChart
                    }
                }
            }
        }
        .navigationTitle("Visual Charts")
    }

    // Scatter: Popularity vs Difficulty
    private var scatterChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Popularity vs Difficulty - Find the Golden Zone")
                .font(.headline)
                .padding(.horizontal)

            Text("Top-left = High Popularity + Low Difficulty = Best Opportunities")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            let latestByKeyword = latestResultsByKeyword()

            Chart(latestByKeyword, id: \.persistentModelID) { result in
                PointMark(
                    x: .value("Difficulty", result.difficultyScore),
                    y: .value("Popularity", result.popularityScore)
                )
                .foregroundStyle(opportunityColor(pop: result.popularityScore, diff: result.difficultyScore))
                .symbolSize(80)
                .annotation(position: .top) {
                    Text(result.keywordText)
                        .font(.system(size: 8))
                        .lineLimit(1)
                }

                // Golden zone overlay
                RectangleMark(
                    xStart: .value("x1", 0),
                    xEnd: .value("x2", 40),
                    yStart: .value("y1", 40),
                    yEnd: .value("y2", 100)
                )
                .foregroundStyle(.green.opacity(0.05))
            }
            .chartXScale(domain: 0...100)
            .chartYScale(domain: 0...100)
            .chartXAxisLabel("Difficulty")
            .chartYAxisLabel("Popularity")
            .frame(height: 400)
            .padding()
        }
    }

    // Radar: Difficulty factors for selected keyword
    private var radarChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Difficulty Factor Breakdown")
                .font(.headline)
                .padding(.horizontal)

            let latestByKeyword = latestResultsByKeyword()

            ForEach(latestByKeyword.prefix(6), id: \.persistentModelID) { result in
                if let breakdown = result.difficultyBreakdown {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(result.keywordText)
                            .font(.subheadline)
                            .fontWeight(.medium)

                        Chart(breakdown.factors, id: \.0) { name, score, weight in
                            BarMark(
                                x: .value("Score", score),
                                y: .value("Factor", name)
                            )
                            .foregroundStyle(barColor(score))
                            .annotation(position: .trailing) {
                                Text("\(Int(score))")
                                    .font(.caption2)
                            }
                        }
                        .chartXScale(domain: 0...100)
                        .frame(height: 160)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal)
                }
            }
        }
        .padding(.vertical)
    }

    // Country heatmap
    private var countryHeatmap: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Opportunity by Country")
                .font(.headline)
                .padding(.horizontal)

            let grouped = Dictionary(grouping: allResults, by: \.country)
            let countryScores: [(String, Double)] = grouped.compactMap { country, results in
                guard let latest = results.max(by: { $0.searchedAt < $1.searchedAt }) else { return nil }
                let opp = Double(latest.popularityScore) * 0.6 + Double(100 - latest.difficultyScore) * 0.4
                return (country, opp)
            }.sorted { $0.1 > $1.1 }

            Chart(countryScores, id: \.0) { country, score in
                BarMark(
                    x: .value("Opportunity", score),
                    y: .value("Country", Country(rawValue: country)?.displayName ?? country)
                )
                .foregroundStyle(opportunityBarColor(score))
                .annotation(position: .trailing) {
                    Text("\(Int(score))")
                        .font(.caption2)
                }
            }
            .chartXScale(domain: 0...100)
            .frame(height: CGFloat(countryScores.count) * 28 + 40)
            .padding()
        }
    }

    // Bar chart comparison
    private var comparisonChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Keyword Comparison")
                .font(.headline)
                .padding(.horizontal)

            let latestByKeyword = latestResultsByKeyword()

            Chart(latestByKeyword.prefix(15), id: \.persistentModelID) { result in
                BarMark(
                    x: .value("Score", result.popularityScore),
                    y: .value("Keyword", result.keywordText)
                )
                .foregroundStyle(.blue.opacity(0.7))
                .position(by: .value("Type", "Popularity"))

                BarMark(
                    x: .value("Score", result.difficultyScore),
                    y: .value("Keyword", result.keywordText)
                )
                .foregroundStyle(.red.opacity(0.7))
                .position(by: .value("Type", "Difficulty"))
            }
            .chartXScale(domain: 0...100)
            .chartForegroundStyleScale([
                "Popularity": .blue.opacity(0.7),
                "Difficulty": .red.opacity(0.7)
            ])
            .frame(height: CGFloat(min(latestByKeyword.count, 15)) * 40 + 60)
            .padding()
        }
    }

    private func latestResultsByKeyword() -> [SearchResult] {
        var seen = Set<String>()
        return allResults.filter { r in
            guard !seen.contains(r.keywordText) else { return false }
            seen.insert(r.keywordText)
            return true
        }
    }

    private func opportunityColor(pop: Int, diff: Int) -> Color {
        let opp = Double(pop) * 0.6 + Double(100 - diff) * 0.4
        return ASOColors.forOpportunity(opp)
    }

    private func barColor(_ score: Double) -> Color {
        ASOColors.forDifficultyBar(score)
    }

    private func opportunityBarColor(_ score: Double) -> Color {
        ASOColors.forOpportunityBar(score)
    }
}
