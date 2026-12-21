import CraCore
import Testing

/// A tab row's ✕ and speaker on a light theme take the tone Arc's glyphs have with Arc in front (#1790).
struct SidebarRowGlyphToneTests {
    @Test(.bug("https://github.com/VictorKildahl/cra/issues/1790"))
    func lightRowsAreNoLongerTheBackgroundTone() {
        // Cra drew them at black 0.26, Arc's tone for a window in the background.
        // The ✕ is Arc's, read on a light row: 0.57 of the way to black. At 0.50 Cra's read 0.50 on the screen.
        #expect(SidebarTones.rowGlyph(dark: false, close: true) == .init(white: false, alpha: 0.57))
        #expect(SidebarTones.rowGlyph(dark: false, close: false) == .init(white: false, alpha: 0.59))
    }

    @Test(.bug("https://github.com/VictorKildahl/cra/issues/1790"))
    func darkRowsKeepArcsMeasuredTones() {
        #expect(SidebarTones.rowGlyph(dark: true, close: true) == .init(white: true, alpha: 0.6))
        #expect(SidebarTones.rowGlyph(dark: true, close: false) == .init(white: true, alpha: 0.55))
    }
}

/// Arc 1.178.2's "+ New Tab" row at rest on a light space (19 Dec 2026, a 2x capture beside Cra's on the same ground):
/// the plus reads 0.51 of the way to black and the words 0.31; Cra drew both in its secondary ink, which read 0.59.
struct NewTabRowInkTests {
    @Test func theWordsAreFainterThanThePlus() {
        // What a strength reads on that capture: Cra's 0.5 read 0.59.
        func reads(_ strength: Double) -> Double { strength * 0.59 / 0.5 }
        #expect(abs(reads(NewTabRowLook.mutedPlus) - 0.51) <= 0.02)
        #expect(abs(reads(NewTabRowLook.mutedLabel) - 0.31) <= 0.02)
    }
}

/// Arc 1.178.2's dock on a light space with the app in front (19 Dec 2026, beside Cra on the same grounds).
struct SpaceDockInkTests {
    @Test func theLibraryGlyphAndThePlusDarkenInFront() {
        #expect(SpaceDock.buttonInk(front: true) == 0.59, "Arc's read 0.57 to 0.59 of the way to black")
        #expect(SpaceDock.buttonInk(front: false) == 0.26, "its tone behind another app, as before")
    }

    /// Arc's other spaces' symbols read 0.27 to 0.31; Cra's, at 0.45 of an ink that reads 0.88, read 0.40.
    @Test func aRestingSymbolIsFainterThanARestingEmoji() {
        #expect(abs(Double(SpaceDock.restingSymbolOpacity) * 0.88 - 0.28) <= 0.02)
        #expect(SpaceDock.restingEmojiOpacity == 0.45)
        #expect(SpaceDock.plusOutset == 2)
    }
}
