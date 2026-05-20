import CoreData
import Swinject
import UIKit

/// SwiftUI preview Swinject assembly. Same wiring as `AppAssembly` except
/// the persistence stack is in-memory and pre-populated with `PreviewSeed`
/// sample data so previews render meaningful content. As with the production
/// assembly, `TodoListViewModel` is built via
/// `AppResolver.makeTodoListViewModel(using:)`.
final class PreviewAssembly: Assembly {
    func assemble(container: Container) {

        container.register(PersistenceProviding.self) { _ in
            let persistence = PersistenceProvider(inMemory: true)
            PreviewSeed.populate(persistence.viewContext)
            return persistence
        }.inObjectScope(.container)

        container.register(TodoRepositoryProviding.self) { r in
            TodoRepository(persistence: r.resolve(PersistenceProviding.self)!)
        }.inObjectScope(.container)

        container.register(CategoryRepositoryProviding.self) { r in
            CategoryRepository(persistence: r.resolve(PersistenceProviding.self)!)
        }.inObjectScope(.container)
    }
}

/// Inserts a small set of sample categories and todos directly into a Core
/// Data context. Used by `PreviewAssembly` to make SwiftUI previews
/// non-empty. Safe to call only on freshly-created in-memory contexts.
enum PreviewSeed {
    static func populate(_ context: NSManagedObjectContext) {
        let work = CategoryEntity(context: context)
        work.id = UUID()
        work.name = "Work"
        work.color = UIColor(red: 0.20, green: 0.55, blue: 0.95, alpha: 1)

        let personal = CategoryEntity(context: context)
        personal.id = UUID()
        personal.name = "Personal"
        personal.color = UIColor(red: 0.95, green: 0.45, blue: 0.30, alpha: 1)

        let samples: [(String, CategoryEntity, TimeInterval)] = [
            ("Ship Core Data sample", work, 60 * 60 * 24),
            ("Review PRs", work, 60 * 60 * 6),
            ("Buy groceries", personal, 60 * 60 * 48),
            ("Call mom", personal, 60 * 60 * 72)
        ]
        for (title, category, dueOffset) in samples {
            let item = TodoEntity(context: context)
            item.id = UUID()
            item.created = Date()
            item.title = title
            item.due = Date().addingTimeInterval(dueOffset)
            item.category = category
        }
        try? context.save()
    }
}
