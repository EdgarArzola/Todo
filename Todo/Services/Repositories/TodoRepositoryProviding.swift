import Foundation
import Combine

/// Generic repository error surface. Localized for direct presentation in
/// toasts when the view model can't recover.
enum RepositoryError: LocalizedError {
    /// Raised when a lookup by id returns no result (e.g. updating a deleted
    /// todo). `objectDescription` identifies which entity was missing.
    case notFound(objectDescription: String)

    var errorDescription: String? {
        switch self {
        case .notFound(let objectDescription):
            return "Object, \(objectDescription), not found."
        }
    }
}

/// Contract for the todo persistence layer. Consumers (view models, tests)
/// depend on this protocol; concrete implementations are `TodoRepository`
/// (Core Data) and `MockTodoRepository` (in-memory).
protocol TodoRepositoryProviding: AnyObject {
    /// Fires after every mutation. Subscribers should refetch.
    var changes: AnyPublisher<Void, Never> { get }
    /// Returns all todos, sorted by `created` descending.
    func fetchAll() throws -> [TodoItem]
    /// Inserts a new todo and returns the persisted domain value.
    func create(title: String, due: Date?, categoryID: UUID?) throws -> TodoItem
    /// Overwrites the persisted todo with the same `id`. Throws
    /// `RepositoryError.notFound` when no match exists.
    func update(_ item: TodoItem) throws
    /// Deletes the todo with the given id. Silently no-ops if not found.
    func delete(id: UUID) throws
}
