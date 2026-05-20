import CoreData
@testable import Todo

/// In-memory `PersistenceProviding` for integration tests that need real
/// mapper/repository code paths without writing to disk. Use the lighter
/// `MockTodoRepository` / `MockCategoryRepository` when you don't need
/// Core Data in the test.
final class MockPersistenceController: PersistenceProviding {
    let container: NSPersistentContainer
    var loadError: Error? = nil

    init() {
        let modelURL = Bundle(for: PersistenceProvider.self).url(forResource: "Todo", withExtension: "momd")!
        let model = NSManagedObjectModel(contentsOf: modelURL)!
        container = NSPersistentContainer(name: "Todo", managedObjectModel: model)
        container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        container.loadPersistentStores { _, error in
            if let error { fatalError("Mock load error: \(error)") }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }

    var viewContext: NSManagedObjectContext { container.viewContext }

    func newBackgroundContext() -> NSManagedObjectContext {
        container.newBackgroundContext()
    }

    func saveViewContext() throws {
        guard viewContext.hasChanges else { return }
        try viewContext.save()
    }
}
