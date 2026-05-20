import CoreData
import UIKit

/// Manual Core Data class for `CategoryEntity`. We hand-write it (rather
/// than using Xcode's `codeGenerationType="class"`) because the V2 model's
/// `color` Transformable attribute is typed `UIColor`, and the auto-
/// generated `*+CoreDataProperties.swift` doesn't include `import UIKit`,
/// which fails the build. Writing the class manually lets us control the
/// imports.
@objc(CategoryEntity)
public final class CategoryEntity: NSManagedObject { }
