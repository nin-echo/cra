import AppKit

/// Arc's loading bar at the top middle of the window chrome (LoadingIndicator has Arc's
/// numbers): a pill that breathes, growing as it brightens, while the server hasn't answered, widening into a track that a
/// segment sweeps until the page has loaded, then a flash that shrinks away. Like Arc, it moves
/// whatever Reduce Motion says. The mouse goes through it to the window behind.
final class LoadingIndicatorView: NSView {
    private let track = CALayer()
    private let segment = CALayer()
    private(set) var phase: LoadingIndicator.Phase = .hidden
    var isDark = true { didSet { if isDark != oldValue { applyColors() } } }
    /// The track's width; the pill's while waiting.
    private var width = CGFloat(LoadingIndicator.pillWidth)
    /// The whole track lit (the pill, the widening, the flash) rather than dim under the segment.
    private var lit = true
    /// Bumped on each phase change, so a step scheduled for an earlier phase does nothing.
    private var generation = 0

    private static let height = CGFloat(LoadingIndicator.height)
    private static let trackWidth = CGFloat(LoadingIndicator.trackWidth)

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        track.cornerRadius = Self.height / 2
        track.cornerCurve = .continuous
        track.masksToBounds = true
        track.opacity = 0
        segment.anchorPoint = CGPoint(x: 0, y: 0.5)
        segment.isHidden = true
        track.addSublayer(segment)
        layer?.addSublayer(track)
        applyColors()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Whether the pulse and sweep run: in every window, or with Power saving mode active only in the key or
    /// main one (LoadingIndicator.animates, #1068).
    private var moves = false
    /// Power saving mode is active (PowerSaving.isActive), set by the window with its shadow.
    var powerSaving = false { didSet { if powerSaving != oldValue { updateMotion() } } }
    private var windowObservers: [NSObjectProtocol] = []

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        windowObservers.forEach(NotificationCenter.default.removeObserver)
        windowObservers = []
        if let window {
            windowObservers = [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification,
                               NSWindow.didBecomeMainNotification, NSWindow.didResignMainNotification].map {
                NotificationCenter.default.addObserver(forName: $0, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.updateMotion() }
                }
            }
        }
        updateMotion()
    }

    private func updateMotion() {
        let now = window.map { LoadingIndicator.animates(isKey: $0.isKeyWindow, isMain: $0.isMainWindow, powerSaving: powerSaving) } ?? false
        guard now != moves else { return }
        moves = now
        guard phase != .hidden else { return }
        generation &+= 1
        CATransaction.begin(); CATransaction.setDisableActions(true)
        phase == .waiting ? pulse() : sweep(from: 0, fadeIn: false)
        CATransaction.commit()
    }

    /// The bar still, in a window that isn't moving it: the pill, or the track lit end to end.
    private func holdStill() {
        stop()
        setLit(true)
        track.opacity = 1
    }

    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        track.position = CGPoint(x: bounds.midX, y: bounds.midY)
        track.bounds.size = CGSize(width: width, height: Self.height)
        segment.position.y = Self.height / 2
        segment.bounds.size.height = Self.height
        CATransaction.commit()
    }

    /// `animated` NO (another tab came to the front, or a new tab's first load) skips the
    /// widening, the fade-in and the flash; the pulse and the sweep run either way.
    func setPhase(_ new: LoadingIndicator.Phase, animated: Bool) {
        guard new != phase else { return }
        let old = phase
        phase = new
        generation &+= 1
        CATransaction.begin(); CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        switch new {
        case .hidden: animated ? finish(from: old) : stop()
        case .waiting: pulse()
        case .loading:
            if old == .waiting, animated { expand() } else { sweep(from: 0, fadeIn: animated && old == .hidden) }
        }
    }

    private func stop() {
        track.removeAllAnimations()
        segment.removeAllAnimations()
        segment.isHidden = true
        track.opacity = 0
    }

    private func setWidth(_ w: CGFloat) {
        width = w
        track.bounds.size.width = w
    }

    private func pulse() {
        stop()
        setWidth(CGFloat(LoadingIndicator.pillWidth))
        setLit(true)
        guard moves else { return holdStill() }
        // One breath: the pill grows as it brightens and shrinks as it dims (LoadingIndicator.pulseScale). One group
        // under one key, so the two stay in step.
        let k = LoadingIndicator.pulseKeyframes
        let frames = [("opacity", k.map(\.opacity)), ("transform.scale", k.map { LoadingIndicator.pulseScale(opacity: $0.opacity) })].map { path, values in
            let a = CAKeyframeAnimation(keyPath: path)
            a.values = values
            a.keyTimes = k.map { NSNumber(value: $0.time) }
            a.timingFunctions = Array(repeating: Self.breath, count: k.count - 1)
            return a
        }
        let group = CAAnimationGroup()
        group.animations = frames
        group.duration = LoadingIndicator.pulsePeriod
        group.repeatCount = .infinity
        track.add(group, forKey: "pulse")
    }

    private static let breath: CAMediaTimingFunction = {
        let c = LoadingIndicator.pulseCurve
        return CAMediaTimingFunction(controlPoints: Float(c.x1), Float(c.y1), Float(c.x2), Float(c.y2))
    }()

    /// The pill's size mid-breath, for what takes over from the pulse.
    private var shownScale: CGFloat { track.presentation()?.value(forKeyPath: "transform.scale") as? CGFloat ?? 1 }

    private func scale(from: CGFloat, to: CGFloat, duration: CFTimeInterval, timing: CAMediaTimingFunction) {
        let a = CABasicAnimation(keyPath: "transform.scale")
        a.fromValue = from
        a.toValue = to
        a.duration = duration
        a.timingFunction = timing
        track.add(a, forKey: "scale")
    }

    /// The pulsing pill widens into the track, lit, and the sweep picks up as its tail sets off.
    private func expand() {
        let opacity = track.presentation()?.opacity ?? track.opacity
        let size = shownScale
        track.removeAllAnimations()
        track.opacity = 1
        scale(from: size, to: 1, duration: 0.15, timing: CAMediaTimingFunction(name: .easeOut))
        let from = width
        setWidth(Self.trackWidth)
        let grow = CABasicAnimation(keyPath: "bounds.size.width")
        grow.fromValue = from
        grow.toValue = Self.trackWidth
        grow.duration = LoadingIndicator.expandDuration
        grow.timingFunction = CAMediaTimingFunction(name: .easeOut)
        track.add(grow, forKey: "grow")
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = opacity
        fade.toValue = 1
        fade.duration = 0.15
        track.add(fade, forKey: "fade")
        let g = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + LoadingIndicator.expandDuration) { [weak self] in
            guard let self, self.generation == g else { return }
            CATransaction.begin(); CATransaction.setDisableActions(true)
            self.sweep(from: LoadingIndicator.sweepTailStart, fadeIn: false)
            CATransaction.commit()
        }
    }

    /// `start`: where in the cycle (0...1) the sweep begins.
    private func sweep(from start: Double, fadeIn: Bool) {
        stop()
        setWidth(Self.trackWidth)
        guard moves else { return holdStill() }
        track.opacity = 1
        setLit(false)
        segment.isHidden = false
        segment.position.x = 0
        segment.bounds.size.width = 0
        let w = Double(Self.trackWidth)
        let k = LoadingIndicator.sweepKeyframes
        for (key, values) in [("position.x", k.map { $0.start * w }), ("bounds.size.width", k.map { ($0.end - $0.start) * w })] {
            let a = CAKeyframeAnimation(keyPath: key)
            a.values = values
            a.keyTimes = k.map { NSNumber(value: $0.time) }
            a.calculationMode = .linear
            a.duration = LoadingIndicator.sweepPeriod
            a.timeOffset = start * LoadingIndicator.sweepPeriod
            a.repeatCount = .infinity
            segment.add(a, forKey: key)
        }
        if fadeIn {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            fade.duration = 0.15
            track.add(fade, forKey: "fade")
        }
    }

    /// Loaded: the whole track lights up and shrinks toward its middle as it fades. A pill that
    /// never got an answer (stopped, failed, a same-page navigation) just fades.
    private func finish(from old: LoadingIndicator.Phase) {
        let opacity = track.presentation()?.opacity ?? track.opacity
        let from = track.presentation()?.bounds.size.width ?? width
        let size = shownScale
        stop()
        setLit(true)
        // The pill lets its breath out at the pulse's own pace, shrinking as it dims.
        let out = LoadingIndicator.breatheOut(from: Double(opacity))
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = old == .waiting ? opacity : 1
        fade.toValue = 0
        fade.duration = old == .waiting ? out : LoadingIndicator.finishDuration
        fade.timingFunction = old == .waiting ? Self.breath : CAMediaTimingFunction(name: .easeIn)
        track.add(fade, forKey: "fade")
        if old == .waiting { scale(from: size, to: CGFloat(LoadingIndicator.pulseScaleLow), duration: out, timing: Self.breath) }
        guard old == .loading else { return }
        setWidth(CGFloat(LoadingIndicator.finishWidth))
        let shrink = CABasicAnimation(keyPath: "bounds.size.width")
        shrink.fromValue = from
        shrink.toValue = LoadingIndicator.finishWidth
        shrink.duration = LoadingIndicator.finishDuration
        shrink.timingFunction = CAMediaTimingFunction(name: .easeIn)
        track.add(shrink, forKey: "shrink")
    }

    private func setLit(_ on: Bool) {
        lit = on
        applyColors()
    }

    private func applyColors() {
        let ink = isDark ? NSColor.white : NSColor.black
        CATransaction.begin(); CATransaction.setDisableActions(true)
        track.backgroundColor = ink.withAlphaComponent(lit ? LoadingIndicator.brightAlpha : LoadingIndicator.trackAlpha).cgColor
        segment.backgroundColor = ink.withAlphaComponent(LoadingIndicator.brightAlpha).cgColor
        CATransaction.commit()
    }
}
