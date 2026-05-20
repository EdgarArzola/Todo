import XCTest
import SwiftUI
import Combine
@testable import Todo

@MainActor
final class TodoRepositoryTests: XCTestCase {
    private var persistence: MockPersistenceController!
    private var repo: TodoRepository!
    private var categoryRepo: CategoryRepository!
    private var cancellables: Set<AnyCancellable>!

    override func setUp() {
        super.setUp()
        persistence = MockPersistenceController()
        repo = TodoRepository(persistence: persistence)
        categoryRepo = CategoryRepository(persistence: persistence)
        cancellables = []
    }

    override func tearDown() {
        cancellables = nil
        repo = nil
        categoryRepo = nil
        persistence = nil
        super.tearDown()
    }

    // MARK: - create

    func test_create_persistsAndReturnsDomainValue() throws {
        let item = try repo.create(title: "Buy milk", due: nil, categoryID: nil)

        XCTAssertEqual(item.title, "Buy milk")
        XCTAssertNil(item.due)
        XCTAssertNil(item.categoryID)

        let all = try repo.fetchAll()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all.first?.id, item.id)
    }

    func test_create_assignsCategoryRelationship() throws {
        let category = try categoryRepo.create(name: "Work", color: .blue)
        let item = try repo.create(title: "Task", due: nil, categoryID: category.id)

        XCTAssertEqual(item.categoryID, category.id)
    }

    func test_create_withUnknownCategoryID_leavesCategoryNil() throws {
        let item = try repo.create(title: "Orphan", due: nil, categoryID: UUID())
        XCTAssertNil(item.categoryID)
    }

    // MARK: - fetchAll

    func test_fetchAll_sortsByCreatedDescending() throws {
        let first = try repo.create(title: "Old", due: nil, categoryID: nil)
        // Force a measurable delta on `created` so the sort is deterministic.
        Thread.sleep(forTimeInterval: 0.02)
        let second = try repo.create(title: "New", due: nil, categoryID: nil)

        let ids = try repo.fetchAll().map(\.id)
        XCTAssertEqual(ids, [second.id, first.id])
    }

    // MARK: - update

    func test_update_persistsChangedFields() throws {
        let original = try repo.create(title: "Original", due: nil, categoryID: nil)
        var edited = original
        edited.title = "Renamed"
        edited.due = Date(timeIntervalSince1970: 10_000)

        try repo.update(edited)

        let fetched = try repo.fetchAll().first
        XCTAssertEqual(fetched?.title, "Renamed")
        XCTAssertEqual(fetched?.due, Date(timeIntervalSince1970: 10_000))
    }

    func test_update_throwsWhenNotFound() {
        let phantom = TodoItem(title: "Ghost")
        XCTAssertThrowsError(try repo.update(phantom)) { error in
            guard case RepositoryError.notFound = error else {
                return XCTFail("expected RepositoryError.notFound, got \(error)")
            }
        }
    }

    // MARK: - delete

    func test_delete_removesRecord() throws {
        let item = try repo.create(title: "Doomed", due: nil, categoryID: nil)
        try repo.delete(id: item.id)

        XCTAssertEqual(try repo.fetchAll().count, 0)
    }

    func test_delete_throwsWhenNotFound() {
        XCTAssertThrowsError(try repo.delete(id: UUID())) { error in
            guard case RepositoryError.notFound = error else {
                return XCTFail("expected RepositoryError.notFound, got \(error)")
            }
        }
    }

    // MARK: - changes publisher

    func test_changes_emitsAfterCreate() {
        let received = expectation(description: "create emits change")
        repo.changes.sink { received.fulfill() }.store(in: &cancellables)

        _ = try? repo.create(title: "Trigger", due: nil, categoryID: nil)
        wait(for: [received], timeout: 1)
    }

    func test_changes_doesNotEmitWhenUpdateFails() {
        let received = expectation(description: "no emission on failure")
        received.isInverted = true
        repo.changes.sink { received.fulfill() }.store(in: &cancellables)

        try? repo.update(TodoItem(title: "Ghost")) // throws; should not emit
        wait(for: [received], timeout: 0.2)
    }
}
