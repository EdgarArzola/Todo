import XCTest
import CoreData
import UIKit
@testable import Todo

@MainActor
final class TodoCategoryMapperTests: XCTestCase {
    private var persistence: MockPersistenceController!

    override func setUp() {
        super.setUp()
        persistence = MockPersistenceController()
    }

    override func tearDown() {
        persistence = nil
        super.tearDown()
    }

    func test_toDomain_copiesAllFields() {
        let managed = CategoryEntity(context: persistence.viewContext)
        let id = UUID()
        managed.id = id
        managed.name = "Work"
        managed.color = UIColor(red: 0.1, green: 0.2, blue: 0.3, alpha: 1)

        let domain = TodoCategoryMapper.toDomain(managed)

        XCTAssertEqual(domain.id, id)
        XCTAssertEqual(domain.name, "Work")
        XCTAssertEqual(domain.red, 0.1, accuracy: 0.0001)
        XCTAssertEqual(domain.green, 0.2, accuracy: 0.0001)
        XCTAssertEqual(domain.blue, 0.3, accuracy: 0.0001)
    }

    func test_toDomain_defaultsNilColorToBlack() {
        let managed = CategoryEntity(context: persistence.viewContext)
        managed.id = UUID()
        managed.name = "NoColor"
        // color left nil

        let domain = TodoCategoryMapper.toDomain(managed)

        XCTAssertEqual(domain.red, 0)
        XCTAssertEqual(domain.green, 0)
        XCTAssertEqual(domain.blue, 0)
    }

    func test_toDomain_defaultsNilName() {
        let managed = CategoryEntity(context: persistence.viewContext)
        managed.id = UUID()
        // name left nil

        XCTAssertEqual(TodoCategoryMapper.toDomain(managed).name, "")
    }

    func test_apply_writesAllFields() {
        let managed = CategoryEntity(context: persistence.viewContext)
        let domain = TodoCategory(id: UUID(), name: "Errands", red: 0.5, green: 0.6, blue: 0.7)

        TodoCategoryMapper.apply(domain, to: managed)

        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        managed.color?.getRed(&r, green: &g, blue: &b, alpha: &a)

        XCTAssertEqual(managed.id, domain.id)
        XCTAssertEqual(managed.name, "Errands")
        XCTAssertEqual(Double(r), 0.5, accuracy: 0.0001)
        XCTAssertEqual(Double(g), 0.6, accuracy: 0.0001)
        XCTAssertEqual(Double(b), 0.7, accuracy: 0.0001)
        XCTAssertEqual(Double(a), 1.0, accuracy: 0.0001)
    }

    func test_apply_thenToDomain_roundTrips() {
        let managed = CategoryEntity(context: persistence.viewContext)
        let original = TodoCategory(id: UUID(), name: "RoundTrip",
                                    red: 0.11, green: 0.22, blue: 0.33)

        TodoCategoryMapper.apply(original, to: managed)
        let recovered = TodoCategoryMapper.toDomain(managed)

        XCTAssertEqual(recovered.id, original.id)
        XCTAssertEqual(recovered.name, original.name)
        XCTAssertEqual(recovered.red, original.red, accuracy: 0.0001)
        XCTAssertEqual(recovered.green, original.green, accuracy: 0.0001)
        XCTAssertEqual(recovered.blue, original.blue, accuracy: 0.0001)
    }
}
