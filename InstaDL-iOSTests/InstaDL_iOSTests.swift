import Foundation
import Testing
@testable import InstaDL_iOS

struct InstagramURLParserTests {
    @Test
    func extractsShortcodeFromSupportedHosts() {
        #expect(InstagramURLParser.extractShortcode(from: "https://www.instagram.com/p/ABC123/") == "ABC123")
        #expect(InstagramURLParser.extractShortcode(from: "https://instagram.com/reel/xyz_09?utm_source=ig_web_copy_link") == "xyz_09")
        #expect(InstagramURLParser.extractShortcode(from: "https://instagr.am/tv/TVCODE") == "TVCODE")
    }

    @Test
    func returnsNilForUnsupportedUrls() {
        #expect(InstagramURLParser.extractShortcode(from: "https://example.com/p/ABC") == nil)
        #expect(InstagramURLParser.extractShortcode(from: "not a url") == nil)
    }
}

struct MediaResponseParserTests {
    @Test
    func prioritizesDataWrapper() {
        let response = APIResponseDTO(
            data: MediaNodeDTO(
                id: "1",
                mediaType: 2,
                type: .string("video"),
                videoURL: "https://cdn.example.com/video.mp4",
                downloadURL: nil,
                mediaURL: nil,
                displayURL: nil,
                url: nil,
                thumbnailURL: nil,
                resources: nil,
                items: nil,
                carouselMedia: nil,
                imageVersions: nil
            ),
            resources: [MediaNodeDTO(id: "2", mediaType: 1, type: nil, videoURL: nil, downloadURL: nil, mediaURL: nil, displayURL: "https://cdn.example.com/image.jpg", url: nil, thumbnailURL: nil, resources: nil, items: nil, carouselMedia: nil, imageVersions: nil)],
            items: nil,
            carouselMedia: nil,
            id: nil,
            mediaType: nil,
            type: nil,
            videoURL: nil,
            downloadURL: nil,
            mediaURL: nil,
            displayURL: nil,
            url: nil,
            imageVersions: nil
        )

        let parsed = MediaResponseParser.parse(response)
        #expect(parsed?.downloadURL.absoluteString == "https://cdn.example.com/video.mp4")
        #expect(parsed?.mediaType == .video)
    }

    @Test
    func picksSingleMediaByPriorityOrder() {
        let response = APIResponseDTO(
            data: nil,
            resources: nil,
            items: nil,
            carouselMedia: nil,
            id: "root",
            mediaType: 1,
            type: .string("image"),
            videoURL: nil,
            downloadURL: "https://cdn.example.com/download.jpg",
            mediaURL: "https://cdn.example.com/media.jpg",
            displayURL: "https://cdn.example.com/display.jpg",
            url: "https://cdn.example.com/fallback.jpg",
            imageVersions: ImageVersionsDTO(candidates: [ImageCandidateDTO(url: "https://cdn.example.com/candidate.jpg")])
        )

        let parsed = MediaResponseParser.parse(response)
        #expect(parsed?.downloadURL.absoluteString == "https://cdn.example.com/download.jpg")
        #expect(parsed?.mediaType == .photo)
    }

    @Test
    func parsesCarouselFromItems() {
        let children = [
            MediaNodeDTO(id: "1", mediaType: 1, type: .string("image"), videoURL: nil, downloadURL: nil, mediaURL: nil, displayURL: "https://cdn.example.com/1.jpg", url: nil, thumbnailURL: nil, resources: nil, items: nil, carouselMedia: nil, imageVersions: nil),
            MediaNodeDTO(id: "2", mediaType: 2, type: .string("video"), videoURL: "https://cdn.example.com/2.mp4", downloadURL: nil, mediaURL: nil, displayURL: nil, url: nil, thumbnailURL: nil, resources: nil, items: nil, carouselMedia: nil, imageVersions: nil)
        ]

        let response = APIResponseDTO(
            data: nil,
            resources: nil,
            items: children,
            carouselMedia: nil,
            id: "parent",
            mediaType: nil,
            type: nil,
            videoURL: nil,
            downloadURL: nil,
            mediaURL: nil,
            displayURL: nil,
            url: nil,
            imageVersions: nil
        )

        let parsed = MediaResponseParser.parse(response)
        #expect(parsed?.isCarousel == true)
        #expect(parsed?.carouselItems.count == 2)
    }
}

struct EndpointSelectionTests {
    @Test
    func reelUrlUsesReelThenMediaFallback() async {
        let mock = MockAPIClient(
            responses: [
                .reel: .failure(NetworkError.requestFailed(statusCode: 500)),
                .mediaV2: .success(Self.sampleResponse)
            ]
        )
        let repo = InstagramRepository(apiClient: mock)

        let result = await repo.getMediaInfo(from: "https://www.instagram.com/reel/ABC123/")

        guard case .success = result else {
            Issue.record("Expected success from fallback endpoint")
            return
        }

        #expect(mock.called == [.reel, .mediaV2])
    }

    @Test
    func nonReelUsesMediaThenPostFallback() async {
        let mock = MockAPIClient(
            responses: [
                .mediaV2: .failure(NetworkError.requestFailed(statusCode: 500)),
                .post: .success(Self.sampleResponse)
            ]
        )
        let repo = InstagramRepository(apiClient: mock)

        let result = await repo.getMediaInfo(from: "https://www.instagram.com/p/ABC123/")

        guard case .success = result else {
            Issue.record("Expected success from fallback endpoint")
            return
        }

        #expect(mock.called == [.mediaV2, .post])
    }

    private static let sampleResponse = APIResponseDTO(
        data: nil,
        resources: nil,
        items: nil,
        carouselMedia: nil,
        id: "sample",
        mediaType: 1,
        type: .string("image"),
        videoURL: nil,
        downloadURL: nil,
        mediaURL: nil,
        displayURL: "https://cdn.example.com/image.jpg",
        url: nil,
        imageVersions: nil
    )
}

private final class MockAPIClient: APIClientProtocol {
    enum EndpointKey: Hashable {
        case mediaV2
        case reel
        case post

        init(endpoint: APIEndpoint) {
            switch endpoint {
            case .mediaV2:
                self = .mediaV2
            case .reel:
                self = .reel
            case .post:
                self = .post
            }
        }
    }

    let responses: [EndpointKey: Result<APIResponseDTO, Error>]
    var called: [EndpointKey] = []

    init(responses: [EndpointKey: Result<APIResponseDTO, Error>]) {
        self.responses = responses
    }

    func get(endpoint: APIEndpoint) async throws -> APIResponseDTO {
        let key = EndpointKey(endpoint: endpoint)
        called.append(key)

        switch responses[key] {
        case let .success(response):
            return response
        case let .failure(error):
            throw error
        case .none:
            throw NetworkError.unknown
        }
    }
}
