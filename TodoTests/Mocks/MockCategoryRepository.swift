import Combine
import Foundation
import SwiftUI
@testable import Todo

/// Pure-Swift fake of `CategoryRepositoryProviding` for unit tests. Tests
/// preload `storage` via `seed(_:)` and drive deletion-error behavior by
/// setting entries in `todoCounts`.
final class MockCategoryRepository: CategoryRepositoryProviding {
    private let subject = PassthroughSubject<Void, Never>()
    var changes: AnyPublisher<Void, Never> { subject.eraseToAnyPublisher() }

    var storage: [UUID: TodoCategory] = [:]
    /// Map of categoryID -> number of associated todos. Tests set this to drive `todoCount` and deletion errors.
    var todoCounts: [UUID: Int] = [:]
    var errorToThrow: Error?

    private(set) var createCallCount = 0
    private(set) var deletedIDs: [UUID] = []

    func seed(_ categories: [TodoCategory]) {
        storage = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
    }

    func fetchAll() throws -> [TodoCategory] {
        if let errorToThrow { throw errorToThrow }
        return storage.values.sorted { $0.name < $1.name }
    }

    func create(name: String, color: Color) throws -> TodoCategory {
        createCallCount += 1
        if let errorToThrow { throw errorToThrow }
        let category = TodoCategory(name: name, color: color)
        storage[category.id] = category
        subject.send(())
        return category
    }

    func todoCount(forCategoryID id: UUID) throws -> Int {
        if let errorToThrow { throw errorToThrow }
        return todoCounts[id] ?? 0
    }

    func delete(id: UUID) throws {
        if let errorToThrow { throw errorToThrow }
        let count = todoCounts[id] ?? 0
        guard count == 0 else {
            throw CategoryDeletionError.hasAssociatedTodos(count: count)
        }
        deletedIDs.append(id)
        storage.removeValue(forKey: id)
        subject.send(())
    }
}
