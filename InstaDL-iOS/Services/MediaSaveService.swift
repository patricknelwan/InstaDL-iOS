import Foundation
import OSLog
import Photos

protocol MediaSaveServiceProtocol {
    func save(fileURL: URL, mediaType: MediaType) async throws -> String
}

final class MediaSaveService: MediaSaveServiceProtocol {
    func save(fileURL: URL, mediaType: MediaType) async throws -> String {
        let status = await requestAuthorizationIfNeeded()

        guard status == .authorized || status == .limited else {
            throw AppError.permissionDenied
        }

        return try await withCheckedThrowingContinuation { continuation in
            var localIdentifier = ""

            PHPhotoLibrary.shared().performChanges {
                let request: PHAssetChangeRequest?
                switch mediaType {
                case .photo:
                    request = PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: fileURL)
                case .video, .reel:
                    request = PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
                }
                localIdentifier = request?.placeholderForCreatedAsset?.localIdentifier ?? ""
            } completionHandler: { success, error in
                if let error {
                    AppLogger.download.error("Save to Photos failed: \(error.localizedDescription, privacy: .public)")
                    continuation.resume(throwing: AppError.saveFailed)
                    return
                }

                if success {
                    continuation.resume(returning: localIdentifier)
                } else {
                    continuation.resume(throwing: AppError.saveFailed)
                }
            }
        }
    }

    private func requestAuthorizationIfNeeded() async -> PHAuthorizationStatus {
        let current = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if current == .notDetermined {
            return await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        }
        return current
    }
}
