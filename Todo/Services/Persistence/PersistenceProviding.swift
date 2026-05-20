import CoreData

/// Abstraction over the Core Data stack. Hides `NSPersistentContainer` from
/// callers so repositories can be backed by either the production store
/// (`PersistenceProvider`) or an in-memory test/preview variant.
protocol PersistenceProviding {
    /// Non-nil when the persistent store failed to load. Repositories will
    /// still respond (against an empty/incomplete context), so the UI is
    /// expected to short-circuit on this and show an error screen.
    var loadError: Error? { get }
    
    /// Main-queue context used for UI-driven reads/writes.
    var viewContext: NSManagedObjectContext { get }
    
    /// Spawns a private-queue context for off-main work.
    func newBackgroundContext() -> NSManagedObjectContext
    
    /// Saves the view context if it has pending changes. No-op otherwise.
    func saveViewContext() throws
}
