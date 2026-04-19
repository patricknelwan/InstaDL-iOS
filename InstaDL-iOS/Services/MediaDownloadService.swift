import Foundation
import OSLog

struct DownloadProgressUpdate {
    let progress: Double
    let fileURL: URL?
}

protocol MediaDownloadServiceProtocol {
    func download(from remoteURL: URL) -> AsyncThrowingStream<DownloadProgressUpdate, Error>
}

final class MediaDownloadService: NSObject, MediaDownloadServiceProtocol, URLSessionDownloadDelegate {
    private var progressHandlers: [Int: (Double) -> Void] = [:]
    private var completionHandlers: [Int: (Result<URL, Error>) -> Void] = [:]
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    func download(from remoteURL: URL) -> AsyncThrowingStream<DownloadProgressUpdate, Error> {
        AsyncThrowingStream { continuation in
            var request = URLRequest(url: remoteURL)
            request.timeoutInterval = 60
            request.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
                forHTTPHeaderField: "User-Agent"
            )
            request.setValue("*/*", forHTTPHeaderField: "Accept")
            request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")

            let task = session.downloadTask(with: request)

            progressHandlers[task.taskIdentifier] = { progress in
                continuation.yield(DownloadProgressUpdate(progress: progress, fileURL: nil))
            }

            completionHandlers[task.taskIdentifier] = { result in
                switch result {
                case let .success(fileURL):
                    continuation.yield(DownloadProgressUpdate(progress: 1.0, fileURL: fileURL))
                    continuation.finish()
                case let .failure(error):
                    continuation.finish(throwing: error)
                }
            }

            task.resume()
        }
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        guard totalBytesExpectedToWrite > 0 else {
            return
        }

        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        progressHandlers[downloadTask.taskIdentifier]?(progress)
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        if let response = downloadTask.response as? HTTPURLResponse,
           !(200...299).contains(response.statusCode) {
            AppLogger.download.error("Download HTTP status \(response.statusCode, privacy: .public)")
            completionHandlers[downloadTask.taskIdentifier]?(.failure(AppError.downloadFailed))
            cleanup(taskID: downloadTask.taskIdentifier)
            return
        }

        do {
            let managedTempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("tmp")
            try? FileManager.default.removeItem(at: managedTempURL)
            try FileManager.default.copyItem(at: location, to: managedTempURL)
            completionHandlers[downloadTask.taskIdentifier]?(.success(managedTempURL))
        } catch {
            AppLogger.download.error("Failed to persist downloaded temp file: \(error.localizedDescription, privacy: .public)")
            completionHandlers[downloadTask.taskIdentifier]?(.failure(AppError.downloadFailed))
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        guard let error else {
            cleanup(taskID: task.taskIdentifier)
            return
        }

        AppLogger.download.error("Download task failed: \(error.localizedDescription, privacy: .public)")

        guard let originalRequest = task.originalRequest else {
            completionHandlers[task.taskIdentifier]?(.failure(error))
            cleanup(taskID: task.taskIdentifier)
            return
        }

        // Fallback path: some CDN/transport combinations fail with downloadTask but succeed with data task.
        Task { [weak self] in
            guard let self else { return }
            do {
                let (data, response) = try await URLSession.shared.data(for: originalRequest)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode), !data.isEmpty else {
                    throw AppError.downloadFailed
                }

                let fallbackFileURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("tmp")
                try data.write(to: fallbackFileURL, options: .atomic)

                self.completionHandlers[task.taskIdentifier]?(.success(fallbackFileURL))
                self.cleanup(taskID: task.taskIdentifier)
            } catch {
                self.completionHandlers[task.taskIdentifier]?(.failure(error))
                self.cleanup(taskID: task.taskIdentifier)
            }
        }
    }

    private func cleanup(taskID: Int) {
        progressHandlers[taskID] = nil
        completionHandlers[taskID] = nil
    }
}
