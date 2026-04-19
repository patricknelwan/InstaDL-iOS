import Foundation

struct APIResponseDTO: Decodable {
    let data: MediaNodeDTO?
    let resources: [MediaNodeDTO]?
    let items: [MediaNodeDTO]?
    let carouselMedia: [MediaNodeDTO]?

    let id: String?
    let mediaType: Int?
    let type: FlexibleStringInt?
    let videoURL: String?
    let downloadURL: String?
    let mediaURL: String?
    let displayURL: String?
    let url: String?
    let imageVersions: ImageVersionsDTO?

    enum CodingKeys: String, CodingKey {
        case data
        case resources
        case items
        case carouselMedia = "carousel_media"
        case id
        case mediaType = "media_type"
        case type
        case videoURL = "video_url"
        case downloadURL = "download_url"
        case mediaURL = "media_url"
        case displayURL = "display_url"
        case url
        case imageVersions = "image_versions"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = container.decodeLossy(MediaNodeDTO.self, forKey: .data)
        resources = container.decodeLossy([MediaNodeDTO].self, forKey: .resources)
        items = container.decodeLossy([MediaNodeDTO].self, forKey: .items)
        carouselMedia = container.decodeLossy([MediaNodeDTO].self, forKey: .carouselMedia)
        id = container.decodeLossy(String.self, forKey: .id)
        mediaType = container.decodeLossy(Int.self, forKey: .mediaType)
        type = container.decodeLossy(FlexibleStringInt.self, forKey: .type)
        videoURL = container.decodeLossy(String.self, forKey: .videoURL)
        downloadURL = container.decodeLossy(String.self, forKey: .downloadURL)
        mediaURL = container.decodeLossy(String.self, forKey: .mediaURL)
        displayURL = container.decodeLossy(String.self, forKey: .displayURL)
        url = container.decodeLossy(String.self, forKey: .url)
        imageVersions = container.decodeLossy(ImageVersionsDTO.self, forKey: .imageVersions)
    }
}

struct MediaNodeDTO: Decodable {
    let id: String?
    let mediaType: Int?
    let type: FlexibleStringInt?
    let videoURL: String?
    let downloadURL: String?
    let mediaURL: String?
    let displayURL: String?
    let url: String?
    let thumbnailURL: String?

    let resources: [MediaNodeDTO]?
    let items: [MediaNodeDTO]?
    let carouselMedia: [MediaNodeDTO]?

    let imageVersions: ImageVersionsDTO?

    enum CodingKeys: String, CodingKey {
        case id
        case mediaType = "media_type"
        case type
        case videoURL = "video_url"
        case downloadURL = "download_url"
        case mediaURL = "media_url"
        case displayURL = "display_url"
        case url
        case thumbnailURL = "thumbnail_url"
        case thumbnailSrc = "thumbnail_src"
        case resources
        case items
        case carouselMedia = "carousel_media"
        case imageVersions = "image_versions"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = container.decodeLossy(String.self, forKey: .id)
        mediaType = container.decodeLossy(Int.self, forKey: .mediaType)
        type = container.decodeLossy(FlexibleStringInt.self, forKey: .type)
        videoURL = container.decodeLossy(String.self, forKey: .videoURL)
        downloadURL = container.decodeLossy(String.self, forKey: .downloadURL)
        mediaURL = container.decodeLossy(String.self, forKey: .mediaURL)
        displayURL = container.decodeLossy(String.self, forKey: .displayURL)
        url = container.decodeLossy(String.self, forKey: .url)
        thumbnailURL = container.decodeLossy(String.self, forKey: .thumbnailURL) ??
            container.decodeLossy(String.self, forKey: .thumbnailSrc)
        resources = container.decodeLossy([MediaNodeDTO].self, forKey: .resources)
        items = container.decodeLossy([MediaNodeDTO].self, forKey: .items)
        carouselMedia = container.decodeLossy([MediaNodeDTO].self, forKey: .carouselMedia)
        imageVersions = container.decodeLossy(ImageVersionsDTO.self, forKey: .imageVersions)
    }
}

struct ImageVersionsDTO: Decodable {
    let candidates: [ImageCandidateDTO]?
}

struct ImageCandidateDTO: Decodable {
    let url: String?
}

enum FlexibleStringInt: Decodable {
    case string(String)
    case int(Int)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else {
            throw DecodingError.typeMismatch(
                FlexibleStringInt.self,
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Expected String or Int")
            )
        }
    }

    var lowercasedString: String {
        switch self {
        case let .string(value):
            return value.lowercased()
        case let .int(value):
            return String(value)
        }
    }
}

private extension KeyedDecodingContainer {
    func decodeLossy<T: Decodable>(_ type: T.Type, forKey key: Key) -> T? {
        try? decodeIfPresent(type, forKey: key)
    }
}
