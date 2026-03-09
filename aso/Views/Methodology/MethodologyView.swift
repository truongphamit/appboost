import SwiftUI

struct MethodologyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("ASO Analysis Methodology")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                methodologySection(
                    title: "Popularity Score (1-100)",
                    description: "Estimates how many people search for a keyword based on 6 signals from iTunes Search API results.",
                    factors: [
                        ("Result Count", "0-25 pts", "More results suggest higher search volume"),
                        ("Leader Strength", "0-30 pts", "Top app's rating count indicates market interest"),
                        ("Title Match Density", "0-20 pts", "Apps with keyword in title show intentional targeting"),
                        ("Market Depth", "0-10 pts", "Median ratings of top 10 apps shows sustained interest"),
                        ("Specificity Penalty", "-5 to -30 pts", "Longer, more specific phrases have lower volume"),
                        ("Exact Match Bonus", "0-15 pts", "Exact name matches indicate high-intent keyword"),
                    ]
                )

                methodologySection(
                    title: "Difficulty Score (1-100)",
                    description: "Measures how hard it is to rank for a keyword using 7 weighted factors.",
                    factors: [
                        ("Rating Volume (30%)", "10-95", "Average ratings of top 10 apps"),
                        ("Dominant Players (20%)", "10-95", "Number of apps with 50K+ ratings"),
                        ("Rating Quality (10%)", "10-90", "Average star rating of competitors"),
                        ("Market Maturity (10%)", "10-100", "Apps with both high ratings and high counts"),
                        ("Publisher Diversity (10%)", "30-80", "Fewer unique publishers = harder market"),
                        ("App Count (10%)", "10-80", "Total number of competing apps"),
                        ("Content Relevance (10%)", "10-100", "Title keyword match rate in top results"),
                    ]
                )

                methodologySection(
                    title: "Download Estimates",
                    description: "Projects daily/monthly downloads based on popularity, difficulty, and rank position.",
                    factors: [
                        ("Base Volume", "5-40K/day", "Derived from popularity score tier"),
                        ("Rank Multiplier", "0.2-30%", "Position-based traffic share (Zipf distribution)"),
                        ("Difficulty Adjustment", "0.5-1.2x", "Harder keywords have more entrenched competition"),
                    ]
                )

                methodologySection(
                    title: "Opportunity Score",
                    description: "Combines popularity and difficulty to identify the best keyword targets.",
                    factors: [
                        ("Formula", "60/40 split", "60% popularity + 40% inverse difficulty"),
                        ("Sweet Spot", "High OPP", "Popular keywords with low competition"),
                    ]
                )

                VStack(alignment: .leading, spacing: 8) {
                    Text("Data Source")
                        .font(.headline)
                    Text("All data comes from the public iTunes Search API (https://itunes.apple.com/search). No API key required. Results are rate-limited to 1 request per 300ms to respect Apple's servers.")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Limitations")
                        .font(.headline)
                    Text("""
                    - Apple does not publish actual search volume data, so popularity is estimated from indirect signals
                    - The iTunes Search API returns at most 200 results per query
                    - Download estimates are rough projections, not precise measurements
                    - Scores may vary between countries due to different app markets
                    - Rate limiting means large batch analyses take time (300ms per API call)
                    """)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
        .navigationTitle("Methodology")
    }

    @ViewBuilder
    private func methodologySection(title: String, description: String, factors: [(String, String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(description)
                .foregroundStyle(.secondary)

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                GridRow {
                    Text("Factor").fontWeight(.semibold)
                    Text("Range").fontWeight(.semibold)
                    Text("Description").fontWeight(.semibold)
                }
                .font(.caption)

                Divider()

                ForEach(factors, id: \.0) { factor, range, desc in
                    GridRow {
                        Text(factor)
                            .font(.caption)
                        Text(range)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(desc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(12)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}
