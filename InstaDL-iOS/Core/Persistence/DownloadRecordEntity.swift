import CoreData
import Foundation

@objc(DownloadRecordEntity)
final class DownloadRecordEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var sourceURL: String
    @NSManaged var assetIdentifier: String?
    @NSManaged var mediaType: String
    @NSManaged var thumbnailURL: String?
    @NSManaged var createdAt: Date
}

extension DownloadRecordEntity {
    @nonobjc class func fetchRequest() -> NSFetchRequest<DownloadRecordEntity> {
        NSFetchRequest<DownloadRecordEntity>(entityName: "DownloadRecordEntity")
    }
}
