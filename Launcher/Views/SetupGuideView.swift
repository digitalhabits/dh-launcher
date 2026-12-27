import SwiftUI

/// "How to use": the same three steps as the first launch, then how to clear the
/// rest of the home screen.
struct SetupGuideView: View {
    private let name = Bundle.main.displayName
    @Environment(LauncherModel.self) private var model

    var body: some View {
        let theme = model.settings.theme
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text(SetupSteps.title).font(.title3.weight(.semibold))
                GuideStep(title: "1. \(SetupSteps.apps)",
                          text: "In \(name), tap change apps and tick the ones you want.") {
                    PhoneSketch { ChecklistSketch() }
                }
                GuideStep(title: "2. \(SetupSteps.theme)",
                          text: "Choose one under Settings › Theme. \(SetupSteps.themeText(theme))") {
                    PhoneSketch { EmptyView() }
                }
                GuideStep(title: "3. \(SetupSteps.widget)",
                          text: "\(SetupSteps.widgetText) Tap Add Widget, then drag it to the top.") {
                    PhoneSketch { WidgetSketch(rows: 4) }
                }
                Text("Is the widget grey? Your home screen icons are set to Clear or Tinted. Touch and hold the home screen, tap Edit › Customize, and choose Default or Dark.")
                    .font(.subheadline).foregroundStyle(.secondary)

                Divider()

                Text("Keep only the widget").font(.title3.weight(.semibold))
                Text("Optional: remove the other apps from your home screen. Touch and hold an icon, then tap Remove App › Remove from Home Screen. They stay installed, and you can still find them in the App Library or with Search.")
                    .foregroundStyle(.secondary)
                GuideStep(title: "Hide extra pages",
                          text: "Touch and hold the home screen, tap Edit › Edit Pages, and untick every page except the one with the widget. Unticked pages are hidden, not deleted.") {
                    PhoneSketch { WidgetSketch(rows: 7) }
                }
            }
            .padding(24)
        }
        .navigationTitle("How to use")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { DoneButton() }
    }
}

private struct GuideStep<Art: View>: View {
    let title: String
    let text: String
    @ViewBuilder let art: Art

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            art.frame(width: 74)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
