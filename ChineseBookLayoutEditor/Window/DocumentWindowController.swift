import AppKit
import UniformTypeIdentifiers

@MainActor
final class DocumentWindowController: NSWindowController, NSToolbarDelegate, NSMenuItemValidation {
    private let splitViewController: MainSplitViewController
    private let ctexDocument: CtexDocument

    private static let compactToolbarSymbolConfiguration = NSImage.SymbolConfiguration(scale: .medium)
    private static var compactToolbarButtonSize: NSSize { ToolbarMetrics.compactIconButtonSize }

    private enum ToolbarItemID {
        static let toggleSidebar = NSToolbarItem.Identifier("toggleSidebar")
        static let saveDocument = NSToolbarItem.Identifier("saveDocument")
        static let findInDocument = NSToolbarItem.Identifier("findInDocument")
        static let undoEdit = NSToolbarItem.Identifier("undoEdit")
        static let redoEdit = NSToolbarItem.Identifier("redoEdit")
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
        window.titlebarAppearsTransparent = true
        window.toolbarStyle = AppSettings.shared.windowToolbarStyle.nsToolbarStyle
        window.center()

        super.init(window: window)

        window.contentViewController = splitViewController

        window.toolbar = makeToolbar()
        window.setFrameAutosaveName("ChineseBookLayoutEditorDocumentWindow")

        splitViewController.textEditorViewController.editorTextViewController.view.needsLayout = true
        splitViewController.previewViewController.view.needsLayout = true
        window.contentView?.needsLayout = true
        window.layoutIfNeeded()

        updateWindowTitle()
        observeProjectRoot()
        observeToolbarStyle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func windowTitle(forDocumentDisplayName displayName: String) -> String {
        if let projectName = ctexDocument.state.projectRootURL?.lastPathComponent, !projectName.isEmpty {
            if AppSettings.shared.windowToolbarStyle == .unifiedCompact {
                return "\(projectName) — \(displayName)"
            }
            return projectName
        }
        return displayName
    }

    private func updateWindowTitle() {
        synchronizeWindowTitleWithDocumentName()
        if ctexDocument.state.projectRootURL != nil && AppSettings.shared.windowToolbarStyle != .unifiedCompact {
            window?.subtitle = ctexDocument.displayName
        } else {
            window?.subtitle = ""
        }
    }

    private func observeProjectRoot() {
        withObservationTracking {
            _ = ctexDocument.state.projectRootURL
            _ = ctexDocument.state.fileURL
            _ = ctexDocument.state.activeBufferID
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.updateWindowTitle()
                self?.observeProjectRoot()
            }
        }
    }

