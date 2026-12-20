import CoreGraphics
import CraCore
import Testing

struct TabRowTrailingTests {
    // A 228.5 pt row (Arc's fill at a ≈236 pt sidebar, #243) whose name starts 46 pt in.
    static let width: CGFloat = 228.5
    static let textX: CGFloat = 46
    static let close = TabRowTrailing.Control(width: 24)

    /// On hover, the name runs to 4.5 pt before the close button, 11 pt before the ✕ drawn in it, as in
    /// Arc 1.178.2 (19 Dec 2026: the same tab's name cut 26 pixels before the ✕ at 2x, Cra's at 15 pt cut
    /// 56 before it, two characters sooner). It stopped 26 pt short before #243. The button stays 6 pt
    /// from the row's end.
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/243"))
    func hoveredNameRunsToTheCloseButton() {
        let l = TabRowTrailing.layout(rowWidth: Self.width, textX: Self.textX, controls: [Self.close])
        #expect(l.controlX == [Self.width - 6 - 24])
        #expect(Self.textX + l.textWidth == l.controlX[0] - 4.5)
    }

    /// At rest, with nothing at the row's end, the name keeps a 14 pt tail: Arc 1.178.2 cut a long name 17.5 pt
    /// before the fill's end, two letters later than Cra's 21 pt did (19 Dec 2026; #243 had left it at 21).
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/243"))
    func restingTailIsUnchanged() {
        let l = TabRowTrailing.layout(rowWidth: Self.width, textX: Self.textX, controls: [])
        #expect(Self.textX + l.textWidth == Self.width - 14)
    }

    /// The unread dot and a peek badge sit centred where the close button shows, and the name stops
    /// 11 pt before them, as it does before the ✕ drawn in the button.
    @Test func dotSitsInTheCloseButtonsSlot() {
        let dot = TabRowTrailing.Control(width: 6, slot: 24)
        let l = TabRowTrailing.layout(rowWidth: Self.width, textX: Self.textX, controls: [dot])
        #expect(l.controlX[0] + 3 == Self.width - 6 - 12)
        #expect(Self.textX + l.textWidth == l.controlX[0] - 11)
    }

    /// Several controls stay at least 11 pt apart (more where one sits centred in a wider slot), the
    /// last in its place, the name 11 pt before the first:
    /// on hover the capture dot and the close button, at rest the capture dot, a peek badge and the
    /// unread dot (the badge and the dot give way to the button on hover).
    @Test(arguments: [
        [TabRowTrailing.Control(width: 8), TabRowTrailingTests.close],
        [TabRowTrailing.Control(width: 8), TabRowTrailing.Control(width: 16, slot: 24), TabRowTrailing.Control(width: 6, slot: 24)],
    ])
    func controlsDoNotOverlap(_ controls: [TabRowTrailing.Control]) {
        let l = TabRowTrailing.layout(rowWidth: Self.width, textX: Self.textX, controls: controls)
        let last = controls[controls.count - 1]
        #expect(l.controlX.last! + last.width / 2 == Self.width - 6 - last.slot / 2)
        for i in 1..<controls.count {
            #expect(l.controlX[i] - (l.controlX[i - 1] + controls[i - 1].width) >= 11)
        }
        #expect(Self.textX + l.textWidth == l.controlX[0] - 11)
    }

    /// A row too narrow for its name gives it no width rather than a negative one.
    @Test func narrowRowGivesNoWidth() {
        let l = TabRowTrailing.layout(rowWidth: 60, textX: Self.textX, controls: [Self.close])
        #expect(l.textWidth == 0)
    }
}
