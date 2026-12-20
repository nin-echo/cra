import AppKit
import SwiftUI

// The panes of the fork's Settings window that upstream's window has no like of: Arc's General, Links, Icon and
// Advanced (Arc 1.178.2, the owner's captures of 20 Dec 2026), made of SettingsKit's rows on Cra's own settings.

/// Arc's General: updates and quitting, the way to Previews and to the profile's settings, and the ad blocker.
struct ArcGeneralPane: View {
    @Bindable var nav: ArcSettingsNavigation
    @Environment(SidebarStore.self) private var store
    @State private var showsBlockLists = false

    var body: some View {
        @Bindable var store = store
        @Bindable var updater = SoftwareUpdater.shared
        SettingsCardPane {
            SettingsCard {
                SettingsSwitchLine("Automatically update my Cra", isOn: $updater.automaticallyUpdates, enabled: updater.isAvailable)
                SettingsCardDivider()
                SettingsSwitchLine("Warn before quitting", isOn: $store.settings.warnBeforeQuitting)
            }
            SettingsCard {
                SettingsCardRow { Text("Previews").font(.system(size: 13)) } trailing: {
                    Button("Previews Settings…") { nav.previews = true }
                }
                SettingsCardDivider()
                SettingsCardRow {
                    Text("Manage your default search engine, Auto-Archive, and downloads in Profile Settings.")
                        .font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
                } trailing: {
                    Button("Profile Settings…") { nav.tab = .profiles }
                }
            }
            .padding(.top, 9)
            // Arc's Ad Blocker card. Cra blocks ads and trackers with one switch (its lists do both), so Arc's two
            // rows are one here.
            SettingsCard {
                SettingsCardRow { Text("Cra’s Ad Blocker").font(.system(size: 13, weight: .semibold)) } trailing: {
                    let on = store.settings.blocksAdsAndTrackers || store.settings.blockCookieBanners
                    Button(on ? "Turn Off All" : "Turn On All") {
                        store.settings.blocksAdsAndTrackers = !on
                        store.settings.blockCookieBanners = !on
                    }
                }
                SettingsCardDivider()
                SettingsSwitchLine("Block Ads and Trackers", isOn: $store.settings.blocksAdsAndTrackers)
                SettingsCardDivider()
                SettingsSwitchLine("Block Cookie Banners", isOn: $store.settings.blockCookieBanners)
                SettingsCardDivider()
                SettingsCardRow { Text("Advanced Settings").font(.system(size: 13)) } trailing: {
                    Button("Ad Block Settings…") { showsBlockLists = true }
                }
            }
            .padding(.top, 9)
        }
        .sheet(isPresented: $nav.previews) { ArcPreviewsSheet().environment(store) }
        .sheet(isPresented: $showsBlockLists) { BlockListsSheet().environment(store) }
    }
}

/// Arc's "Show Arc Previews:" sheet, 422 pt wide: its seven checkboxes.
private struct ArcPreviewsSheet: View {
    @Environment(SidebarStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 12) {
            Text("Show Cra Previews:").font(.system(size: 13, weight: .semibold))
            Toggle("Folders", isOn: $store.settings.folderPreviews)
            Toggle("Google Calendar", isOn: $store.settings.calendarHoverPreview)
            Toggle("Google Mail", isOn: $store.settings.favoritePreviews)
            Toggle("Outlook Calendar", isOn: $store.settings.outlookCalendarPreviews)
            Toggle("Outlook Mail", isOn: $store.settings.outlookMailPreviews)
            Toggle("Recent pages on Linear, Notion, and Figma", isOn: $store.settings.recentPagesPreviews)
            Toggle("Notion Calendar", isOn: $store.settings.notionCalendarPreviews)
            HStack {
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            .padding(.top, 4)
        }
        .toggleStyle(.checkbox)
        .font(.system(size: 13))
        .padding(20)
        .frame(width: 422, alignment: .leading)
    }
}

