import Foundation

struct APIConfig {
    private static let debugFallbackHost = "instagram-scraper-stable-api.p.rapidapi.com"
    private static let debugFallbackKey = "951b2fafd4mshff94f65724bbcf0p1392b7jsnd47e215c8f6b"

    let rapidAPIHost: String
    let rapidAPIKey: String
    let baseURL: URL
    let requestTimeout: TimeInterval
    let resourceTimeout: TimeInterval

    init(
        rapidAPIHost: String,
        rapidAPIKey: String,
        baseURL: URL = URL(string: "https://instagram-scraper-stable-api.p.rapidapi.com/")!,
        requestTimeout: TimeInterval = 30,
        resourceTimeout: TimeInterval = 60
    ) {
        self.rapidAPIHost = rapidAPIHost
        self.rapidAPIKey = rapidAPIKey
        self.baseURL = baseURL
        self.requestTimeout = requestTimeout
        self.resourceTimeout = resourceTimeout
    }

    static func fromBundle() throws -> APIConfig {
        let host = resolvedValue(for: "RAPIDAPI_HOST")
        let key = resolvedValue(for: "RAPIDAPI_KEY")

        #if DEBUG
        let resolvedHost = validated(host) ?? debugFallbackHost
        let resolvedKey = validated(key) ?? debugFallbackKey
        guard !resolvedHost.isEmpty, !resolvedKey.isEmpty else {
            assertionFailure("Missing RAPIDAPI_HOST or RAPIDAPI_KEY in build configuration")
            throw AppError.configurationError
        }
        return APIConfig(rapidAPIHost: resolvedHost, rapidAPIKey: resolvedKey)
        #else
        guard let host = validated(host),
              let key = validated(key) else {
            #if DEBUG
            assertionFailure("Missing RAPIDAPI_HOST or RAPIDAPI_KEY in build configuration")
            #endif
            throw AppError.configurationError
        }

        return APIConfig(rapidAPIHost: host, rapidAPIKey: key)
        #endif
    }

    private static func resolvedValue(for key: String) -> String? {
        if let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty {
            return value
        }
        return ProcessInfo.processInfo.environment[key]
    }

    private static func validated(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard !trimmed.contains("$(") else { return nil }
        guard trimmed != "SET_AT_BUILD_TIME" else { return nil }
        return trimmed
    }
}
