import SwiftUI

/// "How to use": making the widget the whole home screen (text plus simple
/// drawings), then how to use the app itself.
struct SetupGuideView: View {
    private let name = Bundle.main.displayName
    @Environment(LauncherModel.self) private var model

    var body: some View {
        let theme = model.settings.theme
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Make it your home screen").font(.title3.weight(.semibold))
                Text("iOS doesn't allow replacing the home screen, but you can get close: a plain \(theme.name) wallpaper, one page, and the \(name) widget on it.")
                    .foregroundStyle(.secondary)

                GuideStep(n: 1, title: "Set a plain \(theme.name) wallpaper",
                          text: "\(WallpaperSteps.text(theme)) The widget is \(theme.name) too; you can change that in Settings › Theme.") {
                    PhoneSketch { EmptyView() }
                }
                GuideStep(n: 2, title: "Add the large widget",
                          text: "Touch and hold an empty part of the home screen, tap Edit › Add Widget, search for \(name), swipe to the large size and tap Add Widget. Drag it to the top. Tap Done.") {
                    PhoneSketch { WidgetSketch(rows: 7) }
                }
                GuideStep(n: 3, title: "Move other apps to the App Library",
                          text: "Touch and hold each app icon, tap Remove App › Remove from Home Screen. The app stays installed. You can still open it from the App Library, or with Search on the home screen.") {
                    PhoneSketch { WidgetSketch(rows: 7) }
                }
                GuideStep(n: 4, title: "Remove extra pages",
                          text: "Touch and hold the home screen, tap Edit › Edit Pages, and untick every page except the one with the widget. Unticked pages are hidden, not deleted.") {
                    PhoneSketch { WidgetSketch(rows: 7) }
                }
                GuideStep(n: 5, title: "Keep \(name) one tap away",
                          text: "Put \(name) in the dock as the only icon. Open it to change which apps are on the widget. For any other app, tap Search on the home screen.") {
                    PhoneSketch(dockIcon: true) { WidgetSketch(rows: 7) }
                }

                Text("Is the widget grey? Your home screen icons are set to Clear or Tinted. Touch and hold the home screen, tap Edit › Customize, and choose Default or Dark.")
                    .font(.subheadline).foregroundStyle(.secondary)

                Divider()

                Text("Using \(name)").font(.title3.weight(.semibold))
                VStack(alignment: .leading, spacing: 14) {
                    UseTip(title: "Open an app", text: "Tap its name, on the widget or in \(name).")
                    UseTip(title: "Change the order", text: "In \(name), touch and hold a name and drag it up or down. The widget shows your apps from the top, as many as fit.")
                    UseTip(title: "Edit or remove an app", text: "Touch and hold its name. Removing an app only takes it off the widget; the app itself stays on your iPhone.")
                    UseTip(title: "Add apps", text: "Tap add app and tick the ones you want from the list of common apps.")
                }
                UseTip(title: "Add an app or website that isn't in the list", text: "Tap add app, then Add any app or Add a website. It takes a one-step Shortcut, and the guide shows each tap with a picture.")
            }
            .padding(24)
        }
        .navigationTitle("How to use")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { DoneButton() }
    }
}

private struct GuideStep<Art: View>: View {
    let n: Int
    let title: String
    let text: String
    @ViewBuilder let art: Art

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            art.frame(width: 74)
            VStack(alignment: .leading, spacing: 6) {
                Text("\(n). \(title)").font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

private struct UseTip: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}
