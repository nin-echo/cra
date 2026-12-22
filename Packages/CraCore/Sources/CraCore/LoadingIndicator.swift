import Foundation

/// Arc's loading indicator, a bar at the top middle of the window chrome, in the margin above the
/// page card, or over the card's top where it fills the window (LoadingIndicatorPlacement, #548).
/// Measured from a screen recording of Arc 1.171, 2 Nov 2026 (60 fps, 1.4 px per pt):
/// - Waiting: the request is out and no response has committed. A 48 pt pill fades in over 0.7 s,
///   out over 0.65 s and stays off for 0.25 s, at 75 % white.
/// - Loading: the load has run `trackDelay` (3 s), whether or not the page answered (giladgd's recordings of Arc on
///   #942, 15 Dec 2026: reloads that answer at once only ever pulse the pill; a page that takes 15 s widens it about
///   3 s in). The pill widens to a 130 pt track at 18 % white, and a 76 %
///   white segment sweeps it every 1.12 s: its head runs left to right in 0.37 s, then its tail
///   does, then the track stays empty for the rest of the cycle. Both edges move at a steady speed.
/// - Done: the whole track lights up, then it shrinks toward the middle and fades in 0.3 s.
/// The bar is 4 pt tall, centred in the top margin.
public enum LoadingIndicator {
    public enum Phase: Equatable, Sendable {
        case hidden
        case waiting
        case loading

        /// `committed`: the main frame's current navigation has a response (CraBrowser's hasCommittedLoad).
        public init(isLoading: Bool, committed: Bool) {
            self = !isLoading ? .hidden : committed ? .loading : .waiting
        }
    }

    /// The pulse and sweep repeat forever, and a moving layer has WindowServer recomposite the window every
    /// frame. Arc moves it in every window; with Power saving mode active only the window being used does,
    /// and one behind shows the bar still (#1068).
    public static func animates(isKey: Bool, isMain: Bool, powerSaving: Bool) -> Bool { isKey || isMain || !powerSaving }

    public static let pillWidth: Double = 48
    public static let trackWidth: Double = 130
    public static let height: Double = 4

    public static let brightAlpha: Double = 0.76
    public static let trackAlpha: Double = 0.18

    public static let pulsePeriod: Double = 1.6
    /// Opacity of the waiting pill through one pulse: time (0...1 of `pulsePeriod`) and value. The pill breathes: in
    /// over 0.7 s, held for 0.1 s, out over 0.65 s (Arc 1.178.2, 21 Dec 2026, the owner's 60 fps recording of one
    /// pulse over a light theme: 42 frames up, 6 at 0.773 black, 39 down). The rest of the period it is off.
    public static let pulseKeyframes: [(time: Double, opacity: Double)] = [
        (0, 0), (0.7 / 1.6, 1), (0.8 / 1.6, 1), (1.45 / 1.6, 0), (1, 0),
    ]
    /// The curve of the way in and of the way out, a cubic Bézier's control points: a little slower to start than
    /// to end. Fitted to the same recording within 0.02 of full on both ways; ease in, ease out was 0.06 off.
    public static let pulseCurve: (x1: Double, y1: Double, x2: Double, y2: Double) = (0.2, 0, 0.75, 1)
    /// The pill's size at the ends of a breath, of its full size: Arc's is 42 pt wide as it appears and 48 pt at
    /// its fullest, thinner by as much, and grows with its opacity (84, 90 and 96 px at 0, half and full).
    public static let pulseScaleLow: Double = 0.875

    /// The pill's size, of its full size, while it is `opacity` (0...1) into a breath.
    public static func pulseScale(opacity: Double) -> Double {
        pulseScaleLow + (1 - pulseScaleLow) * min(max(opacity, 0), 1)
    }

    /// How long a pill at `opacity` (0...1) takes to breathe out once its load ends before the track came: the rest
    /// of the breath at its own pace, not a cut. Arc's went on down the same 0.65 s curve as its page arrived.
    public static func breatheOut(from opacity: Double) -> TimeInterval {
        0.65 * min(max(opacity, 0), 1)
    }

    public static let sweepPeriod: Double = 1.12
    /// Where the segment's head has finished and its tail starts, as a fraction of the cycle. A
    /// waiting pill that widens into the track joins the cycle here: lit end to end.
    public static let sweepTailStart: Double = 0.37 / 1.12
    /// The segment through one sweep: time (0...1 of `sweepPeriod`) and its two ends (0...1 of
    /// the track). Between keyframes both ends move linearly.
    public static let sweepKeyframes: [(time: Double, start: Double, end: Double)] = [
        (0, 0, 0), (sweepTailStart, 0, 1), (0.74 / 1.12, 1, 1), (1, 1, 1),
    ]

    /// The segment's ends at `time` seconds into a sweep.
    public static func sweep(at time: Double) -> (start: Double, end: Double) {
        let t = (time / sweepPeriod).truncatingRemainder(dividingBy: 1)
        let k = sweepKeyframes
        for i in 1..<k.count where t <= k[i].time {
            let f = (t - k[i - 1].time) / (k[i].time - k[i - 1].time)
            return (k[i - 1].start + (k[i].start - k[i - 1].start) * f, k[i - 1].end + (k[i].end - k[i - 1].end) * f)
        }
        return (1, 1)
    }

    /// The time the waiting pill takes to widen into the track.
    public static let expandDuration: Double = 0.35
    /// The time the finished track takes to shrink and fade.
    public static let finishDuration: Double = 0.3
    /// The width the finished track shrinks to as it fades.
    public static let finishWidth: Double = 75

    /// How long a load runs before the pill widens into the sweeping track, as Arc's does (#942).
    public static let trackDelay: TimeInterval = 3

    /// The bar's phase for a page that has been loading for `loadingFor` seconds (nil when it isn't loading).
    public static func shownPhase(loadingFor: TimeInterval?) -> Phase {
        guard let loadingFor else { return .hidden }
        return loadingFor >= trackDelay ? .loading : .waiting
    }

    /// One tab's load across updates: when it started. Each tab keeps its own, so a tab the window comes to mid-load
    /// shows the bar as far along as its load is.
    public struct Clock: Equatable, Sendable {
        private var since: Date?

        public init() {}

        public struct Update: Equatable, Sendable {
            public let phase: Phase
            /// Update again after this many seconds: the pill widens then.
            public let recheck: TimeInterval?
        }

        public mutating func update(isLoading: Bool, now: Date) -> Update {
            if !isLoading { since = nil } else if since == nil { since = now }
            let loadingFor = since.map { now.timeIntervalSince($0) }
            let recheck = loadingFor.flatMap { $0 < LoadingIndicator.trackDelay ? LoadingIndicator.trackDelay - $0 : nil }
            return Update(phase: LoadingIndicator.shownPhase(loadingFor: loadingFor), recheck: recheck)
        }
    }
}
