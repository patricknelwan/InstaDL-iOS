import Foundation
import Combine

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var urlText: String = ""
    @Published var isLoading: Bool = false
    @Published var mediaInfo: MediaInfo?
    @Published var isDownloading: Bool = false
    @Published var progress: Double = 0
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var shouldShowSettingsHint: Bool = false

    private let instagramRepository: InstagramRepositoryProtocol
    private let historyRepository: HistoryRepositoryProtocol
    private let mediaDownloadService: MediaDownloadServiceProtocol
    private let mediaSaveService: MediaSaveServiceProtocol

    init(
        instagramRepository: InstagramRepositoryProtocol,
        historyRepository: HistoryRepositoryProtocol,
        mediaDownloadService: MediaDownloadServiceProtocol,
        mediaSaveService: MediaSaveServiceProtocol
    ) {
        self.instagramRepository = instagramRepository
        self.historyRepository = historyRepository
        self.mediaDownloadService = mediaDownloadService
        self.mediaSaveService = mediaSaveService
    }

    func fetchMedia() async {
        clearMessages()
        isLoading = true
        mediaInfo = nil

        let result = await instagramRepository.getMediaInfo(from: urlText)
        isLoading = false

        switch result {
        case let .success(info):
            mediaInfo = info
        case let .failure(error):
            errorMessage = error.errorDescription
        }
    }

    func downloadAndSave(onHistorySaved: @escaping () -> Void) async {
        guard let mediaInfo else {
            return
        }

        clearMessages()
        isDownloading = true
        progress = 0

        var tempFile: URL?

        do {
            for try await update in mediaDownloadService.download(from: mediaInfo.downloadURL) {
                progress = update.progress
                if let file = update.fileURL {
                    tempFile = file
                }
            }

            guard let tempFile else {
                throw AppError.downloadFailed
            }

            let preparedFileURL = try preparedFileForSaving(
                downloadedFileURL: tempFile,
                mediaType: mediaInfo.mediaType,
                sourceURL: mediaInfo.downloadURL
            )

            let assetIdentifier = try await mediaSaveService.save(fileURL: preparedFileURL, mediaType: mediaInfo.mediaType)
            try? FileManager.default.removeItem(at: preparedFileURL)

            let record = DownloadRecord(
                id: UUID(),
                sourceURL: urlText,
                assetIdentifier: assetIdentifier,
                mediaType: mediaInfo.mediaType,
                thumbnailURL: mediaInfo.thumbnailURL?.absoluteString,
                createdAt: Date()
            )

            try historyRepository.save(record: record)
            successMessage = "Saved to Photos successfully."
            onHistorySaved()
        } catch let error as AppError {
            if let tempFile {
                try? FileManager.default.removeItem(at: tempFile)
            }
            errorMessage = error.errorDescription
            shouldShowSettingsHint = error == .permissionDenied
        } catch {
            if let tempFile {
                try? FileManager.default.removeItem(at: tempFile)
            }
            #if DEBUG
            errorMessage = "Download failed: \(error.localizedDescription)"
            #else
            errorMessage = AppError.downloadFailed.errorDescription
            #endif
        }

        isDownloading = false
    }

    private func preparedFileForSaving(downloadedFileURL: URL, mediaType: MediaType, sourceURL: URL) throws -> URL {
        let fileExtension: String
        if !sourceURL.pathExtension.isEmpty {
            fileExtension = sourceURL.pathExtension
        } else {
            fileExtension = mediaType == .photo ? "jpg" : "mp4"
        }

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(fileExtension)

        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: downloadedFileURL, to: destination)
        return destination
    }

    func clearMessages() {
        errorMessage = nil
        successMessage = nil
        shouldShowSettingsHint = false
    }
}
