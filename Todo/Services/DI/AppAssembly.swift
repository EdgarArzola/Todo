import Swinject

/// Production Swinject assembly. Wires the on-disk persistence stack and
/// the concrete repositories. `TodoListViewModel` is intentionally *not*
/// registered here — it's `@MainActor`-isolated, so it's built via
/// `AppResolver.makeTodoListViewModel(using:)` to avoid `assumeIsolated`.
final class AppAssembly: Assembly {
    func assemble(container: Container) {
        container.register(PersistenceProviding.self) { _ in
            PersistenceProvider()
        }.inObjectScope(.container)

        container.register(TodoRepositoryProviding.self) { r in
            TodoRepository(persistence: r.resolve(PersistenceProviding.self)!)
        }.inObjectScope(.container)

        container.register(CategoryRepositoryProviding.self) { r in
            CategoryRepository(persistence: r.resolve(PersistenceProviding.self)!)
        }.inObjectScope(.container)
    }
}
