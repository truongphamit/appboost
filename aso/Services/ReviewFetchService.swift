import Foundation

actor ReviewFetchService {
    struct Review: Identifiable, Sendable {
        let id: String
        let title: String
        let content: String
        let rating: Int
        let author: String
        let appVersion: String
        let date: Date?
    }

    struct ReviewFeed: Codable, Sendable {
        let feed: FeedContent?

        struct FeedContent: Codable {
            let entry: [ReviewEntry]?
        }

        struct ReviewEntry: Codable {
            let id: IDLabel?
            let title: IDLabel?
            let content: IDLabel?
            let author: Author?
            let rating: IDLabel?
            let version: IDLabel?

            private enum CodingKeys: String, CodingKey {
                case id, title, content, author, version
                case rating = "im:rating"
            }

            struct IDLabel: Codable {
                let label: String?
            }

            struct Author: Codable {
                let name: IDLabel?
            }
        }
    }

    func fetchReviews(trackId: Int, country: String = "US", page: Int = 1) async throws -> [Review] {
        let urlString = "https://itunes.apple.com/\(country.lowercased())/rss/customerreviews/page=\(page)/id=\(trackId)/sortby=mostrecent/json"

        guard let url = URL(string: urlString) else {
            throw ITunesError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ITunesError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        let feed = try JSONDecoder().decode(ReviewFeed.self, from: data)

        return feed.feed?.entry?.compactMap { entry in
            Review(
                id: entry.id?.label ?? UUID().uuidString,
                title: entry.title?.label ?? "",
                content: entry.content?.label ?? "",
                rating: Int(entry.rating?.label ?? "0") ?? 0,
                author: entry.author?.name?.label ?? "",
                appVersion: entry.version?.label ?? "",
                date: nil
            )
        } ?? []
    }
}