    private func observeToolbarStyle() {
        withObservationTracking {
            _ = AppSettings.shared.windowToolbarStyle
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.applyToolbarStyle()
                self.observeToolbarStyle()
            }
        }
    }

    private func makeToolbar() -> NSToolbar {
        let toolbar = NSToolbar(identifier: "DocumentWindowToolbarV2")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        return toolbar
    }

    private func applyToolbarStyle() {
        let targetStyle = AppSettings.shared.windowToolbarStyle.nsToolbarStyle
        if let window, window.toolbarStyle != targetStyle {
            let wasVisible = window.toolbar?.isVisible ?? true
            window.toolbarStyle = targetStyle
            let toolbar = makeToolbar()
            toolbar.isVisible = wasVisible
            window.toolbar = toolbar
            window.contentView?.needsLayout = true
            splitViewController.previewViewController.view.needsLayout = true
            splitViewController.textEditorViewController.editorTextViewController.view.needsLayout = true
            window.contentView?.layoutSubtreeIfNeeded()
        }
        updateWindowTitle()
    }

    // MARK: - Actions

    @objc func toggleSidebar(_ sender: Any?) {
        splitViewController.toggleSidebar(sender)
    }

    @objc func togglePreview(_ sender: Any?) {
        splitViewController.togglePreview(sender)
    }

    @objc func toggleToolbar(_ sender: Any?) {
        window?.toggleToolbarShown(sender)
        window?.contentView?.needsLayout = true
        splitViewController.previewViewController.view.needsLayout = true
        splitViewController.textEditorViewController.editorTextViewController.view.needsLayout = true
        window?.contentView?.layoutSubtreeIfNeeded()
    }

    @objc func saveDocumentAction(_ sender: Any?) {
        ctexDocument.save(sender)
    }

    @objc func saveAllDocuments(_ sender: Any?) {
        splitViewController.textEditorViewController.saveAllBuffers()
    }

    var hasMultipleOpenTabs: Bool {
        ctexDocument.state.openBuffers.count > 1
    }

    @objc func closeTabOrWindow(_ sender: Any?) {
        if hasMultipleOpenTabs {
            splitViewController.textEditorViewController.closeActiveBuffer()
        } else {
            window?.performClose(sender)
        }
    }

    @objc func revealActiveFileInFinder(_ sender: Any?) {
        guard let url = ctexDocument.state.fileURL ?? ctexDocument.fileURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc func newFileInProject(_ sender: Any?) {
        splitViewController.sidebarViewController.createNewFileInProject()
    }

    @objc func closeOtherTabs(_ sender: Any?) {
        splitViewController.textEditorViewController.closeOtherBuffers()
    }

    @objc func closeSavedTabs(_ sender: Any?) {
        splitViewController.textEditorViewController.closeSavedBuffers()
    }

    @objc func closeAllTabs(_ sender: Any?) {
        splitViewController.textEditorViewController.closeAllBuffers()
    }

    @objc func selectPreviousTab(_ sender: Any?) {
        splitViewController.textEditorViewController.editorTextViewController.captureActiveBufferViewState()
        ctexDocument.activatePreviousBuffer()
    }

    @objc func selectNextTab(_ sender: Any?) {
        splitViewController.textEditorViewController.editorTextViewController.captureActiveBufferViewState()
        ctexDocument.activateNextBuffer()
    }

    @objc func selectTabByIndex(_ sender: Any?) {
        guard let item = sender as? NSMenuItem, item.tag >= 1 else { return }
        splitViewController.textEditorViewController.editorTextViewController.captureActiveBufferViewState()
        ctexDocument.activateBuffer(atOneBasedIndex: item.tag)
    }

    @objc func findInDocument(_ sender: Any?) {
        splitViewController.textEditorViewController.showFindBar()
    }

    @objc func findInProject(_ sender: Any?) {
        if splitViewController.isSidebarCollapsed {
            splitViewController.sidebarItem.animator().isCollapsed = false
        }
        splitViewController.sidebarViewController.showProjectSearch()
    }

    @objc func performEditorTextFinderAction(_ sender: Any?) {
        splitViewController.textEditorViewController.textView.performEditorTextFinderAction(sender)
    }

    @objc func matchNext(_ sender: Any?) {
        splitViewController.textEditorViewController.textView.matchNext(sender)
    }

    @objc func matchPrevious(_ sender: Any?) {
        splitViewController.textEditorViewController.textView.matchPrevious(sender)
    }

    @objc func incrementalSearch(_ sender: Any?) {
        splitViewController.textEditorViewController.textView.incrementalSearch(sender)
    }

    @objc func undoEdit(_ sender: Any?) {
        splitViewController.textEditorViewController.performUndo()
    }

    @objc func redoEdit(_ sender: Any?) {
        splitViewController.textEditorViewController.performRedo()
    }

    @objc func toggleComment(_ sender: Any?) {
        splitViewController.textEditorViewController.toggleLineComment()
    }

    @objc func renderPreview(_ sender: Any?) {
        splitViewController.previewViewController.refreshPreview()
    }

    @objc func zoomInPreview(_ sender: Any?) {
        ctexDocument.state.zoomInPreview()
    }

    @objc func zoomOutPreview(_ sender: Any?) {
        ctexDocument.state.zoomOutPreview()
    }

    @objc func resetPreviewZoom(_ sender: Any?) {
        ctexDocument.state.resetPreviewZoom()
    }

    @objc func fitPreviewToWidth(_ sender: Any?) {
        ctexDocument.state.fitPreviewToWidth()
    }

    @objc func togglePreviewDebugOverlays(_ sender: Any?) {
        ctexDocument.state.previewDebugOptions.enabled.toggle()
    }

    @objc func goToPreview(_ sender: Any?) {
        splitViewController.goToPreviewFromCurrentSelection()
    }

    @objc func foldCurrentBlock(_ sender: Any?) {
        splitViewController.textEditorViewController.foldCurrent()
    }

    @objc func unfoldCurrentBlock(_ sender: Any?) {
        splitViewController.textEditorViewController.unfoldCurrent()
    }

    @objc func foldAllBlocks(_ sender: Any?) {
        splitViewController.textEditorViewController.foldAll()
    }

    @objc func unfoldAllBlocks(_ sender: Any?) {
        splitViewController.textEditorViewController.unfoldAll()
    }

    @objc func exportPDF(_ sender: Any?) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        let defaultBaseName = ctexDocument.state.projectRootURL?.lastPathComponent
            ?? ctexDocument.fileURL?.deletingPathExtension().lastPathComponent
            ?? "book"
        panel.nameFieldStringValue = "\(defaultBaseName).pdf"

        let handleSave: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, let outputURL = panel.url, let self else { return }
            let source = self.ctexDocument.state.text
            let activeURL = self.ctexDocument.state.fileURL
            let projectRoot = self.ctexDocument.state.projectRootURL
            let fileOverrides = self.ctexDocument.state.unsavedFileOverrides()
            Task { @MainActor in
                do {
                    try await NodePreviewRenderService().exportPDF(
                        ctexSource: source,
                        activeFileURL: activeURL,
                        projectRoot: projectRoot,
                        outputURL: outputURL,
                        fileOverrides: fileOverrides
                    )
                    NSWorkspace.shared.activateFileViewerSelecting([outputURL])
                } catch {
                    let alert = NSAlert(error: error)
                    if let window = self.window {
                        _ = await alert.beginSheetModal(for: window)
                    } else {
                        alert.runModal()
                    }
                }
            }
        }

        if let window {
            panel.beginSheetModal(for: window, completionHandler: handleSave)
        } else {
            handleSave(panel.runModal())
        }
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
        if menuItem.action == #selector(toggleToolbar(_:)) {
            let isVisible = window?.toolbar?.isVisible ?? true
            menuItem.title = isVisible ? "Hide Toolbar" : "Show Toolbar"
            return window?.toolbar != nil
        }
        if menuItem.action == #selector(newFileInProject(_:)) {
            return ctexDocument.state.projectRootURL != nil
        }
        if menuItem.action == #selector(zoomInPreview(_:)) {
            return !splitViewController.isPreviewCollapsed
                && !ctexDocument.state.previewPages.isEmpty
                && ctexDocument.state.canZoomInPreview
        }
        if menuItem.action == #selector(zoomOutPreview(_:)) {
            return !splitViewController.isPreviewCollapsed
                && !ctexDocument.state.previewPages.isEmpty
                && ctexDocument.state.canZoomOutPreview
        }
        if menuItem.action == #selector(resetPreviewZoom(_:)) {
            return !splitViewController.isPreviewCollapsed
                && !ctexDocument.state.previewPages.isEmpty
        }
        if menuItem.action == #selector(fitPreviewToWidth(_:)) {
            return !splitViewController.isPreviewCollapsed
                && !ctexDocument.state.previewPages.isEmpty
                && ctexDocument.state.previewViewportWidth > 64
        }
        if menuItem.action == #selector(togglePreviewDebugOverlays(_:)) {
            menuItem.title = ctexDocument.state.previewDebugOptions.enabled
                ? "Hide Debug Overlays"
                : "Show Debug Overlays"
            return !splitViewController.isPreviewCollapsed
        }
        if menuItem.action == #selector(closeOtherTabs(_:)) {
            return ctexDocument.state.openBuffers.count > 1
        }
        if menuItem.action == #selector(closeSavedTabs(_:)) {
            return ctexDocument.state.openBuffers.contains { !$0.isDirty }
        }
        if menuItem.action == #selector(closeAllTabs(_:)) {
            return !ctexDocument.state.openBuffers.isEmpty
        }
        if menuItem.action == #selector(saveAllDocuments(_:)) {
            return ctexDocument.state.hasDirtyBuffers
        }
        if menuItem.action == #selector(revealActiveFileInFinder(_:)) {
            return (ctexDocument.state.fileURL ?? ctexDocument.fileURL) != nil
        }
        if menuItem.action == #selector(selectPreviousTab(_:))
            || menuItem.action == #selector(selectNextTab(_:)) {
            return ctexDocument.state.openBuffers.count > 1
        }
        if menuItem.action == #selector(selectTabByIndex(_:)) {
            if menuItem.tag == 9 {
                return !ctexDocument.state.openBuffers.isEmpty
            }
            return menuItem.tag >= 1 && menuItem.tag <= ctexDocument.state.openBuffers.count
        }
        if menuItem.action == #selector(foldCurrentBlock(_:)) {
            return splitViewController.textEditorViewController.canFoldCurrent
        }
        if menuItem.action == #selector(unfoldCurrentBlock(_:)) {
            return splitViewController.textEditorViewController.canUnfoldCurrent
        }
        if menuItem.action == #selector(foldAllBlocks(_:)) {
            return splitViewController.textEditorViewController.hasFoldableRegions
        }
        if menuItem.action == #selector(unfoldAllBlocks(_:)) {
            return splitViewController.textEditorViewController.hasFoldedRegions
        }
        if menuItem.action == #selector(performEditorTextFinderAction(_:)) {
            guard let action = TextFinder.Action(rawValue: menuItem.tag) else { return false }
            return splitViewController.textEditorViewController.textView.textFinder.validateAction(action)
        }
        if menuItem.action == #selector(matchNext(_:)) {
            return splitViewController.textEditorViewController.textView.textFinder.validateAction(.nextMatch)
        }
        if menuItem.action == #selector(matchPrevious(_:)) {
            return splitViewController.textEditorViewController.textView.textFinder.validateAction(.previousMatch)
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
            ToolbarItemID.saveDocument,
            ToolbarItemID.findInDocument,
            ToolbarItemID.undoEdit,
            ToolbarItemID.redoEdit,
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
            ToolbarItemID.saveDocument,
            ToolbarItemID.findInDocument,
            ToolbarItemID.undoEdit,
            ToolbarItemID.redoEdit,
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

        case ToolbarItemID.saveDocument:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Save",
                paletteLabel: "Save",
                toolTip: "Save (⌘S)",
                symbolName: "square.and.arrow.down",
                action: #selector(saveDocumentAction(_:))
            )

        case ToolbarItemID.findInDocument:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Find in File",
                paletteLabel: "Find & Replace in File",
                toolTip: "Find & Replace in File (⌘F)",
                symbolName: "doc.text.magnifyingglass",
                action: #selector(findInDocument(_:))
            )

        case ToolbarItemID.undoEdit:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Undo",
                paletteLabel: "Undo",
                toolTip: "Undo (⌘Z)",
                symbolName: "arrow.uturn.backward",
                action: #selector(undoEdit(_:))
            )

        case ToolbarItemID.redoEdit:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Redo",
                paletteLabel: "Redo",
                toolTip: "Redo (⇧⌘Z)",
                symbolName: "arrow.uturn.forward",
                action: #selector(redoEdit(_:))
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
                toolTip: "Render layout preview (⌘R)",
                symbolName: "play.fill",
                action: #selector(renderPreview(_:))
            )

        case ToolbarItemID.exportPDF:
            return makeToolbarItem(
                identifier: itemIdentifier,
                label: "Export",
                paletteLabel: "Export PDF",
                toolTip: "Export book layout as PDF (⇧⌘E)",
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

        let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: paletteLabel)
        if AppSettings.shared.windowToolbarStyle == .unifiedCompact {
            let button = CompactToolbarButton(
                image: image ?? NSImage(),
                target: self,
                action: action
            )
            button.isBordered = false
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleNone
            button.controlSize = .small
            button.symbolConfiguration = Self.compactToolbarSymbolConfiguration
            button.frame = NSRect(origin: .zero, size: Self.compactToolbarButtonSize)
            button.translatesAutoresizingMaskIntoConstraints = false
            button.toolTip = toolTip
            button.setAccessibilityLabel(paletteLabel)

            NSLayoutConstraint.activate([
                button.widthAnchor.constraint(equalToConstant: Self.compactToolbarButtonSize.width),
                button.heightAnchor.constraint(equalToConstant: Self.compactToolbarButtonSize.height)
            ])
            item.view = button

            let menuItem = NSMenuItem(title: label, action: action, keyEquivalent: "")
            menuItem.target = self
            item.menuFormRepresentation = menuItem
        } else {
            item.image = image
            item.target = self
            item.action = action
        }
        return item
    }
}

