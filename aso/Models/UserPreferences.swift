import Foundation

struct UserPreferences {
    @UserDefault("defaultCountry", defaultValue: "US")
    static var defaultCountry: String

    @UserDefault("defaultResultLimit", defaultValue: 50)
    static var defaultResultLimit: Int

    @UserDefault("popularityWeight", defaultValue: 60)
    static var popularityWeight: Int

    @UserDefault("difficultyWeight", defaultValue: 40)
    static var difficultyWeight: Int

    @UserDefault("autoRefreshIntervalHours", defaultValue: 24)
    static var autoRefreshIntervalHours: Int

    @UserDefault("rateLimitMs", defaultValue: 300)
    static var rateLimitMs: Int

    @UserDefault("maxKeywordsPerSearch", defaultValue: 20)
    static var maxKeywordsPerSearch: Int

    @UserDefault("maxCountriesPerSearch", defaultValue: 5)
    static var maxCountriesPerSearch: Int
}

@propertyWrapper
struct UserDefault<T> {
    let key: String
    let defaultValue: T

    init(_ key: String, defaultValue: T) {
        self.key = key
        self.defaultValue = defaultValue
    }

    var wrappedValue: T {
        get { UserDefaults.standard.object(forKey: key) as? T ?? defaultValue }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
}
