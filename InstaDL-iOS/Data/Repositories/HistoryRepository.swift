import CoreData
import Foundation

final class HistoryRepository: HistoryRepositoryProtocol {
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func save(record: DownloadRecord) throws {
        let entity = DownloadRecordEntity(context: context)
        entity.id = record.id
        entity.sourceURL = record.sourceURL
        entity.assetIdentifier = record.assetIdentifier
        entity.mediaType = record.mediaType.rawValue
        entity.thumbnailURL = record.thumbnailURL
        entity.createdAt = record.createdAt
        try context.save()
    }

    func fetchAll() throws -> [DownloadRecord] {
        let request = DownloadRecordEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: #keyPath(DownloadRecordEntity.createdAt), ascending: false)]

        return try context.fetch(request).compactMap { entity in
            guard let type = MediaType(rawValue: entity.mediaType) else {
                return nil
            }

            return DownloadRecord(
                id: entity.id,
                sourceURL: entity.sourceURL,
                assetIdentifier: entity.assetIdentifier,
                mediaType: type,
                thumbnailURL: entity.thumbnailURL,
                createdAt: entity.createdAt
            )
        }
    }

    func delete(id: UUID) throws {
        let request = DownloadRecordEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        let results = try context.fetch(request)
        results.forEach(context.delete)
        try context.save()
    }
}
