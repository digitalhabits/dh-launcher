import SwiftUI
import UIKit
import WidgetKit
import LauncherCore

/// App-wide state: the item list, settings, and what the root screen shows.
/// Every mutation saves to the shared store and reloads the widget.
@MainActor
@Observable
final class LauncherModel {
    enum Phase: Equatable {
        /// Normal UI: the drawer and its sheets.
        case drawer
        /// Handing off to another app: a plain screen in the theme's colour only.
        case forwarding
        /// The target refused to open.
        case failed(LauncherItem)
    }

    private(set) var items: [LauncherItem]
    private(set) var settings: LauncherSettings
    var phase: Phase = .drawer
    /// The sheet shown over the drawer, if any.
    var sheet: Sheet?
    /// The first-launch page to show in place of the drawer. Only for new installs.
    private(set) var onboardingPage: Onboarding.Page?

    private let store: LauncherStore
    private let pinger = UsagePinger()
    private let onboarding = Onboarding()

    init(store: LauncherStore = .shared()) {
        self.store = store
        self.items = store.loadItems()
        self.settings = store.loadSettings()
        if !store.hasSavedItems {
            onboarding.start()
            items = Self.starterItems
            persistItems()
        }
        onboardingPage = onboarding.page
    }

    // MARK: First launch

    /// The welcome's Continue. The usage count waits for this on a new install.
    func acceptEula() {
        onboarding.acceptEula()
        onboardingPage = onboarding.page
        sendUsagePing()
    }

    func finishOnboarding() {
        onboarding.finish()
        onboardingPage = nil
    }

    private func sendUsagePing() {
        guard onboardingPage != .welcome else { return }
        pinger.sendIfDue(enabled: settings.usagePing)
    }

    /// What a fresh install starts with: the four apps most people need from
    /// the home screen. Messages, Maps and Calendar were confirmed to open on the
    /// iOS 26.5 simulator; the simulator has no Phone app, so `mobilephone://`
    /// is unverified there.
    static var starterItems: [LauncherItem] {
        [
            LauncherItem(name: "Messages", target: .urlScheme("sms:")),
            LauncherItem(name: "Phone", target: .urlScheme("mobilephone://")),
            LauncherItem(name: "Maps", target: .urlScheme("maps://")),
            LauncherItem(name: "Calendar", target: .urlScheme("calshow://")),
        ]
    }

    // MARK: Launching

    /// Entry point for every incoming URL (widget taps, simctl openurl).
    func handle(url: URL) {
        guard let id = LaunchRouter.parse(url) else {
            showDrawer()
            return
        }
        // Re-read from disk: the widget may have been tapped long after this
        // process loaded, and another process (none today) could have edited.
        reload()
        guard let item = items.first(where: { $0.id == id }) else {
            showDrawer()
            return
        }
        launch(item)
    }

    func launch(_ item: LauncherItem) {
        sheet = nil
        guard let destination = LaunchRouter.destination(for: item.target) else {
            phase = .failed(item)
            return
        }
        phase = .forwarding
        UIApplication.shared.open(destination, options: [:]) { [weak self] success in
            guard let self else { return }
            if success {
                self.scheduleForwardingFallback()
            } else {
                self.phase = .failed(item)
            }
        }
    }

    /// If the hand-off reported success but we are still frontmost after a
    /// moment (nothing visible opened), don't leave the user on an empty screen.
    private func scheduleForwardingFallback() {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, self.phase == .forwarding,
                  UIApplication.shared.applicationState == .active else { return }
            self.showDrawer()
        }
    }

    /// Called when the scene comes to the front (opened, or a widget tap).
    func didBecomeActive() {
        sendUsagePing()
    }

    /// Called when the scene goes to the background: whatever we were doing,
    /// the next time the user sees the app it should be the drawer.
    func didEnterBackground() {
        if phase == .forwarding { showDrawer() }
    }

    func showDrawer() {
        phase = .drawer
    }

    /// From the failure screen: back to the drawer with a sheet open.
    func recover(showing sheet: Sheet) {
        showDrawer()
        self.sheet = sheet
    }

    // MARK: Editing

    func reload() {
        items = store.loadItems()
        settings = store.loadSettings()
    }

    func add(_ item: LauncherItem) {
        items.append(item)
        persistItems()
    }

    func add(contentsOf newItems: [LauncherItem]) {
        guard !newItems.isEmpty else { return }
        items.append(contentsOf: newItems)
        persistItems()
    }

    func update(_ item: LauncherItem) {
        guard let i = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[i] = item
        persistItems()
    }

    func delete(id: UUID) {
        items.removeAll { $0.id == id }
        persistItems()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
        persistItems()
    }


    func updateSettings(_ change: (inout LauncherSettings) -> Void) {
        let pingWasOn = settings.usagePing
        change(&settings)
        store.saveSettings(settings)
        WidgetCenter.shared.reloadAllTimelines()
        if settings.usagePing && !pingWasOn { sendUsagePing() }
    }

    func item(id: UUID) -> LauncherItem? {
        items.first { $0.id == id }
    }

    private func persistItems() {
        store.saveItems(items)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// Sheets presented over the drawer.
enum Sheet: Identifiable, Hashable {
    case add
    case pickApps
    case edit(UUID)
    case settings
    case setupGuide
    case shortcutGuide(appName: String)

    var id: String {
        switch self {
        case .add: "add"
        case .pickApps: "pick"
        case .edit(let id): "edit-\(id)"
        case .settings: "settings"
        case .setupGuide: "setup"
        case .shortcutGuide(let name): "shortcut-\(name)"
        }
    }
}
