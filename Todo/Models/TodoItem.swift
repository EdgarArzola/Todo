import Foundation

/// Plain-Swift domain model representing a single todo. Decouples views and
/// view-models from Core Data: the repository layer maps `TodoEntity` (managed
/// object) ⇄ `TodoItem`. Identity is the stable `id` UUID, not the Core Data
/// object id.
struct TodoItem: Identifiable, Hashable {
    let id: UUID
    var title: String
    var due: Date?
    var created: Date
    var categoryID: UUID?

    init(id: UUID = UUID(),
         title: String,
         due: Date? = nil,
         created: Date = Date(),
         categoryID: UUID? = nil) {
        self.id = id
        self.title = title
        self.due = due
        self.created = created
        self.categoryID = categoryID
    }
}
