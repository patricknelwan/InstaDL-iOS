import Foundation

struct MediaInfo: Identifiable, Equatable {
    let id: String
    let mediaType: MediaType
    let downloadURL: URL
    let thumbnailURL: URL?
    let isCarousel: Bool
    let carouselItems: [MediaInfo]
}
