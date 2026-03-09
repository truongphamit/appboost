import Foundation

actor CategoryRankService {
    struct RSSFeed: Codable, Sendable {
        let feed: FeedContent?

        struct FeedContent: Codable {
            let entry: [FeedEntry]?
        }

        struct FeedEntry: Codable {
            let id: IDContent?
            let title: IDLabel?
            let category: CategoryInfo?

            private enum CodingKeys: String, CodingKey {
                case id, title, category
            }

            struct IDContent: Codable {
                let attributes: IDAttributes?

                private enum CodingKeys: String, CodingKey {
                    case attributes
                }

                struct IDAttributes: Codable {
                    let id: String?

                    private enum CodingKeys: String, CodingKey {
                        case id = "im:id"
                    }
                }
            }

            struct IDLabel: Codable {
                let label: String?
            }

            struct CategoryInfo: Codable {
                let attributes: CategoryAttributes?

                struct CategoryAttributes: Codable {
                    let label: String?
                    let id: String?

                    private enum CodingKeys: String, CodingKey {
                        case label
                        case id = "im:id"
                    }
                }
            }
        }
    }

    struct RankEntry: Sendable, Identifiable {
        var id: Int { trackId }
        let trackId: Int
        let appName: String
        let rank: Int
        let genreId: Int
        let genreName: String
    }

    static let genres: [(id: Int, name: String)] = [
        (6000, "Business"),
        (6001, "Weather"),
        (6002, "Utilities"),
        (6003, "Travel"),
        (6004, "Sports"),
        (6005, "Social Networking"),
        (6006, "Reference"),
        (6007, "Productivity"),
        (6008, "Photo & Video"),
        (6009, "News"),
        (6010, "Navigation"),
        (6011, "Music"),
        (6012, "Lifestyle"),
        (6013, "Health & Fitness"),
        (6014, "Games"),
        (6015, "Finance"),
        (6016, "Entertainment"),
        (6017, "Education"),
        (6018, "Books"),
        (6020, "Medical"),
        (6021, "Magazines & Newspapers"),
        (6022, "Catalogs"),
        (6023, "Food & Drink"),
        (6024, "Shopping"),
    ]

    func fetchRanking(genreId: Int, country: String = "US", limit: Int = 200) async throws -> [RankEntry] {
        let urlString = "https://itunes.apple.com/\(country.lowercased())/rss/topfreeapplications/genre=\(genreId)/limit=\(limit)/json"

        guard let url = URL(string: urlString) else {
            throw ITunesError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ITunesError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        let feed = try JSONDecoder().decode(RSSFeed.self, from: data)

        let genreName = Self.genres.first { $0.id == genreId }?.name ?? "Unknown"

        return (feed.feed?.entry ?? []).enumerated().compactMap { index, entry in
            guard let idStr = entry.id?.attributes?.id, let trackId = Int(idStr) else { return nil }
            return RankEntry(
                trackId: trackId,
                appName: entry.title?.label ?? "Unknown",
                rank: index + 1,
                genreId: genreId,
                genreName: genreName
            )
        }
    }

    func findAppRank(trackId: Int, genreId: Int, country: String = "US") async throws -> Int? {
        let ranking = try await fetchRanking(genreId: genreId, country: country)
        return ranking.first(where: { $0.trackId == trackId })?.rank
    }
}
