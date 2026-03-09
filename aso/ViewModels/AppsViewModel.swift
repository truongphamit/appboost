import Foundation
import SwiftData

@Observable
final class AppsViewModel {
    var apps: [ASOApp] = []
    var showingAddSheet = false
    var addAppURL: String = ""
    var isLoading = false
    var errorMessage: String?

    private let itunesService = ITunesSearchService()

    func loadApps(modelContext: ModelContext) {
        let descriptor = FetchDescriptor<ASOApp>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        apps = (try? modelContext.fetch(descriptor)) ?? []
    }

    func addApp(from urlString: String, modelContext: ModelContext) async {
        guard let trackId = ITunesSearchService.extractTrackId(from: urlString) else {
            errorMessage = "Invalid App Store URL. Use format: https://apps.apple.com/.../id123456789"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            guard let appResult = try await itunesService.lookupById(trackId) else {
                errorMessage = "App not found on the App Store"
                isLoading = false
                return
            }

            let app = ASOApp(
                trackId: appResult.trackId,
                name: appResult.trackName,
                bundleId: appResult.bundleId,
                storeUrl: appResult.trackViewUrl,
                iconUrl: appResult.iconUrl,
                sellerName: appResult.sellerName
            )
            modelContext.insert(app)
            try modelContext.save()

            loadApps(modelContext: modelContext)
            addAppURL = ""
            showingAddSheet = false
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func deleteApp(_ app: ASOApp, modelContext: ModelContext) {
        modelContext.delete(app)
        try? modelContext.save()
        loadApps(modelContext: modelContext)
    }
}
