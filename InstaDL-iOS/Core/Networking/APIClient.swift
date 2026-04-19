import Foundation
import OSLog

protocol APIClientProtocol {
    func get(endpoint: APIEndpoint) async throws -> APIResponseDTO
}

final class APIClient: APIClientProtocol {
    private let config: APIConfig
    private let session: URLSession

    init(config: APIConfig) {
        self.config = config

        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = config.requestTimeout
        sessionConfig.timeoutIntervalForResource = config.resourceTimeout
        self.session = URLSession(configuration: sessionConfig)
    }

    func get(endpoint: APIEndpoint) async throws -> APIResponseDTO {
        let request = try endpoint.urlRequest(config: config)
        let start = Date()

        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.unknown
            }

            let duration = Date().timeIntervalSince(start)
            AppLogger.networking.info("API call \(endpoint.name, privacy: .public) status=\(httpResponse.statusCode) elapsed=\(duration, privacy: .public)")

            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.requestFailed(statusCode: httpResponse.statusCode)
            }

            guard !data.isEmpty else {
                throw NetworkError.noData
            }

            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .useDefaultKeys

            do {
                return try decoder.decode(APIResponseDTO.self, from: data)
            } catch {
                throw NetworkError.decodingFailed
            }
        } catch let error as NetworkError {
            throw error
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .timedOut:
                    throw NetworkError.timeout
                case .notConnectedToInternet, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost:
                    throw NetworkError.connectivity
                default:
                    throw NetworkError.unknown
                }
            }
            throw NetworkError.unknown
        }
    }
}