@MainActor
private final class CompactToolbarButton: NSButton {
    static var highlightSize: NSSize { ToolbarMetrics.compactIconButtonSize }

    private let highlightLayer = CALayer()
    private var hoverTrackingArea: NSTrackingArea?
    private var isHovered = false {
        didSet {
            if isHovered != oldValue {
                updateHighlightBackground()
            }
        }
    }
    private var isPressed = false {
        didSet {
            if isPressed != oldValue {
                updateHighlightBackground()
            }
        }
    }

    override var intrinsicContentSize: NSSize {
        Self.highlightSize
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configureLayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureLayer()
    }

    private func configureLayer() {
        wantsLayer = true
        highlightLayer.cornerRadius = 5
        highlightLayer.cornerCurve = .continuous
        layer?.insertSublayer(highlightLayer, at: 0)
        updateHighlightFrame()
        updateHighlightBackground()
    }

    override func layout() {
        super.layout()
        updateHighlightFrame()
    }

    private func updateHighlightFrame() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let size = Self.highlightSize
        highlightLayer.frame = NSRect(
            x: ((bounds.width - size.width) / 2).rounded(),
            y: ((bounds.height - size.height) / 2).rounded(),
            width: size.width,
            height: size.height
        )
        CATransaction.commit()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        isHovered = true
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        isHovered = false
    }

    override func highlight(_ flag: Bool) {
        super.highlight(flag)
        isPressed = flag
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateHighlightBackground()
    }

    private func updateHighlightBackground() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            if isEnabled && isPressed {
                highlightLayer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.14).cgColor
            } else if isEnabled && isHovered {
                highlightLayer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.09).cgColor
            } else {
                highlightLayer.backgroundColor = NSColor.clear.cgColor
            }
            CATransaction.commit()
        }
    }
}
