import CraCore
import Foundation
import Testing

/// The fork's Settings window is Arc's: its eight tabs in Arc's order, and the settings it has no row for at their
/// defaults.
struct ArcSettingsTests {
    @Test func theTabsAreArcsEightInArcsOrder() {
        #expect(ArcSettingsTab.allCases.map { $0.title(fullName: "Ada Lovelace") }
                == ["Ada", "General", "Profiles", "Max", "Links", "Shortcuts", "Icon", "Advanced"])
        #expect(ArcSettingsTab.account.title(fullName: "") == "Cra")
        #expect(ArcSettingsTab.windowWidth == 684 && ArcSettingsTab.windowHeight == 650)
    }

    /// A place of upstream's window opens the Arc tab that holds its rows; one Arc has no tab for opens upstream's.
    @Test func aPlaceOpensTheTabThatHoldsItsRows() {
        #expect(ArcSettingsTab(place: SettingsPlace(.profiles)) == .profiles)
        #expect(ArcSettingsTab(place: SettingsPlace(.shortcuts)) == .shortcuts)
        #expect(ArcSettingsTab(place: SettingsPlace(.sync)) == .account)
        #expect(ArcSettingsTab(place: SettingsPlace(.views)) == .links)
        #expect(ArcSettingsTab(place: SettingsPlace(.max)) == .max)
        #expect(ArcSettingsTab(place: SettingsPlace(.appIcon)) == .icon)
        #expect(ArcSettingsTab(place: SettingsPlace(.about)) == .advanced)
        for hidden in [SettingsPlace(.agents), SettingsPlace(.sidebar), SettingsPlace(.privacy), SettingsPlace(.extensions),
                       SettingsPlace(.commandBar), SettingsPlace(.behavior)] {
            #expect(ArcSettingsTab(place: hidden) == nil, "\(hidden.name)")
        }
    }

    /// Every name on the list is a setting: a misspelt one would reset nothing and say nothing.
    @Test func everyHiddenNameIsASetting() {
        let names = Set(Mirror(reflecting: AppSettings()).children.compactMap(\.label))
        #expect(ArcSettingsReset.hidden.filter { !names.contains($0) } == [])
        #expect(Set(ArcSettingsReset.hidden).count == ArcSettingsReset.hidden.count)
    }

    @Test func hiddenSettingsGoBackToTheirDefaultsAndTheRestStay() throws {
        var mine = AppSettings()
        // Hidden: no row in Arc's window.
        mine.sidebarSide = .right
        mine.tabHeight = 44
        mine.translucentSidebar = true
        mine.newTabsAtTop = false
        mine.splitGrid = true
        mine.keepInMenuBar = true
        mine.folderCards = true
        // Shown, set from a menu, the person's own lists, a migration's mark, Privacy: all kept.
        mine.warnBeforeQuitting = false
        mine.peekOnShiftClick = false
        mine.soundEffects = false
        mine.showToolbar = true
        mine.memberName = "Ada"
        mine.customBlocklists = ["https://example.com/list.txt"]
        mine.hasSeenImportPrompt = true
        mine.httpsOnly = true
        mine.sendAnonymousData = false
        mine.autoArchive = .sevenDays

        let reset = try ArcSettingsReset.applied(to: mine)
        let fresh = AppSettings()
        #expect(reset.sidebarSide == fresh.sidebarSide && reset.tabHeight == fresh.tabHeight)
        #expect(reset.translucentSidebar == fresh.translucentSidebar && reset.newTabsAtTop == fresh.newTabsAtTop)
        #expect(reset.splitGrid == fresh.splitGrid && reset.keepInMenuBar == fresh.keepInMenuBar && reset.folderCards == fresh.folderCards)
        #expect(!reset.warnBeforeQuitting && !reset.peekOnShiftClick && !reset.soundEffects && reset.showToolbar)
        #expect(reset.memberName == "Ada" && reset.customBlocklists == mine.customBlocklists && reset.hasSeenImportPrompt)
        #expect(reset.httpsOnly && !reset.sendAnonymousData && reset.autoArchive == .sevenDays)

        // Settings already at their defaults come back as they were.
        #expect(try ArcSettingsReset.applied(to: fresh) == fresh)
    }

    /// Nothing on Privacy is reset: reporting stays off where it was turned off, protection on where it was turned on.
    @Test func nothingOnPrivacyIsReset() {
        let privacy = ["sendAnonymousData", "shareUsageStats", "crashReports", "httpsOnly", "fingerprintingProtection",
                       "translateWithGoogle", "blockCookieBanners", "perfRecording", "allowAppleEventsJavaScript"]
        #expect(ArcSettingsReset.hidden.filter(privacy.contains) == [])
    }
}
