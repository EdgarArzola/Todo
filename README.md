# Todo

Classic "Todo" SwiftUI app used as a reference for a clean, testable iOS architecture: Core Data wrapped behind a repository layer, domain models as plain Swift values, dependency injection via [Swinject](https://github.com/Swinject/Swinject), and an `@MainActor`-isolated view model bound to SwiftUI screens.

## Features

- Create, edit, and delete todos with an optional due date and category.
- Manage categories with color swatches; categories can't be deleted while todos still reference them (the repository enforces this).
- Toast notifications surface persistence errors without halting the UI.
- Recoverable error screen if Core Data fails to load instead of a launch-time crash.
- Heavyweight Core Data migration (V1 → V2) demonstrates a real-world schema change: three RGB `Double` columns on `CategoryEntity` are consolidated into a single Transformable `UIColor` attribute.

## Demo

https://github.com/user-attachments/assets/7a8b6cd2-d9b5-47bf-b128-b11fa292c0ff

## Architecture

```
View ──▶ ViewModel ──▶ Repository (protocol) ──▶ PersistenceProviding (protocol) ──▶ Core Data
                          │                              │
                          │                              └─ MigrationManager (runs heavyweight V1→V2 before store load)
                          │
                          └─ Domain models: TodoItem, TodoCategory  (plain Swift structs)

                          Mappers:  TodoEntity ⇄ TodoItem
                                    CategoryEntity ⇄ TodoCategory  (RGB doubles ⇄ UIColor)
```

- **Domain models** ([Todo/Models/](Todo/Models/)) are `Identifiable`, `Hashable` structs. No Core Data imports leak past the repository layer. `TodoCategory` keeps three RGB `Double` components — the storage shape (Transformable `UIColor`) is hidden inside the mapper.
- **Repositories** ([Todo/Services/Repositories/](Todo/Services/Repositories/)) are the only place that imports `CoreData`. They translate managed objects ⇄ domain values via the mappers and emit a `Combine` publisher (`changes`) explicitly after every successful mutation — no `NSManagedObjectContextObjectsDidChange` observer, so the view model refreshes once per logical write.
- **`PersistenceProviding`** ([Todo/Services/Persistence/](Todo/Services/Persistence/)) hides `NSPersistentContainer` and exposes a `loadError` so the UI can render a fallback instead of crashing on launch. `PersistenceProvider.init` registers [`UIColorValueTransformer`](Todo/CoreData/UIColorValueTransformer.swift) and runs [`MigrationManager.migrateStoreIfNeeded`](Todo/Services/Persistence/MigrationManager.swift) before loading the persistent store.
- **`TodoListViewModel`** ([Todo/ViewModel/TodoListViewModel.swift](Todo/ViewModel/TodoListViewModel.swift)) is `@MainActor`-isolated, depends on repository protocols only, and surfaces errors via a `Toast?` rather than throwing into the view.
- **Dependency injection** ([Todo/Services/DI/](Todo/Services/DI/)): `AppAssembly` wires the production persistence stack; `PreviewAssembly` registers an in-memory variant seeded with sample data. The view model is `@MainActor`-isolated and therefore intentionally *not* registered in Swinject — `AppResolver.makeTodoListViewModel(using:)` returns a `Task { @MainActor in ... }` that the SwiftUI scene awaits via `.task` (see `RootView` in [TodoApp.swift](Todo/TodoApp.swift)).

### Why the view model isn't in Swinject

Swinject's factory closures are non-isolated, so registering a `@MainActor`-isolated type forces a `MainActor.assumeIsolated`, which crashes at runtime if anything ever resolves off-main. The current design pushes that bridge to the call site (`Task { @MainActor in ... }`) so the resolver is safe from any actor context.

### Core Data model & migration

The `Todo.xcdatamodeld` bundle ships two versions:

- **V1** — `CategoryEntity` with `red`/`green`/`blue` `Double` attributes.
- **V2** (current) — those three attributes are replaced by a single `color` Transformable backed by `UIColor`.

V1 → V2 is a **heavyweight** migration: the mapping can't be inferred because Core Data has no way to know that three columns should fuse into one `UIColor`. Instead:

- [`MigrationManager`](Todo/Services/Persistence/MigrationManager.swift) detects whether the on-disk store is compatible with the destination model; if not, it walks the `.momd` to find the matching source model and builds a mapping model in code.
- The `CategoryEntity` mapping is hand-built as a `transformEntityMappingType` with three explicit attribute mappings: `id` and `name` are passthroughs (`$source.id`, `$source.name`), and `color`'s value comes from `FUNCTION($entityPolicy, 'colorFromSource:', $source)`, which invokes [`CategoryRGBToColorMigrationPolicy.color(from:)`](Todo/CoreData/CategoryRGBToColorMigrationPolicy.swift) — that's where the RGB→`UIColor` conversion actually happens.
- `TodoEntity` rides on the framework's inferred mapping; the `category` relationship is rewired in the framework's second pass via a `destinationInstancesForEntityMappingNamed:sourceInstances:` expression.
- The migration runs to a temp store, then `replacePersistentStore` swaps it onto the original path.

A couple of supporting pieces:

- The Transformable attribute is stored with [`UIColorValueTransformer`](Todo/CoreData/UIColorValueTransformer.swift) — a `NSSecureUnarchiveFromDataTransformer` subclass whose `allowedTopLevelClasses` opts `UIColor` in. The default secure transformer only allows the property-list classes, so saving a `UIColor` against it fails.
- `CategoryEntity` uses **manual codegen** ([`CategoryEntity+CoreDataClass.swift`](Todo/CoreData/CategoryEntity+CoreDataClass.swift) + [`CategoryEntity+CoreDataProperties.swift`](Todo/CoreData/CategoryEntity+CoreDataProperties.swift)) because Xcode's auto-generated properties file references `UIColor` without `import UIKit`, which fails to compile. `TodoEntity` still uses class-level codegen.

## Project layout

```
Todo/
├── TodoApp.swift            # @main + RootView (async loader + persistence error screen)
├── Models/                  # TodoItem, TodoCategory (domain structs)
├── ViewModel/               # TodoListViewModel
├── Views/                   # SwiftUI screens (List, Detail, Categories, Toast)
├── Services/
│   ├── DI/                  # Swinject assemblies, AppResolver
│   ├── Persistence/         # PersistenceProviding, PersistenceProvider, MigrationManager
│   └── Repositories/        # Todo/Category repositories + mappers
└── CoreData/
    ├── Todo.xcdatamodeld    # Versioned model (Todo.xcdatamodel = V1, Todo 2.xcdatamodel = V2)
    ├── CategoryEntity+CoreData{Class,Properties}.swift   # manual codegen
    ├── CategoryRGBToColorMigrationPolicy.swift           # heavyweight policy
    └── UIColorValueTransformer.swift                     # allows UIColor on Transformable

TodoTests/                   # XCTest unit + integration tests
├── Mocks/                   # MockPersistenceController, Mock*Repository
├── ViewModel/               # view model behavior against pure-Swift mocks
├── Repository/              # Core Data integration via MockPersistenceController
├── Mapper/                  # round-trip mapping coverage
└── Migration/               # end-to-end V1→V2 store migration

TodoUITests/                 # smoke-level XCUI tests
```

## Build & run

Open `Todo.xcodeproj` in Xcode 26 or later and run the `Todo` scheme on an iOS 26+ simulator or device.

### Run tests

```bash
xcodebuild test \
  -project Todo.xcodeproj \
  -scheme Todo \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Or use ⌘U in Xcode. The Todo and TodoTests targets use `PBXFileSystemSynchronizedRootGroup`, so any `.swift` file dropped into the corresponding folder is picked up automatically — no project-file edits needed.

## Working on the codebase

- Doc comments on classes / structs / protocols / non-trivial methods cover the *why* of each type. If you add a public surface, please follow the same pattern.
- New persistence work should go through a repository, not a view model. The view model intentionally has no `import CoreData`.
- For UI errors, prefer raising a `Toast` from the view model rather than presenting an alert from a view — keeps the failure path consistent across screens.
- Schema changes that aren't a simple add/rename should bump the data model version, set V2 (or later) as current in `.xccurrentversion`, and extend `MigrationManager.mappingModel(from:to:)` with the new step — there's a worked example for the RGB→`UIColor` consolidation.
