import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ThemeView: View {
    @Bindable var settings: AppSettings
    @State private var manager = ThemeManager.shared
    @Environment(\.colorScheme) private var colorScheme

    @State private var selection: String = ""
    @State private var isSyncingSelection: Bool = false
    @State private var theme: Theme = Theme()
    @State private var isBundled: Bool = false
    @State private var errorMessage: String?

    var body: some View {
        HStack(spacing: 0) {
            ThemeListView(
                manager: manager,
                selection: $selection,
                onThemeReloaded: { name in
                    loadTheme(named: name)
                }
            )
            .frame(width: 190)

            Divider()

            ThemeEditorView(theme: editableThemeBinding, isBundled: isBundled)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .frame(minWidth: 420, maxWidth: .infinity)
        }
        .background(Color(nsColor: .textBackgroundColor))
        .clipShape(.rect(cornerRadius: 7))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(Color(nsColor: .separatorColor))
        )
        .onAppear {
            selectDefaultTheme()
        }
        .onChange(of: settings.appearanceMode) {
            selectDefaultTheme()
        }
        .onChange(of: colorScheme) {
            selectDefaultTheme()
        }
        .onChange(of: selection) { _, newValue in
            guard !newValue.isEmpty else { return }
            if isSyncingSelection {
                isSyncingSelection = false
                loadTheme(named: newValue)
            } else {
                applySelection(named: newValue)
            }
        }
        .alert(
            "Theme Error",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var editableThemeBinding: Binding<Theme> {
        Binding(
            get: { theme },
            set: { newValue in
                theme = newValue
                guard !selection.isEmpty else { return }
                do {
                    try manager.save(theme: newValue, name: selection)
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        )
    }

    private var currentSystemIsDark: Bool {
        colorScheme == .dark
    }

    private func selectDefaultTheme() {
        let resolved = manager.resolvedThemeName(inDarkMode: currentSystemIsDark, settings: settings)
        if selection == resolved {
            loadTheme(named: resolved)
        } else {
            isSyncingSelection = true
            selection = resolved
        }
    }

    private func applySelection(named name: String) {
        manager.selectTheme(named: name, inDarkMode: currentSystemIsDark, settings: settings)
        loadTheme(named: name)
    }

    private func loadTheme(named name: String) {
        isBundled = manager.state(of: name)?.isBundled == true
        theme = manager.theme(named: name)
    }
}

private struct ThemeListView: View {
    var manager: ThemeManager
    @Binding var selection: String
    var onThemeReloaded: (String) -> Void

    @State private var renamingTheme: String?
    @State private var renameDraft: String = ""
    @FocusState private var renameFieldFocused: Bool

    @State private var deletingItem: String?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $selection) {
                Section("Theme") {
                    ForEach(manager.themeNames, id: \.self) { name in
                        rowView(for: name)
                            .tag(name)
                    }
                }
                .listRowSeparator(.hidden)
            }
            .listStyle(.inset)
            .contextMenu(forSelectionType: String.self) { selections in
                if let target = selections.first {
                    menuItems(for: target, isContext: true)
                }
            }

            Divider()

            bottomAccessoryView
                .padding(6)
        }
        .confirmationDialog(
            "Are you sure you want to delete “\(deletingItem ?? "")”?",
            isPresented: Binding(
                get: { deletingItem != nil },
                set: { if !$0 { deletingItem = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let name = deletingItem {
                Button("Delete", role: .destructive) {
                    do {
                        try manager.remove(themeNamed: name)
                        if selection == name {
                            selection = manager.themeNames.first ?? "Classic"
                        }
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                    deletingItem = nil
                }
            }
            Button("Cancel", role: .cancel) {
                deletingItem = nil
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .alert(
            "Theme Error",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func rowView(for name: String) -> some View {
        if renamingTheme == name {
            TextField("", text: $renameDraft)
                .textFieldStyle(.plain)
                .focused($renameFieldFocused)
                .onAppear {
                    renameFieldFocused = true
                }
                .onSubmit {
                    commitRename(oldName: name)
                }
                .onExitCommand {
                    renamingTheme = nil
                }
                .onChange(of: renameFieldFocused) { _, focused in
                    if !focused, renamingTheme == name {
                        commitRename(oldName: name)
                    }
                }
        } else {
            Text(name)
                .lineLimit(1)
        }
    }

    private var bottomAccessoryView: some View {
        HStack(spacing: 4) {
            Button {
                do {
                    let created = try manager.createUntitledTheme()
                    selection = created
                } catch {
                    errorMessage = error.localizedDescription
                }
            } label: {
                Label("Add", systemImage: "plus")
                    .frame(width: 16, height: 16)
            }
            .help("Add new theme")
            .labelStyle(.iconOnly)

            Button {
                deletingItem = selection
            } label: {
                Label("Delete", systemImage: "minus")
                    .frame(width: 16, height: 16)
            }
            .help("Delete selected theme")
            .labelStyle(.iconOnly)
            .disabled(manager.state(of: selection)?.isBundled != false)

            Spacer()

            Menu {
                menuItems(for: selection, isContext: false)
            } label: {
                Label("Actions", systemImage: "ellipsis")
                    .symbolVariant(.circle)
                    .labelStyle(.iconOnly)
            }
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .buttonStyle(.borderless)
    }

    @ViewBuilder
    private func menuItems(for target: String, isContext: Bool) -> some View {
        if let state = manager.state(of: target) {
            themeActionMenuItems(for: state, isContext: isContext)
        }

        if !isContext {
            Divider()
            globalThemeMenuItems()
        }
    }

    @ViewBuilder
    private func themeActionMenuItems(for state: ThemeState, isContext: Bool) -> some View {
        Button(
            isContext ? "Duplicate" : "Duplicate “\(state.name)”",
            systemImage: "plus.square.on.square"
        ) {
            duplicateTheme(named: state.name)
        }

        Button(
            isContext ? "Rename" : "Rename “\(state.name)”",
            systemImage: "pencil"
        ) {
            beginRename(name: state.name)
        }
        .disabled(state.isBundled)

        Button(
            isContext ? "Restore" : "Restore “\(state.name)”",
            systemImage: "arrow.clockwise"
        ) {
            restoreTheme(named: state.name)
        }
        .disabled(!state.isRestorable)

        if isContext {
            Button("Delete", systemImage: "trash") {
                deletingItem = state.name
            }
            .disabled(state.isBundled)
        }

        Button(
            isContext ? "Export…" : "Export “\(state.name)”…",
            systemImage: "square.and.arrow.up"
        ) {
            exportTheme(named: state.name)
        }
        .disabled(!state.isCustomized)

        Button(
            isContext ? "Reveal in Finder" : "Reveal “\(state.name)” in Finder",
            systemImage: "finder"
        ) {
            if let url = manager.userThemeFileURL(for: state.name) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
        .disabled(!state.isCustomized)
    }

    @ViewBuilder
    private func globalThemeMenuItems() -> some View {
        Button("Import…", systemImage: "square.and.arrow.down") {
            importThemesFromPanel()
        }

        Button("Reload All Themes", systemImage: "arrow.clockwise") {
            manager.reloadThemes()
            if !selection.isEmpty {
                onThemeReloaded(selection)
            }
        }
    }

    private func duplicateTheme(named name: String) {
        do {
            let copyName = try manager.duplicate(themeNamed: name)
            selection = copyName
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func restoreTheme(named name: String) {
        do {
            try manager.restore(themeNamed: name)
            if selection == name {
                onThemeReloaded(name)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func beginRename(name: String) {
        selection = name
        renameDraft = name
        renamingTheme = name
    }

    private func commitRename(oldName: String) {
        let draft = renameDraft
        renamingTheme = nil
        do {
            let renamed = try manager.rename(themeNamed: oldName, to: draft)
            selection = renamed
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func exportTheme(named name: String) {
        guard let sourceURL = manager.userThemeFileURL(for: name) else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(name).theme"
        panel.allowedContentTypes = [UTType(filenameExtension: "theme") ?? .json]
        guard panel.runModal() == .OK, let destinationURL = panel.url else { return }
        do {
            let data = try Data(contentsOf: sourceURL)
            try data.write(to: destinationURL, options: .atomic)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func importThemesFromPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [UTType(filenameExtension: "theme") ?? .json]
        guard panel.runModal() == .OK else { return }
        var failures: [String] = []
        for url in panel.urls {
            do {
                let imported = try manager.importTheme(from: url, overwrite: false)
                selection = imported
            } catch {
                failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
            }
        }
        if !failures.isEmpty {
            errorMessage = failures.joined(separator: "\n")
        }
    }
}

private struct ThemeEditorView: View {
    @Binding var theme: Theme
    var isBundled: Bool

    @State private var isMetadataPresenting = false

    var body: some View {
        Grid(alignment: .trailingFirstTextBaseline, verticalSpacing: 4) {
            GridRow {
                VStack(alignment: .trailing, spacing: 4) {
                    ColorPicker("Text:", selection: $theme.text.colorBinding, supportsOpacity: false)
                    ColorPicker("Invisibles:", selection: $theme.invisibles.colorBinding)
                    SystemColorPicker(
                        "Cursor:",
                        selection: $theme.insertionPoint,
                        systemColor: Color(nsColor: .textInsertionPointColor),
                        supportsOpacity: false
                    )
                }

                VStack(alignment: .trailing, spacing: 4) {
                    ColorPicker("Background:", selection: $theme.background.colorBinding, supportsOpacity: false)
                    ColorPicker("Current Line:", selection: $theme.lineHighlight.colorBinding)
                    SystemColorPicker(
                        "Selection:",
                        selection: $theme.selection,
                        systemColor: Color(nsColor: theme.selection.resolvedColor(
                            systemColor: .selectedTextBackgroundColor,
                            forDark: theme.isDarkTheme
                        )),
                        supportsOpacity: false
                    )
                    SystemColorPicker(
                        "Highlight:",
                        selection: $theme.highlight,
                        systemColor: .accentColor,
                        supportsOpacity: false
                    )
                }
            }

            GridRow {
                Text("Syntax")
                    .fontWeight(.bold)
                    .padding(.top, 4)
                    .gridCellColumns(2)
                    .gridCellAnchor(.leading)
            }

            GridRow {
                VStack(alignment: .trailing, spacing: 4) {
                    ColorPicker("Keywords:", selection: $theme.keywords.colorBinding)
                    ColorPicker("Commands:", selection: $theme.commands.colorBinding)
                    ColorPicker("Types:", selection: $theme.types.colorBinding)
                    ColorPicker("Attributes:", selection: $theme.attributes.colorBinding)
                    ColorPicker("Variables:", selection: $theme.variables.colorBinding)
                }

                VStack(alignment: .trailing, spacing: 4) {
                    ColorPicker("Values:", selection: $theme.values.colorBinding)
                    ColorPicker("Numbers:", selection: $theme.numbers.colorBinding)
                    ColorPicker("Strings:", selection: $theme.strings.colorBinding)
                    ColorPicker("Characters:", selection: $theme.characters.colorBinding)
                    ColorPicker("Comments:", selection: $theme.comments.colorBinding)
                }
            }

            HStack {
                Spacer()
                Button("Show theme file information", systemImage: "info") {
                    isMetadataPresenting.toggle()
                }
                .symbolVariant(.circle)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .help("Show theme file information")
                .popover(isPresented: $isMetadataPresenting, arrowEdge: .trailing) {
                    ThemeMetadataView(
                        metadata: Binding(
                            get: { theme.metadata ?? Theme.Metadata() },
                            set: { theme.metadata = $0 }
                        ),
                        isEditable: !isBundled
                    )
                    .padding(12)
                }
            }
            .padding(.top, 2)
        }
    }
}

private struct SystemColorPicker: View {
    var title: String
    @Binding var selection: Theme.SystemDefaultStyle
    var systemColor: Color
    var supportsOpacity: Bool

    init(
        _ title: String,
        selection: Binding<Theme.SystemDefaultStyle>,
        systemColor: Color,
        supportsOpacity: Bool = true
    ) {
        self.title = title
        self._selection = selection
        self.systemColor = systemColor
        self.supportsOpacity = supportsOpacity
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            ColorPicker(
                title,
                selection: selection.usesSystemSetting ? .constant(systemColor) : $selection.colorBinding,
                supportsOpacity: supportsOpacity
            )
            .disabled(selection.usesSystemSetting)

            Toggle("Use system color", isOn: $selection.usesSystemSetting)
                .controlSize(.small)
        }
    }
}

private struct ThemeMetadataView: View {
    @Binding var metadata: Theme.Metadata
    var isEditable: Bool

    var body: some View {
        Form {
            itemView("Author", text: $metadata.author)
            itemView("URL", text: $metadata.distributionURL)
            itemView("License", text: $metadata.license)
            itemView("Description", text: $metadata.description)
                .lineLimit(2...5)
        }
        .textFieldStyle(.plain)
        .controlSize(.small)
        .frame(width: 280, alignment: .leading)
    }

    @ViewBuilder
    private func itemView(_ title: String, text: Binding<String?>) -> some View {
        if isEditable {
            TextField(
                title,
                text: Binding(
                    get: { text.wrappedValue ?? "" },
                    set: { text.wrappedValue = $0.isEmpty ? nil : $0 }
                ),
                prompt: Text("Not defined"),
                axis: .vertical
            )
        } else {
            LabeledContent(title) {
                Text(text.wrappedValue ?? "")
                    .textSelection(.enabled)
            }
        }
    }
}

private extension Theme.Style {
    var colorBinding: Color {
        get { Color(nsColor: color) }
        set { colorHex = NSColor(newValue).hexStringWithOptionalAlpha }
    }
}

private extension Theme.SystemDefaultStyle {
    var colorBinding: Color {
        get { Color(nsColor: color) }
        set { colorHex = NSColor(newValue).hexStringWithOptionalAlpha }
    }
}
