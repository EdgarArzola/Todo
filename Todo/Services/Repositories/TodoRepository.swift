import CoreData
import Combine
import Foundation

/// Core Data-backed `TodoRepositoryProviding`. Owns the only `import CoreData`
/// in the read/write path for todos. The `changes` publisher emits a single
/// `Void` event after each successful mutation — driven explicitly rather
/// than by `NSManagedObjectContextObjectsDidChange`, so the view model
/// refreshes once per logical write instead of once per touched object.
final class TodoRepository: TodoRepositoryProviding {
    private let persistence: PersistenceProviding
    private let subject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> { subject.eraseToAnyPublisher() }

    init(persistence: PersistenceProviding) {
        self.persistence = persistence
    }

    func fetchAll() throws -> [TodoItem] {
        let request: NSFetchRequest<TodoEntity> = TodoEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "created", ascending: false)]
        return try persistence.viewContext.fetch(request).map(TodoItemMapper.toDomain)
    }

    func create(title: String, due: Date?, categoryID: UUID?) throws -> TodoItem {
        let context = persistence.viewContext
        let managedTodo = TodoEntity(context: context)

        managedTodo.id = UUID()
        managedTodo.title = title
        managedTodo.due = due
        managedTodo.created = Date()
        managedTodo.category = try categoryID.flatMap { try findCategoryEntity(id: $0, in: context) }

        try persistence.saveViewContext()
        subject.send(())
        return TodoItemMapper.toDomain(managedTodo)
    }

    func update(_ item: TodoItem) throws {
        let context = persistence.viewContext
        guard let managedTodo = try findTodoEntity(id: item.id, in: context) else {
            throw RepositoryError.notFound(objectDescription: "TodoEntity")
        }
        let category = try item.categoryID.flatMap { try findCategoryEntity(id: $0, in: context) }

        TodoItemMapper.apply(item, to: managedTodo, withCategory: category)
        try persistence.saveViewContext()
        subject.send(())
    }

    func delete(id: UUID) throws {
        let context = persistence.viewContext
        guard let managedTodo = try findTodoEntity(id: id, in: context) else {
            throw RepositoryError.notFound(objectDescription: "TodoEntity")
        }
        context.delete(managedTodo)

        try persistence.saveViewContext()
        subject.send(())
    }

    /// Single-row lookup helper. Returns nil when not found rather than throwing.
    private func findTodoEntity(id: UUID, in context: NSManagedObjectContext) throws -> TodoEntity? {
        let request: NSFetchRequest<TodoEntity> = TodoEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try context.fetch(request).first
    }

    /// Resolves a managed `CategoryEntity` by `id` so we can assign it as a to-one relationship on a `TodoEntity`.
    private func findCategoryEntity(id: UUID, in context: NSManagedObjectContext) throws -> CategoryEntity? {
        let request: NSFetchRequest<CategoryEntity> = CategoryEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1

        return try context.fetch(request).first
    }
}
