import Foundation
import SwiftData
import UserNotifications

struct CompetitorChange: Identifiable {
    let id = UUID()
    let appName: String
    let trackId: Int
    let changeType: ChangeType
    let oldValue: String
    let newValue: String
    let detectedAt = Date()

    enum ChangeType: String {
        case ratingJump = "Rating Jump"
        case titleChange = "Title Changed"
        case newVersion = "New Version"
        case priceChange = "Price Changed"
        case ratingCountJump = "Rating Count Jump"
    }
}

actor CompetitorMonitorService {
    private let itunesService = ITunesSearchService()

    func checkForChanges(
        trackIds: [Int],
        existingSnapshots: [CompetitorSnapshot],
        country: String = "US"
    ) async throws -> (changes: [CompetitorChange], newSnapshots: [CompetitorSnapshot]) {
        var allChanges: [CompetitorChange] = []
        var newSnapshots: [CompetitorSnapshot] = []

        for trackId in trackIds {
            guard let app = try await itunesService.lookupById(trackId, country: country) else { continue }

            let latest = existingSnapshots
                .filter { $0.trackId == trackId && $0.country == country }
                .max(by: { $0.recordedAt < $1.recordedAt })

            let snapshot = CompetitorSnapshot(
                trackId: app.trackId,
                name: app.trackName,
                averageRating: app.rating,
                ratingCount: app.ratingCount,
                price: app.price ?? 0,
                version: app.currentVersionReleaseDate ?? "",
                title: app.trackName,
                country: country
            )
            newSnapshots.append(snapshot)

            guard let prev = latest else { continue }

            // Detect changes
            if app.trackName != prev.title {
                allChanges.append(CompetitorChange(
                    appName: app.trackName,
                    trackId: trackId,
                    changeType: .titleChange,
                    oldValue: prev.title,
                    newValue: app.trackName
                ))
            }

            if abs(app.rating - prev.averageRating) >= 0.3 {
                allChanges.append(CompetitorChange(
                    appName: app.trackName,
                    trackId: trackId,
                    changeType: .ratingJump,
                    oldValue: String(format: "%.1f", prev.averageRating),
                    newValue: String(format: "%.1f", app.rating)
                ))
            }

            let ratingGrowth = Double(app.ratingCount - prev.ratingCount) / Double(max(prev.ratingCount, 1))
            if ratingGrowth > 0.1 {
                allChanges.append(CompetitorChange(
                    appName: app.trackName,
                    trackId: trackId,
                    changeType: .ratingCountJump,
                    oldValue: "\(prev.ratingCount)",
                    newValue: "\(app.ratingCount)"
                ))
            }

            let currentVersion = app.currentVersionReleaseDate ?? ""
            if !currentVersion.isEmpty && currentVersion != prev.version {
                allChanges.append(CompetitorChange(
                    appName: app.trackName,
                    trackId: trackId,
                    changeType: .newVersion,
                    oldValue: prev.version,
                    newValue: currentVersion
                ))
            }

            if abs((app.price ?? 0) - prev.price) > 0.01 {
                allChanges.append(CompetitorChange(
                    appName: app.trackName,
                    trackId: trackId,
                    changeType: .priceChange,
                    oldValue: String(format: "$%.2f", prev.price),
                    newValue: String(format: "$%.2f", app.price ?? 0)
                ))
            }
        }

        return (allChanges, newSnapshots)
    }

    static func sendNotification(change: CompetitorChange) {
        let content = UNMutableNotificationContent()
        content.title = "Competitor Alert: \(change.appName)"
        content.body = "\(change.changeType.rawValue): \(change.oldValue) -> \(change.newValue)"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: change.id.uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}
