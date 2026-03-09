import SwiftUI
import SwiftData

struct ASOAuditView: View {
    @State private var viewModel = AuditViewModel()
    @State private var showToast = false
    @State private var toastMessage = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AppSelectorMenu(selectedApp: $viewModel.selectedApp)

                Button("Run Audit") {
                    Task {
                        await viewModel.runAudit()
                        if viewModel.report != nil {
                            toastMessage = "Audit complete"
                            withAnimation { showToast = true }
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canAudit)

                Spacer()
            }
            .padding()

            Divider()

            if let error = viewModel.errorMessage {
                ErrorBannerView(message: error, onDismiss: {
                    viewModel.errorMessage = nil
                }, onRetry: {
                    Task {
                        await viewModel.runAudit()
                        if viewModel.report != nil {
                            toastMessage = "Audit complete"
                            withAnimation { showToast = true }
                        }
                    }
                })
                .padding(.horizontal)
                .padding(.top, 8)
            }

            if viewModel.isAuditing {
                Spacer()
                LoadingOverlay(message: viewModel.progressMessage)
                Spacer()
            } else if let report = viewModel.report {
                auditResults(report)
            } else {
                Spacer()
                EmptyStateView(
                    title: "ASO Audit",
                    subtitle: "Select a tracked app and run an audit to get a comprehensive ASO score",
                    systemImage: "checkmark.shield"
                )
                Spacer()
            }
        }
        .navigationTitle("ASO Audit")
        .toast(isPresented: $showToast, message: toastMessage)
    }

    @ViewBuilder
    private func auditResults(_ report: AuditReport) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Overall score
                HStack {
                    VStack(alignment: .leading) {
                        Text(report.appName)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("ASO Health Score")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    ScoreBadge(report.overallScore, label: "OVERALL", semantics: .higherIsBetter)
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                // Individual scores
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                    auditCard(
                        title: "Title Optimization",
                        score: report.titleAnalysis.score,
                        icon: "textformat",
                        details: [
                            "Length: \(report.titleAnalysis.length) characters",
                            "Keywords in title: \(report.titleAnalysis.hasKeywords ? "Yes" : "No")"
                        ]
                    )

                    auditCard(
                        title: "Rating Health",
                        score: report.ratingHealth.score,
                        icon: "star.fill",
                        details: [
                            "Rating: \(String(format: "%.1f", report.ratingHealth.averageRating))",
                            "Count: \(report.ratingHealth.ratingCount.formatted())",
                            "Status: \(report.ratingHealth.level.rawValue)"
                        ]
                    )

                    auditCard(
                        title: "Update Freshness",
                        score: report.updateRecency.score,
                        icon: "arrow.clockwise",
                        details: [
                            report.updateRecency.daysSinceUpdate.map { "Last update: \($0) days ago" } ?? "Unknown",
                            report.updateRecency.isStale ? "Stale - update needed" : "Fresh"
                        ]
                    )

                    auditCard(
                        title: "Competitive Position",
                        score: report.competitivePosition.positionScore,
                        icon: "chart.bar.fill",
                        details: [
                            "Avg competitor rating: \(String(format: "%.1f", report.competitivePosition.avgCompetitorRating))",
                            "Avg competitor reviews: \(report.competitivePosition.avgCompetitorRatingCount.formatted())"
                        ]
                    )
                }

                // Recommendations
                if !report.recommendations.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Recommendations")
                            .font(.headline)

                        ForEach(report.recommendations, id: \.self) { rec in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundStyle(.blue)
                                    .font(.caption)
                                    .padding(.top, 2)
                                Text(rec)
                                    .font(.callout)
                            }
                        }
                    }
                    .padding()
                    .background(.blue.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
    }

    private func auditCard(title: String, score: Int, icon: String, details: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                Spacer()
                ScoreBadge(score, semantics: .higherIsBetter)
            }

            ForEach(details, id: \.self) { detail in
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
