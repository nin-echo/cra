import Foundation

/// The space's colours in Arc's command bar (`CommandBar.SuggestionsView` takes its row theme from the
/// window's palette). Measured live on Arc 1.172.1 (9 Nov 2026, offline Arc, sRGB, Mac in Dark mode): the
/// bar uses the semantic palette of its own appearance, dark over a light space too. The selected row is
/// the palette's `focus` colour: (121,104,33) on a gold space, (70,77,219) on Arc's default theme, which
/// both fit `focus` at 0.86 over the panel where it sits on the page (≈ 28 grey) within 3/255 since `focus` is Arc's own mix
/// (#1971; 8/255 before).
/// The info badge right of the empty field is filled with `backgroundExtra` ((17,13,0), (5,6,39)).
/// On a light bar the selected row is `focus` as it is, nothing of the panel through it: Arc 1.178.2 (19 Dec 2026, Mac
/// in Light mode, a screenshot of ⌘T on a teal space whose stored shadedDark is #18615C) draws (139,175,172) on its
/// 249 panel, and white and that shadedDark half and half are (140,176,174). At 0.86 it would be (155,186,184),
/// the washed-out row Cra drew until then.
public struct CommandBarTones: Equatable, Sendable {
    public var selection: ArcThemeData.Color
    public var badge: RGB
    /// What the field fills selected text with, typed or completed inline.
    public var fieldSelection: RGB

    /// How much of the selected row is `focus`, the rest the panel under it.
    public static func selectionAlpha(dark: Bool) -> Double { dark ? 0.86 : 1 }

    /// The tint over the bar's material (`.hudWindow` dark, `.popover` light). Arc's dark bar is
    /// see-through (#502): (26,26,26) over a black page, ≈ 47 over a white one, in between over photos. A
    /// neutral 26 grey at 0.85 over `.hudWindow` (27 over black, 169 over white) comes to 26 and 47, and
    /// keeps the ≈ 28 panel the selected row was fitted on over dark pages. Before, (46,45,45) at 0.97 held
    /// the bar at 45–50 over anything, which put the darkest theme's selected row below the bar.
    public static func panel(dark: Bool) -> ArcThemeData.Color {
        // Light: Arc 1.178.2's panel is (250,249,249) (19 Dec 2026, a 2x capture over its blank card). White at 0.94
        // came to 253 there over `.popover`, so the tint is the (252,251,251) that comes to Arc's.
        dark ? ArcThemeData.Color(RGB(26 / 255, 26 / 255, 26 / 255), 0.85) : ArcThemeData.Color(RGB(252 / 255, 251 / 255, 251 / 255), 0.94)
    }

    /// The panel's tint over Liquid Glass (Discussion #2011): the same colour, thin enough that the glass's refraction
    /// shows, still enough that the text and rows read over any page (white text on dark, black on light).
    public static func glassPanel(dark: Bool) -> ArcThemeData.Color {
        dark ? ArcThemeData.Color(RGB(26 / 255, 26 / 255, 26 / 255), 0.45) : ArcThemeData.Color(.white, 0.5)
    }

    public init(selection: ArcThemeData.Color, badge: RGB, fieldSelection: RGB? = nil) {
        (self.selection, self.badge) = (selection, badge)
        self.fieldSelection = fieldSelection ?? selection.rgb
    }

    public init(shadedDark: RGB, shaded: RGB, midTone: RGB, tintedLight: RGB, dark: Bool) {
        let slots = Dictionary(ArcThemeData.palette(shadedDark: shadedDark, shaded: shaded, midTone: midTone,
                                                    tintedLight: tintedLight, dark: dark),
                               uniquingKeysWith: { a, _ in a })
        // The field's selection is the subtitle colour, opaque (Arc 1.178 live, #2115), not the row's focus colour.
        self.init(selection: ArcThemeData.Color(slots["focus"]?.rgb ?? shadedDark, Self.selectionAlpha(dark: dark)),
                  badge: slots["backgroundExtra"]?.rgb ?? (dark ? .black : .white),
                  fieldSelection: slots["subtitle"]?.rgb)
    }

    public init(theme: SpaceTheme, dark: Bool) {
        self.init(shadedDark: theme.shadedDark, shaded: theme.shaded, midTone: theme.midTone, tintedLight: theme.tintedLight, dark: dark)
    }
}

/// The bar's lines and inks: the label colour (white on a dark bar, black on a light one) at these strengths. The dark
/// bar's are the ones fitted on Arc 1.172–1.175. The light bar's are Arc 1.178.2's (19 Dec 2026, Mac in Light mode, a 2x
/// capture of the window with ⌘T open), read off its (250,249,249) panel: the hairline round the bar is 164, the
/// divider one pixel of 224 that stops 10.5 pt short of the fill's edges, a row's title 50, "Switch to Tab" 168, the
/// placeholder 126, the magnifier black, and the ⓘ 126 on a white disc that casts a soft shadow (the panel beside it
/// goes from 249 to 238 at the disc's left edge and to 233 under it).
public enum CommandBarInks {
    /// The hairline round the bar, half a point inside its edge: black at this strength. On the dark bar it lies over
    /// the rim.
    public static func edge(dark: Bool) -> Double { dark ? 0.32 : 0.34 }
    /// The dark bar's rim of light, one point inside its edge and under the hairline: white at this strength. Arc
    /// 1.178.2's dark bar reads 62, then 91, then its 42 panel from every side (19 Dec 2026, Mac in Dark mode); Cra's
    /// had the outer pixel alone, at 68. A light bar has none.
    public static func rim(dark: Bool) -> Double { dark ? 0.23 : 0 }
    /// The divider under the field, the bar's own ink (black on light, white on dark) at this strength, half a point
    /// tall and stopping 12 pt from the bar's edges: 24 pixels from the hairline's own pixel at 2x. The dark bar's is
    /// the light one's (64 on the 43 panel); Cra's dark one was a whole point at 0.08, 16 pt in.
    public static let divider = 0.10, dividerHeight = 0.5, dividerInset = 12.0
    /// How far the ⓘ's 24 pt disc is from the bar's trailing edge, in points: Arc's ends 44 pixels from the hairline's
    /// pixel at 2x, light or dark.
    public static let infoTrailing = 22.0
    /// The magnifier is the bar's ink at full strength: black on light, white (255) on dark.
    public static let magnifier = 1.0
    public static func infoGlyph(dark: Bool) -> Double { dark ? 0.55 : 0.5 }
    /// The ⓘ disc's shadow: none on the dark bar.
    public static func infoShadow(dark: Bool) -> (opacity: Double, radius: Double, drop: Double) { dark ? (0, 0, 0) : (0.17, 7, 1.5) }
    /// A light bar's row title and its trailing words ("Switch to Tab"), black at these strengths.
    public static let lightTitle = 0.80, lightTrailing = 0.33
    /// A light bar's placeholder, an opaque grey.
    public static let lightPlaceholder = 126.0 / 255

    /// What black at `strength` reads on a `ground` grey, 0...255.
    public static func onScreen(_ strength: Double, ground: Double) -> Double { ground * (1 - strength) }
}
