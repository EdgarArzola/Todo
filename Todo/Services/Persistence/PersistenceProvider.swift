import CoreData

/// Concrete `PersistenceProviding` backed by `NSPersistentContainer` and the
/// `Todo` data model. Pass `inMemory: true` to redirect the store to
/// `/dev/null` for tests and previews. Store-load failures are captured in
/// `loadError` so the UI can present a recoverable error state instead of
/// the app crashing on launch.
///
/// Before the persistent container opens any on-disk store we run
/// `MigrationManager.migrateStoreIfNeeded(...)`. Automatic mapping inference
/// is disabled on the store description so that our custom V1→V2 mapping
/// (RGB → Transformable `UIColor`) is actually used instead of Core Data
/// silently inferring a lossy mapping at load time.
final class PersistenceProvider: PersistenceProviding {
    private static let modelName = "Todo"

    let container: NSPersistentContainer
    private(set) var loadError: Error?

    init(inMemory: Bool = false) {
        UIColorValueTransformer.register()
        container = NSPersistentContainer(name: Self.modelName)

        if let description = container.persistentStoreDescriptions.first {
            if inMemory {
                description.url = URL(fileURLWithPath: "/dev/null")
            }
            description.shouldMigrateStoreAutomatically = true
            description.shouldInferMappingModelAutomatically = false
        }

        if !inMemory, let storeURL = container.persistentStoreDescriptions.first?.url {
            do {
                try MigrationManager.migrateStoreIfNeeded(
                    at: storeURL,
                    to: container.managedObjectModel,
                    modelName: Self.modelName
                )
            } catch {
                loadError = error
            }
        }

        container.loadPersistentStores { [weak self] _, error in
            if let error {
                self?.loadError = error
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    func newBackgroundContext() -> NSManagedObjectContext {
        container.newBackgroundContext()
    }

    func saveViewContext() throws {
        guard viewContext.hasChanges else { return }
        try viewContext.save()
    }
}
