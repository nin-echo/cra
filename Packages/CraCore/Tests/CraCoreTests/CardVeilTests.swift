import CraCore
import Testing

/// The white veil over the space's colour on a card with no page in it, as Arc draws it.
struct CardVeilTests {
    /// A window with no tab shows a white card in Arc. Cra drew no card there at all.
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/483"))
    func aWindowWithNoTabShowsAWhiteCard() {
        #expect(CardVeil.white(noTab: true, dark: false) == 0.68)
        #expect(CardVeil.white(noTab: true, dark: true) == 0.125)
    }

    /// An empty pane (a tab whose page isn't there) keeps its fainter veil.
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/483"))
    func anEmptyPaneKeepsItsFaintVeil() {
        #expect(CardVeil.white(noTab: false, dark: false) == 0.2)
        #expect(CardVeil.white(noTab: false, dark: true) == 0.08)
    }

    /// Arc's empty card follows Arc's appearance: nearly white on Light whatever the theme, faint on Dark, also over
    /// a light theme. Cra drew the light theme's white card on a dark Mac (#669).
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/669"))
    func aWindowWithNoTabFollowsArcsAppearance() {
        let pastel = CardVeil.lightness(of: ["#FFCBD1"]), navy = CardVeil.lightness(of: ["#26456B"])
        #expect(CardVeil.noTabCard(light: true, groundLightness: pastel) == 0.68)
        #expect(CardVeil.noTabCard(light: true, groundLightness: navy) == 0.68)
        // On Dark a light theme's card is faint, not white.
        #expect(CardVeil.noTabCard(light: false, groundLightness: pastel) < 0.2)
        // A navy ground of 103 got + 22 in Arc 1.174.
        #expect(abs(CardVeil.noTabCard(light: false, groundLightness: navy) * (255 - 103) - 22) < 6)
    }

    /// Arc 1.178.2's card on Dark against the window's margin beside it (19 Dec 2026): what it adds to a blue ground
    /// and to a pastel one. Cra's 0.08 / (1 − lightness) added (26, 27, 16) to the blue one.
    @Test("On Dark the card is Arc's faint veil over the fork owner's two grounds", arguments: [
        ([160.0, 160, 199], [11.0, 11, 8]), ([206, 183, 187], [9, 11, 10]), ([197, 201, 205], [7, 7, 7])
    ])
    func theDarkCardIsArcsOnItsGrounds(ground: [Double], arcAdds: [Double]) {
        let veil = CardVeil.noTabCard(light: false, groundLightness: (ground[0] + ground[1] + ground[2]) / 3 / 255)
        for (g, want) in zip(ground, arcAdds) { #expect(abs(veil * (255 - g) - want) <= 3) }
    }
}
