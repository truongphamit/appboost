import SwiftUI
import SwiftData

struct ImportExportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var apps: [ASOApp]
    @Query(sort: \SearchResult.searchedAt, order: .reverse) private var allResults: [SearchResult]

    @State private var selectedApp: ASOApp?
    @State private var selectedColumns: Set<String> = [
        "Keyword", "Country", "Popularity", "Difficulty", "Opportunity", "Rank", "Searched At"
    ]
    @State private var showToast = false
    @State private var toastMessage = ""

    private let allColumns = [
        "Keyword", "Country", "Popularity", "Difficulty", "Opportunity", "Rank",
        "Downloads/Day Low", "Downloads/Day High", "Downloads/Month Low", "Downloads/Month High",
        "Top Competitor", "Searched At"
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Import section
                GroupBox("Import Keywords") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Import keywords from CSV or TXT files (one keyword per line or comma-separated)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack {
                            if !apps.isEmpty {
                                Picker("Associate with app", selection: $selectedApp) {
                                    Text("None").tag(nil as ASOApp?)
                                    ForEach(apps) { app in
                                        Text(app.name).tag(app as ASOApp?)
                                    }
                                }
                                .frame(width: 250)
                            }

                            Button("Import from File") {
                                ImportExportService.importKeywordsFromFile(modelContext: modelContext, app: selectedApp)
                                toastMessage = "Keywords imported successfully"
                                withAnimation { showToast = true }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(.vertical, 8)
                }

                // Export section
                GroupBox("Export") {
                    VStack(alignment: .leading, spacing: 16) {
                        // Standard CSV
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Standard CSV Export")
                                    .fontWeight(.medium)
                                Text("Export all search results with standard columns")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Export CSV") {
                                CSVExporter.exportResults(allResults)
                                toastMessage = "CSV exported successfully"
                                withAnimation { showToast = true }
                            }
                            .disabled(allResults.isEmpty)
                        }

                        Divider()

                        // Enhanced CSV with column selection
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Enhanced CSV Export")
                                .fontWeight(.medium)
                            Text("Choose columns to include")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140))], spacing: 6) {
                                ForEach(allColumns, id: \.self) { col in
                                    Toggle(col, isOn: Binding(
                                        get: { selectedColumns.contains(col) },
                                        set: { isOn in
                                            if isOn { selectedColumns.insert(col) }
                                            else { selectedColumns.remove(col) }
                                        }
                                    ))
                                    .toggleStyle(.checkbox)
                                    .font(.caption)
                                }
                            }

                            Button("Export Enhanced CSV") {
                                ImportExportService.exportEnhancedCSV(results: allResults, columns: selectedColumns)
                                toastMessage = "Enhanced CSV exported successfully"
                                withAnimation { showToast = true }
                            }
                            .disabled(allResults.isEmpty || selectedColumns.isEmpty)
                        }

                        Divider()

                        // JSON backup
                        HStack {
                            VStack(alignment: .leading) {
                                Text("JSON Full Backup")
                                    .fontWeight(.medium)
                                Text("Export all apps, keywords, and results as JSON")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Export JSON") {
                                ImportExportService.exportJSON(modelContext: modelContext)
                                toastMessage = "JSON backup exported successfully"
                                withAnimation { showToast = true }
                            }
                        }

                        Divider()

                        // JSON import
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Restore from JSON Backup")
                                    .fontWeight(.medium)
                                Text("Import apps and keywords from a JSON backup file")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Import JSON") {
                                ImportExportService.importJSON(modelContext: modelContext)
                                toastMessage = "JSON backup restored successfully"
                                withAnimation { showToast = true }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding()
        }
        .navigationTitle("Import / Export")
        .toast(isPresented: $showToast, message: toastMessage)
    }
}
