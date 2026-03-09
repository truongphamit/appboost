import SwiftUI
import SwiftData
import UserNotifications

struct CompetitorMonitorView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CompetitorSnapshot.recordedAt, order: .reverse) private var snapshots: [CompetitorSnapshot]
    @Query(sort: \SearchResult.searchedAt, order: .reverse) private var searchResults: [SearchResult]

    @State private var changes: [CompetitorChange] = []
    @State private var isMonitoring = false
    @State private var errorMessage: String?
    @State private var trackedCompetitorIds: Set<Int> = []
    @State private var showToast = false
    @State private var toastMessage = ""

    private let monitorService = CompetitorMonitorService()

    var trackedCompetitors: [CompetitorInfo] {
        var seen = Set<Int>()
        return searchResults.flatMap(\.competitorsData).filter { comp in
            guard !seen.contains(comp.trackId) else { return false }
            seen.insert(comp.trackId)
            return true
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button("Check for Changes") {
                    Task { await checkChanges() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isMonitoring || trackedCompetitorIds.isEmpty)

                Text("\(trackedCompetitorIds.count) competitors tracked")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button("Request Notification Permission") {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
                }
                .font(.caption)
            }
            .padding()

            Divider()

            if let error = errorMessage {
                ErrorBannerView(message: error, onDismiss: { errorMessage = nil }, onRetry: {
                    Task { await checkChanges() }
                })
                    .padding(.horizontal)
                    .padding(.top, 8)
            }

            if isMonitoring {
                Spacer()
                LoadingOverlay(message: "Checking competitors for changes...")
                Spacer()
            } else {
                HSplitView {
                    // Competitors list
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Competitors")
                            .font(.headline)
                            .padding()

                        List(trackedCompetitors) { comp in
                            HStack {
                                Toggle(isOn: Binding(
                                    get: { trackedCompetitorIds.contains(comp.trackId) },
                                    set: { isOn in
                                        if isOn {
                                            trackedCompetitorIds.insert(comp.trackId)
                                        } else {
                                            trackedCompetitorIds.remove(comp.trackId)
                                        }
                                    }
                                )) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(comp.name)
                                            .font(.caption)
                                            .lineLimit(1)
                                        Text(comp.sellerName)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .toggleStyle(.checkbox)
                            }
                        }
                    }
                    .frame(minWidth: 250)

                    // Changes
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Detected Changes")
                            .font(.headline)
                            .padding()

                        if changes.isEmpty {
                            Spacer()
                            EmptyStateView(
                                title: "No Changes",
                                subtitle: "Select competitors and check for changes to detect title changes, rating jumps, new versions, and price changes",
                                systemImage: "bell"
                            )
                            Spacer()
                        } else {
                            List(changes) { change in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Image(systemName: changeIcon(change.changeType))
                                            .foregroundStyle(changeColor(change.changeType))
                                        Text(change.appName)
                                            .fontWeight(.medium)
                                        Spacer()
                                        Text(change.changeType.rawValue)
                                            .font(.caption)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(changeColor(change.changeType).opacity(0.15), in: RoundedRectangle(cornerRadius: 4))
                                    }

                                    HStack {
                                        Text(change.oldValue)
                                            .font(.caption)
                                            .foregroundStyle(.red)
                                        Image(systemName: "arrow.right")
                                            .font(.caption2)
                                        Text(change.newValue)
                                            .font(.caption)
                                            .foregroundStyle(.green)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Competitor Monitor")
        .toast(isPresented: $showToast, message: toastMessage)
    }

    private func checkChanges() async {
        isMonitoring = true
        errorMessage = nil
        changes = []

        let ids = Array(trackedCompetitorIds)

        do {
            let result = try await monitorService.checkForChanges(
                trackIds: ids,
                existingSnapshots: snapshots
            )

            changes = result.changes

            for snapshot in result.newSnapshots {
                modelContext.insert(snapshot)
            }
            try? modelContext.save()

            // Send notifications for changes
            for change in result.changes {
                CompetitorMonitorService.sendNotification(change: change)
            }

            if result.changes.isEmpty {
                toastMessage = "No changes found"
            } else {
                toastMessage = "\(result.changes.count) changes detected"
            }
            withAnimation { showToast = true }
        } catch {
            errorMessage = error.localizedDescription
        }

        isMonitoring = false
    }

    private func changeIcon(_ type: CompetitorChange.ChangeType) -> String {
        switch type {
        case .ratingJump: "star.fill"
        case .titleChange: "textformat"
        case .newVersion: "arrow.clockwise.circle"
        case .priceChange: "dollarsign.circle"
        case .ratingCountJump: "chart.bar.fill"
        }
    }

    private func changeColor(_ type: CompetitorChange.ChangeType) -> Color {
        switch type {
        case .ratingJump: .yellow
        case .titleChange: .blue
        case .newVersion: .green
        case .priceChange: .orange
        case .ratingCountJump: .purple
        }
    }
}
