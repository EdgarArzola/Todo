import SwiftUI

/// Single row used by `CategoriesView` — a color swatch, the category name,
/// and a pluralized count of associated todos.
struct CategoryRow: View {
    let category: TodoCategory
    let todoCount: Int

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(category.color)
                .frame(width: 16, height: 16)
            VStack(alignment: .leading, spacing: 2) {
                Text(category.name.isEmpty ? "Unnamed" : category.name)
                Text("\(todoCount) todo\(todoCount == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    CategoryRow(
        category: TodoCategory(name: "Work", color: .blue),
        todoCount: 2
    )
}
