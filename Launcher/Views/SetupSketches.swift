import SwiftUI
import LauncherCore

/// The three set-up steps. The first launch and "How to use" both show these, so
/// people find the same steps again. In the words iOS uses (checked on iOS 26.5).
enum SetupSteps {
    static let title = "Set up in 3 steps"
    static let apps = "Choose your apps"
    static let theme = "Pick black or white"
    static let widget = "Add to your home screen"

    static func themeText(_ theme: LauncherSettings.Theme) -> String {
        "Then set a wallpaper to match. Touch and hold the home screen. Tap Edit › Edit Wallpaper, then tap Color twice and pick \(theme.name)."
    }

    static var widgetText: String {
        "Touch and hold the home screen. Tap Edit › Add Widget, search for \(Bundle.main.displayName) and swipe to the large size."
    }
}

extension LauncherSettings.Theme {
    /// For use in a sentence.
    var name: String {
        switch self { case .black: "black"; case .white: "white" }
    }
}

/// A phone outline with a plain screen in the theme's colour.
struct PhoneSketch<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 12).fill(palette.background)
            RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.6), lineWidth: 1.5)
            content.padding(.top, 14).padding(.horizontal, 8)
        }
        .frame(width: 70, height: 140)
        .accessibilityHidden(true)
    }
}

/// The widget: lines of "text", centred as they are by default.
struct WidgetSketch: View {
    let rows: Int
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 5) {
            ForEach(0..<rows, id: \.self) { i in
                Capsule().fill(palette.foreground.opacity(0.85))
                    .frame(width: [30, 22, 26, 18, 28, 20, 24][i % 7], height: 3)
            }
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.45), lineWidth: 1))
    }
}

/// The list of common apps, some of them ticked.
struct ChecklistSketch: View {
    @Environment(\.palette) private var palette
    private let rows: [(on: Bool, width: CGFloat)] = [(true, 30), (true, 22), (false, 27), (true, 25), (false, 18)]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(rows.indices, id: \.self) { i in
                HStack(spacing: 6) {
                    Image(systemName: rows[i].on ? "checkmark.circle.fill" : "circle").font(.system(size: 11))
                    Capsule().frame(width: rows[i].width, height: 3)
                }
                .foregroundStyle(rows[i].on ? palette.foreground : palette.secondary)
            }
        }
        .padding(.top, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
