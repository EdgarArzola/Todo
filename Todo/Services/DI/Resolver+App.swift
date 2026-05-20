import Swinject

/// Static accessor for the app's Swinject `Resolver`s plus the cross-actor
/// bridge for `@MainActor`-isolated types. `shared` is the production
/// container; `preview` is an in-memory variant seeded with sample data.
enum AppResolver {
    static let shared: Resolver = {
        let assembler = Assembler([AppAssembly()])
        return assembler.resolver
    }()

    static let preview: Resolver = {
        let assembler = Assembler([PreviewAssembly()])
        return assembler.resolver
    }()

    /// Constructs the root `TodoListViewModel` on the main actor.
    ///
    /// The view model is `@MainActor`-isolated, but Swinject's factory
    /// closures are non-isolated, so we keep it out of the container entirely
    /// and bridge with `Task { @MainActor in ... }`. Callers `await .value`
    /// from any context (typically a SwiftUI `.task` modifier) and get the
    /// instance back without resorting to `MainActor.assumeIsolated` —
    /// which would crash if the resolver were ever invoked off-main.
    static func makeTodoListViewModel(using resolver: Resolver) -> Task<TodoListViewModel, Never> {
        Task { @MainActor in
            TodoListViewModel(
                todoRepository: resolver.resolve(TodoRepositoryProviding.self)!,
                categoryRepository: resolver.resolve(CategoryRepositoryProviding.self)!
            )
        }
    }
}