/// Arc's Links: the picture, Little Arc's three switches and its archive time, Peek's two, and Air Traffic Control.
struct ArcLinksPane: View {
    @Environment(SidebarStore.self) private var store
    @State private var showsAirTrafficControl = false

    var body: some View {
        @Bindable var store = store
        SettingsScrollView {
            VStack(alignment: .leading, spacing: 0) {
                LinksHero()
                VStack(alignment: .leading, spacing: 0) {
                    SettingsBlurb("Little Window is a smaller, simpler Cra window. It’s perfect for quick lookups and reading funny tweets your friends send you.")
                        .padding(.top, 24)
                    SettingsCard {
                        SettingsSwitchLine("Open Little Window when I press \(shortcut) in any app", isOn: $store.settings.littleWindowShortcutEverywhere)
                        SettingsCardDivider()
                        SettingsSwitchLine("Open Little Window when clicking on links with ⌥⌘ held", isOn: $store.settings.littleWindowOnOptionCommandClick)
                        SettingsCardDivider()
                        SettingsSwitchLine("Links from other apps open in Little Window", isOn: $store.settings.openExternalLinksInLittleWindow)
                        SettingsCardDivider()
                        SettingsCardRow { Text("Archive Little Windows after:").font(.system(size: 13)) } trailing: {
                            Picker("Archive Little Windows after", selection: $store.settings.littleWindowArchiveAfter) {
                                ForEach(LittleWindowArchive.allCases, id: \.self) { Text($0.label).tag($0) }
                            }
                            .labelsHidden().fixedSize()
                        }
                    }
                    .padding(.top, 20)

                    SettingsRule().padding(.top, 24)

                    SettingsBlurb("Peek is a way to preview a link without opening a new tab. It’s perfect for quickly looking at a link from an email, news article, or tweet.")
                        .padding(.top, 24)
                    SettingsCard {
                        SettingsSwitchLine("Open a Peek window when clicking on links with Shift held", isOn: $store.settings.peekOnShiftClick)
                        SettingsCardDivider()
                        SettingsSwitchLine("Open a Peek window when clicking on links to other sites", isOn: $store.settings.peekLinksToOtherSites) {
                            Text("Note: This only affects Favorites and Pinned tabs").font(.system(size: 11)).italic().foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 20)

                    SettingsRule().padding(.top, 24)

                    SettingsCard {
                        SettingsCardRow { Text("Choose where links open inside Cra.").font(.system(size: 13)) } trailing: {
                            Button("Air Traffic Control…") { showsAirTrafficControl = true }
                        }
                    }
                    .padding(.top, 24)
                }
                .padding(.horizontal, SettingsMetrics.paneInset)
                .padding(.bottom, SettingsMetrics.paneBottom)
            }
        }
        .scrollIndicators(.automatic)
        .sheet(isPresented: $showsAirTrafficControl) { AirTrafficControlView().environment(store) }
    }

    private var shortcut: String { KeyBindingRegistry.shared.action("newLittleWindow")?.primary?.display ?? "⌥⌘N" }
}

/// Arc's Icon: a list of the icons with a radio button each, a 64 pt picture, the name and "CURRENT ICON" under the
/// chosen one. Cra's own first, then the set drawn after Arc's.
struct ArcIconPane: View {
    private let icons = AppIconManager.shared

    private var options: [AppIconManager.Option] {
        let original = AppIconManager.Option(id: AppIconManager.defaultID,
                                             name: AppIconManager.name(of: AppIconManager.defaultID) ?? "The Original Cra")
        let list = [original] + AppIconManager.readyMade.filter { $0.id != original.id }
        // An icon made in All Cra Settings (a mark on a background, an image of one's own) leads the list while it is
        // the one in use, so one row is always the current icon, as in Arc.
        let current = icons.selectedID
        guard !list.contains(where: { $0.id == current }), let name = AppIconManager.name(of: current) else { return list }
        return [AppIconManager.Option(id: current, name: name)] + list
    }

