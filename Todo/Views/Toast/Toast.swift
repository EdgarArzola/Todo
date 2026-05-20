import SwiftUI

/// Value type describing a transient banner shown over the UI. Mutated as a
/// `@Published Toast?` on view models; the `ToastModifier` reacts to the
/// binding and auto-dismisses after a duration.
struct Toast: Equatable, Identifiable {
    /// Visual variants supported by `ToastView`.
    enum Style: Equatable {
        case success
        case failure

        /// SF Symbol name representing this style.
        var systemImage: String {
            switch self {
            case .success: "checkmark.circle.fill"
            case .failure: "exclamationmark.triangle.fill"
            }
        }

        /// Accent color used for icon and border.
        var tint: Color {
            switch self {
            case .success: .green
            case .failure: .red
            }
        }
    }

    let id = UUID()
    var style: Style
    var title: String
    var description: String?

    /// Convenience factory for a green success toast.
    static func success(_ title: String, description: String? = nil) -> Toast {
        Toast(style: .success, title: title, description: description)
    }

    /// Convenience factory for a red failure toast.
    static func failure(_ title: String, description: String? = nil) -> Toast {
        Toast(style: .failure, title: title, description: description)
    }
}
