import XCTest
import CoreData
import UIKit
@testable import Todo

/// End-to-end check that an on-disk V1 store (RGB doubles) is upgraded in
/// place to V2 (Transformable `UIColor`) by `MigrationManager`.
///
/// We build the V1 `NSManagedObjectModel` programmatically so the test
/// doesn't depend on the V1 `.mom` ever being shipped with a particular
/// hash or path. The V2 model is the one currently compiled into the test
/// host's `Todo.momd` bundle, fetched via `NSManagedObjectModel(contentsOf:)`.
@MainActor
final class CategoryRGBToColorMigrationTests: XCTestCase {
    private var storeURL: URL!

    override func setUp() {
        super.setUp()
        UIColorValueTransformer.register()
        storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("MigrationTest-\(UUID().uuidString).sqlite")
    }

    override func tearDown() {
        try? destroyStore(at: storeURL, model: v2Model())
        storeURL = nil
        super.tearDown()
    }

    func test_migration_combinesRGBIntoTransformableColor() throws {
        let categoryID = UUID()
        let todoID = UUID()
        try seedV1Store(at: storeURL, categoryID: categoryID, todoID: todoID,
                        red: 0.25, green: 0.5, blue: 0.75)

        try MigrationManager.migrateStoreIfNeeded(
            at: storeURL,
            to: v2Model(),
            modelName: "Todo",
            in: Bundle(for: PersistenceProvider.self)
        )

        let categories = try readV2Categories(at: storeURL)
        XCTAssertEqual(categories.count, 1, "migration must preserve the row")
        let category = try XCTUnwrap(categories.first)
        XCTAssertEqual(category.id, categoryID)

        let color = try XCTUnwrap(category.color,
                                  "migration policy must populate color from RGB")

        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)

        XCTAssertEqual(Double(r), 0.25, accuracy: 0.0001)
        XCTAssertEqual(Double(g), 0.5,  accuracy: 0.0001)
        XCTAssertEqual(Double(b), 0.75, accuracy: 0.0001)
        XCTAssertEqual(Double(a), 1.0,  accuracy: 0.0001)

