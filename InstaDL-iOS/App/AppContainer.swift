import Foundation
import CoreData

final class AppContainer {
    let coreDataStack: CoreDataStack
    let instagramRepository: InstagramRepositoryProtocol
    let historyRepository: HistoryRepositoryProtocol
    let mediaDownloadService: MediaDownloadServiceProtocol
    let mediaSaveService: MediaSaveServiceProtocol

    init() {
        coreDataStack = CoreDataStack()
        historyRepository = HistoryRepository(context: coreDataStack.container.viewContext)

        let config = try? APIConfig.fromBundle()
        let client: APIClientProtocol
        if let config {
            client = APIClient(config: config)
        } else {
            client = FailingAPIClient()
        }

        instagramRepository = InstagramRepository(apiClient: client)
        mediaDownloadService = MediaDownloadService()
        mediaSaveService = MediaSaveService()
    }
}

private struct FailingAPIClient: APIClientProtocol {
    func get(endpoint: APIEndpoint) async throws -> APIResponseDTO {
        throw AppError.configurationError
    }
}
