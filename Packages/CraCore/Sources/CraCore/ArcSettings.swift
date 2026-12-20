import Foundation

/// The fork's Settings window: Arc's eight tabs with Arc's rows and nothing else (Arc 1.178.2, the owner's captures of
/// 20 Dec 2026; the layout was measured on 1.172.2, docs/arc-reverse-engineering.md "Arc Settings window"). Upstream's
/// window, with every setting Cra has, stays behind Advanced ▸ All Cra Settings….
public enum ArcSettingsTab: String, CaseIterable, Identifiable, Sendable {
    case account, general, profiles, max, links, shortcuts, icon, advanced

    public var id: String { rawValue }

    /// Arc's window: 684 × 650 pt, fixed.
    public static let windowWidth = 684.0
    public static let windowHeight = 650.0

    /// The tab's name; the first carries the member's first name, as Arc's Account tab does (SettingsTab.sync).
    public func title(fullName: String) -> String {
        switch self {
        case .account: SettingsTab.sync.title(fullName: fullName)
        case .general: "General"
        case .profiles: "Profiles"
        case .max: "Max"
        case .links: "Links"
        case .shortcuts: "Shortcuts"
        case .icon: "Icon"
        case .advanced: "Advanced"
        }
    }

    /// The tab that holds what a place of upstream's window holds; nil where Arc's window has no such tab (Design's
    /// other pages, Agents, Privacy, Extensions, Reports), which open upstream's window.
    public init?(place: SettingsPlace) {
        switch (place.tab, place.page) {
        case (.sync, _): self = .account
        case (.general, _): self = .general
        case (.profiles, _): self = .profiles
        case (.shortcuts, _): self = .shortcuts
        case (_, .max?): self = .max
        case (_, .views?): self = .links
        case (_, .appIcon?): self = .icon
        case (_, .about?), (_, .environment?): self = .advanced
        case (_, .previews?): self = .general
        default: return nil
        }
    }
}

/// The settings Arc's window has no row for go back to their defaults once, when the fork's window first replaces
/// upstream's (the owner, 20 Dec 2026: "have whatever is default in arc"). Cra's defaults are Arc's behaviour.
///
/// Left as they are: what the window shows, what the browser's menus set (the toolbar, the sidebar's side of a
/// window), lists the person made (filters, sites, routes, download folders), the marks of one-time migrations, and
/// everything on Privacy: a reset there could turn reporting on or protection off behind the person's back.
public enum ArcSettingsReset {
    /// `AppSettings` properties by name, which are their keys in settings.json.
    public static let hidden: [String] = [
        // General
        "newTabOpens", "newTabPageAddress", "startOnNewTab",
        // Design ▸ Address bar
        "editAddressInPlace", "suggestionsUnderToolbarAddress", "showReaderButton",
        // Design ▸ Sidebar
        "showSpaceHeader", "showSpaceHeaderOnSingleSpace", "translucentSidebar", "liquidGlassSidebarControls", "glassStyle",
        "sidebarGlassActiveOnly", "sidebarGlassMonochromeTint", "sidebarGlassOpacity", "sidebarFollowsPage", "sidebarSide",
        "floatingSidebarOutline", "revealHiddenSidebarAtOnce", "libraryClickBesideCloses", "tabHeight", "tabTextSize",
        "cornerRoundness", "sidebarDensity", "selectedTabGlow", "tabHoverCard", "favoriteLogoOutline", "favoritesPerRow",
        "stretchLastFavoritesRow", "narrowSidebar", "folderCards", "siteIconsOnFolders", "showLoadedTabsInClosedFolders",
        "moreFolderIcons", "sidebarPlayer", "nowPlayingTint", "nowPlayingStyle",
        // Design ▸ Pages
        "pageMargin", "edgeToEdgeContent", "edgeToEdgeRoundedCorners", "autoHideToolbar", "revealToolbarAtOnce", "darkenWebsites",
        // Design ▸ Command bar
        "commandBarSiteColor", "liquidGlassCommandBar", "commandBarRecentRows", "commandBarRows", "commandBarCurrentSpaceOnly",
        // Tabs & Links ▸ Previews (Cra's own), Behavior
        "pullRequestPreviews", "sharedFavorites", "autoArchiveToast", "followSidebarOrderOnClose", "sidebarCloseDirection",
        "reopenClosedTabCurrentSpaceOnly", "reopenClosedTabKeepsSelection", "switchTabsFromBehind", "recentTabsInCurrentSpace",
        "tabSwitcherRingsAcrossSpaces", "fadeUnloadedPinnedTabs", "fadeUnloadedTodayTabs", "fadeUnloadedFavorites",
        "resetPinnedTabsOnLaunch", "loadPinnedTabsOnLaunch", "renamedPinnedTabsShowPage", "appLinks", "fullscreenVideosOwnSpace",
        "autoPictureInPictureOnSpaceSwitch",
        // Tabs & Links ▸ New tabs
        "newTabsAtTop", "newFoldersAtTop", "newTabButtonAtTop", "openLinksInForeground", "backgroundTabsBelowCurrent",
        "groupCommandClickedLinks", "optionShiftClickOpensTabInGroup", "linksStayInPinnedFolders",
        // Tabs & Links ▸ Views, Containers
        "autoHideLittleWindowToolbar", "peekInEveryTab", "peekExpandInSourceTab", "autoHidePeekToolbar", "peekClosesOnBack",
        "splitMiddleClickAddsPane", "splitMorePanes", "splitGrid", "splitStacks", "tabContainersEnabled",
        // AI ▸ Max, the features Arc's Max has no row for
        "askOnPage", "tidyGroupNames", "groupEmoji", "groupAutoColor", "notifyMe",
        // System
        "keepInMenuBar", "hapticFeedbackOnSpaceSwipe", "swipeBetweenSpaces", "chromeEngine", "tabSleepTimerEnabled",
        "tabSleepAfter", "tabSleepOnMemoryPressure", "powerSavingMode", "powerSavingOnBatteryOnly", "powerSavingLowBatteryOnly",
        "opaqueWindowWhenSidebarHidden",
        // Extensions
        "extensionPopupsAttachedToIcon", "sidePanelHeaderAbove",
    ]

    /// `settings` with every hidden setting at its default; the rest as it was.
    public static func applied(to settings: AppSettings) throws -> AppSettings {
        let encoder = JSONEncoder(), decoder = JSONDecoder()
        func keyed(_ s: AppSettings) throws -> [String: Any] {
            try JSONSerialization.jsonObject(with: encoder.encode(s)) as? [String: Any] ?? [:]
        }
        var mine = try keyed(settings)
        let fresh = try keyed(AppSettings())
        // A default that isn't written (nil) is a key taken away.
        for key in hidden { mine[key] = fresh[key] }
        return try decoder.decode(AppSettings.self, from: JSONSerialization.data(withJSONObject: mine))
    }
}
