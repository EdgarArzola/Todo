import CoreData
import UIKit

/// Heavyweight migration helper for `CategoryEntity` going from model V1
/// (three `Double` attributes `red`/`green`/`blue`) to V2 (a single
/// `Transformable` `UIColor` attribute `color`).
///
/// Wired up by `MigrationManager`: the `color` attribute on the V1→V2
/// `CategoryEntity` mapping is given a value expression that invokes
/// `colorFromRed:green:blue:` on this policy at migration time. The other
/// attributes (`id`, `name`) are passed through by the inferred
/// transform-entity mapping, so this class only owns the new attribute.
///
/// `NSExpression`'s `FUNCTION` resolution goes through the Objective-C
/// runtime, so the selector must be exposed via `@objc(...)`.
@objc(CategoryRGBToColorMigrationPolicy)
final class CategoryRGBToColorMigrationPolicy: NSEntityMigrationPolicy {

    @objc(colorFromSource:)
    func color(from source: NSManagedObject) -> UIColor {
        let r = source.value(forKey: "red") as? Double ?? 0
        let g = source.value(forKey: "green") as? Double ?? 0
        let b = source.value(forKey: "blue") as? Double ?? 0
        return UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
    }
}
