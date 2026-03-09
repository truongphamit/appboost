import SwiftUI
import Charts

struct TrendChartView: View {
    let data: [TrendDataPoint]
    let title: String
    let yLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            if data.isEmpty {
                ContentUnavailableView {
                    Label("No Data", systemImage: "chart.line.downtrend.xyaxis")
                } description: {
                    Text("Search keywords over time to see trends")
                }
                .frame(height: 200)
            } else {
                Chart(data) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value(yLabel, point.value)
                    )
                    .foregroundStyle(by: .value("Keyword", point.keyword))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value(yLabel, point.value)
                    )
                    .foregroundStyle(by: .value("Keyword", point.keyword))
                    .symbolSize(20)
                }
                .chartYScale(domain: 0...100)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 6)) { value in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .frame(height: 200)
            }
        }
    }
}
