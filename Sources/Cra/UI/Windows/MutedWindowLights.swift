import AppKit
import ObjectiveC

/// One of Arc's muted discs, drawn over a traffic light at rest (WindowLightsLook). The button under it takes the clicks.
final class MutedLightView: NSView {
    private let light: Int

    init(light: Int) {
        self.light = light
        super.init(frame: .zero)
        autoresizingMask = [.width, .height]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        func circle(_ r: Double) -> NSBezierPath {
            NSBezierPath(ovalIn: NSRect(x: bounds.midX - r, y: bounds.midY - r, width: 2 * r, height: 2 * r))
        }
        NSColor(srgbRed: 0, green: 0, blue: 0, alpha: WindowLightsLook.fill).setFill()
        circle(WindowLightsLook.fillRadius).fill()
        let c = WindowLightsLook.ring(light)
        NSColor(srgbRed: c.r / 255, green: c.g / 255, blue: c.b / 255, alpha: WindowLightsLook.ringStrength).setStroke()
        let ring = circle(WindowLightsLook.ringRadius)
        ring.lineWidth = WindowLightsLook.ringWidth
        ring.stroke()
    }
}

/// A window's traffic lights as Arc's: muted discs at rest, AppKit's own buttons while the pointer is over the three
/// (WindowLightsLook). macOS 26 draws each button through a view it hosts inside it; hiding that view and laying a
/// disc in its place leaves the button itself, its alpha and its clicks as they were, which the rest of Cra sets
/// (CraWindow.updateTrafficLights). Older systems draw in the button's cell and keep AppKit's look.
@MainActor
final class MutedWindowLights: NSResponder {
    private static var key = 0

    /// Brings the window's lights to their look. Cheap, and called whenever they were placed or may have been redrawn.
    static func sync(_ window: NSWindow) { of(window).sync() }

    /// Scenarios (cra://debug?windowButtons=&lightsHover=): the pointer over the lights, or away again.
    static func debugHover(_ window: NSWindow, _ over: Bool) {
        let lights = of(window)
        lights.pointerOver = over
        lights.scenarioPointer = over
        lights.sync()
    }

    /// `muted`, `shown`, or `system` where AppKit draws the buttons itself (before macOS 26).
    static func readout(_ window: NSWindow) -> String {
        let buttons = of(window).buttons
        guard !buttons.isEmpty, buttons.allSatisfy({ hosted($0) != nil }) else { return "system" }
        let discs = buttons.map { b in b.subviews.contains { $0 is MutedLightView && !$0.isHidden } && hosted(b)?.isHidden == true }
        return discs.allSatisfy { $0 } ? "muted" : discs.contains(true) ? "mixed" : "shown"
    }

    private static func of(_ window: NSWindow) -> MutedWindowLights {
        if let lights = objc_getAssociatedObject(window, &key) as? MutedWindowLights { return lights }
        let lights = MutedWindowLights(window)
        objc_setAssociatedObject(window, &key, lights, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return lights
    }

    /// The view AppKit draws a button through.
    private static func hosted(_ button: NSButton) -> NSView? { button.subviews.first { !($0 is MutedLightView) } }

    private weak var window: NSWindow?
    private var pointerOver = false
    private var area: NSTrackingArea?
    private weak var areaHost: NSView?
    private var retries = 0
    private var scenarioPointer = false
    private var retrackQueued = false

    private init(_ window: NSWindow) {
        self.window = window
        super.init()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private var buttons: [NSButton] {
        [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].compactMap { window?.standardWindowButton($0) }
    }

    private func sync() {
        let buttons = buttons
        track(buttons)
        // A press that takes the window away (minimize, full screen) can end the hover without an "exited".
        if pointerOver, !scenarioPointer, let window, let areaHost, let area,
           !area.rect.contains(areaHost.convert(window.mouseLocationOutsideOfEventStream, from: nil)) { pointerOver = false }
        let muted = WindowLightsLook.muted(pointerOverLights: pointerOver)
        var waiting = false
        for (i, button) in buttons.enumerated() {
            // AppKit makes the hosted view when the button first draws.
            guard let own = Self.hosted(button) else { waiting = true; continue }
            let disc = button.subviews.lazy.compactMap { $0 as? MutedLightView }.first ?? {
                let v = MutedLightView(light: i)
                v.frame = button.bounds
                button.addSubview(v)
                return v
            }()
            if own.isHidden != muted { own.isHidden = muted }
            if disc.isHidden == muted { disc.isHidden = !muted }
        }
        guard waiting, retries < 20, ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26 else { return }
        retries += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.sync() }
    }

    /// One tracking area over the three, so the pointer between two of them is still over them.
    private func track(_ buttons: [NSButton]) {
        guard let host = buttons.first?.superview, buttons.allSatisfy({ $0.superview === host }) else { return }
        let rect = buttons.reduce(NSRect.null) { $0.union($1.frame) }
        if let area, areaHost === host {
            guard area.rect != rect || !host.trackingAreas.contains(area) else { return }
            // The lights ride the sidebar's slide (⌘S) and move every frame of it: the area follows once they rest,
            // not frame by frame.
            guard !retrackQueued else { return }
            retrackQueued = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                guard let self else { return }
                self.retrackQueued = false
                let buttons = self.buttons
                guard let host = buttons.first?.superview else { return }
                self.install(buttons.reduce(NSRect.null) { $0.union($1.frame) }, in: host)
                self.sync()
            }
            return
        }
        install(rect, in: host)
    }

    private func install(_ rect: NSRect, in host: NSView) {
        if let area, areaHost === host, area.rect == rect, host.trackingAreas.contains(area) { return }
        if let area { areaHost?.removeTrackingArea(area) }
        // A new area sends no "entered" for a pointer already in it.
        let inside = window.map { rect.contains(host.convert(PointerHover.realPointer($0), from: nil)) } ?? false
        var options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeAlways]
        if inside { options.insert(.assumeInside) }
        let new = NSTrackingArea(rect: rect, options: options, owner: self, userInfo: nil)
        host.addTrackingArea(new)
        area = new
        areaHost = host
        if !scenarioPointer { pointerOver = inside }
    }

    override func mouseEntered(with event: NSEvent) {
        pointerOver = true
        sync()
    }

    override func mouseExited(with event: NSEvent) {
        pointerOver = false
        sync()
    }
}
