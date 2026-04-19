import SwiftUI

struct MediaPreviewCard: View {
    let mediaInfo: MediaInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let thumbnailURL = mediaInfo.thumbnailURL {
                AsyncImage(url: thumbnailURL) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    default:
                        Color.gray.opacity(0.2)
                    }
                }
                .frame(height: 220)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            HStack(spacing: 8) {
                Text(mediaInfo.mediaType.rawValue.capitalized)
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.blue.opacity(0.15), in: Capsule())

                if mediaInfo.isCarousel {
                    Text("Carousel: \(mediaInfo.carouselItems.count)")
                        .font(.subheadline.weight(.semibold))
                }
            }

            Text(mediaInfo.downloadURL.absoluteString)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
    }
}
