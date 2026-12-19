import AppKit

/// SF Symbols by name, point size and weight, each made once. The sidebar's top bar and a pane's toolbar set their
/// glyphs again at every sync, and a new image each time was one more image for its view to draw: asked for again, a
/// symbol is the same object, which an image view already shows.
enum SymbolImages {
    private static let made = NSCache<NSString, NSImage>()

    /// Shared with every other asker: draw it or show it, never change it.
    static func image(_ name: String, size: CGFloat, weight: NSFont.Weight) -> NSImage? {
        let key = "\(name)|\(size)|\(weight.rawValue)" as NSString
        if let image = made.object(forKey: key) { return image }
        guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: size, weight: weight)) else { return nil }
        made.setObject(image, forKey: key)
        return image
    }
}
