import Foundation
import SwiftData

@Model
final class CompetitorSnapshot {
    var trackId: Int
    var name: String
    var averageRating: Double
    var ratingCount: Int
    var price: Double
    var version: String
    var title: String
    var country: String
    var recordedAt: Date

    init(
        trackId: Int,
        name: String,
        averageRating: Double,
        ratingCount: Int,
        price: Double,
        version: String,
        title: String,
        country: String
    ) {
        self.trackId = trackId
        self.name = name
        self.averageRating = averageRating
        self.ratingCount = ratingCount
        self.price = price
        self.version = version
        self.title = title
        self.country = country
        self.recordedAt = Date()
    }
}
