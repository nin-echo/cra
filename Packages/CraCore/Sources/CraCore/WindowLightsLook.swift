import Foundation

/// The browser window's traffic lights at rest, as Arc draws them (Arc 1.178.2 in front, 19 Dec 2026, the screen at 2x,
/// on three grounds: a docked sidebar on macOS Light and Dark and a floating one on Dark). Each is a muted disc until
/// the pointer is over the three; then they are AppKit's own, in colour with their symbols. The fork's owner prefers
/// Arc's look to Apple's apps' (upstream's #1321 keeps them in colour in the window in use).
public enum WindowLightsLook {
    /// Whether the lights show as muted discs instead of AppKit's buttons.
    public static func muted(pointerOverLights: Bool) -> Bool { !pointerOverLights }

    /// The disc: black over the sidebar at this strength, (162, 190, 188) on (180, 212, 208) and (109, 136, 133) on
    /// (121, 154, 150), which is 0.895 of the ground on every channel of all three.
    public static let fill = 0.10
    /// The disc ends 6 pt from the middle of AppKit's 14 pt button, and a ring 1 pt wide runs from there to its edge.
    public static let fillRadius = 6.0
    public static let ringRadius = 6.5
    public static let ringWidth = 1.0
    /// The ring is the light's own darker rim colour at this strength: a pixel in it differs from the light ground by
    /// (+3, −12, −11) on close, (+3, −4, −13) on minimize and (−8, −4, −14) on zoom.
    public static let ringStrength = 0.085

    /// The ring's colour for close, minimize and zoom (0, 1, 2), 0…255.
    public static func ring(_ light: Int) -> (r: Double, g: Double, b: Double) {
        switch light {
        case 0: return (224, 68, 62)
        case 1: return (222, 161, 35)
        default: return (88, 163, 68)
        }
    }

    /// A channel of the ground under the disc or the ring, 0…255.
    public static func disc(over ground: Double) -> Double { ground * (1 - fill) }
    public static func ringShown(_ light: Int, over ground: (r: Double, g: Double, b: Double)) -> (r: Double, g: Double, b: Double) {
        let c = ring(light), a = ringStrength
        return (ground.r + (c.r - ground.r) * a, ground.g + (c.g - ground.g) * a, ground.b + (c.b - ground.b) * a)
    }
}
