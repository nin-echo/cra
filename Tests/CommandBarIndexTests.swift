import CraEngine
import Foundation
import SQLite3

enum PageWatchCommand {
    static let id = "notifyMe"
    /// How often the bar asked: the real answer reads the system model's availability.
    @MainActor static var asked = 0
    @MainActor static func offered(url _: String?, incognito _: Bool) -> Bool { asked += 1; return true }
}

/// Tests persistent SearchIndex reuse across opens, slice-level invalidation, cached historyURLSet,
/// bounded top-K ranking, prefix narrowing, and non-blocking SearchEngines keyword caching.
@main
enum CommandBarIndexTests {
    private static var checks = 0

    @MainActor
    static func main() {
        let data = FileManager.default.temporaryDirectory.appendingPathComponent("cra-cmdbar-index-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: data) }
        setenv("CRA_DATA_DIR", data.path, 1)

        indexReusedAcrossOpensAndSliceInvalidation()
        prepareIndexCoalescesAndEvictDropsCache()
        cachedHistoryURLSetAndTopKNarrowing()
        deleteArchivedTabAndQuickActions()
        keystrokesSkipWorkTheirRowsDontNeed()
        searchEnginesCachedKeywordsDoesNotBlock()
        scopeHintReflectsSpaceTriggerSetting()
        print("Command bar index: \(checks) checks passed")
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ what: String) {
        guard condition() else {
            FileHandle.standardError.write(Data("FAIL: \(what)\n".utf8))
            exit(1)
        }
        checks += 1
    }

    @MainActor
    private static func indexReusedAcrossOpensAndSliceInvalidation() {
        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)
        let space = store.orderedSpaces[0].id

        _ = store.createTab(url: "https://github.com/apple/swift", title: "Swift Repo", in: space, select: true)
        store.recordVisit(url: "https://developer.apple.com/documentation", title: "Apple Docs", profile: nil)
        let toArchive = store.createTab(url: "https://news.ycombinator.com/", title: "Hacker News", in: space, select: false)
        store.archiveTab(toArchive.id, reason: .manual)

        // First opening with prefill (⌘L path): prepareAsync false, builds each slice once without a duplicate async build.
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let first = engine.suggestions(for: "swift", mode: .editURL, currentTabID: nil)
        check(first.items.contains { $0.url == "https://github.com/apple/swift" }, "initial query finds open tab")
        check(engine.tabBuildCount == 1 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 1,
              "first query builds each slice once (got \(engine.tabBuildCount)/\(engine.archiveBuildCount)/\(engine.historyBuildCount))")
        engine.endSession()

        // Second opening with unchanged store: zero rebuilds.
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        _ = engine.suggestions(for: "apple", mode: .newTab, currentTabID: nil)
        check(engine.tabBuildCount == 1 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 1,
              "reopening with unchanged store reuses all slices")
        engine.endSession()

        // Creating a tab rebuilds only the tab slice, leaving archive and history slices cached.
        _ = store.createTab(url: "https://rust-lang.org/", title: "Rust Lang", in: space, select: false)
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let afterTab = engine.suggestions(for: "rust", mode: .newTab, currentTabID: nil)
        check(afterTab.items.contains { $0.url == "https://rust-lang.org/" }, "new tab is indexed")
        let scoped = engine.suggestions(for: "Repo Swift", inTabsOf: space, currentTabID: nil)
        check(scoped.items.compactMap(\.url) == ["https://github.com/apple/swift"], "Search Tabs matches both words in either order")
        check(engine.tabBuildCount == 2 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 1,
              "tab mutation rebuilds only tab slice")
        engine.endSession()

        // Recording a visit rebuilds only the history slice.
        store.recordVisit(url: "https://ziglang.org/", title: "Zig Language", profile: nil)
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let afterHistory = engine.suggestions(for: "zig", mode: .newTab, currentTabID: nil)
        check(afterHistory.items.contains { $0.url == "https://ziglang.org/" }, "new history entry is indexed")
        check(engine.tabBuildCount == 2 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 2,
              "history mutation rebuilds only history slice")
        engine.endSession()

        // Archiving a tab rebuilds tabs and archive, leaving history cached.
        let extra = store.createTab(url: "https://go.dev/", title: "Go Dev", in: space, select: false)
        store.archiveTab(extra.id, reason: .manual)
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let afterArchive = engine.suggestions(for: "go.dev", mode: .newTab, currentTabID: nil)
        check(afterArchive.items.contains { $0.url == "https://go.dev/" }, "archived tab is indexed")
        check(engine.archiveBuildCount == 2 && engine.historyBuildCount == 2,
              "archive mutation keeps history slice cached")
        engine.endSession()
    }