    var body: some View {
        let current = icons.selectedID
        SettingsCardPane {
            SettingsCard {
                ForEach(Array(options.enumerated()), id: \.element.id) { i, option in
                    if i > 0 { Rectangle().fill(Color.settingsHairline).frame(height: 1).padding(.leading, 40).padding(.trailing, 40) }
                    Button { icons.select(option.id) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: current == option.id ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 18))
                                .foregroundStyle(current == option.id ? Color.settingsAccent : Color.secondary.opacity(0.6))
                                .frame(width: 26)
                            if let image = icons.picture(for: option.id) {
                                Image(nsImage: image).resizable().interpolation(.high).frame(width: 64, height: 64)
                            } else {
                                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.secondary.opacity(0.15)).frame(width: 64, height: 64)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(option.name).font(.system(size: 14, weight: .semibold))
                                if current == option.id {
                                    Text("CURRENT ICON").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.settingsAccent)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 80)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(option.name) app icon")
                    .accessibilityAddTraits(current == option.id ? .isSelected : [])
                }
            }
        }
    }
}

/// Arc's Advanced: the build, then three cards of switches on coloured tiles, and its buttons. "Enable Shared Quotes"
/// has no row: Cra has no such feature. All Cra Settings… is the fork's own, the way to upstream's window.
struct ArcAdvancedPane: View {
    let actions: SettingsActions
    let showAll: () -> Void
    @Environment(SidebarStore.self) private var store

    var body: some View {
        @Bindable var store = store
        @Bindable var updater = SoftwareUpdater.shared
        SettingsCardPane {
            SettingsCard {
                SettingsCardRow {
                    HStack(spacing: 10) {
                        Image(systemName: "shippingbox.fill").font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.gray))
                        Text("App build").font(.system(size: 13))
                    }
                } trailing: {
                    Picker("App build", selection: $updater.channel) {
                        ForEach(UpdateChannel.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .labelsHidden().fixedSize().disabled(!updater.isAvailable)
                }
            }
            SettingsCard {
                SettingsTileRow("Play Cra sound effects", symbol: "speaker.wave.2.fill", tile: .blue, isOn: $store.settings.soundEffects)
                SettingsCardDivider()
                SettingsTileRow("Haptic feedback when reordering tabs", symbol: "hand.tap.fill", tile: .blue, isOn: $store.settings.hapticFeedbackOnReorder)
            }
            .padding(.top, 9)
            SettingsCard {
                SettingsTileRow("When opening Cra, restore windows from previous session", symbol: "macwindow", tile: .green, isOn: $store.settings.restoreWindows)
                SettingsCardDivider()
                SettingsTileRow("Allow window dragging from the top of webpages", symbol: "macwindow.badge.plus", tile: .green, isOn: $store.settings.pageTopWindowDrag)
                SettingsCardDivider()
                SettingsTileRow("Show full URL when Toolbar is enabled", symbol: "rectangle.and.text.magnifyingglass", tile: .red, isOn: $store.settings.toolbarShowsFullURL)
            }
            .padding(.top, 9)
            SettingsCard {
                SettingsTileRow("Enable Picture in Picture when you leave a video tab", symbol: "play.square", tile: .purple, isOn: $store.settings.autoPictureInPicture)
                SettingsCardDivider()
                SettingsTileRow("Allow websites to get your theme data", symbol: "paintpalette.fill", tile: .purple, isOn: $store.settings.shareThemeWithWebsites)
                SettingsCardDivider()
                SettingsTileRow("Enable Boosts on websites you visit", symbol: "paintbrush.fill", tile: .purple, isOn: $store.settings.boostsEnabled)
            }
            .padding(.top, 9)
            HStack(spacing: 8) {
                Button("More Settings…") { actions.openURL("chrome://settings") }
                ResetTranslatedSitesButton(reset: actions.resetTranslatedSitePrompts)
                Spacer(minLength: 0)
                Button("Export Data") { SidebarExport.runDataExport(store, in: NSApp.keyWindow) }
            }
            .padding(.top, 14)
            Button("All Cra Settings…", action: showAll)
                .help("Every setting Cra has, in its full Settings window")
                .padding(.top, 10)
        }
    }
}
