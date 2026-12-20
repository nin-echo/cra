import Foundation

/// The white veil a card with no page in it lays over the space's colour.
///
/// A window with no tab shows a white card, in the same inset and with the same shadow as a
/// page's: measured on Arc screenshots in light and dark spaces (17 Nov 2026), the card is the
/// colour beside it under white at about 0.65 to 0.68 light (0.68 in Arc 1.178.2) and 0.10 dark (0.125 there). An empty pane (a tab
/// whose page isn't there) is fainter: the gradient plus about +9/+11/+12 per channel, a white
/// veil at about 0.2 (Arc 1.170, Victor theme, 2x).
public enum CardVeil {
    /// - Parameters:
    ///   - noTab: the window's card with no tab selected, rather than a pane's card.
    ///   - dark: the space's theme is on its dark half.
    public static func white(noTab: Bool, dark: Bool) -> Double {
        noTab ? (dark ? 0.125 : 0.68) : (dark ? 0.08 : 0.2)
    }

    /// The card of a window with no tab. It follows Arc's appearance, not how dark the theme's colours are (issue #669:
    /// Cra keyed it on the theme, so a light theme on a dark Mac got a white card where Arc's stays faint): on Light
    /// white over the theme at 0.68, on Dark at 0.125. #483's 0.65 read (221, 226, 240) on a blue space on the screen where
    /// Arc 1.178.2's card reads (226, 229, 242) (20 Dec 2026).
    ///
    /// Dark was the theme with 20/255 added on every channel, 0.08 / (1 − lightness) as a veil and up to 0.35 on a
    /// pastel, from Arc 1.174's card against its sidebar over a white backdrop (21 Nov 2026). Arc 1.178.2's card
    /// against the window's own margin beside it (19 Dec 2026, the screen at 2x, strips 400 px long) is fainter and
    /// keeps to a veil: on a blue ground of (160, 160, 199) it adds (11, 11, 8), on a pastel one of (206, 183, 187)
    /// (9, 11, 10), where 0.125 adds (12, 12, 7) and (6, 9, 9). Cra's read 15 lighter than Arc's on the blue one.
    /// - Parameters:
    ///   - light: Arc's appearance is Light: the space's Light or Dark, or macOS for Auto (SpaceTheme.isLight).
    ///   - groundLightness: how light the colour under the card is, 0…1. The veil no longer goes by it; the callers
    ///     still pass it, as upstream's do.
    public static func noTabCard(light: Bool, groundLightness: Double) -> Double {
        white(noTab: true, dark: !light)
    }

    /// The lightness of a theme's colours as drawn, the mean of their channels (0…1).
    public static func lightness(of hexes: [String]) -> Double {
        let parts = hexes.compactMap(HexColor.components)
        guard !parts.isEmpty else { return 0.5 }
        return parts.map { ($0.r + $0.g + $0.b) / 3 }.reduce(0, +) / Double(parts.count)
    }
}
