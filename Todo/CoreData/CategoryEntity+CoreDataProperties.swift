import CoreData
import Foundation
import UIKit

extension CategoryEntity {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<CategoryEntity> {
        NSFetchRequest<CategoryEntity>(entityName: "CategoryEntity")
    }

    @NSManaged public var color: UIColor?
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var todos: NSSet?
}

// MARK: Generated accessors for todos
extension CategoryEntity {

    @objc(addTodosObject:)
    @NSManaged public func addToTodos(_ value: TodoEntity)

    @objc(removeTodosObject:)
    @NSManaged public func removeFromTodos(_ value: TodoEntity)

    @objc(addTodos:)
    @NSManaged public func addToTodos(_ values: NSSet)

    @objc(removeTodos:)
    @NSManaged public func removeFromTodos(_ values: NSSet)
}

extension CategoryEntity: Identifiable { }
