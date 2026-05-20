import SwiftUI

/// Lists all categories and offers create/delete affordances. Reuses the shared
/// `TodoListViewModel` so todo counts and category data stay consistent
/// across screens.
struct CategoriesView: View {
    @ObservedObject var viewModel: TodoListViewModel

    @State private var isPresentingAdd = false

    var body: some View {
        List {
            ForEach(viewModel.categories) { category in
                CategoryRow(category: category,
                            todoCount: viewModel.todoCount(for: category))
            }
            .onDelete(perform: deleteCategories)
        }
        .overlay {
            if viewModel.categories.isEmpty {
                ContentUnavailableView("No Categories",
                                       systemImage: "tag",
                                       description: Text("Tap + to add a category."))
            }
        }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isPresentingAdd = true
                } label: {
                    Label("Add Category", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingAdd) {
            AddCategorySheet(viewModel: viewModel)
        }
    }

    /// SwiftUI delete handler. Triggers `viewModel.delete(_:)` for each row;
    /// the view model surfaces a toast if any of the categories are still
    /// referenced by todos.
    private func deleteCategories(at offsets: IndexSet) {
        for index in offsets {
            viewModel.delete(viewModel.categories[index])
        }
    }
}

/// Modal form for creating a new category. Submits a trimmed name and the
/// chosen color to the view model, then dismisses itself.
private struct AddCategorySheet: View {
    @ObservedObject var viewModel: TodoListViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var color: Color = .blue

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Category name", text: $name)
                }
                Section("Color") {
                    ColorPicker("Pick a color", selection: $color, supportsOpacity: false)
                }
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        viewModel.addCategory(name: name.trimmingCharacters(in: .whitespaces),
                                              color: color)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

import Swinject
#Preview {
    RootView(resolver: AppResolver.preview)
}
