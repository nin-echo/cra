import CoreGraphics

/// The trailing end of a tab's sidebar row: its controls (a peek badge, the unread
/// dot, the close button on hover) laid out right to left from the fill's end, and the width that
/// leaves the name (and the subtitle under it, which shares it).
///
/// Arc 1.171 (GitHub #139): the close button is a 24 pt square ending 6 pt before the fill's end; the
/// unread dot and a peek badge sit centred where it shows. Two controls are 11 pt apart.
public enum TabRowTrailing {
    /// The last control's slot ends this far before the row's end (the fill's end).
    public static let endInset: CGFloat = 6
    /// Between two trailing controls.
    public static let controlGap: CGFloat = 11
    /// The air between the name's box (before `SidebarText.inset` widens the label) and the first thing drawn after
    /// it. On the same hovered tab at 2x Arc 1.178.2 cut "Nonimmigrant Visa - Instruc…" 26 pixels (13 pt) before the
    /// ✕, so its own limit lies from there to a "t" further, 8.5 pt before the ✕ (19 Dec 2026): 11 is the middle, and
    /// with it Cra cuts the name at the same letter, its dots on Arc's pixels. GitHub #243 read 13 pt of air off Arc
    /// as the limit itself and kept 15 pt to the button, 21.5 to the ✕: Cra cut "… Instr…" 56 pixels before it.
    /// Before #243 it was 26, a gap kept from when a 22 pt "back to pinned page" button also sat before the close
    /// button.
    public static let nameAir: CGFloat = 11
    /// A button draws its glyph, 11 pt across, in the middle of its 24 pt square: 6.5 pt in from its edge. A dot or
    /// a badge is drawn edge to edge.
    public static let buttonSide: CGFloat = 24
    public static let glyphInset: CGFloat = 6.5
    /// The name's box to a button's edge.
    public static var nameGap: CGFloat { nameAir - glyphInset }
    /// The name's box to the row's end with no control shown. Arc 1.178.2 cut "Trick Dog Title - Trick Descripti…"
    /// 17.5 pt before its fill's end at rest, so its limit lies from there to an "o" further, 10.5 pt before the end
    /// (19 Dec 2026): 14 is the middle. At 21 (Arc 1.171, #243) Cra cut the same name two letters sooner.
    public static let restingTail: CGFloat = 14

    public struct Control: Equatable, Sendable {
        /// The control's own width.
        public var width: CGFloat
        /// The width it's centred in: its own, or the close button's for a dot or badge that sits
        /// where the button shows on hover.
        public var slot: CGFloat
        /// From this control to the next one: `controlGap`, or 0 for a button that sits against the
        /// next one (Arc's "Share this tab instead" against the close button).
        public var gapAfter: CGFloat

        public init(width: CGFloat, slot: CGFloat? = nil, gapAfter: CGFloat = TabRowTrailing.controlGap) {
            self.width = width
            self.slot = slot ?? width
            self.gapAfter = gapAfter
        }
    }

    public struct Layout: Equatable, Sendable {
        /// Each control's minimum x, in the order given (leading to trailing).
        public var controlX: [CGFloat]
        /// The name's width from `textX`, never negative.
        public var textWidth: CGFloat
    }

    /// `controls` leading to trailing; `textX` is where the name starts, in the row's coordinates.
    public static func layout(rowWidth: CGFloat, textX: CGFloat, controls: [Control]) -> Layout {
        var right = rowWidth - endInset
        var xs = [CGFloat](repeating: 0, count: controls.count)
        for i in controls.indices.reversed() {
            let c = controls[i]
            xs[i] = right - c.slot / 2 - c.width / 2
            if i > 0 { right = xs[i] - controls[i - 1].gapAfter }
        }
        let textEnd = controls.first.map { xs[0] + ($0.width >= buttonSide ? glyphInset : 0) - nameAir }
            ?? rowWidth - restingTail
        return Layout(controlX: xs, textWidth: max(0, textEnd - textX))
    }
}
