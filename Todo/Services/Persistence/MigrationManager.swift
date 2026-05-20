import CoreData

/// Reasons store migration can fail. Surfaced through
/// `PersistenceProvider.loadError` so the UI can present a recoverable state.
enum StoreMigrationError: Error {
    /// The on-disk store metadata didn't match any `.mom` shipped in the bundle.
    /// Usually means the store is older than V1 or from a different model name.
    case noCompatibleSourceModel
    /// Built-in mapping inference failed and no hand-written mapping is available
    /// for this source→destination pair.
    case noMappingPath
}

/// Runs heavyweight Core Data migrations to bring older stores up to the
/// current managed-object-model before `NSPersistentContainer.loadPersistentStores`
/// opens them.
///
/// V1 → V2 motivation: `CategoryEntity` switched from three `Double` attributes
/// (`red`/`green`/`blue`) to a single `Transformable` `UIColor` attribute
/// (`color`). The inferred mapping model would silently drop the RGB values,
/// so we replace the `CategoryEntity` entity mapping with a
/// `customEntityMappingType` driven by `CategoryRGBToColorMigrationPolicy`.
enum MigrationManager {

    /// Detects whether the store at `storeURL` is compatible with the
    /// destination model, and if not, performs a heavyweight migration in
    /// place. Safe to call when the store doesn't exist yet (first launch).
    static func migrateStoreIfNeeded(at storeURL: URL,
                                     to destinationModel: NSManagedObjectModel,
                                     modelName: String,
                                     in bundle: Bundle = .main) throws {
        guard FileManager.default.fileExists(atPath: storeURL.path) else { return }

        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(
            type: .sqlite, at: storeURL
        )

        if destinationModel.isConfiguration(withName: nil,
                                            compatibleWithStoreMetadata: metadata) {
            return
        }

        guard let sourceModel = sourceModel(matching: metadata,
                                            modelName: modelName,
                                            in: bundle) else {
            throw StoreMigrationError.noCompatibleSourceModel
        }

        let mappingModel = try mappingModel(from: sourceModel, to: destinationModel)
        let manager = NSMigrationManager(sourceModel: sourceModel,
                                         destinationModel: destinationModel)

        let temporaryURL = storeURL
            .deletingLastPathComponent()
            .appendingPathComponent("migration-\(UUID().uuidString).sqlite")

        try manager.migrateStore(from: storeURL,
                                 type: .sqlite,
                                 mapping: mappingModel,
                                 to: temporaryURL,
                                 type: .sqlite)

        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: destinationModel)
        try coordinator.destroyPersistentStore(at: storeURL, type: .sqlite, options: nil)
        try coordinator.replacePersistentStore(at: storeURL,
                                               destinationOptions: nil,
                                               withPersistentStoreFrom: temporaryURL,
                                               sourceOptions: nil,
                                               type: .sqlite)
        try coordinator.destroyPersistentStore(at: temporaryURL,
                                               type: .sqlite,
                                               options: nil)
    }

    /// Walks every compiled `.mom` inside the `<modelName>.momd` bundle and
    /// returns the one whose version hashes match the on-disk store. Returns
    /// `nil` if no shipped model knows the store.
    private static func sourceModel(matching metadata: [String: Any],
                                    modelName: String,
                                    in bundle: Bundle) -> NSManagedObjectModel? {
        guard let momdURL = bundle.url(forResource: modelName, withExtension: "momd"),
              let entries = try? FileManager.default.contentsOfDirectory(
                at: momdURL, includingPropertiesForKeys: nil
              )
        else { return nil }

        return entries
            .filter { $0.pathExtension == "mom" }
            .compactMap { NSManagedObjectModel(contentsOf: $0) }
            .first { $0.isConfiguration(withName: nil,
                                        compatibleWithStoreMetadata: metadata) }
    }

    /// Produces a mapping model that knows how to translate `source` into
    /// `destination`. Starts from the framework's inferred mapping (which
    /// already handles `id`/`name` passthrough on `CategoryEntity` and the
    /// straight copy of `TodoEntity` with its `category` relationship), then
    /// overrides the `color` attribute mapping so it's populated by the
    /// custom RGB→`UIColor` policy.
    private static func mappingModel(from source: NSManagedObjectModel,
                                     to destination: NSManagedObjectModel) throws -> NSMappingModel {
        let inferred: NSMappingModel
        do {
            inferred = try NSMappingModel.inferredMappingModel(
                forSourceModel: source, destinationModel: destination
            )
        } catch {
            throw StoreMigrationError.noMappingPath
        }

        guard let sourceCategory = source.entitiesByName["CategoryEntity"],
              let destinationCategory = destination.entitiesByName["CategoryEntity"]
        else { throw StoreMigrationError.noMappingPath }

        let idMapping = NSPropertyMapping()
        idMapping.name = "id"
        idMapping.valueExpression = NSExpression(format: "$source.id")

        let nameMapping = NSPropertyMapping()
        nameMapping.name = "name"
        nameMapping.valueExpression = NSExpression(format: "$source.name")

        let colorMapping = NSPropertyMapping()
        colorMapping.name = "color"
        colorMapping.valueExpression = NSExpression(format:
            "FUNCTION($entityPolicy, 'colorFromSource:', $source)"
        )

        let todosMapping = NSPropertyMapping()
        todosMapping.name = "todos"
        todosMapping.valueExpression = NSExpression(format:
            "FUNCTION($manager, 'destinationInstancesForEntityMappingNamed:sourceInstances:', 'TodoEntityToTodoEntity', $source.todos)"
        )

        let categoryMapping = NSEntityMapping()
        categoryMapping.name = "CategoryEntityToCategoryEntity"
        categoryMapping.sourceEntityName = "CategoryEntity"
        categoryMapping.destinationEntityName = "CategoryEntity"
        categoryMapping.sourceEntityVersionHash = sourceCategory.versionHash
        categoryMapping.destinationEntityVersionHash = destinationCategory.versionHash
        categoryMapping.mappingType = .transformEntityMappingType
        categoryMapping.entityMigrationPolicyClassName =
            NSStringFromClass(CategoryRGBToColorMigrationPolicy.self)
        categoryMapping.sourceExpression = NSExpression(format:
            "FETCH(FUNCTION($manager, 'fetchRequestForSourceEntityNamed:predicateString:', 'CategoryEntity', nil), $manager.sourceContext, NO)"
        )
        categoryMapping.attributeMappings = [idMapping, nameMapping, colorMapping]
        categoryMapping.relationshipMappings = [todosMapping]

        let otherMappings = inferred.entityMappings.filter {
            $0.sourceEntityName != "CategoryEntity"
        }

        if let todoMappingName = otherMappings.first(where: {
            $0.sourceEntityName == "TodoEntity"
        })?.name {
            todosMapping.valueExpression = NSExpression(format:
                "FUNCTION($manager, 'destinationInstancesForEntityMappingNamed:sourceInstances:', %@, $source.todos)",
                argumentArray: [todoMappingName]
            )
        }

        let mappingModel = NSMappingModel()
        mappingModel.entityMappings = [categoryMapping] + otherMappings
        return mappingModel
    }
}
