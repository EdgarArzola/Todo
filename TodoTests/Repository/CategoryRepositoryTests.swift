import XCTest
import Combine
import SwiftUI
@testable import Todo

@MainActor
final class CategoryRepositoryTests: XCTestCase {
    private var persistence: MockPersistenceController!
    private var repo: CategoryRepository!
    private var todoRepo: TodoRepository!
    private var cancellables: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        persistence = MockPersistenceController()
        repo = CategoryRepository(persistence: persistence)
        todoRepo = TodoRepository(persistence: persistence)
        cancellables = []
    }

    override func tearDown() {
        cancellables = nil
        repo = nil
        todoRepo = nil
        persistence = nil
        super.tearDown()
    }

    // MARK: - create / fetchAll

    func test_create_persistsCategory() throws {
        let category = try repo.create(name: "Work", color: .blue)

        XCTAssertEqual(category.name, "Work")
        XCTAssertEqual(try repo.fetchAll().count, 1)
    }

    func test_fetchAll_sortsByNameAscending() throws {
        _ = try repo.create(name: "Zeta", color: .red)
        _ = try repo.create(name: "Alpha", color: .blue)
        _ = try repo.create(name: "Mid", color: .green)

        XCTAssertEqual(try repo.fetchAll().map(\.name), ["Alpha", "Mid", "Zeta"])
    }

    // MARK: - todoCount

    func test_todoCount_returnsZeroForUnknownCategory() throws {
        XCTAssertEqual(try repo.todoCount(forCategoryID: UUID()), 0)
    }

    func test_todoCount_reflectsAssociatedTodos() throws {
        let category = try repo.create(name: "Inbox", color: .gray)
        _ = try todoRepo.create(title: "One", due: nil, categoryID: category.id)
        _ = try todoRepo.create(title: "Two", due: nil, categoryID: category.id)

        XCTAssertEqual(try repo.todoCount(forCategoryID: category.id), 2)
    }

    // MARK: - delete

    func test_delete_succeedsWhenNoAssociatedTodos() throws {
        let category = try repo.create(name: "Empty", color: .gray)
        try repo.delete(id: category.id)

        XCTAssertEqual(try repo.fetchAll().count, 0)
    }

    func test_delete_throwsWhenStillReferenced() throws {
        let category = try repo.create(name: "Used", color: .blue)
        _ = try todoRepo.create(title: "Linked", due: nil, categoryID: category.id)

        XCTAssertThrowsError(try repo.delete(id: category.id)) { error in
            guard case CategoryDeletionError.hasAssociatedTodos(let count) = error else {
                return XCTFail("expected hasAssociatedTodos, got \(error)")
            }
            XCTAssertEqual(count, 1)
        }
        XCTAssertEqual(try repo.fetchAll().count, 1, "category should still exist after failed delete")
    }

    func test_delete_unknownID_isSilentNoOp() {
        XCTAssertNoThrow(try repo.delete(id: UUID()))
    }

    // MARK: - changes publisher

    func test_changes_emitsAfterCreate() {
        let received = expectation(description: "create emits change")
        repo.changes.sink { received.fulfill() }.store(in: &cancellables)

        _ = try? repo.create(name: "Trigger", color: .blue)
        wait(for: [received], timeout: 1)
    }

    func test_changes_doesNotEmitOnReferentialIntegrityFailure() throws {
        let category = try repo.create(name: "Used", color: .blue)
        _ = try todoRepo.create(title: "Linked", due: nil, categoryID: category.id)

        let received = expectation(description: "no emission on failure")
        received.isInverted = true
        repo.changes.sink { received.fulfill() }.store(in: &cancellables)

        try? repo.delete(id: category.id) // throws CategoryDeletionError
        wait(for: [received], timeout: 0.2)
    }
}