    @MainActor
    private static func prepareIndexCoalescesAndEvictDropsCache() {
        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)
        let space = store.orderedSpaces[0].id

        _ = store.createTab(url: "https://swift.org/", title: "Swift.org", in: space, select: true)
        for i in 0..<600 {
            store.recordVisit(url: "https://example.test/page/\(i)", title: "Page \(i)", profile: nil)
        }
        let archived = store.createTab(url: "https://webkit.org/", title: "WebKit", in: space, select: false)
        store.archiveTab(archived.id, reason: .manual)

        // Immediate query after prepareAsync: true coalesces with the in-flight build instead of rebuilding twice.
        engine.beginSession(spaceShown: nil, prepareAsync: true)
        let res = engine.suggestions(for: "swift", mode: .newTab, currentTabID: nil)
        check(res.items.contains { $0.url == "https://swift.org/" }, "coalesced query returns expected tab")
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        check(engine.tabBuildCount == 1 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 1,
              "prepareIndex + immediate query builds each slice once (got \(engine.tabBuildCount)/\(engine.archiveBuildCount)/\(engine.historyBuildCount))")
        engine.endSession()

        // endSession keeps slices warm; evictCachedIndex drops them so the next query rebuilds lazily.
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        _ = engine.suggestions(for: "webkit", mode: .newTab, currentTabID: nil)
        check(engine.tabBuildCount == 1 && engine.archiveBuildCount == 1 && engine.historyBuildCount == 1,
              "endSession retains cached slices")
        engine.endSession()

