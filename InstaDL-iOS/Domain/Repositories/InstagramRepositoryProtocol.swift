import Foundation

protocol InstagramRepositoryProtocol {
    func getMediaInfo(from urlString: String) async -> Result<MediaInfo, AppError>
}
