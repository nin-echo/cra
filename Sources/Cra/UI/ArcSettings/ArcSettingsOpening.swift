import AppKit

/// Which Settings window opens. The fork's (ArcSettingsWindowController) stands in front of upstream's: ⌘, and every
/// place Arc's window has a tab for open it, Advanced ▸ All Cra Settings… and the places it has no tab for (Agents,
/// Design, Privacy, Extensions) open upstream's. Only one of the two is open, and `AppDelegate.settingsWindow` is the
/// one that is, so ⌘W, the window lists and the panes' own actions go to it.
@MainActor
enum ArcSettings {
    /// Upstream's scenarios are about upstream's window and its settings, so the runner asks for it
    /// (CRA_ALL_SETTINGS=1, scripts/scenario.sh); a scenario about the fork's window takes it back with `env`.
    static let replaces = ProcessInfo.processInfo.environment["CRA_ALL_SETTINGS"] != "1"
    static var controller: ArcSettingsWindowController?
    private static var allNext = false
    private static var pendingTab: ArcSettingsTab?
    private static var pendingShortcut: String?

    /// The next `showSettingsWindow()` opens upstream's window.
    static func showAllNext() { allNext = true }

    /// From `showSettingsWindow()`, once upstream's controller is there (its actions are the panes'): true when the
    /// fork's window took the call.
    static func takes(_ app: AppDelegate) -> Bool {
        guard replaces, let all = app.settingsController else { return false }
        if allNext {
            allNext = false
            controller?.window?.close()
            app.settingsWindow = all.window
            return false
        }
        let c = controller ?? ArcSettingsWindowController(store: app.store, bindings: app.bindings, sync: app.composition.sync,
                                                          actions: all.actions) { [weak app] in
            showAllNext()
            app?.showSettingsWindow()
        }
        controller = c
        all.window?.close()
        app.settingsWindow = c.window
        c.showFirstTabIfClosed()
        if let tab = pendingTab { c.show(tab) }
        if let action = pendingShortcut { c.showShortcut(action) }
        (pendingTab, pendingShortcut) = (nil, nil)
        c.didShow()
        c.window?.makeKeyAndOrderFront(nil)
        return true
    }

    /// From `showSettingsWindow(on:)`: the tab that holds the place's rows, or upstream's window for a place Arc's
    /// has no tab for.
    static func takes(_ app: AppDelegate, place: SettingsPlace) -> Bool {
        guard replaces else { return false }
        guard let tab = ArcSettingsTab(place: place) else { showAllNext(); return false }
        pendingTab = tab
        app.showSettingsWindow()
        return true
    }

    /// From `showShortcutSettings(_:)`: Shortcuts with `action` chosen.
    static func takes(_ app: AppDelegate, shortcut action: String) -> Bool {
        guard replaces else { return false }
        pendingShortcut = action
        app.showSettingsWindow()
        return true
    }

    static let keptName = "settings.before-arc-defaults.json"

    /// Once, at the first launch with the fork's window: the settings it has no row for go back to their defaults
    /// (ArcSettingsReset). What they were is kept beside settings.json first, and that file is the mark that it is
    /// done: with no copy kept, nothing is reset.
    static func resetHiddenOnce(_ store: SidebarStore) {
        guard replaces else { return }
        let kept = AppPaths.supportDir.appendingPathComponent(keptName)
        guard !FileManager.default.fileExists(atPath: kept.path) else { return }
        do {
            let before = store.settings
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(before).write(to: kept, options: .atomic)
            let reset = try ArcSettingsReset.applied(to: before)
            if reset != before { store.settings = reset }
            CraLog.note("arc settings: hidden settings at their defaults (\(reset != before ? "changed" : "as they were")), the old ones in \(keptName)")
        } catch {
            CraLog.note("arc settings: hidden settings not reset: \(error.localizedDescription)")
        }
    }
}
