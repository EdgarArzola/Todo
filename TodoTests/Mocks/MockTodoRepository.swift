import Combine
import Foundation
@testable import Todo

/// Pure-Swift fake of `TodoRepositoryProviding` for unit tests. Backed by an
/// in-memory dictionary, exposes call counters/captured ids for assertions,
/// and an `errorToThrow` hook to simulate failure paths.
final class MockTodoRepository: TodoRepositoryProviding {
    private let subject = PassthroughSubject<Void, Never>()
    var changes: AnyPublisher<Void, Never> { subject.eraseToAnyPublisher() }

    var storage: [UUID: TodoItem] = [:]
    var errorToThrow: Error?

    private(set) var fetchAllCallCount = 0
    private(set) var createCallCount = 0
    private(set) var updateCallCount = 0
    private(set) var deletedIDs: [UUID] = []

    func seed(_ items: [TodoItem]) {
        storage = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    }

    func fetchAll() throws -> [TodoItem] {
        fetchAllCallCount += 1
        if let errorToThrow { throw errorToThrow }
        return storage.values.sorted { $0.created > $1.created }
    }

    func create(title: String, due: Date?, categoryID: UUID?) throws -> TodoItem {
        createCallCount += 1
        if let errorToThrow { throw errorToThrow }
        let item = TodoItem(title: title, due: due, categoryID: categoryID)
        storage[item.id] = item
        subject.send(())
        return item
    }

    func update(_ item: TodoItem) throws {
        updateCallCount += 1
        if let errorToThrow { throw errorToThrow }
        storage[item.id] = item
        subject.send(())
    }

    func delete(id: UUID) throws {
        if let errorToThrow { throw errorToThrow }
        deletedIDs.append(id)
        storage.removeValue(forKey: id)
        subject.send(())
    }
}
