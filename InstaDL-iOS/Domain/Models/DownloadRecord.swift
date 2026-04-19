import Foundation

struct DownloadRecord: Identifiable, Equatable {
    let id: UUID
    let sourceURL: String
    let assetIdentifier: String?
    let mediaType: MediaType
    let thumbnailURL: String?
    let createdAt: Date
}
