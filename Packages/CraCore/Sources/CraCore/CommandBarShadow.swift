import Foundation

/// The command bar's shadow, Arc 1.175 (GitHub #1049, measured 1 Dec 2026 over a white page): one Gaussian
/// shadow of the bar's shape, black at 41 %, σ 44 pt, 24 pt below the bar. It darkens the page 20 % beside the
/// bar, 29 % below and 12 % above, and is gone about 100 pt out; macOS's own window shadow, which Cra's bar
/// had alone, stops after 12–20 pt.
/// At 43 % since Arc 1.178.2 was read beside Cra in the same 2x capture (19 Dec 2026, both over their blank card):
/// Arc's darkened it 23.8 % beside, 34.1 % below and 15.5 % above, Cra's at 41 % 22.4, 32.7 and 15.0, about one
/// twentieth less at every distance. The 1.175 points still fit within 0.02.
public enum CommandBarShadow {
    public static let opacity = 0.43
    /// The Gaussian's standard deviation, in points.
    public static let sigma = 44.0
    /// How far below the bar the shadow sits, in points.
    public static let drop = 24.0
    /// What Core Animation needs to draw that shadow, measured on a 2x screen: its shadow radius spreads as
    /// σ 0.94 × radius and darkens to 85 % of its shadowOpacity.
    public static let layerRadius = (sigma / 0.94).rounded()
    public static let layerOpacity = ((opacity / 0.85) * 100).rounded() / 100
    /// Whether the bar's panel also takes the window server's own shadow: not while this one is drawn round it. On the
    /// screen (19 Dec 2026, both bars over a white page) the two together darkened the page 24 % four pixels from the
    /// bar's side where Arc's darkens it 16 %, and put a dark line round the light bar that Arc's doesn't have (121
    /// where Arc reads 193); from 16 pt out, where only this shadow reaches, Cra's read Arc's to 1/255 on every side.
    /// A capture of the window alone leaves the system's shadow out, which is how it went unseen.
    public static func systemShadow(drawn: Bool) -> Bool { !drawn }

    /// Room around the bar that holds the whole shadow.
    public static var margin: Double { (3 * sigma + drop).rounded(.up) }

    public enum Edge: Sendable { case above, beside, below }

    /// How much the shadow darkens what lies `d` points outside a straight edge of the bar, far from its corners.
    public static func darkness(outside d: Double, edge: Edge) -> Double {
        let shift: Double = switch edge { case .above: drop; case .beside: 0; case .below: -drop }
        return opacity * 0.5 * erfc((d + shift) / (sigma * 2.0.squareRoot()))
    }
}
