import SwiftUI
import SwiftData

struct SettingsView: View {
    @AppStorage("defaultCountry") private var defaultCountry = "US"
    @AppStorage("defaultResultLimit") private var defaultResultLimit = 50
    @AppStorage("popularityWeight") private var popularityWeight = 60
    @AppStorage("difficultyWeight") private var difficultyWeight = 40
    @AppStorage("autoRefreshIntervalHours") private var autoRefreshIntervalHours = 24
    @AppStorage("rateLimitMs") private var rateLimitMs = 300
    @AppStorage("maxKeywordsPerSearch") private var maxKeywordsPerSearch = 20
    @AppStorage("maxCountriesPerSearch") private var maxCountriesPerSearch = 5

    @Environment(\.modelContext) private var modelContext
    @State private var dbSize: String = "Calculating..."
    @State private var resultCount: Int = 0
    @State private var showingDeleteConfirm = false
    @State private var daysToKeep = 30

    var body: some View {
        Form {
            Section("Search Defaults") {
                Picker("Default Country", selection: $defaultCountry) {
                    ForEach(Country.allCases) { country in
                        Text(country.label).tag(country.rawValue)
                    }
                }

                Stepper("Results per search: \(defaultResultLimit)", value: $defaultResultLimit, in: 10...200, step: 10)
                Stepper("Max keywords per search: \(maxKeywordsPerSearch)", value: $maxKeywordsPerSearch, in: 1...50)
                Stepper("Max countries per search: \(maxCountriesPerSearch)", value: $maxCountriesPerSearch, in: 1...30)
            }

            Section("Opportunity Formula") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Opportunity = Popularity x \(popularityWeight)% + (100 - Difficulty) x \(difficultyWeight)%")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack {
                        Text("Popularity Weight: \(popularityWeight)%")
                        Slider(value: Binding(
                            get: { Double(popularityWeight) },
                            set: {
                                popularityWeight = Int($0)
                                difficultyWeight = 100 - Int($0)
                            }
                        ), in: 10...90, step: 5)
                    }

                    HStack {
                        Text("Difficulty Weight: \(difficultyWeight)%")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Auto-Refresh") {
                Stepper("Refresh interval: \(autoRefreshIntervalHours) hours", value: $autoRefreshIntervalHours, in: 1...168)
            }

            Section("Rate Limiting") {
                Stepper("Request interval: \(rateLimitMs)ms", value: $rateLimitMs, in: 100...2000, step: 50)
                Text("Lower values = faster but risk rate limiting. Default: 300ms")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Data Management") {
                HStack {
                    Text("Database size")
                    Spacer()
                    Text(dbSize)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Search results")
                    Spacer()
                    Text("\(resultCount)")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Delete results older than")
                    Stepper("\(daysToKeep) days", value: $daysToKeep, in: 7...365, step: 7)
                }

                Button("Delete Old Data") {
                    showingDeleteConfirm = true
                }
                .foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .onAppear { loadStats() }
        .alert("Delete old data?", isPresented: $showingDeleteConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) { deleteOldData() }
        } message: {
            Text("This will delete search results older than \(daysToKeep) days. This cannot be undone.")
        }
    }

    private func loadStats() {
        let descriptor = FetchDescriptor<SearchResult>()
        resultCount = (try? modelContext.fetchCount(descriptor)) ?? 0

        // Estimate DB size
        if let storeURL = modelContext.container.configurations.first?.url {
            let size = (try? FileManager.default.attributesOfItem(atPath: storeURL.path)[.size] as? Int) ?? 0
            dbSize = ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
        }
    }

    private func deleteOldData() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -daysToKeep, to: Date()) ?? Date()
        let descriptor = FetchDescriptor<SearchResult>(
            predicate: #Predicate { $0.searchedAt < cutoff }
        )
        if let oldResults = try? modelContext.fetch(descriptor) {
            for result in oldResults {
                modelContext.delete(result)
            }
            try? modelContext.save()
            loadStats()
        }
    }
}