        let (_, relatedCategoryID) = try readV2Store(at: storeURL, todoID: todoID)
        XCTAssertEqual(relatedCategoryID, categoryID,
                       "TodoEntity.category relationship must survive the migration")
    }

    func test_migrateStoreIfNeeded_noOpWhenStoreMissing() {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("does-not-exist-\(UUID().uuidString).sqlite")
        XCTAssertNoThrow(try MigrationManager.migrateStoreIfNeeded(
            at: missing,
            to: v2Model(),
            modelName: "Todo",
            in: Bundle(for: PersistenceProvider.self)
        ))
    }

    // MARK: - V1 schema (built in code)

    /// Hand-built replica of the V1 schema: `CategoryEntity` with `red`/`green`/`blue`
    /// doubles plus `id`/`name`, and `TodoEntity` with the original attributes.
    private func v1Model() -> NSManagedObjectModel {
        let category = NSEntityDescription()
        category.name = "CategoryEntity"
        category.managedObjectClassName = "CategoryEntity"

        let id = NSAttributeDescription()
        id.name = "id"; id.attributeType = .UUIDAttributeType; id.isOptional = false
        let name = NSAttributeDescription()
        name.name = "name"; name.attributeType = .stringAttributeType; name.isOptional = true
        let red = NSAttributeDescription()
        red.name = "red"; red.attributeType = .doubleAttributeType; red.isOptional = true
        red.defaultValue = 0.0
        let green = NSAttributeDescription()
        green.name = "green"; green.attributeType = .doubleAttributeType; green.isOptional = true
        green.defaultValue = 0.0
        let blue = NSAttributeDescription()
        blue.name = "blue"; blue.attributeType = .doubleAttributeType; blue.isOptional = true
        blue.defaultValue = 0.0

        let todo = NSEntityDescription()
        todo.name = "TodoEntity"
        todo.managedObjectClassName = "TodoEntity"

        let todoID = NSAttributeDescription()
        todoID.name = "id"; todoID.attributeType = .UUIDAttributeType; todoID.isOptional = false
        let title = NSAttributeDescription()
        title.name = "title"; title.attributeType = .stringAttributeType; title.isOptional = true
        let created = NSAttributeDescription()
        created.name = "created"; created.attributeType = .dateAttributeType; created.isOptional = true
        let due = NSAttributeDescription()
        due.name = "due"; due.attributeType = .dateAttributeType; due.isOptional = true

        let categoryRel = NSRelationshipDescription()
        categoryRel.name = "category"
        categoryRel.destinationEntity = category
        categoryRel.minCount = 0; categoryRel.maxCount = 1
        categoryRel.deleteRule = .nullifyDeleteRule
        categoryRel.isOptional = true

        let todosRel = NSRelationshipDescription()
        todosRel.name = "todos"
        todosRel.destinationEntity = todo
        todosRel.minCount = 0; todosRel.maxCount = 0
        todosRel.deleteRule = .nullifyDeleteRule
        todosRel.isOptional = true

        categoryRel.inverseRelationship = todosRel
        todosRel.inverseRelationship = categoryRel

        category.properties = [id, name, red, green, blue, todosRel]
        todo.properties = [todoID, title, created, due, categoryRel]

        let model = NSManagedObjectModel()
        model.entities = [category, todo]
        return model
    }

    /// V2 model as compiled into the test host bundle.
    private func v2Model() -> NSManagedObjectModel {
        let bundle = Bundle(for: PersistenceProvider.self)
        let momdURL = bundle.url(forResource: "Todo", withExtension: "momd")!
        return NSManagedObjectModel(contentsOf: momdURL)!
    }

    // MARK: - SQLite helpers

    /// Writes a V1 store containing one category and one todo that references it.
    private func seedV1Store(at url: URL, categoryID: UUID, todoID: UUID,
                             red: Double, green: Double, blue: Double) throws {
        let model = v1Model()
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        let store = try coordinator.addPersistentStore(type: .sqlite, at: url)

        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator

        let category = NSEntityDescription.insertNewObject(forEntityName: "CategoryEntity",
                                                           into: context)
        category.setValue(categoryID, forKey: "id")
        category.setValue("Work", forKey: "name")
        category.setValue(red, forKey: "red")
        category.setValue(green, forKey: "green")
        category.setValue(blue, forKey: "blue")

        let todo = NSEntityDescription.insertNewObject(forEntityName: "TodoEntity",
                                                       into: context)
        todo.setValue(todoID, forKey: "id")
        todo.setValue("Ship", forKey: "title")
        todo.setValue(Date(), forKey: "created")
        todo.setValue(category, forKey: "category")

        try context.save()
        try coordinator.remove(store)
    }

    /// Snapshot of one migrated `CategoryEntity` row, captured while its
    /// managed object is still attached to a live coordinator.
    struct CategorySnapshot {
        let id: UUID?
        let name: String?
        let color: UIColor?
    }

    /// Fetches all `CategoryEntity` rows from the migrated V2 store. Used to
    /// inspect what the migration policy actually produced, independent of
    /// the `TodoEntity.category` relationship. Returns plain value snapshots
    /// so callers don't have to keep the coordinator alive while inspecting.
    private func readV2Categories(at url: URL) throws -> [CategorySnapshot] {
        let model = v2Model()
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        let store = try coordinator.addPersistentStore(type: .sqlite, at: url)

        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator

        let request = NSFetchRequest<NSManagedObject>(entityName: "CategoryEntity")
        let snapshots = try context.fetch(request).map { row in
            CategorySnapshot(
                id: row.value(forKey: "id") as? UUID,
                name: row.value(forKey: "name") as? String,
                color: row.value(forKey: "color") as? UIColor
            )
        }
        try coordinator.remove(store)
        return snapshots
    }

    /// Reads back the named todo from the migrated store using the V2 model
    /// and returns the related category's color and id.
    private func readV2Store(at url: URL, todoID: UUID) throws -> (UIColor?, UUID?) {
        let model = v2Model()
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        let store = try coordinator.addPersistentStore(type: .sqlite, at: url)
        defer { try? coordinator.remove(store) }

        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator

        let request = NSFetchRequest<NSManagedObject>(entityName: "TodoEntity")
        request.predicate = NSPredicate(format: "id == %@", todoID as CVarArg)
        request.fetchLimit = 1

        guard let todo = try context.fetch(request).first,
              let category = todo.value(forKey: "category") as? NSManagedObject else {
            return (nil, nil)
        }
        return (category.value(forKey: "color") as? UIColor,
                category.value(forKey: "id") as? UUID)
    }

    private func destroyStore(at url: URL, model: NSManagedObjectModel) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        try coordinator.destroyPersistentStore(at: url, type: .sqlite, options: nil)
    }
}
