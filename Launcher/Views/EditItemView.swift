import SwiftUI
import LauncherCore

/// Edit one item: its name, and what it opens. Choosing something else to open
/// fills in the new name and target and comes back here; nothing changes until
/// Save, and the item keeps its spot on the widget. The raw link is still there
/// under "Edit the link yourself" for people who know it.
struct EditItemView: View {
    @Environment(LauncherModel.self) private var model
    @State private var draft: LauncherItem
    @State private var kind: Kind
    @State private var value: String
    @State private var showLink = false
    @State private var confirmDelete = false
    private let catalog = AppCatalog.bundled()

    enum Kind: String, CaseIterable, Identifiable {
        case scheme = "App link", shortcut = "Shortcut", web = "Web address"
        var id: String { rawValue }
    }

    init(item: LauncherItem) {
        _draft = State(initialValue: item)
        switch item.target {
        case .urlScheme(let s): _kind = State(initialValue: .scheme); _value = State(initialValue: s)
        case .shortcut(let n): _kind = State(initialValue: .shortcut); _value = State(initialValue: n)
        case .web(let u): _kind = State(initialValue: .web); _value = State(initialValue: u.absoluteString)
        }
    }

    private var target: LaunchTarget? {
        let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
        switch kind {
        case .scheme:
            return LaunchRouter.destination(for: .urlScheme(v)) == nil ? nil : .urlScheme(v)
        case .shortcut:
            return v.isEmpty ? nil : .shortcut(name: v)
        case .web:
            guard let url = URL(string: v), LaunchRouter.destination(for: .web(url)) != nil, url.host != nil else { return nil }
            return .web(url)
        }
    }

    /// What the item opens, in plain words.
    private var opensDescription: String {
        switch target {
        case .urlScheme(let s):
            if let entry = catalog.first(where: { $0.scheme.lowercased() == s.lowercased() }) { return entry.name }
            return "An app link (\(s))"
        case .shortcut(let n): return "Your Shortcut “\(n)”"
        case .web(let u): return u.host ?? u.absoluteString
        case nil: return "Nothing yet"
        }
    }

    var body: some View {
        Form {
            Section("Name") {
                TextField("Name", text: $draft.name)
                    .textInputAutocapitalization(.never)
                    .accessibilityIdentifier("edit.name")
            }

            Section {
                LabeledContent("Opens", value: opensDescription)
                    .accessibilityIdentifier("edit.opens")
                TestLaunchButton(title: "Test it", target: target)
                    .accessibilityIdentifier("edit.test")
            } footer: {
                Text("Test opens it now, the way a tap on your widget does.")
            }

            Section {
                NavigationLink("A common app") { ReplaceWithCatalogView(onPick: replace) }
                    .accessibilityIdentifier("edit.replace.catalog")
                NavigationLink("Any app, with a Shortcut") {
                    ReplaceWithShortcutView(kind: .app, onPick: replace)
                }
                NavigationLink("A website, with a Shortcut") {
                    ReplaceWithShortcutView(kind: .website, onPick: replace)
                }
            } header: {
                Text("Open something else")
            } footer: {
                Text("It stays in the same place on your widget.")
            }

            Section {
                DisclosureGroup("Edit the link yourself", isExpanded: $showLink) {
                    Picker("Opens via", selection: $kind) {
                        // Web addresses only for items saved by older versions; new ones use a Shortcut.
                        ForEach(Kind.allCases.filter { $0 != .web || kind == .web }) { Text($0.rawValue).tag($0) }
                    }
                    TextField(placeholder, text: $value)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("edit.value")
                    if target == nil {
                        Text("Enter a valid \(kind.rawValue.lowercased()).").font(.footnote).foregroundStyle(.red)
                    }
                }
            }

            Section {
                Button("Remove from widget", role: .destructive) { confirmDelete = true }
            }
        }
        .navigationTitle("Edit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { model.sheet = nil }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    guard let target else { return }
                    draft.target = target
                    draft.name = draft.name.trimmingCharacters(in: .whitespaces)
                    model.update(draft)
                    model.sheet = nil
                }
                .disabled(target == nil || draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityIdentifier("edit.save")
            }
        }
        .confirmationDialog("Remove \(draft.name)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                model.delete(id: draft.id)
                model.sheet = nil
            }
        } message: {
            Text("It leaves your widget. The app itself stays on your iPhone.")
        }
    }

    /// Fill in a new name and target. Saved only when the person taps Save.
    private func replace(_ new: LauncherItem) {
        draft.name = new.name
        switch new.target {
        case .urlScheme(let s): kind = .scheme; value = s
        case .shortcut(let n): kind = .shortcut; value = n
        case .web(let u): kind = .web; value = u.absoluteString
        }
    }

    private var placeholder: String {
        switch kind {
        case .scheme: "spotify://"
        case .shortcut: "Open Spotify"
        case .web: "https://…"
        }
    }
}

/// Pick one common app to replace an item's target.
private struct ReplaceWithCatalogView: View {
    let onPick: (LauncherItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    private let catalog = AppCatalog.bundled()

    var body: some View {
        List(AppCatalog.search(catalog, query: query)) { entry in
            Button(entry.name) {
                onPick(LauncherItem(name: entry.name, target: .urlScheme(entry.scheme)))
                dismiss()
            }
                .foregroundStyle(.primary)
                .accessibilityIdentifier("replace.\(entry.name)")
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle("Pick an app")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The Shortcut guide, opened from Edit: "Use" fills in the item and goes back to Edit.
private struct ReplaceWithShortcutView: View {
    let kind: ShortcutKind
    let onPick: (LauncherItem) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ShortcutGuideView(kind: kind, name: "", saveVerb: "Use") { new in
            onPick(new)
            dismiss()
        }
    }
}
