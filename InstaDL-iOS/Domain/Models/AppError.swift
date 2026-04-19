import Foundation

enum AppError: Error, LocalizedError, Equatable {
    case invalidURL
    case unsupportedURL
    case privateOrUnavailable
    case apiQuotaExceeded
    case networkUnavailable
    case timeout
    case downloadFailed
    case permissionDenied
    case saveFailed
    case configurationError
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Please enter a valid Instagram URL."
        case .unsupportedURL:
            return "Could not extract media code from this URL."
        case .privateOrUnavailable:
            return "This post may be private or unavailable."
        case .apiQuotaExceeded:
            return "API quota exceeded. Please try again later."
        case .networkUnavailable:
            return "Network appears unavailable. Check your connection and retry."
        case .timeout:
            return "Request timed out. Please try again."
        case .downloadFailed:
            return "Download failed. Please retry."
        case .permissionDenied:
            return "Photos permission denied. Please enable it in Settings."
        case .saveFailed:
            return "Downloaded media could not be saved to Photos."
        case .configurationError:
            return "App configuration is missing API settings."
        case let .unknown(message):
            return message
        }
    }
}
