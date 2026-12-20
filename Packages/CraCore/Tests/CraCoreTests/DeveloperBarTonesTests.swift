import CraCore
import Foundation
import Testing

/// Arc 1.178.2's developer bar over a localhost page on a teal space (19 Dec 2026, the screen at 2x). The captures are
/// Display P3; the dark bar's (67,102,99) is (56,103,100) to (60,106,102) in sRGB, the light one near neutral in both.
struct DeveloperBarTonesTests {
    static let teal: SpaceTheme = {
        let saved = ##"{"accent":"#91D1CC","appearance":"auto","colors":["#91D1CC","#D99DBD","#D5B29C"],"intensity":0.686,"key":["#91D1CC","#D99DBD","#D5B29C"],"noise":0.2,"solid":false,"vibrant":true,"wheel":"complimentary"}"##
        return try! JSONDecoder().decode(SpaceTheme.self, from: Data(saved.utf8))
    }()
    static func gap(_ a: RGB, _ b: (Double, Double, Double)) -> Double {
        max(abs(a.r * 255 - b.0), abs(a.g * 255 - b.1), abs(a.b * 255 - b.2))
    }

    @Test func onDarkTheBarIsTheSpacesFocusOverItsDarkGround() {
        let bar = DeveloperBarTones(theme: Self.teal, dark: true)
        #expect(Self.gap(bar.fill, (58, 105, 101)) <= 4, "\(bar.fill)")
        #expect(bar.ink > 0.9 && bar.stripes == 0.02 && bar.rule == 0.1)
        // The stripe, white at 0.02 over the fill: Arc's is 3 to 4 of 255 lighter than the bar.
        #expect(abs((255 - bar.fill.g * 255) * bar.stripes - 3) <= 1)
    }

    /// Cra's bar on Light was the dark one: a white address on (45,105,101) where Arc's is a near white bar with dark ink.
    @Test func onLightTheBarIsNearWhiteWithDarkInk() {
        let bar = DeveloperBarTones(theme: Self.teal, dark: false)
        #expect(Self.gap(bar.fill, (247, 249, 249)) <= 1.5, "\(bar.fill)")
        let stripe = bar.fill.mixed(with: .white, bar.stripes)
        #expect(Self.gap(stripe, (250, 251, 251)) <= 1.5, "the stripe: \(stripe)")
        #expect(abs(248 * (1 - bar.ink) - 38) <= 4, "the address's ink on the bar")
        #expect(abs(250 * (1 - bar.rule) - 225) <= 1, "the rule under it")
    }

    @Test func aSpaceOnAutoFollowsMacOSAndASpaceOfItsOwnDoesNot() {
        #expect(DeveloperBarTones.isDark(appearance: "auto", systemDark: true))
        #expect(!DeveloperBarTones.isDark(appearance: "auto", systemDark: false))
        #expect(DeveloperBarTones.isDark(appearance: "dark", systemDark: false))
        #expect(!DeveloperBarTones.isDark(appearance: "light", systemDark: true))
    }
}
