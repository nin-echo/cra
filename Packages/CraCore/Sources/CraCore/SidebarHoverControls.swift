import Foundation

/// What a row's hover may do to its views. A tab's ✕ and a closed folder's tab count come and go with every row the
/// pointer crosses. Hidden, shown, added or removed as views, each change made AppKit work out the window's opaque
/// region again and hold the frame until the window server answered: a third of the 4 ms a change of row took in
/// cra://debug?hoverSweep (29 rows, 19 Dec 2026), 10 ms for one in twenty and 17 at worst, against a 16.7 ms frame that
/// a loading page also wants. Arc's highlight keeps up with the pointer. So they stay in the row and go out of sight
/// through their layers, which the window server never hears of.
public enum SidebarHoverControls {
    public static let fades = true

    /// The most a change of the hovered row may hold the main thread, laid out and handed to Core Animation, as the
    /// sweep's mean, in milliseconds: half of what it was.
    public static let stepBudgetMs = 2.0
}
