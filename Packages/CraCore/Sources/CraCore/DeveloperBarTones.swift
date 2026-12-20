import Foundation

/// The developer bar over a localhost page, as Arc 1.178.2 draws it on a teal space (#91D1CC: shadedDark #18615C), read
/// off the screen at 2x in Display P3 (19 Dec 2026). On macOS Dark the bar is (67,102,99) with stripes of (71,105,102),
/// white glyphs and a rule of 108 under it: the palette's dark `focus`, at the 0.8075 Arc stores with it, over the
/// dark `backgroundExtra`, which comes to (68,105,102) on that screen. On macOS Light it is (247,249,249) with stripes
/// of (250,251,251), ink of (37,38,39) and a rule of 225: white a thirtieth of the way to the space's darkest shade.
/// Cra drew one bar for both, a saturated (45,105,101) with white ink, fitted to one dark space in Arc 1.170.
public struct DeveloperBarTones: Equatable, Sendable {
    public var fill: RGB
    /// The bar's ink (its address, its glyphs): white on the dark bar, black on the light one, at this strength.
    public var ink: Double
    /// The diagonal stripes, white over the fill at this strength.
    public var stripes: Double
    /// The rule along the bar's bottom and the hover behind a glyph, the ink's colour at these strengths.
    public var rule: Double
    public var hover: Double
    /// The rules between the bar's groups of glyphs, 1 pt wide and `dividerHeight` tall: on the dark bar of (71,105,102)
    /// Arc's read (99,133,131), white at 0.17; on the light one of (250,251,251) they read (212,223,222), the space's
    /// darkest shade at 0.18. Cra's were 14 pt of the space's accent at 0.45, (73,136,132) on the dark bar.
    public var divider: ArcThemeData.Color
    public static let dividerHeight = 20.0
    public var dark: Bool

    /// How far from white the light bar is toward the space's darkest shade.
    public static let lightShade = 0.033

    /// Whether the bar is the dark one: the space's own Light or Dark, and macOS's for a space on Auto. Arc's teal
    /// space on Auto, whose sidebar keeps its dark text on macOS Dark, has the dark bar there and the light one on Light.
    public static func isDark(appearance: String, systemDark: Bool) -> Bool {
        appearance == "dark" || (appearance != "light" && systemDark)
    }

    public init(theme: SpaceTheme, dark: Bool) {
        self.dark = dark
        if dark {
            let slots = Dictionary(ArcThemeData.palette(theme: theme, dark: true), uniquingKeysWith: { a, _ in a })
            let ground = slots["backgroundExtra"]?.rgb ?? .black
            let focus = slots["focus"] ?? ArcThemeData.Color(theme.shadedDark, 0.8075)
            fill = ground.mixed(with: focus.rgb, focus.alpha)
            (ink, stripes, rule, hover) = (0.93, 0.02, 0.1, 0.08)
            divider = ArcThemeData.Color(.white, 0.17)
        } else {
            fill = RGB.white.mixed(with: theme.shadedDark, Self.lightShade)
            // Its address reads 37–39 and its glyphs 51 on the 248 bar; the rule 225 under the 250 of a stripe.
            (ink, stripes, rule, hover) = (0.84, 0.3, 0.1, 0.05)
            divider = ArcThemeData.Color(theme.shadedDark, 0.18)
        }
    }
}
