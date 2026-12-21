import CoreGraphics
import Foundation

/// The band of light that crosses a browser window as a launch brings it up. Arc 1.178.2 on macOS 27.4 (19 Dec 2026,
/// one launch captured at 60 fps, the Personal space's light gradient): 50 ms after the window appears a soft white
/// band comes in at the bottom edge, over the sidebar and the page alike, about 45 % white in its middle and clear
/// at both edges, about 60 % of the window's height from edge to edge. Its middle is 22 % of the height up at
/// 133 ms, 46 % at 167 ms, 65 % at 200 ms and at the top edge at 250 ms; the half behind it leaves there, slower,
/// until about 580 ms. Not measured: a dark theme, a window opened later (⌘N), Reduce Motion.
public enum LaunchSweep {
    /// From the call that orders the window onto the screen. Its first frame is there about 0.1 s after that call
    /// (Cra's own launch captured the same way: with 0.05 the band was at the top edge 150 ms after the first frame,
    /// Arc's at 250 ms), and Arc's band comes in 50 ms after the first frame.
    public static let delay: TimeInterval = 0.15
    public static let duration: TimeInterval = 0.58
    /// Of the window's height, clear edge to clear edge.
    public static let bandHeight: CGFloat = 0.6
    public static let peakOpacity: CGFloat = 0.45
    /// Fitted to the band's middle at eight moments of the capture (rms 1.4 % of the way): near even across the
    /// window, then slow out at the top.
    public static let timing: [Float] = [0.5, 1, 0.1, 0.8]

    /// The band's middle, from the window's bottom edge, as it starts and as it ends: wholly below, then wholly above.
    public static func travel(windowHeight: CGFloat) -> (from: CGFloat, to: CGFloat) {
        let half = windowHeight * bandHeight / 2
        return (-half, windowHeight + half)
    }

    /// Only a window a launch brings to the front (a background test copy's go to the back and show nothing), and
    /// not for someone who asked macOS for less motion.
    public static func plays(_ presentation: TestScreen.WindowPresentation, reduceMotion: Bool) -> Bool {
        presentation == .front && !reduceMotion
    }
}
