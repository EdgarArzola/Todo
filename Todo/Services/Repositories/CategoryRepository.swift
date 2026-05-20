import CoreData
import Combine
import SwiftUI

/// Core Data-backed `CategoryRepositoryProviding`. Mirrors `TodoRepository`:
/// translates `CategoryEntity` ⇄ `TodoCategory`, and explicitly emits on the
/// `changes` publisher after each successful mutation (no Core Data
/// notification observer).
final class CategoryRepository: CategoryRepositoryProviding {
    private let persistence: PersistenceProviding
    private let subject = PassthroughSubject<Void, Never>()

    init(persistence: PersistenceProviding) {
        self.persistence = persistence
    }
    
    var changes: AnyPublisher<Void, Never> {
        subject.eraseToAnyPublisher()
    }

    func fetchAll() throws -> [TodoCategory] {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        // TODO: Fix warning "Call to main actor-isolated static method 'toDomain' in a synchronous nonisolated context"
        return try persistence.viewContext.fetch(request).map(TodoCategoryMapper.toDomain)
    }

    func create(name: String, color: Color) throws -> TodoCategory {
        let context = persistence.viewContext
        let domainCategory = TodoCategory(name: name, color: color)
        let managedCategory = CategoryEntity(context: context)

        TodoCategoryMapper.apply(domainCategory, to: managedCategory)

        try persistence.saveViewContext()
        subject.send(())
        
        return domainCategory
    }

    func todoCount(forCategoryID id: UUID) throws -> Int {
        guard let managedCategory = try find(id: id) else { return 0 }

        return (managedCategory.todos as? Set<TodoEntity>)?.count ?? 0
    }

    func delete(id: UUID) throws {
        let context = persistence.viewContext
        guard let managedCategory = try find(id: id) else { return }
        let count = (managedCategory.todos as? Set<TodoEntity>)?.count ?? 0
        guard count == 0 else {
            throw CategoryDeletionError.hasAssociatedTodos(count: count)
        }

        context.delete(managedCategory)
        try persistence.saveViewContext()
        
        subject.send(())
    }

    /// Single-row lookup by `id` against the view context.
    private func find(id: UUID) throws -> CategoryEntity? {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try persistence.viewContext.fetch(request).first
    }
}