        engine.evictCachedIndex()
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let afterEvict = engine.suggestions(for: "webkit", mode: .newTab, currentTabID: nil)
        check(afterEvict.items.contains { $0.url == "https://webkit.org/" }, "post-eviction query rebuilds index")
        check(engine.tabBuildCount == 2 && engine.archiveBuildCount == 2 && engine.historyBuildCount == 2,
              "evictCachedIndex forces lazy rebuild on next query")
        engine.endSession()
    }

    @MainActor
    private static func cachedHistoryURLSetAndTopKNarrowing() {
        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)

        // Populate 200 history entries whose titles start with "g" plus a host-prefix completion candidate.
        for i in 0..<200 {
            store.recordVisit(url: "https://example\(i).test/page", title: "Guide \(i)", profile: nil)
        }
        store.recordVisit(url: "https://github.com/org/repo", title: "Repository", profile: nil)
        for _ in 0..<15 {
            store.recordVisit(url: "https://github.com/org/repo", title: "Repository", profile: nil)
        }

        engine.beginSession(spaceShown: nil, prepareAsync: false)
        // Single-character query preserves host-prefix completion even with 200 title-prefix rows.
        let one = engine.suggestions(for: "g", mode: .newTab, currentTabID: nil)
        check(one.inlineCompletion == "github.com", "single-character query keeps host-prefix completion (got \(one.inlineCompletion ?? "nil"))")

        // Extending query through prefix narrowing matches the exact same results as a fresh scan.
        _ = engine.suggestions(for: "git", mode: .newTab, currentTabID: nil)
        let narrowed = engine.suggestions(for: "gith", mode: .newTab, currentTabID: nil)
        engine.resetIndex()
        let fresh = engine.suggestions(for: "gith", mode: .newTab, currentTabID: nil)
        check(narrowed.items.map(\.id) == fresh.items.map(\.id), "prefix-narrowed results match fresh scan")

        // fetchHistory uses cached historyURLSet to exclude already-known history.json URLs.
        var doneCalled = false
        CraEngineRuntime.stubHistoryRows = [
            ["url": "https://github.com/org/repo", "title": "Repository", "visitCount": 20, "lastVisit": 1_800_000_000.0],
            ["url": "https://gitlab.com/older", "title": "Older GitLab", "visitCount": 3, "lastVisit": 1_800_000_000.0],
        ]
        engine.fetchHistory(for: "git", spaceShown: nil) { doneCalled = true }
        check(doneCalled, "fetchHistory callback runs")
        let withChromium = engine.suggestions(for: "git", mode: .newTab, currentTabID: nil)
        check(withChromium.items.contains { $0.url == "https://gitlab.com/older" }, "unknown Chromium history row is added")
        check(withChromium.items.filter { $0.url == "https://github.com/org/repo" }.count == 1,
              "known history.json URL is filtered via cached historyURLSet")
        engine.endSession()
    }

    @MainActor
    private static func deleteArchivedTabAndQuickActions() {
        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)
        let space = store.orderedSpaces[0].id

        let url = "https://archived-example.test/notes"
        store.recordVisit(url: url, title: "Archived Notes", profile: nil)
        let tab = store.createTab(url: url, title: "Archived Notes", in: space, select: false)
        store.archiveTab(tab.id, reason: .manual)

        engine.beginSession(spaceShown: nil, prepareAsync: false)
        // Warm the prefix-narrowing cache on the query before deleting the archived suggestion.
        _ = engine.suggestions(for: "arch", mode: .newTab, currentTabID: nil)
        let before = engine.suggestions(for: "archived", mode: .newTab, currentTabID: nil)
        guard let archivedRow = before.items.first(where: { $0.id.hasPrefix("arch:") && $0.url == url }) else {
            check(false, "archived tab appears in suggestions before deletion")
            return
        }
        // The listed row is finished from the engine's own archive rows, not by walking the store's archive.
        check(archivedRow.subtitle.hasPrefix("Archived ") && archivedRow.subtitle.hasSuffix(SuggestionEngine.humanURL(url)),
              "an archived row says when it was archived and where it goes (got \(archivedRow.subtitle))")
        let archiveVersionBefore = store.archiveVersion
        let historyVersionBefore = store.historyVersion
        check(engine.delete(archivedRow), "engine.delete removes archived tab suggestion")
        check(store.archiveVersion > archiveVersionBefore, "deleting archived tab bumps archiveVersion")
        check(store.historyVersion > historyVersionBefore, "deleting archived tab bumps historyVersion")

        let after = engine.suggestions(for: "archived", mode: .newTab, currentTabID: nil)
        check(!after.items.contains { $0.url == url }, "re-querying the same string drops deleted archived tab and history copy")
        engine.endSession()

        // URL aliases (Quick Actions) resolve live without invalidating or rebuilding the persistent SearchIndex.
        let buildsBefore = (engine.tabBuildCount, engine.archiveBuildCount, engine.historyBuildCount)
        check(store.saveQuickAction(alias: "docs", url: "https://docs.example.test/") == nil, "quick action saves cleanly")
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        let aliased = engine.suggestions(for: "docs", mode: .newTab, currentTabID: nil)
        check(aliased.items.first?.id == "quickAction" && aliased.items.first?.url == "https://docs.example.test/",
              "exact URL alias wins with persistent SearchIndex")
        check((engine.tabBuildCount, engine.archiveBuildCount, engine.historyBuildCount) == buildsBefore,
              "quick action lookup reuses cached SearchIndex slices")
        store.removeQuickAction("docs")
        let removed = engine.suggestions(for: "docs", mode: .newTab, currentTabID: nil)
        check(removed.items.first?.id != "quickAction", "removing quick action takes effect immediately")
        engine.endSession()
    }

    /// What every keystroke paid for whatever was typed: the page-watch command asking whether the system model is
    /// there (three times a keystroke, half a millisecond each), and a walk of every folder for the Pin to rows.
    @MainActor
    private static func keystrokesSkipWorkTheirRowsDontNeed() {
        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)
        let space = store.orderedSpaces[0]
        let folder = store.createFolder(named: "Release", in: space.pinnedContainerID)
        let tab = store.createTab(url: "https://example.com/", title: "Example", in: space.id, select: true)
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        defer { engine.endSession() }
        func rows(_ typed: String) -> [Suggestion] { engine.suggestions(for: typed, mode: .newTab, currentTabID: tab.id).items }

        PageWatchCommand.asked = 0
        for typed in ["g", "gi", "git", "gith", "githu", "github"] { _ = rows(typed) }
        check(PageWatchCommand.asked == 0, "typing what isn't the page-watch command never asks for the model (asked \(PageWatchCommand.asked))")
        check(rows("notify me").contains { $0.id == "cmd:notifyMe" } && PageWatchCommand.asked > 0, "its own name still lists it, asking first")

        let builds = engine.folderTargetBuildCount
        check(rows("rel").contains { $0.id == "folder:\(folder.id)" }, "a folder's name lists its Pin to row")
        for typed in ["r", "re", "rele", "pin to rel"] { _ = rows(typed) }
        check(engine.folderTargetBuildCount - builds <= 1, "the folders are walked once while the sidebar is unchanged")
        store.rename(folder.id, to: "Shipping")
        check(rows("ship").contains { $0.id == "folder:\(folder.id)" } && !rows("rel").contains { $0.id == "folder:\(folder.id)" },
              "a renamed folder is found by its new name only")
        let nested = store.createFolder(named: "Nightly", in: folder.id)
        check(rows("night").contains { $0.id == "folder:\(nested.id)" }, "a new folder is listed at once")

        // Opening the bar: its recent tabs and its index come from one walk of the profile's tabs, and from none
        // while nothing changed since the last opening.
        engine.endSession()
        let other = store.createTab(url: "https://example.org/other", title: "Other", in: space.id, select: false)
        let walks = engine.scopedTabsWalks
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        check(rows("").contains { $0.id == "tab:\(other.id)" }, "a tab opened since is among the recent ones")
        _ = rows("oth")
        check(engine.scopedTabsWalks - walks == 1, "one walk for the opening and the first keystroke (got \(engine.scopedTabsWalks - walks))")
        engine.endSession()
        engine.beginSession(spaceShown: nil, prepareAsync: false)
        _ = rows("")
        check(engine.scopedTabsWalks - walks == 1, "and none for the next opening with the sidebar unchanged")
        store.archiveTab(other.id, reason: .manual)
        check(!rows("").contains { $0.id == "tab:\(other.id)" }, "a closed tab leaves the recent ones")
    }

    @MainActor
    private static func searchEnginesCachedKeywordsDoesNotBlock() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("cra-webdata-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        // Cold profile with no Web Data file returns empty immediately without blocking.
        let initial = SearchEngines.shared.cachedKeywords(profilePath: dir.path)
        check(initial.isEmpty, "cold cachedKeywords returns immediately")
    }

    // promise: #2048
    @MainActor
    private static func scopeHintReflectsSpaceTriggerSetting() {
        let profile = AppPaths.chromiumCache.appendingPathComponent("Default", isDirectory: true)
        try? FileManager.default.createDirectory(at: profile, withIntermediateDirectories: true)

        let dbURL = profile.appendingPathComponent("Web Data")
        var db: OpaquePointer?
        check(sqlite3_open(dbURL.path, &db) == SQLITE_OK, "create Web Data fixture")
        defer { sqlite3_close(db) }
        let sql = """
        CREATE TABLE keywords (
            id INTEGER PRIMARY KEY, short_name TEXT, keyword TEXT, url TEXT, suggest_url TEXT,
            favicon_url TEXT, prepopulate_id INTEGER, safe_for_autoreplace INTEGER,
            is_active INTEGER, starter_pack_id INTEGER, sync_guid TEXT
        );
        INSERT INTO keywords VALUES
            (1, 'YouTube', 'yt', 'https://www.youtube.com/results?search_query={searchTerms}', '', '', 0, 0, 1, 0, ''),
            (2, 'DuckDuckGo', 'duckduckgo.com', 'https://duckduckgo.com/?q={searchTerms}', '', '', 92, 1, 0, 0, ''),
            (3, 'example.com', 'example.com', 'https://example.com/?s={searchTerms}', '', '', 0, 1, 0, 0, '');
        """
        check(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "seed Web Data keywords")

        let store = AppComposition(clock: ManualScheduler()).store
        let bindings = KeyBindingRegistry()
        let engine = SuggestionEngine(store: store, bindings: bindings)
        defer { CraEngineRuntime.stubPreferences.removeAll() }

        // With "Space or Tab" enabled, exact usable keywords advertise both Tab and Space.
        CraEngineRuntime.stubPreferences[SiteSearch.spaceTriggersPref] = "true"
        let exact = engine.suggestions(for: "yt", mode: .newTab, currentTabID: nil)
        check(exact.scope?.hint == "Search YouTube", "exact keyword offers Search YouTube")
        check(exact.scopeAcceptsSpace, "exact keyword accepts Space when Space or Tab is enabled")
        check(engine.spaceScope(before: "yt", after: "yt ", typed: true)?.name == "YouTube",
              "spaceScope agrees with scopeAcceptsSpace when enabled")

        let exactUpper = engine.suggestions(for: "YT", mode: .newTab, currentTabID: nil)
        check(exactUpper.scopeAcceptsSpace, "uppercase exact keyword accepts Space")

        let exactWWW = engine.suggestions(for: "www.duckduckgo.com", mode: .newTab, currentTabID: nil)
        check(exactWWW.scope?.hint == "Search DuckDuckGo" && exactWWW.scopeAcceptsSpace, "www. keyword accepts Space")

        // Partial prefix, trailing space (after Backspace out of scope), built-in-only site, and % tab scope keep Tab alone.
        let partial = engine.suggestions(for: "y", mode: .newTab, currentTabID: nil)
        check(partial.scope?.hint == "Search YouTube" && !partial.scopeAcceptsSpace, "partial prefix does not advertise Space")

        let partialKeyword = engine.suggestions(for: "duck", mode: .newTab, currentTabID: nil)
        check(partialKeyword.scope?.hint == "Search DuckDuckGo" && !partialKeyword.scopeAcceptsSpace,
              "partial Chromium keyword does not advertise Space")

        let trailingSpace = engine.suggestions(for: "yt ", mode: .newTab, currentTabID: nil)
        check(trailingSpace.scope?.hint == "Search YouTube" && !trailingSpace.scopeAcceptsSpace,
              "keyword with trailing space after Backspace does not advertise Space")

        let builtInOnly = engine.suggestions(for: "github.com", mode: .newTab, currentTabID: nil)
        check(builtInOnly.scope?.hint == "Search GitHub" && !builtInOnly.scopeAcceptsSpace,
              "built-in site absent from Chromium keywords does not advertise Space")

        let tabScope = engine.suggestions(for: "%", mode: .newTab, currentTabID: nil)
        check(tabScope.scope == .tabs && !tabScope.scopeAcceptsSpace, "tab scope does not advertise Space")

        // With Tab-only selected, exact keywords keep advertising Tab alone.
        CraEngineRuntime.stubPreferences[SiteSearch.spaceTriggersPref] = "false"
        let tabOnly = engine.suggestions(for: "yt", mode: .newTab, currentTabID: nil)
        check(tabOnly.scope?.hint == "Search YouTube" && !tabOnly.scopeAcceptsSpace,
              "exact keyword advertises Tab alone when Space triggering is off")
        check(engine.spaceScope(before: "yt", after: "yt ", typed: true) == nil,
              "spaceScope agrees with scopeAcceptsSpace when disabled")
    }
}
