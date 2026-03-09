import Foundation

nonisolated struct CompetitorInfo: Codable, Identifiable, Sendable {
    var id: Int { trackId }
    let trackId: Int
    let name: String
    let bundleId: String
    let sellerName: String
    let averageRating: Double
    let ratingCount: Int
    let price: Double
    let iconUrl: String
    let storeUrl: String
    let position: Int
}
