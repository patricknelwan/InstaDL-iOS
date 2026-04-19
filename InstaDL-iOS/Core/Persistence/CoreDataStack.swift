import CoreData
import Foundation

final class CoreDataStack {
    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = CoreDataStack.makeModel()
        container = NSPersistentContainer(name: "InstaDLModel", managedObjectModel: model)

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { _, error in
            if let error {
                fatalError("Failed to load Core Data store: \(error)")
            }
        }

        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    private static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let entity = NSEntityDescription()
        entity.name = "DownloadRecordEntity"
        entity.managedObjectClassName = NSStringFromClass(DownloadRecordEntity.self)

        let id = NSAttributeDescription()
        id.name = "id"
        id.attributeType = .UUIDAttributeType
        id.isOptional = false

        let sourceURL = NSAttributeDescription()
        sourceURL.name = "sourceURL"
        sourceURL.attributeType = .stringAttributeType
        sourceURL.isOptional = false

        let assetIdentifier = NSAttributeDescription()
        assetIdentifier.name = "assetIdentifier"
        assetIdentifier.attributeType = .stringAttributeType
        assetIdentifier.isOptional = true

        let mediaType = NSAttributeDescription()
        mediaType.name = "mediaType"
        mediaType.attributeType = .stringAttributeType
        mediaType.isOptional = false

        let thumbnailURL = NSAttributeDescription()
        thumbnailURL.name = "thumbnailURL"
        thumbnailURL.attributeType = .stringAttributeType
        thumbnailURL.isOptional = true

        let createdAt = NSAttributeDescription()
        createdAt.name = "createdAt"
        createdAt.attributeType = .dateAttributeType
        createdAt.isOptional = false

        entity.properties = [id, sourceURL, assetIdentifier, mediaType, thumbnailURL, createdAt]
        model.entities = [entity]
        return model
    }
}
