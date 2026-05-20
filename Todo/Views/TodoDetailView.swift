import SwiftUI

/// Editing screen for a single todo. Takes the todo's `id` rather than a
/// value snapshot so the view stays in sync if the repository updates the
/// record while the screen is open (e.g. a category rename). Local `@State`
/// mirrors the lookup result for editing; changes are committed explicitly
/// via the Save toolbar button and only when the form is dirty.
struct TodoDetailView: View {
    let todoID: UUID
    @ObservedObject var viewModel: TodoListViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var hasDueDate: Bool = false
    @State private var dueDate: Date = Date()
    @State private var selectedCategoryID: UUID?
    @State private var didLoad = false

    /// Current value for `todoID` from the view model's collection. Returning
    /// nil here means the todo was deleted out from under us (e.g. another
    /// list-level swipe-to-delete), and the body will dismiss the view.
    private var todo: TodoItem? {
        viewModel.todos.first { $0.id == todoID }
    }

    /// True when any editable field differs from the persisted todo. Drives
    /// the enabled state of the Save button.
    private var isDirty: Bool {
        guard didLoad, let todo else { return false }
        if title != todo.title { return true }
        if selectedCategoryID != todo.categoryID { return true }
        if hasDueDate != (todo.due != nil) { return true }
        if hasDueDate, dueDate != todo.due { return true }
        return false
    }

    var body: some View {
        Group {
            if let todo {
                Form {
                    Section("Title") {
                        TextField("Todo title", text: $title)
                    }

                    Section("Due Date") {
                        Toggle("Set due date", isOn: $hasDueDate.animation())
                        if hasDueDate {
                            DatePicker("Due", selection: $dueDate)
                        }
                    }

                    Section("Category") {
                        Picker("Category", selection: $selectedCategoryID) {
                            Text("None").tag(UUID?.none)
                            ForEach(viewModel.categories) { category in
                                HStack {
                                    Circle().fill(category.color).frame(width: 10, height: 10)
                                    Text(category.name.isEmpty ? "Unnamed" : category.name)
                                }
                                .tag(Optional(category.id))
                            }
                        }
                    }

                    Section("Metadata") {
                        LabeledContent("Created",
                                       value: todo.created.formatted(date: .abbreviated, time: .shortened))
                    }
                }
                .navigationTitle("Todo Details")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { save(todo) }
                            .disabled(!isDirty)
                    }
                }
                .onAppear { loadFields(from: todo) }
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
    }

    /// Seeds the local edit state from the looked-up todo on first appearance.
    /// `didLoad` gates `isDirty` so the initial mirror doesn't read as a user edit.
    private func loadFields(from todo: TodoItem) {
        guard !didLoad else { return }
        title = todo.title

        if let due = todo.due {
            hasDueDate = true
            dueDate = due
        } else {
            hasDueDate = false
            dueDate = Date()
        }

        selectedCategoryID = todo.categoryID
        didLoad = true
    }

    /// Pushes the current edit state through the view model and pops the
    /// screen. Only reachable when `isDirty` is true (Save is disabled
    /// otherwise), so the repository never sees no-op writes.
    private func save(_ todo: TodoItem) {
        viewModel.update(
            todo,
            title: title,
            due: hasDueDate ? dueDate : nil,
            categoryID: selectedCategoryID
        )
        dismiss()
    }
}

import Swinject
#Preview {
    RootView(resolver: AppResolver.preview)
}
