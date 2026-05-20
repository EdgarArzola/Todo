import SwiftUI

/// Plain-Swift domain model for a category. Stores color as RGB components so
/// it can be persisted in Core Data without UIKit/SwiftUI dependencies; the
/// `color` computed property recombines them for SwiftUI binding.
struct TodoCategory: Identifiable, Hashable {
    let id: UUID
    var name: String
    var red: Double
    var green: Double
    var blue: Double

    init(id: UUID = UUID(), name: String, red: Double, green: Double, blue: Double) {
        self.id = id
        self.name = name
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Convenience initializer that accepts a SwiftUI `Color` and explodes it
    /// into the persistable RGB triple.
    init(id: UUID = UUID(), name: String, color: Color) {
        let components = color.rgbComponents
        self.init(id: id, name: name, red: components.r, green: components.g, blue: components.b)
    }

    /// SwiftUI representation of the stored RGB components.
    var color: Color {
        Color(red: red, green: green, blue: blue)
    }
}

extension Color {
    /// Extracts sRGB components via UIKit. Returns zeros on non-UIKit platforms.
    /// Used to round-trip a SwiftUI `Color` into the RGB doubles stored in
    /// Core Data.
    var rgbComponents: (r: Double, g: Double, b: Double) {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
        #else
        return (0, 0, 0)
        #endif
    }
}
