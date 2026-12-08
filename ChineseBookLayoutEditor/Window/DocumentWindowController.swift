import AppKit

@MainActor
final class DocumentWindowController: NSWindowController, NSToolbarDelegate, NSMenuItemValidation {
    private let splitViewController: MainSplitViewController
    private let ctexDocument: CtexDocument

    private enum ToolbarItemID {
        static let toggleSidebar = NSToolbarItem.Identifier("toggleSidebar")
        static let previewTrackingSeparator = NSToolbarItem.Identifier("previewTrackingSeparator")
        static let renderPreview = NSToolbarItem.Identifier("renderPreview")
        static let exportPDF = NSToolbarItem.Identifier("exportPDF")
        static let togglePreview = NSToolbarItem.Identifier("togglePreview")
    }

    init(document: CtexDocument) {
        self.ctexDocument = document
        self.splitViewController = MainSplitViewController(document: document)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 780, height: 480)
        window.title = document.displayName
        window.titlebarAppearsTransparent = false
        window.toolbarStyle = .unified
        window.center()

        super.init(window: window)

        window.contentViewController = splitViewController
        window.setFrameAutosaveName("ChineseBookLayoutEditorDocumentWindow")

        let toolbar = NSToolbar(identifier: "DocumentWindowToolbar")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        window.toolbar = toolbar

        updateWindowTitle()
        observeProjectRoot()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func windowTitle(forDocumentDisplayName displayName: String) -> String {
        if let projectName = ctexDocument.state.projectRootURL?.lastPathComponent, !projectName.isEmpty {
            return projectName
        }
        return displayName
    }

    private func updateWindowTitle() {
        synchronizeWindowTitleWithDocumentName()
        if ctexDocument.state.projectRootURL != nil {
            window?.subtitle = ctexDocument.displayName
        } else {
            window?.subtitle = ""
        }
    }

    private func observeProjectRoot() {
        withObservationTracking {
            _ = ctexDocument.state.projectRootURL
            _ = ctexDocument.state.fileURL
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.updateWindowTitle()
                self?.observeProjectRoot()
            }
        }
    }

    // MARK: - Actions

    @objc func toggleSidebar(_ sender: Any?) {
        splitViewController.toggleSidebar(sender)
    }

    @objc func togglePreview(_ sender: Any?) {
        splitViewController.togglePreview(sender)
    }

    @objc func renderPreview(_ sender: Any?) {
        splitViewController.previewViewController.refreshPreview()
    }

    @objc func exportPDF(_ sender: Any?) {
        // Placeholder hook for CBLE PDF export integration
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(toggleSidebar(_:)) {
            menuItem.title = splitViewController.isSidebarCollapsed ? "Show Sidebar" : "Hide Sidebar"
            return true
        }
        if menuItem.action == #selector(togglePreview(_:)) {
            menuItem.title = splitViewController.isPreviewCollapsed ? "Show Preview" : "Hide Preview"
            return true
        }
        return true
    }

    // MARK: - NSToolbarDelegate

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            .flexibleSpace,
            ToolbarItemID.toggleSidebar,
            .sidebarTrackingSeparator,
            .flexibleSpace,
            ToolbarItemID.previewTrackingSeparator,
            ToolbarItemID.renderPreview,
            ToolbarItemID.exportPDF,
            .flexibleSpace,
            ToolbarItemID.togglePreview
        ]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            ToolbarItemID.toggleSidebar,
            .sidebarTrackingSeparator,
            ToolbarItemID.previewTrackingSeparator,
            ToolbarItemID.renderPreview,
            ToolbarItemID.exportPDF,
            ToolbarItemID.togglePreview,
            .flexibleSpace,
            .space
        ]
    }

    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        switch itemIdentifier {
        case ToolbarItemID.toggleSidebar:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Sidebar",
                paletteLabel: "Toggle Sidebar",
                toolTip: "Show or hide the project sidebar",
                symbolName: "sidebar.left",
                action: #selector(toggleSidebar(_:))
            )

        case ToolbarItemID.previewTrackingSeparator:
            return NSTrackingSeparatorToolbarItem(
                identifier: itemIdentifier,
                splitView: splitViewController.splitView,
                dividerIndex: 1
            )

        case ToolbarItemID.renderPreview:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Render",
                paletteLabel: "Render Preview",
                toolTip: "Render layout preview",
                symbolName: "play.fill",
                action: #selector(renderPreview(_:))
            )

        case ToolbarItemID.exportPDF:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Export",
                paletteLabel: "Export PDF",
                toolTip: "Export book layout as PDF",
                symbolName: "arrow.down.doc",
                action: #selector(exportPDF(_:))
            )

        case ToolbarItemID.togglePreview:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Preview",
                paletteLabel: "Toggle Preview",
                toolTip: "Show or hide the layout preview",
                symbolName: "rectangle.split.2x1",
                action: #selector(togglePreview(_:))
            )

        default:
            return nil
        }
    }

    private func makeToolbarItem(
        identifier: NSToolbarItem.Identifier,
        label: String,
        paletteLabel: String,
        toolTip: String,
        symbolName: String,
        action: Selector
    ) -> NSToolbarItem {
        let item = NSToolbarItem(itemIdentifier: identifier)
        item.label = label
        item.paletteLabel = paletteLabel
        item.toolTip = toolTip
        item.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: paletteLabel)
        item.target = self
        item.action = action
        return item
    }
}
