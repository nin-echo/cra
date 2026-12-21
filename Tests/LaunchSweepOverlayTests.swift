import AppKit

/// The band of light over a window a launch brings up (LaunchSweepOverlay), off screen: a window of its own over the
/// browser window that takes no clicks, the band moving from below the window to above it, and nothing left after.
@main
enum LaunchSweepOverlayTests {
    private static var checks = 0

    @MainActor
    static func main() {
        _ = NSApplication.shared
        let frame = NSRect(x: -4000, y: -4000, width: 900, height: 700)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.orderBack(nil)
        let panel = LaunchSweepOverlay.play(over: window, cornerRadius: 16)

        expect(window.childWindows?.contains(panel) == true, "the band has a window of its own over the browser window: the pages are above its views")
        expect(panel.frame == window.frame, "it covers the window, sidebar and pages alike")
        expect(panel.ignoresMouseEvents && !panel.isOpaque && !panel.hasShadow, "it takes no click and draws nothing but the band")
        let host = panel.contentView?.layer
        expect(host?.cornerRadius == 16 && host?.masksToBounds == true, "the band stays inside the window's corners")
        let band = host?.sublayers?.compactMap { $0 as? CAGradientLayer }.first
        expect(band != nil, "the band is a gradient")
        expect(band?.bounds.height == 700 * LaunchSweep.bandHeight && band?.bounds.width == 900, "60 % of the window's height, its whole width")
        let alphas = (band?.colors as? [CGColor])?.map(\.alpha) ?? []
        expect(alphas == [0, LaunchSweep.peakOpacity, 0], "clear at both edges, 45 % white in the middle (\(alphas))")
        let move = band?.animation(forKey: LaunchSweepOverlay.animationKey) as? CABasicAnimation
        let travel = LaunchSweep.travel(windowHeight: 700)
        expect(move?.keyPath == "position.y" && move?.fromValue as? CGFloat == travel.from && move?.toValue as? CGFloat == travel.to,
               "it moves from below the window to above it")
        expect(move?.duration == LaunchSweep.duration && move?.fillMode == .backwards, "in 0.58 s, out of sight until it starts")
        expect(band?.position.y == travel.to, "and rests above the window, so nothing shows when the animation is removed")

        let deadline = Date(timeIntervalSinceNow: 3)
        while !LaunchSweepOverlay.playing.isEmpty, Date() < deadline { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)) }
        expect(LaunchSweepOverlay.playing.isEmpty, "the band's window is let go when the band has left")
        expect(window.childWindows?.contains(panel) != true && !panel.isVisible, "and is off the browser window")
        print("Launch sweep overlay: \(checks) checks passed")
    }

    private static func expect(_ condition: Bool, _ what: String) {
        guard condition else {
            FileHandle.standardError.write(Data("FAILED: \(what)\n".utf8))
            exit(1)
        }
        checks += 1
    }
}
