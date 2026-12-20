import AppKit
import SwiftUI

/// The tab the fork's Settings window is on, and its sheets.
@MainActor
@Observable
final class ArcSettingsNavigation {
    var tab: ArcSettingsTab = .account
    /// General ▸ Previews Settings…
    var previews = false
}

extension ArcSettingsTab {
    /// The glyph over the tab's name: the SF Symbol closest to Arc's (its General, Links and Icon glyphs are its own).
    var symbol: String {
        switch self {
        case .account: SettingsTab.sync.symbol
        case .general: "gearshape"
        case .profiles: "person"
        case .max: MaxPane.glyph
        case .links: "macwindow.on.rectangle"
        case .shortcuts: "keyboard"
        case .icon: "app.badge"
        case .advanced: "slider.horizontal.3"
        }
    }
}

/// The fork's Settings window (the owner, 20 Dec 2026): Arc's, 684 × 650 and fixed, its eight tabs in a toolbar under
/// a transparent title bar, each tab Arc's rows and nothing else. It is built from upstream's parts (SettingsKit's
/// rows, the first tab, Profiles, Max and Shortcuts, which leave their other rows out here) and stands in front of
/// upstream's window, which Advanced ▸ All Cra Settings… opens with everything Cra can set.
@MainActor
final class ArcSettingsWindowController: NSWindowController {
    let nav = ArcSettingsNavigation()
    /// Upstream's navigation, for the panes that take it: the chosen shortcut, the Share Cra sheet.
    private let inner: SettingsNavigation

    func show(_ tab: ArcSettingsTab) { nav.tab = tab }

    /// Shortcuts with `action` chosen.
    func showShortcut(_ action: String) {
        inner.shortcut = action
        nav.tab = .shortcuts
    }

    /// Arc opens Settings on its first tab each time it is opened, not on the one used last.
    func showFirstTabIfClosed() { if window?.isVisible != true { nav.tab = .account } }
    func didShow() { inner.didShow() }

    /// `cra://debug?arcSettings=`: the tab, the window's size and its tabs' names.
    var debugReadout: String {
        let size = window.map { "\(Int($0.frame.width))x\(Int($0.frame.height))" } ?? "-"
        return "tab=\(nav.tab.rawValue) size=\(size) shown=\(window?.isVisible == true ? 1 : 0) title=\"\(window?.title ?? "")\""
    }

    init(store: SidebarStore, bindings: KeyBindingRegistry, sync: SettingsSyncService, actions: SettingsActions,
         showAll: @escaping () -> Void) {
        inner = SettingsNavigation(store: store)
        let size = CGSize(width: ArcSettingsTab.windowWidth, height: ArcSettingsTab.windowHeight)
        let window = SettingsWindow(contentRect: NSRect(origin: .zero, size: size),
                                    styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        super.init(window: window)
        window.title = ArcSettingsTab.account.title(fullName: store.memberFullName)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.isReleasedWhenClosed = false
        window.backgroundColor = SettingsPalette.window
        window.collectionBehavior = [.fullScreenAuxiliary, .moveToActiveSpace]
        let root = ArcSettingsRoot(nav: nav, inner: inner, actions: actions, showAll: showAll) { [weak window, weak store] tab in
            window?.title = tab.title(fullName: store?.memberFullName ?? NSFullUserName())
        }
            .environment(store).environment(bindings).environment(sync)
        let host = NSHostingController(rootView: root)
        host.sizingOptions = []
        window.contentViewController = host
        window.setContentSize(size)
        window.centerOnTestScreen()
        for name in [NSWindow.didChangeOcclusionStateNotification, NSWindow.willCloseNotification] {
            NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [inner] note in
                MainActor.assumeIsolated {
                    guard let w = note.object as? NSWindow else { return }
                    let open = note.name != NSWindow.willCloseNotification && w.occlusionState.contains(.visible)
                    if inner.isOpen != open { inner.isOpen = open }
                }
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}

/// Arc's tabs over the pane of the chosen one.
struct ArcSettingsRoot: View {
    @Bindable var nav: ArcSettingsNavigation
    let inner: SettingsNavigation
    let actions: SettingsActions
    let showAll: () -> Void
    let titleChanged: (ArcSettingsTab) -> Void
    @Environment(SidebarStore.self) private var store

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 1) {
                ForEach(ArcSettingsTab.allCases) { tab in
                    ArcSettingsTabButton(tab: tab, title: tab.title(fullName: store.memberFullName), selected: nav.tab == tab) { nav.tab = tab }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, SettingsMetrics.tabBarTop)
            .frame(height: SettingsMetrics.tabBarTop + SettingsMetrics.tabBarHeight, alignment: .top)
            Rectangle().fill(Color(nsColor: SettingsPalette.tabLine)).frame(height: 1)
            pane
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .clipped()
        }
        .background(Color.settingsWindow)
        // Arc's title, the tab's name, centred and dimmed in the title bar.
        .overlay(alignment: .top) {
            Text(nav.tab.title(fullName: store.memberFullName))
                .font(.system(size: 13, weight: .bold)).foregroundStyle(.secondary)
                .frame(height: 28)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea(.container, edges: .top)
        .environment(\.arcSettingsOnly, true)
        .onChange(of: nav.tab) { _, tab in titleChanged(tab) }
        .onChange(of: store.settings.memberName) { _, _ in titleChanged(nav.tab) }
    }

    @ViewBuilder private var pane: some View {
        switch nav.tab {
        case .account: SyncPane(nav: inner, actions: actions)
        case .general: ArcGeneralPane(nav: nav)
        case .profiles: ProfilesPane(nav: inner, actions: actions)
        case .max: MaxPane()
        case .links: ArcLinksPane()
        case .shortcuts: ShortcutsPane(nav: inner, actions: actions)
        case .icon: ArcIconPane()
        case .advanced: ArcAdvancedPane(actions: actions, showAll: showAll)
        }
    }
}

/// Arc's tab button: the glyph over the name, the chosen one on a rounded pill in the accent colour.
private struct ArcSettingsTabButton: View {
    let tab: ArcSettingsTab
    let title: String
    let selected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: tab.symbol).font(.system(size: 19)).frame(height: 24)
                Text(title).font(.system(size: 12))
            }
            .foregroundStyle(selected ? Color.settingsAccent : Color.secondary)
            .padding(.horizontal, 5.5)
            .frame(minWidth: SettingsMetrics.tabMinWidth, minHeight: SettingsMetrics.tabPillHeight)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: SettingsMetrics.tabCorner, style: .continuous)
                        .fill(Color(nsColor: SettingsPalette.selectedTab))
                        .overlay(RoundedRectangle(cornerRadius: SettingsMetrics.tabCorner, style: .continuous)
                            .strokeBorder(Color(nsColor: SettingsPalette.selectedTabBorder), lineWidth: 1))
                        .shadow(color: .black.opacity(scheme == .light ? 0.12 : 0), radius: 6, y: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
