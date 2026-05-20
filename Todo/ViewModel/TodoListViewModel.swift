import Combine
import Foundation
import SwiftUI

/// View-model that backs the todo list and category screens. Depends only on
/// repository protocols (no Core Data import) and refetches both collections
/// whenever either repository signals a change. Errors are surfaced to the UI
/// as `Toast` values rather than thrown.
@MainActor
final class TodoListViewModel: ObservableObject {
    @Published private(set) var todos: [TodoItem] = []
    @Published private(set) var categories: [TodoCategory] = []
    @Published var toast: Toast?

    private let todoRepository: TodoRepositoryProviding
    private let categoryRepository: CategoryRepositoryProviding
    private var cancellables = Set<AnyCancellable>()

    init(todoRepository: TodoRepositoryProviding,
         categoryRepository: CategoryRepositoryProviding) {
        self.todoRepository = todoRepository
        self.categoryRepository = categoryRepository

        refresh()

        Publishers.Merge(todoRepository.changes, categoryRepository.changes)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    /// Refetches both repositories and updates published collections. Called on
    /// init, on every repository change notification, and after manual mutations.
    /// Errors are swallowed (collections become empty).
    func refresh() {
        todos = (try? todoRepository.fetchAll()) ?? []
        categories = (try? categoryRepository.fetchAll()) ?? []
    }

    // MARK: - Todos

    /// Creates a new todo through the repository. Failures surface as a toast;
    /// the repository's change publisher drives the subsequent refresh.
    func addTodo(title: String = "New Todo", due: Date? = nil, categoryID: UUID? = nil) {
        do {
            _ = try todoRepository.create(title: title, due: due, categoryID: categoryID)
        } catch {
            toast = .failure("Couldn't add todo", description: error.localizedDescription)
        }
    }

    /// Deletes a single todo by id. Errors surface as a toast.
    func delete(_ todo: TodoItem) {
        do {
            try todoRepository.delete(id: todo.id)
        } catch {
            toast = .failure("Couldn't delete todo", description: error.localizedDescription)
        }
    }

    /// Adapter for SwiftUI's `List.onDelete(perform:)`. Translates row offsets
    /// into id-based deletes against the current `todos` snapshot.
    func delete(at offsets: IndexSet) {
        for index in offsets {
            delete(todos[index])
        }
    }

    /// Applies the provided fields onto a copy of `todo` and persists the
    /// result. Failure surfaces a user-friendly toast referencing the title.
    func update(_ todo: TodoItem, title: String, due: Date?, categoryID: UUID?) {
        var updated = todo
        updated.title = title
        updated.due = due
        updated.categoryID = categoryID

        do {
            try todoRepository.update(updated)
        } catch {
            toast = .failure(
                "Couldn't save todo",
                description: "Your changes to \"\(title)\" were not saved. Please try again."
            )
        }
    }

    /// Resolves the in-memory category for a todo via its `categoryID`. Returns
    /// nil when the todo has no category or the category has been deleted.
    func category(for todo: TodoItem) -> TodoCategory? {
        guard let id = todo.categoryID else { return nil }
        return categories.first { $0.id == id }
    }

    // MARK: - Categories

    /// Creates a new category. Failures surface as a toast.
    func addCategory(name: String, color: Color) {
        do {
            _ = try categoryRepository.create(name: name, color: color)
        } catch {
            toast = .failure("Couldn't add category", description: error.localizedDescription)
        }
    }

    /// Number of todos that currently reference the given category.
    func todoCount(for category: TodoCategory) -> Int {
        (try? categoryRepository.todoCount(forCategoryID: category.id)) ?? 0
    }

    /// True when the category has no associated todos and is therefore safe to
    /// delete without violating the repository's referential-integrity check.
    func canDelete(_ category: TodoCategory) -> Bool {
        todoCount(for: category) == 0
    }

    /// Deletes a category. Surfaces a toast if the category is still referenced
    /// by any todos (the repository throws `CategoryDeletionError`).
    func delete(_ category: TodoCategory) {
        do {
            try categoryRepository.delete(id: category.id)
        } catch {
            toast = .failure("Couldn't delete category", description: error.localizedDescription)
        }
    }
}
