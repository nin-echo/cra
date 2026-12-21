import Testing
@testable import CraCore

@Suite struct CommandBarPlacementTests {
    /// Arc 1.178.1 in windows 520, 684 and 900 pt tall: the bar's top 91.5, 173.5 and 281.5 pt below the window's top,
    /// whether it lists recent tabs or a query's suggestions. Cra 1.0.2 put it at 138 in the 684 pt window.
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/2006"), arguments: [(520.0, 91.5), (684.0, 173.5), (900.0, 281.5)])
    func theTopIsWhereArcsIs(height: Double, belowTop: Double) {
        let minY = 200.0
        let top = CommandBarPlacement.top(windowMinY: minY, windowHeight: height)
        #expect(minY + height - top == belowTop)
    }

    /// Arc's centred bar has a squircle's corners (its rim straightens 19 pt along each edge of a 12 pt corner); the
    /// other bars keep the arcs they were fitted with.
    @Test func onlyTheCentredBarsCornersAreContinuous() {
        #expect(CommandBarPlacement.continuousCorners(compact: false, card: false, developer: false))
        #expect(!CommandBarPlacement.continuousCorners(compact: true, card: false, developer: false))
        #expect(!CommandBarPlacement.continuousCorners(compact: false, card: true, developer: false))
        #expect(!CommandBarPlacement.continuousCorners(compact: false, card: false, developer: true))
        #expect(CommandBarPlacement.cornerRadius == 11.5)
    }

    /// Arc 1.178.2 in a 1410 pt window: the hairline's pixel 536 pt below the window's top, the fill from 536.5.
    @Test func theFrameHoldsTheHairlineAboveTheFill() {
        let frameTop = CommandBarPlacement.frameTop(windowMinY: 0, windowHeight: 1410)
        #expect(1410 - frameTop == 536)
        #expect(1410 - CommandBarPlacement.top(windowMinY: 0, windowHeight: 1410) == 536.5)
    }

    /// The same distance above the middle in any window, so a taller window moves the bar half as far down.
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/2006"))
    func itFollowsTheMiddle() {
        let small = CommandBarPlacement.top(windowMinY: 0, windowHeight: 600)
        let tall = CommandBarPlacement.top(windowMinY: 0, windowHeight: 1000)
        #expect(small == 468.5)
        #expect(tall == 668.5)
    }
}
