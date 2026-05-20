import XCTest
import CoreData
@testable import Todo

@MainActor
final class TodoItemMapperTests: XCTestCase {
    private var persistence: MockPersistenceController!

    override func setUp() {
        super.setUp()
        persistence = MockPersistenceController()
    }

    override func tearDown() {
        persistence = nil
        super.tearDown()
    }

    func test_toDomain_copiesScalarFields() {
        let context = persistence.viewContext
        let managed = TodoEntity(context: context)
        let id = UUID()
        let due = Date(timeIntervalSince1970: 2_000)
        let created = Date(timeIntervalSince1970: 1_000)

        managed.id = id
        managed.title = "Read paper"
        managed.due = due
        managed.created = created

        let domain = TodoItemMapper.toDomain(managed)

        XCTAssertEqual(domain.id, id)
        XCTAssertEqual(domain.title, "Read paper")
        XCTAssertEqual(domain.due, due)
        XCTAssertEqual(domain.created, created)
        XCTAssertNil(domain.categoryID)
    }

    func test_toDomain_exposesCategoryID() {
        let context = persistence.viewContext
        let category = CategoryEntity(context: context)
        category.id = UUID()
        category.name = "Work"

        let managed = TodoEntity(context: context)
        managed.id = UUID()
        managed.title = "Linked"
        managed.created = Date()
        managed.category = category

        XCTAssertEqual(TodoItemMapper.toDomain(managed).categoryID, category.id)
    }

    func test_toDomain_defaultsNilFields() {
        let managed = TodoEntity(context: persistence.viewContext)
        managed.id = UUID()
        // title / due / created left nil

        let domain = TodoItemMapper.toDomain(managed)
        XCTAssertEqual(domain.title, "")
        XCTAssertNil(domain.due)
        XCTAssertNotNil(domain.created)
    }

    func test_apply_writesFieldsAndCategory() {
        let context = persistence.viewContext
        let category = CategoryEntity(context: context)
        category.id = UUID()
        category.name = "Personal"

        let managed = TodoEntity(context: context)
        let domain = TodoItem(
            id: UUID(),
            title: "Walk dog",
            due: Date(timeIntervalSince1970: 5_000),
            created: Date(timeIntervalSince1970: 4_000),
            categoryID: category.id
        )

        TodoItemMapper.apply(domain, to: managed, withCategory: category)

        XCTAssertEqual(managed.id, domain.id)
        XCTAssertEqual(managed.title, "Walk dog")
        XCTAssertEqual(managed.due, domain.due)
        XCTAssertEqual(managed.created, domain.created)
        XCTAssertEqual(managed.category?.id, category.id)
    }

    func test_apply_thenToDomain_roundTrips() {
        let context = persistence.viewContext
        let managed = TodoEntity(context: context)
        let original = TodoItem(
            id: UUID(),
            title: "Round trip",
            due: Date(timeIntervalSince1970: 9_000),
            created: Date(timeIntervalSince1970: 8_000),
            categoryID: nil
        )

        TodoItemMapper.apply(original, to: managed, withCategory: nil)
        let recovered = TodoItemMapper.toDomain(managed)

        XCTAssertEqual(recovered, original)
    }
}
