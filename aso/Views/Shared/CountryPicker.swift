import SwiftUI

struct CountryPicker: View {
    @Binding var selectedCountries: Set<Country>
    let maxSelection: Int

    init(selectedCountries: Binding<Set<Country>>, maxSelection: Int = 5) {
        self._selectedCountries = selectedCountries
        self.maxSelection = maxSelection
    }

    var body: some View {
        Menu {
            ForEach(Country.allCases) { country in
                Button {
                    toggleCountry(country)
                } label: {
                    HStack {
                        Text(country.label)
                        if selectedCountries.contains(country) {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                .disabled(!selectedCountries.contains(country) && selectedCountries.count >= maxSelection)
            }
        } label: {
            HStack {
                Image(systemName: "globe")
                Text(summaryText)
                Image(systemName: "chevron.down")
                    .font(.caption2)
            }
        }
    }

    private var summaryText: String {
        if selectedCountries.isEmpty {
            return "Select countries"
        }
        let sorted = selectedCountries.sorted { $0.rawValue < $1.rawValue }
        if sorted.count <= 2 {
            return sorted.map(\.flag).joined(separator: " ")
        }
        return "\(sorted.prefix(2).map(\.flag).joined(separator: " ")) +\(sorted.count - 2)"
    }

    private func toggleCountry(_ country: Country) {
        if selectedCountries.contains(country) {
            selectedCountries.remove(country)
        } else if selectedCountries.count < maxSelection {
            selectedCountries.insert(country)
        }
    }
}
