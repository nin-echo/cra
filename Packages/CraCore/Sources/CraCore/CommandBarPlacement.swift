/// Where the bar that ⌘T and ⌘L open over the page sits in its window (#2006). Its top is 168.5 pt above the
/// window's middle whatever it lists, so the field stays put while the rows below it change. Measured in Arc 1.178.1
/// in windows 520, 684 and 900 pt tall: the top was 91.5, 173.5 and 281.5 pt down, and the five-row bar (328.5 pt)
/// sat 4 pt below the middle. Cra 1.0.2 put it half a five-row bar plus 40 pt above the middle, 35.5 pt higher.
public enum CommandBarPlacement {
    /// How far the bar's top is above the window's middle, in points.
    public static let topAboveMiddle: Double = 168.5

    /// The bar's top for a window from `windowMinY` up, `windowHeight` tall (AppKit's y, which grows upward).
    public static func top(windowMinY: Double, windowHeight: Double) -> Double {
        windowMinY + windowHeight / 2 + topAboveMiddle
    }

    /// Whether the bar's corners are continuous curves (a squircle's) and not arcs of a circle. Arc's centred ⌘T bar's
    /// are: on Arc 1.178.2 (19 Dec 2026, a 2x capture) the rim inside its 12 pt corner straightens 19 pt along each
    /// edge, what a continuous corner of 12 gives (1.53 × the radius); Cra's arcs were straight after 12, which read
    /// as a harder corner under the dark bar's rim of light. The sidebar's address panel, the developer bar and a
    /// Little Window's card keep their arcs: they were fitted as arcs and not measured again.
    public static func continuousCorners(compact: Bool, card: Bool, developer: Bool) -> Bool {
        !compact && !card && !developer
    }

    /// The centred bar's corner radius, in points. Arc's outline, pixel by pixel down its top left corner at 2x, is a
    /// continuous corner of 11.5 (one pixel of 19 rows off; 12 is 8 off, 11 is 10): a 12 pt corner drawn half a point
    /// in, where its hairline is.
    public static let cornerRadius: Double = 11.5

    /// The hairline round the bar, in points. Those tops are the fill's: Arc 1.178.2 in a 1410 pt window (19 Dec 2026, a
    /// 2x capture) has its hairline's pixel 536 pt down and the fill from 536.5, 168.5 above the middle.
    public static let hairline: Double = 0.5

    /// The top of the bar's frame, which holds the hairline.
    public static func frameTop(windowMinY: Double, windowHeight: Double) -> Double {
        top(windowMinY: windowMinY, windowHeight: windowHeight) + hairline
    }
}
