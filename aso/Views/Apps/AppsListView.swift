import SwiftUI
import SwiftData

struct AppsListView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = AppsViewModel()

    var body: some View {
        Group {
            if viewModel.apps.isEmpty {
                EmptyStateView(
                    title: "No Apps Tracked",
                    subtitle: "Add an app using its App Store URL to track keyword rankings",
                    systemImage: "apps.iphone"
                )
            } else {
                List(viewModel.apps) { app in
                    NavigationLink(value: app.persistentModelID) {
                        AppRowView(app: app)
                    }
                    .contextMenu {
                        Button("Delete", role: .destructive) {
                            viewModel.deleteApp(app, modelContext: modelContext)
                        }
                    }
                }
                .navigationDestination(for: PersistentIdentifier.self) { id in
                    if let app = viewModel.apps.first(where: { $0.persistentModelID == id }) {
                        AppDetailView(app: app)
                    }
                }
            }
        }
        .navigationTitle("Apps")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    viewModel.showingAddSheet = true
                } label: {
                    Label("Add App", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.showingAddSheet) {
            AddAppView(viewModel: viewModel)
        }
        .onAppear {
            viewModel.loadApps(modelContext: modelContext)
        }
    }
}

struct AppRowView: View {
    let app: ASOApp

    var body: some View {
        HStack(spacing: 10) {
            AsyncImage(url: URL(string: app.iconUrl)) { image in
                image.resizable()
            } placeholder: {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary)
            }
            .frame(width: 36, height: 36)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .fontWeight(.medium)
                Text(app.sellerName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(app.keywords.count) keywords")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

struct AddAppView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var viewModel: AppsViewModel

    var body: some View {
        VStack(spacing: 16) {
            Text("Add App")
                .font(.headline)

            TextField("App Store URL", text: $viewModel.addAppURL)
                .textFieldStyle(.roundedBorder)
                .frame(width: 400)

            Text("Paste an App Store URL like:\nhttps://apps.apple.com/us/app/app-name/id123456789")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Button("Cancel") {
                    viewModel.showingAddSheet = false
                    viewModel.addAppURL = ""
                    viewModel.errorMessage = nil
                }
                .keyboardShortcut(.cancelAction)

                Button("Add") {
                    Task {
                        await viewModel.addApp(from: viewModel.addAppURL, modelContext: modelContext)
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(viewModel.addAppURL.isEmpty || viewModel.isLoading)
            }

            if viewModel.isLoading {
                ProgressView("Looking up app...")
            }
        }
        .padding(24)
        .frame(width: 450)
    }
}

struct AppDetailView: View {
    let app: ASOApp

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // App header
                HStack(spacing: 16) {
                    AsyncImage(url: URL(string: app.iconUrl)) { image in
                        image.resizable()
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.quaternary)
                    }
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(app.sellerName)
                            .foregroundStyle(.secondary)
                        Text(app.bundleId)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }

                Divider()

                // Keywords
                Text("Tracked Keywords (\(app.keywords.count))")
                    .font(.headline)

                if app.keywords.isEmpty {
                    Text("No keywords tracked yet. Use the Dashboard to search keywords with this app selected.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(app.keywords) { keyword in
                        HStack {
                            Text(keyword.keyword)
                            Spacer()
                            Text("\(keyword.searchResults.count) searches")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(app.name)
    }
}
