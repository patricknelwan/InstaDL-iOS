import Foundation

enum APIEndpoint {
    case mediaV2(mediaCode: String)
    case reel(mediaCode: String)
    case post(mediaCode: String)

    var path: String {
        switch self {
        case .mediaV2, .reel, .post:
            return "get_media_data_v2.php"
        }
    }

    var name: String {
        switch self {
        case .mediaV2:
            return "mediaV2"
        case .reel:
            return "reel"
        case .post:
            return "post"
        }
    }

    func urlRequest(config: APIConfig) throws -> URLRequest {
        guard var components = URLComponents(string: config.baseURL.appendingPathComponent(path).absoluteString) else {
            throw NetworkError.invalidURL
        }

        let mediaCode: String
        switch self {
        case let .mediaV2(code), let .reel(code), let .post(code):
            mediaCode = code
        }

        components.queryItems = [
            URLQueryItem(name: "media_code", value: mediaCode)
        ]

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = config.requestTimeout
        request.setValue(config.rapidAPIHost, forHTTPHeaderField: "x-rapidapi-host")
        request.setValue(config.rapidAPIKey, forHTTPHeaderField: "x-rapidapi-key")
        return request
    }
}
