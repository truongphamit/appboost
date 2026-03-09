import SwiftUI
import SwiftData
import Charts

struct KeywordTrendView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = TrendViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Controls
            HStack(spacing: 16) {
                // Keyword selector
                Menu {
                    ForEach(viewModel.availableKeywords, id: \.self) { kw in
                        Button {
                            if viewModel.selectedKeywords.contains(kw) {
                                viewModel.selectedKeywords.remove(kw)
                            } else {
                                viewModel.selectedKeywords.insert(kw)
                            }
                        } label: {
                            HStack {
                                Text(kw)
                                if viewModel.selectedKeywords.contains(kw) {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "tag")
                        Text("\(viewModel.selectedKeywords.count) keywords")
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                    }
                }

                Picker("Metric", selection: $viewModel.trendType) {
                    ForEach(TrendViewModel.TrendType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 350)

                Picker("Range", selection: $viewModel.timeRange) {
                    ForEach(TrendViewModel.TimeRange.allCases, id: \.self) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .frame(width: 120)

                Spacer()
            }
            .padding()

            Divider()

            if viewModel.availableKeywords.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "No Trend Data",
                    subtitle: "Search keywords over time to see trends. Each search adds a data point.",
                    systemImage: "chart.line.uptrend.xyaxis"
                )
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 20) {
                        // Chart
                        TrendChartView(
                            data: viewModel.currentData,
                            title: viewModel.trendType.rawValue,
                            yLabel: viewModel.trendType.rawValue
                        )
                        .padding()

                        Divider()

                        // Delta indicators
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 200))
                        ], spacing: 12) {
                            ForEach(Array(viewModel.deltas.keys.sorted()), id: \.self) { kw in
                                if let delta = viewModel.deltas[kw] {
                                    DeltaCard(keyword: kw, delta: delta, metric: viewModel.trendType.rawValue)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.bottom)
                }
            }
        }
        .navigationTitle("Trend Charts")
        .onAppear {
            viewModel.loadData(modelContext: modelContext)
        }
        .onChange(of: viewModel.selectedKeywords) { _, _ in viewModel.loadData(modelContext: modelContext) }
        .onChange(of: viewModel.timeRange) { _, _ in viewModel.loadData(modelContext: modelContext) }
        .onChange(of: viewModel.trendType) { _, _ in viewModel.loadData(modelContext: modelContext) }
    }
}

struct DeltaCard: View {
    let keyword: String
    let delta: TrendDelta
    let metric: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(keyword)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(delta.current)")
                    .font(.title2)
                    .fontWeight(.bold)

                if let _ = delta.change {
                    HStack(spacing: 2) {
                        Image(systemName: delta.isPositive ? "arrow.up" : delta.isNegative ? "arrow.down" : "arrow.right")
                            .font(.caption)
                        Text(delta.changeText)
                            .font(.caption)
                    }
                    .foregroundStyle(delta.isPositive ? .green : delta.isNegative ? .red : .secondary)
                }
            }

            Text("\(metric) vs 7 days ago")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
