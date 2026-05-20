import CoreData
import UIKit

/// Secure-coding value transformer that lets Core Data persist `UIColor`
/// instances under a Transformable attribute. The built-in
/// `NSSecureUnarchiveFromData` transformer only allows the property-list
/// classes (NSArray, NSDictionary, NSString, NSNumber, …), so saving a
/// `UIColor` against it fails at archive time. We override
/// `allowedTopLevelClasses` to opt `UIColor` in.
///
/// `register()` must run before any persistent store is opened.
/// `PersistenceProvider.init` calls it.
@objc(UIColorValueTransformer)
final class UIColorValueTransformer: NSSecureUnarchiveFromDataTransformer {

    static let name = NSValueTransformerName(rawValue: String(describing: UIColorValueTransformer.self))

    override static var allowedTopLevelClasses: [AnyClass] { [UIColor.self] }

    static func register() {
        ValueTransformer.setValueTransformer(UIColorValueTransformer(), forName: name)
    }
}
