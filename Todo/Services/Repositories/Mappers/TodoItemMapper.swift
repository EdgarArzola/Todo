import CoreData

/// Bidirectional translation between the `TodoEntity` Core Data managed object
/// and the `TodoItem` domain struct. Lives in the repository layer so views
/// and view models never see managed objects directly.
enum TodoItemMapper {
    
    /// Builds a domain `TodoItem` from a managed `TodoEntity`. Nil model fields
    /// fall back to safe defaults so consumers never see optionals.
    static func toDomain(_ managed: TodoEntity) -> TodoItem {
        TodoItem(
            id: managed.id ?? UUID(),
            title: managed.title ?? "",
            due: managed.due,
            created: managed.created ?? Date(),
            categoryID: managed.category?.id
        )
    }

    /// Copies fields from a domain `TodoItem` onto a managed `TodoEntity` in
    /// preparation for save. The caller supplies the resolved managed
    /// `Category` (if any) since the mapper has no context access.
    static func apply(_ domain: TodoItem, to managed: TodoEntity, withCategory category: CategoryEntity?) {
        managed.id = domain.id
        managed.title = domain.title
        managed.due = domain.due
        managed.created = domain.created
        managed.category = category
    }
}
