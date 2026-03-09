import SwiftUI

struct ChartsContainerView: View {
    @State private var selectedTab: Tab = .trends

    enum Tab: String, CaseIterable {
        case trends = "Trends"
        case visualCharts = "Visual Charts"
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Chart View", selection: $selectedTab) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            switch selectedTab {
            case .trends:
                KeywordTrendView()
            case .visualCharts:
                VisualChartsDashboardView()
            }
        }
        .navigationTitle("Charts")
    }
}
