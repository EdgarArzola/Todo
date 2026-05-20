import SwiftUI
import Swinject

/// Application entry point. Renders `RootView`, which asynchronously
/// constructs the root view model on the main actor (via
/// `AppResolver.makeTodoListViewModel(using:)`) and surfaces any persistent
/// store load failure as an error screen instead of crashing.
@main
struct TodoApp: App {
    var body: some Scene {
        WindowGroup {
            RootView(resolver: AppResolver.shared)
        }
    }
}

/// Bridge between the synchronous SwiftUI scene graph and the `@MainActor`,
/// `Task`-based view-model factory. Shows a brief loading state during
/// resolution, and an error view if Core Data failed to come up.
struct RootView: View {
    let resolver: Resolver

    @State private var viewModel: TodoListViewModel?
    @State private var loadError: Error?

    var body: some View {
        Group {
            if let loadError {
                PersistenceErrorView(error: loadError)
            } else if let viewModel {
                TodoListView(viewModel: viewModel)
            } else {
                ProgressView("Loading…")
                    .task(id: ObjectIdentifier(resolver as AnyObject)) {
                        await load()
                    }
            }
        }
    }

    /// Resolves the persistence stack first so we can short-circuit on a
    /// load error; otherwise awaits the `@MainActor` view-model task.
    private func load() async {
        if let persistence = resolver.resolve(PersistenceProviding.self),
           let error = persistence.loadError {
            loadError = error
            return
        }
        viewModel = await AppResolver.makeTodoListViewModel(using: resolver).value
    }
}

/// Fallback screen shown when the persistent store fails to load. Keeps the
/// app interactive (rather than crashing) so the user can read the error
/// and recover (e.g. reinstall, free disk space).
private struct PersistenceErrorView: View {
    let error: Error

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't load your data", systemImage: "exclamationmark.triangle.fill")
        } description: {
            Text(error.localizedDescription)
        }
    }
}
