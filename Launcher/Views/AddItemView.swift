import SwiftUI
import LauncherCore

/// Change what is on the list: tick or untick common apps, or make a one-step Shortcut for any app or website.
struct AddItemView: View {
    @Environment(LauncherModel.self) private var model

    var body: some View {
        List {
            Section {
                NavigationLink("Pick from common apps") { CatalogPickerView() }
                NavigationLink("Add any app") { ShortcutGuideView(kind: .app, onSave: save) }
                NavigationLink("Add a website") { ShortcutGuideView(kind: .website, onSave: save) }
            } footer: {
                Text("iOS doesn't let apps see what's installed, so you choose what goes on your widget. Any app or website that isn't in the common list takes a one-step Shortcut, and \(Bundle.main.displayName) shows you how. To remove one of those, touch and hold its name in your list.")
            }
        }
        .navigationTitle("Change apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { DoneButton() }
    }

    private func save(_ item: LauncherItem) {
        model.add(item)
        model.sheet = nil
    }
}

/// Tick common apps to add them, untick to remove them. Each tap saves at once.
struct CatalogPickerView: View {
    @Environment(LauncherModel.self) private var model
    @State private var query = ""
    private let catalog = AppCatalog.bundled()

    var body: some View {
        let added = Set(model.items.compactMap { item -> String? in
            if case .urlScheme(let scheme) = item.target { return scheme.lowercased() }
            return nil
        })
        List {
            ForEach(AppCatalog.search(catalog, query: query)) { entry in
                let isAdded = added.contains(entry.scheme.lowercased())
                Button {
                    if isAdded { remove(entry) } else { model.add(LauncherItem(name: entry.name, target: .urlScheme(entry.scheme))) }
                } label: {
                    HStack {
                        Image(systemName: isAdded ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isAdded ? Color.accentColor : Color.secondary)
                        Text(entry.name).foregroundStyle(.primary)
                    }
                }
                .accessibilityAddTraits(isAdded ? .isSelected : [])
                .accessibilityIdentifier("catalog.\(entry.name)")
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle("Pick apps")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { model.sheet = nil }
                    .accessibilityIdentifier("catalog.done")
            }
        }
        .safeAreaInset(edge: .bottom) {
            Text("New apps go at the end of your widget. If one doesn't open when you tap it, add it with a Shortcut instead.")
                .font(.footnote).foregroundStyle(.secondary)
                .padding().frame(maxWidth: .infinity).background(.bar)
        }
    }

    private func remove(_ entry: CatalogEntry) {
        for item in model.items {
            if case .urlScheme(let scheme) = item.target, scheme.lowercased() == entry.scheme.lowercased() {
                model.delete(id: item.id)
            }
        }
    }
}
