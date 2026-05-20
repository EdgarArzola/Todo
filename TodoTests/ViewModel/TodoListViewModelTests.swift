import XCTest
import SwiftUI
@testable import Todo

@MainActor
final class TodoListViewModelTests: XCTestCase {
    private var todoRepo: MockTodoRepository!
    private var categoryRepo: MockCategoryRepository!
    private var viewModel: TodoListViewModel!

    override func setUp() {
        super.setUp()
        todoRepo = MockTodoRepository()
        categoryRepo = MockCategoryRepository()
        viewModel = TodoListViewModel(todoRepository: todoRepo, categoryRepository: categoryRepo)
    }

    override func tearDown() {
        viewModel = nil
        todoRepo = nil
        categoryRepo = nil
        super.tearDown()
    }

    func test_addTodo_createsThroughRepository() {
        viewModel.addTodo(title: "Write tests")

        XCTAssertEqual(todoRepo.createCallCount, 1)
        XCTAssertEqual(todoRepo.storage.values.first?.title, "Write tests")
    }

    func test_deleteTodo_removesByID() {
        let item = TodoItem(title: "Doomed")
        todoRepo.seed([item])
        viewModel.refresh()

        viewModel.delete(item)

        XCTAssertEqual(todoRepo.deletedIDs, [item.id])
    }

    func test_addCategory_createsThroughRepository() {
        viewModel.addCategory(name: "Work", color: .blue)

        XCTAssertEqual(categoryRepo.createCallCount, 1)
        XCTAssertEqual(categoryRepo.storage.values.first?.name, "Work")
    }

    func test_deleteCategory_withAssociatedTodos_surfacesToast() {
        let category = TodoCategory(name: "Work", color: .blue)
        categoryRepo.seed([category])
        categoryRepo.todoCounts[category.id] = 3

        viewModel.delete(category)

        XCTAssertTrue(categoryRepo.deletedIDs.isEmpty)
        XCTAssertEqual(viewModel.toast?.style, .failure)
        XCTAssertEqual(viewModel.toast?.title, "Couldn't delete category")
    }

    func test_deleteCategory_withoutAssociatedTodos_succeeds() {
        let category = TodoCategory(name: "Personal", color: .red)
        categoryRepo.seed([category])
        categoryRepo.todoCounts[category.id] = 0

        viewModel.delete(category)

        XCTAssertEqual(categoryRepo.deletedIDs, [category.id])
        XCTAssertNil(viewModel.toast)
    }

    func test_canDelete_reflectsTodoCount() {
        let empty = TodoCategory(name: "Empty", color: .gray)
        let populated = TodoCategory(name: "Populated", color: .green)
        categoryRepo.seed([empty, populated])
        categoryRepo.todoCounts[populated.id] = 1

        XCTAssertTrue(viewModel.canDelete(empty))
        XCTAssertFalse(viewModel.canDelete(populated))
    }
}
