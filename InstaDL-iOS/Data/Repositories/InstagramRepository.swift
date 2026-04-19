import Foundation
import OSLog

final class InstagramRepository: InstagramRepositoryProtocol {
    private let apiClient: APIClientProtocol

    init(apiClient: APIClientProtocol) {
        self.apiClient = apiClient
    }

    func getMediaInfo(from urlString: String) async -> Result<MediaInfo, AppError> {
        guard URL(string: urlString) != nil else {
            return .failure(.invalidURL)
        }

        guard let shortcode = InstagramURLParser.extractShortcode(from: urlString) else {
            return .failure(.unsupportedURL)
        }

        let endpoints: [APIEndpoint]
        if InstagramURLParser.isReelURL(urlString) {
            endpoints = [.reel(mediaCode: shortcode), .mediaV2(mediaCode: shortcode)]
        } else {
            endpoints = [.mediaV2(mediaCode: shortcode), .post(mediaCode: shortcode)]
        }

        var lastAppError: AppError = .privateOrUnavailable

        for (index, endpoint) in endpoints.enumerated() {
            do {
                let response = try await apiClient.get(endpoint: endpoint)
                if let parsed = MediaResponseParser.parse(response) {
                    if index > 0 {
                        AppLogger.networking.info("Fallback endpoint used: \(endpoint.name, privacy: .public)")
                    }
                    return .success(parsed)
                }
                lastAppError = .privateOrUnavailable
            } catch let error as AppError {
                lastAppError = error
            } catch let error as NetworkError {
                lastAppError = mapNetworkError(error)
                AppLogger.networking.error("Endpoint \(endpoint.name, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            } catch {
                lastAppError = .unknown("Something went wrong while fetching media.")
            }
        }

        return .failure(lastAppError)
    }

    private func mapNetworkError(_ error: NetworkError) -> AppError {
        switch error {
        case .timeout:
            return .timeout
        case .connectivity:
            return .networkUnavailable
        case let .requestFailed(statusCode):
            if statusCode == 429 {
                return .apiQuotaExceeded
            }
            return .privateOrUnavailable
        case .decodingFailed, .noData:
            return .privateOrUnavailable
        case .invalidURL:
            return .invalidURL
        case .unknown:
            return .unknown("Unexpected network error occurred.")
        }
    }
}
