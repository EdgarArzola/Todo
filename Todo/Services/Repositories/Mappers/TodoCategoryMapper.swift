import CoreData
import UIKit

/// Bidirectional translation between the `CategoryEntity` Core Data managed object
/// and the `TodoCategory` domain struct.
///
/// The domain still exposes RGB components for its consumers, but on-disk the
/// color is stored as a single Transformable `UIColor` attribute. This mapper
/// is the only place that knows about the storage shape.
enum TodoCategoryMapper {

    /// Builds a domain `TodoCategory` from a managed `Category`. Optional
    /// model fields fall back to safe defaults.
    static func toDomain(_ managed: CategoryEntity) -> TodoCategory {
        let components = managed.color.map(rgbComponents(of:)) ?? (r: 0, g: 0, b: 0)
        return TodoCategory(
            id: managed.id ?? UUID(),
            name: managed.name ?? "",
            red: components.r,
            green: components.g,
            blue: components.b
        )
    }

    /// Copies fields from a domain `TodoCategory` onto a managed `CategoryEntity`.
    static func apply(_ domain: TodoCategory, to managed: CategoryEntity) {
        managed.id = domain.id
        managed.name = domain.name
        managed.color = UIColor(red: CGFloat(domain.red),
                                green: CGFloat(domain.green),
                                blue: CGFloat(domain.blue),
                                alpha: 1)
    }

    private static func rgbComponents(of color: UIColor) -> (r: Double, g: Double, b: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }
}
