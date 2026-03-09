import Foundation

actor ITunesSearchService {
    private var lastRequestTime: Date = .distantPast
    private let minInterval: TimeInterval = 0.3 // 300ms rate limit

    struct SearchResponse: Codable, Sendable {
        let resultCount: Int
        let results: [AppResult]
    }

    struct AppResult: Codable, Sendable {
        let trackId: Int
        let trackName: String
        let bundleId: String
        let sellerName: String
        let averageUserRating: Double?
        let userRatingCount: Int?
        let price: Double?
        let trackViewUrl: String
        let artworkUrl100: String?
        let artworkUrl512: String?
        let description: String?
        let primaryGenreName: String?
        let currentVersionReleaseDate: String?
        let releaseDate: String?

        var iconUrl: String {
            artworkUrl512 ?? artworkUrl100 ?? ""
        }

        var rating: Double {
            averageUserRating ?? 0
        }

        var ratingCount: Int {
            userRatingCount ?? 0
        }
    }

    private func rateLimit() async {
        let elapsed = Date().timeIntervalSince(lastRequestTime)
        if elapsed < minInterval {
            try? await Task.sleep(for: .milliseconds(Int((minInterval - elapsed) * 1000)))
        }
        lastRequestTime = Date()
    }

    func searchApps(term: String, country: String = "US", limit: Int = 50) async throws -> [AppResult] {
        await rateLimit()

        var components = URLComponents(string: "https://itunes.apple.com/search")!
        components.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "media", value: "software"),
            URLQueryItem(name: "limit", value: String(limit)),
        ]

        guard let url = components.url else {
            throw ITunesError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ITunesError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        let searchResponse = try JSONDecoder().decode(SearchResponse.self, from: data)
        return searchResponse.results
    }

    func lookupById(_ trackId: Int, country: String = "US") async throws -> AppResult? {
        await rateLimit()

        var components = URLComponents(string: "https://itunes.apple.com/lookup")!
        components.queryItems = [
            URLQueryItem(name: "id", value: String(trackId)),
            URLQueryItem(name: "country", value: country),
        ]

        guard let url = components.url else {
            throw ITunesError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ITunesError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        let searchResponse = try JSONDecoder().decode(SearchResponse.self, from: data)
        return searchResponse.results.first
    }

    func lookupByBundleId(_ bundleId: String, country: String = "US") async throws -> AppResult? {
        await rateLimit()

        var components = URLComponents(string: "https://itunes.apple.com/lookup")!
        components.queryItems = [
            URLQueryItem(name: "bundleId", value: bundleId),
            URLQueryItem(name: "country", value: country),
        ]

        guard let url = components.url else {
            throw ITunesError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ITunesError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        let searchResponse = try JSONDecoder().decode(SearchResponse.self, from: data)
        return searchResponse.results.first
    }

    func findAppRank(keyword: String, trackId: Int, country: String = "US") async throws -> Int? {
        let results = try await searchApps(term: keyword, country: country, limit: 50)
        return results.firstIndex(where: { $0.trackId == trackId }).map { $0 + 1 }
    }

    /// Extract track ID from an App Store URL
    static func extractTrackId(from urlString: String) -> Int? {
        // Pattern: https://apps.apple.com/.../id123456789
        guard let url = URL(string: urlString),
              let lastComponent = url.pathComponents.last,
              lastComponent.hasPrefix("id") else {
            return nil
        }
        return Int(lastComponent.dropFirst(2))
    }
}

nonisolated enum ITunesError: LocalizedError {
    case invalidURL
    case httpError(Int)
    case noResults

    var errorDescription: String? {
        switch self {
        case .invalidURL: "Invalid URL"
        case .httpError(let code): "HTTP error: \(code)"
        case .noResults: "No results found"
        }
    }
}
