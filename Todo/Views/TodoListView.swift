import SwiftUI

/// Root screen showing all todos. Owns the `TodoListViewModel` as a
/// `@StateObject` and hosts navigation into the detail and categories
/// screens. The view model is constructed once by `RootView` via the
/// `Task { @MainActor in ... }` factory on `AppResolver`.
///
/// - Important: SwiftUI calls `init` on every parent re-render but only the
///   first wrapped value is retained by `@StateObject`. This view assumes
///   callers supply a single, stable view-model instance for the lifetime of
///   the scene (today: the one constructed by `RootView`). Do *not* register
///   `TodoListViewModel` in Swinject with a transient scope and resolve it
///   here — later re-renders would silently keep the original instance.
struct TodoListView: View {
    @StateObject private var viewModel: TodoListViewModel

    @State private var isPresentingAdd = false

    init(viewModel: TodoListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.todos) { todoItem in
                    NavigationLink {
                        TodoDetailView(todoID: todoItem.id, viewModel: viewModel)
                    } label: {
                        TodoRow(todo: todoItem, category: viewModel.category(for: todoItem))
                    }
                }
                .onDelete(perform: viewModel.delete(at:))
            }
            .navigationTitle("Todos")
            .navigationBarTitleDisplayMode(.inline)
            .overlay {
                if viewModel.todos.isEmpty {
                    ContentUnavailableView("No Todos", systemImage: "checklist",
                                           description: Text("Tap + to add your first todo."))
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        CategoriesView(viewModel: viewModel)
                    } label: {
                        Label("Categories", systemImage: "tag")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresentingAdd = true
                    } label: {
                        Label("Add Todo", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isPresentingAdd) {
                AddTodoSheet(viewModel: viewModel)
            }
        }
        .toast($viewModel.toast)
    }
}

/// Modal form for creating a new todo. Collects title, optional due date, and
/// optional category before persisting — avoids the prior placeholder-row
/// pattern that committed an empty todo as soon as `+` was tapped.
private struct AddTodoSheet: View {
    @ObservedObject var viewModel: TodoListViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var hasDueDate: Bool = false
    @State private var dueDate: Date = Date()
    @State private var selectedCategoryID: UUID?

    var body: some View {
        NavigationStack {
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
            }
            .navigationTitle("New Todo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        viewModel.addTodo(
                            title: title.trimmingCharacters(in: .whitespaces),
                            due: hasDueDate ? dueDate : nil,
                            categoryID: selectedCategoryID
                        )
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

/// Single row in the todo list. Renders the category color swatch, title, and
/// (optional) formatted due date.
private struct TodoRow: View {
    let todo: TodoItem
    let category: TodoCategory?

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(category?.color ?? .gray.opacity(0.3))
                .frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 2) {
                Text(todo.title.isEmpty ? "Untitled" : todo.title)
                    .font(.body)
                if let due = todo.due {
                    Text("Due \(due, format: .dateTime.month().day().hour().minute())")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

import Swinject
#Preview {
    RootView(resolver: AppResolver.preview)
}
