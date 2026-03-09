import SwiftUI
import SwiftData

struct MetadataOptimizerView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = MetadataOptimizerViewModel()
    @Query private var searchResults: [SearchResult]
    @State private var showToast = false
    @State private var toastMessage = ""

    var body: some View {
        HSplitView {
            // Editor panel
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    appSelector
                    metadataEditor
                    if let validation = viewModel.validation {
                        validationResults(validation)
                    }
                }
                .padding()
            }
            .frame(minWidth: 400)

            // History panel
            VStack(alignment: .leading, spacing: 8) {
                Text("Version History")
                    .font(.headline)
                    .padding(.horizontal)
                    .padding(.top)

                if viewModel.history.isEmpty {
                    Spacer()
                    EmptyStateView(
                        title: "No Versions",
                        subtitle: "Save your first metadata version",
                        systemImage: "clock.arrow.circlepath"
                    )
                    Spacer()
                } else {
                    List(viewModel.history) { metadata in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("v\(metadata.version)")
                                    .font(.headline)
                                Spacer()
                                Text(metadata.createdAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text("Title: \(metadata.title)")
                                .font(.caption)
                                .lineLimit(1)
                            Text("Subtitle: \(metadata.subtitle)")
                                .font(.caption)
                                .lineLimit(1)
                            if !metadata.notes.isEmpty {
                                Text(metadata.notes)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.loadVersion(metadata)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .frame(minWidth: 250, idealWidth: 300)
        }
        .navigationTitle("Metadata Optimizer")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.saveVersion(modelContext: modelContext)
                    let version = viewModel.history.count
                    toastMessage = "Version v\(version) saved"
                    withAnimation { showToast = true }
                } label: {
                    Label("Save Version", systemImage: "square.and.arrow.down")
                }
            }
        }
        .onAppear {
            viewModel.loadHistory(modelContext: modelContext)
        }
        .onChange(of: viewModel.title) { _, _ in viewModel.validate(searchResults: searchResults) }
        .onChange(of: viewModel.subtitle) { _, _ in viewModel.validate(searchResults: searchResults) }
        .onChange(of: viewModel.keywordField) { _, _ in viewModel.validate(searchResults: searchResults) }
        .toast(isPresented: $showToast, message: toastMessage)
    }

    private var appSelector: some View {
        HStack {
            Text("App")
                .font(.caption)
                .foregroundStyle(.secondary)
            AppSelectorMenu(selectedApp: $viewModel.selectedApp)
            Spacer()
            if let v = viewModel.validation {
                HStack(spacing: 4) {
                    Text("Score:")
                    ScoreBadge(v.score, label: "META", semantics: .higherIsBetter)
                }
            }
        }
    }

    private var metadataEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Title")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    CharacterCounter(current: viewModel.title.count, limit: AppMetadata.titleLimit)
                }
                TextField("App title", text: $viewModel.title)
                    .textFieldStyle(.roundedBorder)
            }

            // Subtitle
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Subtitle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    CharacterCounter(current: viewModel.subtitle.count, limit: AppMetadata.subtitleLimit)
                }
                TextField("App subtitle", text: $viewModel.subtitle)
                    .textFieldStyle(.roundedBorder)
            }

            // Keyword field
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Keywords")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    CharacterCounter(current: viewModel.keywordField.count, limit: AppMetadata.keywordFieldLimit)
                }
                TextField("keyword1,keyword2,keyword3", text: $viewModel.keywordField)
                    .textFieldStyle(.roundedBorder)
                Text("Separate keywords with commas. No spaces needed after commas.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            // Notes
            VStack(alignment: .leading, spacing: 4) {
                Text("Notes (optional)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Version notes", text: $viewModel.notes)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }

    @ViewBuilder
    private func validationResults(_ validation: MetadataValidation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Issues
            if !validation.issues.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Issues")
                        .font(.caption)
                        .foregroundStyle(.red)
                    ForEach(validation.issues, id: \.self) { issue in
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.yellow)
                                .font(.caption)
                            Text(issue)
                                .font(.caption)
                        }
                    }
                }
                .padding(10)
                .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            // Duplicate words
            if !validation.duplicateWords.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Duplicate Words (Apple penalizes)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text(validation.duplicateWords.joined(separator: ", "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            // Keyword coverage
            if !viewModel.trackedKeywords.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    let total = viewModel.trackedKeywords.count
                    let covered = validation.coveredKeywords.count
                    Text("Keyword Coverage: \(covered)/\(total)")
                        .font(.caption)
                        .foregroundStyle(covered == total ? .green : .orange)

                    if !validation.uncoveredKeywords.isEmpty {
                        Text("Not covered: \(validation.uncoveredKeywords.joined(separator: ", "))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(10)
                .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            // High opportunity suggestions
            if !validation.highOpportunityUncovered.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("High Opportunity Keywords (not in metadata)")
                        .font(.caption)
                        .foregroundStyle(.green)
                    ForEach(validation.highOpportunityUncovered, id: \.self) { kw in
                        Text("+ \(kw)")
                            .font(.caption)
                    }
                }
                .padding(10)
                .background(.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
