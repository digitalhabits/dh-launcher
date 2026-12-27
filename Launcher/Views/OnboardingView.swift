import SwiftUI
import LauncherCore

/// Shown to new installs, before their list: the welcome, then three set-up steps.
struct OnboardingView: View {
    let page: Onboarding.Page

    var body: some View {
        switch page {
        case .welcome: WelcomeView()
        case .setup: SetupStepsView()
        }
    }
}

// MARK: Welcome

/// What the app does, what we count, who makes it, and the End User License
/// Agreement. Follows the welcome in Digital Habits: Focus (WelcomeView.swift
/// there), so change the shared wording together.
private struct WelcomeView: View {
    @Environment(LauncherModel.self) private var model
    @Environment(\.palette) private var palette
    @State private var agrees = false
    @State private var showsCounting = false

    var body: some View {
        let s = model.settings
        OnboardingPage {
            VStack(alignment: .leading, spacing: gap(20)) {
                // The icon beside a two-line name, like the set-up screen in Focus
                HStack(spacing: gap(14)) {
                    IconMark()
                    VStack(alignment: .leading, spacing: 0) {
                        Text("DIGITAL HABITS")
                            .font(s.font(size: 13, weight: .semibold))
                            .tracking(gap(0.8))
                            .padding(.leading, gap(2))
                        Text("Launcher")
                            .font(s.font(size: 42, weight: .medium))
                            .tracking(gap(-1))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Digital Habits Launcher")
                    .accessibilityAddTraits(.isHeader)
                }
                Text("Your apps as a short list of words, so opening one is a choice, not a reflex.")
                    .font(s.font(size: 18))
                    .lineSpacing(gap(4))
            }

            VStack(alignment: .leading, spacing: gap(8)) {
                heading("Private by design")
                Text("We collect no personal data. Your list stays on your \(Device.name). We only count how many people use Launcher.")
                    .foregroundStyle(palette.quiet)
                Button { withAnimation { showsCounting.toggle() } } label: {
                    HStack(spacing: gap(8)) {
                        Text("How we count").font(s.font(size: 16, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.quiet)
                            .rotationEffect(.degrees(showsCounting ? 90 : 0))
                    }
                    .frame(minHeight: 32)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(showsCounting ? "Expanded" : "Collapsed")
                .accessibilityIdentifier("welcome.counting")
                if showsCounting {
                    LinkedText("At most once a day, on a day you use it, Launcher sends one anonymous count with a random ID that changes every month. You can turn it off in Settings. [Privacy Policy](https://digitalhabits.org/privacy-policy#usage-count)")
                        .foregroundStyle(palette.quiet)
                }
            }
            .font(s.font(size: 16))
            .lineSpacing(gap(3))
            .padding(gap(18))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 18))

            VStack(alignment: .leading, spacing: gap(8)) {
                heading("Who makes Launcher")
                LinkedText("[Centre for Digital Habits](https://digitalhabits.org) is a not-for-profit creating digital focus tools in collaboration with researchers at the universities of Oxford, Copenhagen and Maastricht. [View the source code on GitHub](https://github.com/digitalhabits/dh-launcher).")
                    .font(s.font(size: 15))
                    .lineSpacing(gap(3))
                    .foregroundStyle(palette.quiet)
            }
            .padding(.horizontal, gap(18))
        } footer: {
            HStack(spacing: gap(10)) {
                Button { agrees.toggle() } label: {
                    Image(systemName: agrees ? "checkmark.square.fill" : "square")
                        .font(.system(size: 30, weight: .light))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("I agree to the End User License Agreement")
                .accessibilityAddTraits(agrees ? .isSelected : [])
                .accessibilityIdentifier("welcome.agree")
                LinkedText("I agree to the [End User License Agreement](https://digitalhabits.org/eula)")
                    .font(s.font(size: 16))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture { agrees.toggle() }
            }
            BigButton(title: "Continue") { model.acceptEula() }
                .disabled(!agrees)
                .accessibilityIdentifier("welcome.continue")
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(model.settings.font(size: 17, weight: .semibold))
            .foregroundStyle(palette.foreground)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: Set up in 3 steps

/// The page stays until Done, because steps 2 and 3 happen on the home screen.
private struct SetupStepsView: View {
    @Environment(LauncherModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        let s = model.settings
        OnboardingPage {
            Text("Set up in 3 steps")
                .font(s.font(size: 33, weight: .medium))
                .accessibilityAddTraits(.isHeader)

            step(1, "Choose your apps", listText) {
                PhoneSketch { ChecklistSketch() }
            } extra: {
                Button("Choose apps") { model.sheet = .pickApps }
                    .buttonStyle(PillStyle(selected: false))
                    .accessibilityIdentifier("setup.chooseApps")
            }
            step(2, "Pick black or white", "Then set a wallpaper to match. \(WallpaperSteps.text(s.theme))") {
                PhoneSketch { EmptyView() }
            } extra: {
                HStack(spacing: gap(8)) {
                    themeButton("Black", .black)
                    themeButton("White", .white)
                }
            }
            step(3, "Add the large widget", "Touch and hold the home screen. Tap Edit › Add Widget, search for \(Bundle.main.displayName) and swipe to the large size.") {
                PhoneSketch { WidgetSketch(rows: 4) }
            } extra: { EmptyView() }
        } footer: {
            BigButton(title: "Done") { model.finishOnboarding() }
                .accessibilityIdentifier("setup.done")
            Text("You can find this again under “how to use”.")
                .font(s.font(size: 14))
                .foregroundStyle(palette.quiet)
        }
    }

    /// Names the apps in the list, or counts them once it is long.
    private var listText: String {
        let names = model.items.map(\.name)
        if names.isEmpty { return "Your list is empty. Add the apps you want." }
        let list = names.count > 5 ? "\(names.count) apps" : names.formatted(.list(type: .and).locale(Locale(identifier: "en_GB")))
        let isStarter = names == LauncherModel.starterItems.map(\.name)
        return "\(isStarter ? "By default, your list has" : "Your list has") \(list). Add or remove apps as you like."
    }

    private func themeButton(_ title: String, _ theme: LauncherSettings.Theme) -> some View {
        let selected = model.settings.theme == theme
        return Button { model.updateSettings { $0.theme = theme } } label: {
            HStack(spacing: gap(8)) {
                Circle().fill(Palette(theme).background)
                    .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                    .frame(width: 14, height: 14)
                Text(title)
            }
        }
        .buttonStyle(PillStyle(selected: selected))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("setup.theme.\(theme.rawValue)")
    }

    private func step<Art: View, Extra: View>(_ n: Int, _ title: String, _ text: String,
                                              @ViewBuilder art: () -> Art, @ViewBuilder extra: () -> Extra) -> some View {
        let s = model.settings
        return HStack(alignment: .top, spacing: gap(18)) {
            art()
            VStack(alignment: .leading, spacing: gap(6)) {
                Text("\(Text("\(n)").foregroundStyle(palette.quiet))  \(title)")
                    .font(s.font(size: 17, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .font(s.font(size: 15))
                    .lineSpacing(gap(3))
                    .foregroundStyle(palette.quiet)
                extra().padding(.top, gap(6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: Pieces

/// A gap sized for iPhone; larger on iPad, where the text is drawn larger too.
@MainActor private func gap(_ points: CGFloat) -> CGFloat { points * LauncherSettings.screenScale }

private enum Device {
    @MainActor static var name: String { UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone" }
}

/// Scrolling content over a footer that stays in view.
private struct OnboardingPage<Content: View, Footer: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer
    @Environment(\.palette) private var palette
    private let maxWidth = 620 * LauncherSettings.screenScale

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: gap(32)) { content }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, gap(24))
                .padding(.top, gap(36))
                .padding(.bottom, gap(24))
                .frame(maxWidth: maxWidth)
                .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: gap(12)) { footer }
                .padding(.horizontal, gap(24))
                .padding(.vertical, gap(14))
                .frame(maxWidth: maxWidth)
                .frame(maxWidth: .infinity)
                .background(palette.background.ignoresSafeArea())
                .overlay(alignment: .top) { palette.secondary.opacity(0.25).frame(height: 1) }
        }
        .foregroundStyle(palette.foreground)
        .tint(palette.foreground)
        .background(palette.background.ignoresSafeArea())
    }
}

/// Text whose Markdown links are underlined: the app has no accent colour to mark them.
private struct LinkedText: View {
    private let text: AttributedString

    init(_ markdown: String) {
        var text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
        for run in text.runs where run.link != nil { text[run.range].underlineStyle = .single }
        self.text = text
    }

    var body: some View { Text(text) }
}

/// The app icon's four lines (design/app-icon/launcher-app-icon.svg), in the theme's colours.
private struct IconMark: View {
    @Environment(\.palette) private var palette
    private let size = 62 * LauncherSettings.screenScale

    var body: some View {
        VStack(spacing: size * 78 / 1024) {
            ForEach([480, 344, 422, 276], id: \.self) { width in
                Capsule().frame(width: size * CGFloat(width) / 1024, height: size * 64 / 1024)
            }
        }
        .foregroundStyle(palette.foreground)
        .frame(width: size, height: size)
        .background(palette.card, in: RoundedRectangle(cornerRadius: size * 0.225))
        .accessibilityHidden(true)
    }
}

private struct BigButton: View {
    let title: String
    let action: () -> Void
    @Environment(LauncherModel.self) private var model
    @Environment(\.palette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(model.settings.font(size: 17, weight: .semibold))
                .foregroundStyle(isEnabled ? palette.background : palette.quiet)
                .frame(maxWidth: .infinity)
                .padding(.vertical, gap(15))
                .background(isEnabled ? palette.foreground : palette.card, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct PillStyle: ButtonStyle {
    let selected: Bool
    @Environment(LauncherModel.self) private var model
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(model.settings.font(size: 15, weight: .medium))
            .foregroundStyle(palette.foreground)
            .padding(.horizontal, gap(16))
            .frame(minHeight: 44)
            .overlay(Capsule().strokeBorder(selected ? palette.foreground : palette.secondary.opacity(0.6), lineWidth: selected ? 2 : 1))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
