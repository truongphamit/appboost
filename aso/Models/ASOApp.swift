import Foundation
import SwiftData

@Model
final class ASOApp {
    @Attribute(.unique) var trackId: Int
    var name: String
    var bundleId: String
    var storeUrl: String
    var iconUrl: String
    var sellerName: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Keyword.app)
    var keywords: [Keyword] = []

    init(trackId: Int, name: String, bundleId: String, storeUrl: String, iconUrl: String, sellerName: String) {
        self.trackId = trackId
        self.name = name
        self.bundleId = bundleId
        self.storeUrl = storeUrl
        self.iconUrl = iconUrl
        self.sellerName = sellerName
        self.createdAt = Date()
    }
}
