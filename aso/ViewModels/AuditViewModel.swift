import Foundation
import SwiftData

@Observable
final class AuditViewModel {
    var selectedApp: ASOApp?
    var report: AuditReport?
    var isAuditing = false
    var progressMessage: String = ""
    var errorMessage: String?

    private let auditService = ASOAuditService()

    var canAudit: Bool {
        selectedApp != nil && !isAuditing
    }

    func runAudit() async {
        guard let app = selectedApp else { return }
        isAuditing = true
        errorMessage = nil
        report = nil

        let keywords = app.keywords.map(\.keyword)

        do {
            report = try await auditService.audit(
                trackId: app.trackId,
                keywords: keywords
            ) { [weak self] message in
                self?.progressMessage = message
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isAuditing = false
        progressMessage = ""
    }
}
