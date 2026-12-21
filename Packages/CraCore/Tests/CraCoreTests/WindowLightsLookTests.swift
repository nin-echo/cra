import Testing
@testable import CraCore

@Suite("The window's traffic lights at rest are Arc's muted discs")
struct WindowLightsLookTests {
    @Test("Muted until the pointer is over them")
    func mutedUntilHovered() {
        #expect(WindowLightsLook.muted(pointerOverLights: false))
        #expect(!WindowLightsLook.muted(pointerOverLights: true))
    }

    /// Arc 1.178.2's discs and the sidebar beside them, the mean of the three: macOS Light docked, Dark docked, Dark floating.
    @Test("The disc is Arc's on its three grounds", arguments: [
        ([180.0, 212, 208], [162.0, 190, 188]), ([154, 193, 189], [138, 173, 170]), ([122, 152, 149], [109, 136, 134])
    ])
    func discIsArcs(ground: [Double], arc: [Double]) {
        for (g, a) in zip(ground, arc) { #expect(abs(WindowLightsLook.disc(over: g) - a) <= 2.5) }
    }

    /// What a pixel in Arc's ring adds to the ground, on Light (180, 212, 208) and on the floating Dark (121, 154, 150).
    @Test("The ring is each light's colour, faint", arguments: [
        (0, [180.0, 212, 208], [3.0, -12, -11]), (1, [180, 212, 208], [3, -4, -13]), (2, [180, 212, 208], [-8, -4, -14]),
        (0, [121, 154, 150], [8, -8, -8]), (1, [121, 154, 150], [8, 1, -10]), (2, [121, 154, 150], [-3, 1, -8])
    ])
    func ringIsArcs(light: Int, ground: [Double], added: [Double]) {
        let shown = WindowLightsLook.ringShown(light, over: (ground[0], ground[1], ground[2]))
        for (got, want) in zip([shown.r - ground[0], shown.g - ground[1], shown.b - ground[2]], added) {
            #expect(abs(got - want) <= 3)
        }
    }

    @Test("The ring ends at the edge of AppKit's 14 pt button")
    func ringEndsAtTheButtonsEdge() {
        #expect(WindowLightsLook.ringRadius + WindowLightsLook.ringWidth / 2 == 7)
        #expect(WindowLightsLook.ringRadius - WindowLightsLook.ringWidth / 2 == WindowLightsLook.fillRadius)
    }
}
