import SwiftUI
import SwiftData

struct CannibalizationView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SearchResult.searchedAt, order: .reverse) private var allResults: [SearchResult]
    @State private var results: [CannibalizationResult] = []
    @State private var threshold: Double = 70

    var body: some View {
        VStack(spacing: 0) {
            // Controls
            HStack(spacing: 16) {
                Text("Overlap Threshold:")
                    .font(.caption)
                Slider(value: $threshold, in: 30...100, step: 5)
                    .frame(width: 200)
                Text("\(Int(threshold))%")
                    .font(.caption.monospacedDigit())
                    .frame(width: 40)

                Spacer()

                Text("\(results.count) pairs found")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()

            Divider()

            if results.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "No Cannibalization Detected",
                    subtitle: "Search multiple keywords first, then check for overlapping competitors",
                    systemImage: "arrow.triangle.merge"
                )
                Spacer()
            } else {
                List(results) { result in
                    CannibalizationRowView(result: result)
                }
            }
        }
        .navigationTitle("Keyword Cannibalization")
        .onAppear { analyze() }
        .onChange(of: threshold) { _, _ in analyze() }
    }

    private func analyze() {
        results = CannibalizationDetector.detect(
            results: allResults,
            threshold: threshold / 100
        )
    }
}

struct CannibalizationRowView: View {
    let result: CannibalizationResult

    var overlapColor: Color {
        ASOColors.forOverlap(Double(result.overlapPercentage))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(result.keyword1)
                    .fontWeight(.semibold)
                Image(systemName: "arrow.left.arrow.right")
                    .foregroundStyle(.secondary)
                Text(result.keyword2)
                    .fontWeight(.semibold)
                Spacer()
                Text("\(Int(result.overlapPercentage))% overlap")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(overlapColor.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                    .foregroundStyle(overlapColor)
            }

            if !result.sharedCompetitors.isEmpty {
                Text("Shared: \(result.sharedCompetitors.prefix(5).joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(spacing: 4) {
                Image(systemName: recommendationIcon)
                    .font(.caption)
                    .foregroundStyle(recommendationColor)
                Text(result.recommendation.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var recommendationIcon: String {
        switch result.recommendation {
        case .keepFirst, .keepSecond: "arrow.right.circle.fill"
        case .keepBoth: "checkmark.circle.fill"
        }
    }

    private var recommendationColor: Color {
        switch result.recommendation {
        case .keepFirst, .keepSecond: .orange
        case .keepBoth: .green
        }
    }
}
