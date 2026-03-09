import SwiftUI
import SwiftData

struct LocalizationStrategyView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SearchResult.searchedAt, order: .reverse) private var allResults: [SearchResult]

    @State private var localizedCountries: Set<String> = ["US"]
    @State private var selectedTab: Tab = .priority

    enum Tab: String, CaseIterable {
        case priority = "Priority Matrix"
        case coverage = "Coverage Tracker"
        case keywords = "Local Keywords"
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("View", selection: $selectedTab) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            if allResults.isEmpty {
                Spacer()
                EmptyStateView(
                    title: "Localization Strategy",
                    subtitle: "Search keywords across multiple countries first to build localization data",
                    systemImage: "globe"
                )
                Spacer()
            } else {
                switch selectedTab {
                case .priority: priorityMatrix
                case .coverage: coverageTracker
                case .keywords: localKeywords
                }
            }
        }
        .navigationTitle("Localization Strategy")
    }

    private var priorityMatrix: some View {
        let countryOpps = aggregateOpportunityByCountry()

        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Localization Priority (by aggregated opportunity)")
                    .font(.headline)
                    .padding(.horizontal)

                ForEach(countryOpps, id: \.country) { item in
                    HStack {
                        Text(Country(rawValue: item.country)?.flag ?? "")
                            .frame(width: 30)
                        Text(Country(rawValue: item.country)?.displayName ?? item.country)
                            .frame(width: 120, alignment: .leading)

                        ProgressView(value: item.avgOpportunity, total: 100)
                            .frame(width: 150)

                        Text("\(Int(item.avgOpportunity))")
                            .font(.caption.monospacedDigit())
                            .frame(width: 30)

                        Text("\(item.keywordCount) kw")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 40)

                        if localizedCountries.contains(item.country) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        } else {
                            Button {
                                localizedCountries.insert(item.country)
                            } label: {
                                Image(systemName: "plus.circle")
                                    .foregroundStyle(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }

    private var coverageTracker: some View {
        let total = Country.allCases.count
        let covered = localizedCountries.count

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Localization Coverage")
                        .font(.headline)
                    Text("\(covered)/\(total) countries (\(covered * 100 / total)%)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 8) {
                ForEach(Country.allCases) { country in
                    HStack(spacing: 6) {
                        Text(country.flag)
                        Text(country.displayName)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer()
                        if localizedCountries.contains(country.rawValue) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.caption)
                        }
                    }
                    .padding(8)
                    .background(
                        localizedCountries.contains(country.rawValue) ? Color.green.opacity(0.1) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 6)
                    )
                    .onTapGesture {
                        if localizedCountries.contains(country.rawValue) {
                            localizedCountries.remove(country.rawValue)
                        } else {
                            localizedCountries.insert(country.rawValue)
                        }
                    }
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top)
    }

    private var localKeywords: some View {
        let grouped = Dictionary(grouping: allResults, by: \.country)

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Top Keywords by Country")
                    .font(.headline)
                    .padding(.horizontal)

                ForEach(grouped.keys.sorted(), id: \.self) { country in
                    let results = grouped[country]!
                        .sorted { r1, r2 in
                            let opp1 = Double(r1.popularityScore) * 0.6 + Double(100 - r1.difficultyScore) * 0.4
                            let opp2 = Double(r2.popularityScore) * 0.6 + Double(100 - r2.difficultyScore) * 0.4
                            return opp1 > opp2
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(Country(rawValue: country)?.label ?? country)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Spacer()
                        }

                        ForEach(results.prefix(5), id: \.persistentModelID) { result in
                            HStack {
                                Text(result.keywordText)
                                    .font(.caption)
                                Spacer()
                                ScoreBadge(Int(Double(result.popularityScore) * 0.6 + Double(100 - result.difficultyScore) * 0.4), label: "OPP", semantics: .higherIsBetter)
                            }
                        }
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }

    private struct CountryOpportunity {
        let country: String
        let avgOpportunity: Double
        let keywordCount: Int
    }

    private func aggregateOpportunityByCountry() -> [CountryOpportunity] {
        let grouped = Dictionary(grouping: allResults, by: \.country)
        return grouped.map { country, results in
            let opps = results.map { Double($0.popularityScore) * 0.6 + Double(100 - $0.difficultyScore) * 0.4 }
            let avg = opps.reduce(0, +) / Double(max(opps.count, 1))
            return CountryOpportunity(country: country, avgOpportunity: avg, keywordCount: results.count)
        }
        .sorted { $0.avgOpportunity > $1.avgOpportunity }
    }
}
