import AppKit
import QuartzCore

/// Arc's band of light over a window as a launch brings it up (CraCore `LaunchSweep` has the measurements): a
/// window of its own over the browser window, as the download's flight has, so it crosses the sidebar and the pages
/// alike; the pages are windows above the browser window's own views.
@MainActor
enum LaunchSweepOverlay {
    static let animationKey = "launchSweep"
    private(set) static var playing: [NSPanel] = []

    /// Plays the band over `window`, which is on screen, inside its corners (`cornerRadius`: the band is nearly half
    /// white and would show outside them). Returns its panel, gone again when the band has left.
    @discardableResult
    static func play(over window: NSWindow, cornerRadius: CGFloat) -> NSPanel {
        let frame = window.frame
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        let view = NSView(frame: NSRect(origin: .zero, size: frame.size))
        view.wantsLayer = true
        view.layer?.cornerRadius = cornerRadius
        view.layer?.masksToBounds = true
        panel.contentView = view

        let band = CAGradientLayer()
        let white = NSColor.white
        band.colors = [white.withAlphaComponent(0).cgColor, white.withAlphaComponent(LaunchSweep.peakOpacity).cgColor,
                       white.withAlphaComponent(0).cgColor]
        band.bounds = CGRect(x: 0, y: 0, width: frame.width, height: frame.height * LaunchSweep.bandHeight)
        let travel = LaunchSweep.travel(windowHeight: frame.height)
        band.position = CGPoint(x: frame.width / 2, y: travel.to)
        view.layer?.addSublayer(band)

        let move = CABasicAnimation(keyPath: "position.y")
        move.fromValue = travel.from
        move.toValue = travel.to
        move.beginTime = CACurrentMediaTime() + LaunchSweep.delay
        move.duration = LaunchSweep.duration
        move.fillMode = .backwards
        let c = LaunchSweep.timing
        move.timingFunction = CAMediaTimingFunction(controlPoints: c[0], c[1], c[2], c[3])
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak window, weak panel] in
            guard let panel else { return }
            window?.removeChildWindow(panel)
            panel.orderOut(nil)
            playing.removeAll { $0 === panel }
        }
        band.add(move, forKey: animationKey)
        CATransaction.commit()

        playing.append(panel)
        window.addChildWindow(panel, ordered: .above)
        return panel
    }
}
