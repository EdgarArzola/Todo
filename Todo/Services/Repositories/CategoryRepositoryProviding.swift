import Foundation
import Combine
import SwiftUI

/// Errors specific to category lifecycle. Distinct from `RepositoryError`
/// because the UI handles this case explicitly (it blocks deletion).
enum CategoryDeletionError: LocalizedError {
    /// Raised when a category still has associated todos. `count` is the
    /// current number of references so the message can be pluralized.
    case hasAssociatedTodos(count: Int)

    var errorDescription: String? {
        switch self {
        case .hasAssociatedTodos(let count):
            return "Cannot delete: \(count) todo\(count == 1 ? "" : "s") still use this category."
        }
    }
}

/// Contract for the category persistence layer. Mirrors
/// `TodoRepositoryProviding` but adds a referential-integrity check on
/// delete and a count helper used by the UI.
protocol CategoryRepositoryProviding: AnyObject {
    /// Emits after every mutation; subscribers should refetch.
    var changes: AnyPublisher<Void, Never> { get }
    /// Returns all categories sorted by name ascending.
    func fetchAll() throws -> [TodoCategory]
    /// Creates a new category from a name and SwiftUI `Color`.
    func create(name: String, color: Color) throws -> TodoCategory
    /// Number of todos currently associated with the given category id.
    /// Returns 0 when the category does not exist.
    func todoCount(forCategoryID id: UUID) throws -> Int
    /// Deletes the category. Throws
    /// `CategoryDeletionError.hasAssociatedTodos(count:)` when the category is
    /// still referenced by one or more todos.
    func delete(id: UUID) throws
}
