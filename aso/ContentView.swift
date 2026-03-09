import SwiftUI
import SwiftData

enum SidebarSection: String, CaseIterable {
    case research = "Research"
    case optimization = "Optimization"
    case analytics = "Analytics"
    case tools = "Tools"
}

enum SidebarItem: String, CaseIterable, Identifiable {
    // Research (4)
    case dashboard = "Dashboard"
    case apps = "Apps"
    case opportunityFinder = "Opportunity Finder"
    case suggestions = "Keyword Suggestions"

    // Optimization (4)
    case metadataOptimizer = "Metadata Optimizer"
    case cannibalization = "Cannibalization"
    case groups = "Keyword Groups"
    case audit = "ASO Audit"

    // Analytics (5)
    case charts = "Charts"
    case reviews = "Review Sentiment"
    case categoryRanking = "Category Rankings"
    case competitors = "Competitor Monitor"
    case localization = "Localization Strategy"

    // Tools (1)
    case importExport = "Import / Export"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: "magnifyingglass"
        case .apps: "apps.iphone"
        case .opportunityFinder: "globe"
        case .suggestions: "lightbulb"
        case .metadataOptimizer: "doc.text"
        case .cannibalization: "arrow.triangle.merge"
        case .groups: "folder"
        case .audit: "checkmark.shield"
        case .charts: "chart.xyaxis.line"
        case .reviews: "text.bubble"
        case .categoryRanking: "list.number"
        case .competitors: "bell"
        case .localization: "globe.americas"
        case .importExport: "square.and.arrow.up.on.square"
        }
    }

    var section: SidebarSection {
        switch self {
        case .dashboard, .apps, .opportunityFinder, .suggestions:
            return .research
        case .metadataOptimizer, .cannibalization, .groups, .audit:
            return .optimization
        case .charts, .reviews, .categoryRanking, .competitors, .localization:
            return .analytics
        case .importExport:
            return .tools
        }
    }

    static func items(for section: SidebarSection) -> [SidebarItem] {
        allCases.filter { $0.section == section }
    }
}

struct ContentView: View {
    @State private var selectedItem: SidebarItem? = .dashboard

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedItem) {
                ForEach(SidebarSection.allCases, id: \.self) { section in
                    Section(section.rawValue) {
                        ForEach(SidebarItem.items(for: section)) { item in
                            Label(item.rawValue, systemImage: item.icon)
                                .tag(item)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
            .navigationTitle("RespectASO")
        } detail: {
            switch selectedItem {
            case .dashboard:
                DashboardView()
            case .apps:
                AppsListView()
            case .opportunityFinder:
                OpportunityFinderView()
            case .suggestions:
                KeywordSuggestionsView()
            case .metadataOptimizer:
                MetadataOptimizerView()
            case .cannibalization:
                CannibalizationView()
            case .groups:
                KeywordGroupsView()
            case .audit:
                ASOAuditView()
            case .charts:
                ChartsContainerView()
            case .reviews:
                ReviewSentimentView()
            case .categoryRanking:
                CategoryRankingView()
            case .competitors:
                CompetitorMonitorView()
            case .localization:
                LocalizationStrategyView()
            case .importExport:
                ImportExportView()
            case nil:
                EmptyStateView(
                    title: "Welcome to RespectASO",
                    subtitle: "Select an item from the sidebar to get started",
                    systemImage: "sidebar.leading"
                )
            }
        }
        .frame(minWidth: 1000, minHeight: 650)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [
            ASOApp.self, Keyword.self, SearchResult.self,
            AppMetadata.self, KeywordSuggestion.self,
            KeywordGroup.self, KeywordTag.self,
            CategoryRank.self, CompetitorSnapshot.self
        ], inMemory: true)
}
