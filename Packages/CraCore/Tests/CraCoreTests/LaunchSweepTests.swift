import CoreGraphics
import Testing
@testable import CraCore

/// The band of light over a window a launch brings up (LaunchSweep), as measured on Arc 1.178.2.
@Suite struct LaunchSweepTests {
    @Test func theBandStartsBelowTheWindowAndEndsAboveIt() {
        let h: CGFloat = 1410
        let travel = LaunchSweep.travel(windowHeight: h)
        let half = h * LaunchSweep.bandHeight / 2
        #expect(travel.from + half == 0, "its top edge starts at the window's bottom edge: nothing shows before it moves")
        #expect(travel.to - half == h, "its bottom edge ends at the window's top edge: nothing is left when it stops")
    }

    @Test func itCrossesInAboutHalfASecondAfterTheWindowShows() {
        #expect(LaunchSweep.delay == 0.15, "0.05 s after the window's first frame, which comes about 0.1 s after the call")
        #expect(LaunchSweep.duration == 0.58)
        #expect(LaunchSweep.bandHeight == 0.6)
        #expect(LaunchSweep.peakOpacity == 0.45)
        #expect(LaunchSweep.timing.count == 4 && LaunchSweep.timing.allSatisfy { (0...1).contains($0) }, "a cubic Bézier's control points")
    }

    @Test func onlyAWindowALaunchBringsToTheFrontShowsIt() {
        #expect(LaunchSweep.plays(.front, reduceMotion: false))
        #expect(!LaunchSweep.plays(.front, reduceMotion: true), "Reduce Motion: the window just appears")
        #expect(!LaunchSweep.plays(.back, reduceMotion: false), "a background test copy's window goes to the back")
        #expect(!LaunchSweep.plays(.above(7), reduceMotion: false))
    }
}
