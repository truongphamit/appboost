import Foundation

nonisolated struct DownloadEstimate: Codable, Sendable {
    let dailyLow: Int
    let dailyHigh: Int
    let monthlyLow: Int
    let monthlyHigh: Int

    var dailyRange: String {
        "\(dailyLow.formatted()) - \(dailyHigh.formatted())"
    }

    var monthlyRange: String {
        "\(monthlyLow.formatted()) - \(monthlyHigh.formatted())"
    }
}
