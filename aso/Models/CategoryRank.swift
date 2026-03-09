import Foundation
import SwiftData

@Model
final class CategoryRank {
    var trackId: Int
    var appName: String
    var genreId: Int
    var genreName: String
    var country: String
    var rank: Int
    var recordedAt: Date

    init(trackId: Int, appName: String, genreId: Int, genreName: String, country: String, rank: Int) {
        self.trackId = trackId
        self.appName = appName
        self.genreId = genreId
        self.genreName = genreName
        self.country = country
        self.rank = rank
        self.recordedAt = Date()
    }
}
