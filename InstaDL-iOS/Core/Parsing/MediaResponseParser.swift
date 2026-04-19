import Foundation

enum MediaResponseParser {
    static func parse(_ response: APIResponseDTO) -> MediaInfo? {
        if let data = response.data, let parsed = parseNode(data) {
            return parsed
        }

        if let resources = response.resources, let parsed = parseCarousel(items: resources, parentID: response.id) {
            return parsed
        }

        if let items = response.items, let parsed = parseCarousel(items: items, parentID: response.id) {
            return parsed
        }

        if let carousel = response.carouselMedia, let parsed = parseCarousel(items: carousel, parentID: response.id) {
            return parsed
        }

        return parseSingle(
            id: response.id,
            mediaType: response.mediaType,
            type: response.type,
            videoURL: response.videoURL,
            downloadURL: response.downloadURL,
            mediaURL: response.mediaURL,
            displayURL: response.displayURL,
            url: response.url,
            imageVersions: response.imageVersions,
            thumbnailURL: nil
        )
    }

    private static func parseNode(_ node: MediaNodeDTO) -> MediaInfo? {
        if let resources = node.resources, let parsed = parseCarousel(items: resources, parentID: node.id) {
            return parsed
        }

        if let items = node.items, let parsed = parseCarousel(items: items, parentID: node.id) {
            return parsed
        }

        if let carousel = node.carouselMedia, let parsed = parseCarousel(items: carousel, parentID: node.id) {
            return parsed
        }

        return parseSingle(
            id: node.id,
            mediaType: node.mediaType,
            type: node.type,
            videoURL: node.videoURL,
            downloadURL: node.downloadURL,
            mediaURL: node.mediaURL,
            displayURL: node.displayURL,
            url: node.url,
            imageVersions: node.imageVersions,
            thumbnailURL: node.thumbnailURL
        )
    }

    private static func parseCarousel(items: [MediaNodeDTO], parentID: String?) -> MediaInfo? {
        let children = items.compactMap(parseNode)
        guard let first = children.first else {
            return nil
        }

        return MediaInfo(
            id: parentID ?? first.id,
            mediaType: first.mediaType,
            downloadURL: first.downloadURL,
            thumbnailURL: first.thumbnailURL,
            isCarousel: children.count > 1,
            carouselItems: children
        )
    }

    private static func parseSingle(
        id: String?,
        mediaType: Int?,
        type: FlexibleStringInt?,
        videoURL: String?,
        downloadURL: String?,
        mediaURL: String?,
        displayURL: String?,
        url: String?,
        imageVersions: ImageVersionsDTO?,
        thumbnailURL: String?
    ) -> MediaInfo? {
        let candidates = [
            videoURL,
            downloadURL,
            mediaURL,
            displayURL,
            url,
            imageVersions?.candidates?.first?.url
        ]

        guard let selectedURL = candidates.compactMap({ $0 }).first,
              let finalURL = URL(string: selectedURL) else {
            return nil
        }

        let isVideo =
            (type?.lowercasedString.contains("video") ?? false) ||
            mediaType == 2 ||
            videoURL != nil

        let thumbnail: URL?
        if let thumbnailURL, let thumb = URL(string: thumbnailURL) {
            thumbnail = thumb
        } else {
            thumbnail = finalURL
        }

        return MediaInfo(
            id: id ?? UUID().uuidString,
            mediaType: isVideo ? .video : .photo,
            downloadURL: finalURL,
            thumbnailURL: thumbnail,
            isCarousel: false,
            carouselItems: []
        )
    }
}
