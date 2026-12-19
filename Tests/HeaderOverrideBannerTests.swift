import AppKit

/// The header override banner in a pane card. Every card holds one and few ever show it, so it makes its buttons only
/// when a header override is first shown: built at init they took about 9 ms of each new card on the main thread.
@main
enum HeaderOverrideBannerTests {
    private static var checks = 0

    @MainActor
    static func main() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        aBannerNeverShownMakesNoControls()
        theFirstOverrideBuildsTheBannerOnce()
        print("Header override banner: \(checks) checks passed")
    }

    private static let summary = BrowserHeaders.BannerSummary(
        ruleCount: 1, agentName: "Claude", headerNames: ["X-Test"], hasConflict: false, conflictSummary: nil, detailLines: [])

    /// What a card does to a banner it never shows: it adds it hidden, lays it out and changes its appearance.
    @MainActor
    private static func aBannerNeverShownMakesNoControls() {
        let banner = HeaderOverrideBannerView(frame: NSRect(x: 0, y: 0, width: 600, height: HeaderOverrideBannerView.height))
        banner.isHidden = true
        banner.layoutSubtreeIfNeeded()
        banner.appearance = NSAppearance(named: .darkAqua)
        NotificationCenter.default.post(name: ReduceTransparency.changed, object: nil)
        expect(!banner.isBuilt, "a banner no override has been shown in is not built")
        expect(banner.subviews.isEmpty, "it holds no controls (\(banner.subviews.count))")
        expect(banner.displayedText.isEmpty, "and reads as showing no text")
    }

    @MainActor
    private static func theFirstOverrideBuildsTheBannerOnce() {
        let banner = HeaderOverrideBannerView(frame: NSRect(x: 0, y: 0, width: 600, height: HeaderOverrideBannerView.height))
        banner.configure(with: summary)
        banner.layoutSubtreeIfNeeded()
        let buttons = banner.subviews.compactMap { $0 as? NSButton }
        expect(banner.isBuilt, "the first override builds the banner")
        expect(buttons.map(\.title).sorted() == ["Abort", "Dismiss", "Pause"], "with Abort, Pause and Dismiss (\(buttons.map(\.title)))")
        expect(banner.displayedText == summary.bannerText(for: .full), "its text is the override's (\(banner.displayedText))")
        expect(buttons.allSatisfy { $0.frame.width > 0 && banner.bounds.contains($0.frame) }, "and every button is laid out inside it")

        var pressed = 0
        banner.onAbort = { pressed += 1 }
        buttons.first { $0.title == "Abort" }?.performClick(nil)
        expect(pressed == 1, "Abort runs the card's action")

        let count = banner.subviews.count
        banner.configure(with: summary)
        expect(banner.subviews.count == count, "a second override adds no second set of controls (\(banner.subviews.count) from \(count))")
    }

    private static func expect(_ condition: Bool, _ what: String) {
        guard condition else {
            FileHandle.standardError.write(Data("FAILED: \(what)\n".utf8))
            exit(1)
        }
        checks += 1
    }
}
