import AppKit
import UniformTypeIdentifiers

@MainActor
final class DocumentWindowController: NSWindowController, NSToolbarDelegate, NSMenuItemValidation {
    private let splitViewController: MainSplitViewController
    private let ctexDocument: CtexDocument
    private weak var editorTabsView: EditorTabBarView?
    private var editorTabsWidthConstraint: NSLayoutConstraint?
    private nonisolated(unsafe) var editorFrameObserver: (any NSObjectProtocol)?
    private nonisolated(unsafe) var windowResizeObserver: (any NSObjectProtocol)?
    private var sidebarCollapseObservation: NSKeyValueObservation?
    private var previewCollapseObservation: NSKeyValueObservation?
    private var isAnimatingSidebarCollapse = false

    private static let compactToolbarSymbolConfiguration = NSImage.SymbolConfiguration(scale: .medium)

    private enum ToolbarItemID {
        static let toggleSidebar = NSToolbarItem.Identifier("toggleSidebar")
        static let editorTabs = NSToolbarItem.Identifier("editorTabs")
        static let saveDocument = NSToolbarItem.Identifier("saveDocument")
        static let findInDocument = NSToolbarItem.Identifier("findInDocument")
        static let undoRedo = NSToolbarItem.Identifier("undoRedo")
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
        if #available(macOS 26.0, *) {
            window.titlebarAppearsTransparent = false
        } else {
            window.titlebarAppearsTransparent = true
        }
        window.toolbarStyle = AppSettings.shared.windowToolbarStyle.nsToolbarStyle
        window.center()

        super.init(window: window)

        window.contentViewController = splitViewController
        splitViewController.textEditorViewController.onShowTabActions = { [weak self] anchor in
            self?.showTabActionsMenu(anchor)
        }

        window.toolbar = makeToolbar()
        window.setFrameAutosaveName("ChineseBookLayoutEditorDocumentWindow")

        splitViewController.textEditorViewController.editorTextViewController.view.needsLayout = true
        splitViewController.previewViewController.view.needsLayout = true
        window.contentView?.needsLayout = true
        window.layoutIfNeeded()

        updateWindowTitle()
        observeProjectRoot()
        observeToolbarStyle()
        observeEditorPaneFrame()
        updateCompactTabsWidth()
    }

    private nonisolated(unsafe) var exportPDFTask: Task<Void, Never>?

    deinit {
        exportPDFTask?.cancel()
        if let editorFrameObserver {
            NotificationCenter.default.removeObserver(editorFrameObserver)
        }
        if let windowResizeObserver {
            NotificationCenter.default.removeObserver(windowResizeObserver)
        }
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
        let style = AppSettings.shared.windowToolbarStyle
        if ctexDocument.state.projectRootURL != nil && style != .unifiedCompact {
            window?.subtitle = ctexDocument.displayName
        } else {
            window?.subtitle = ""
        }
        let hideTitleForCompactTabs = style == .unifiedCompact && !ctexDocument.state.openBuffers.isEmpty
        window?.titleVisibility = hideTitleForCompactTabs ? .hidden : .visible
        updateCompactTabsWidth()
    }

    private func observeProjectRoot() {
        withObservationTracking {
            _ = ctexDocument.state.projectRootURL
            _ = ctexDocument.state.fileURL
            _ = ctexDocument.state.activeBufferID
            _ = ctexDocument.state.openBuffers.isEmpty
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
        let identifier = AppSettings.shared.windowToolbarStyle == .unifiedCompact
            ? "DocumentWindowToolbarPDFCompactV3"
            : "DocumentWindowToolbarPDFV1"
        let toolbar = NSToolbar(identifier: identifier)
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = true
        toolbar.autosavesConfiguration = true
        return toolbar
    }

    private func observeEditorPaneFrame() {
        splitViewController.onSplitViewDidResize = { [weak self] in
            guard let self else { return }
            self.updateCompactTabsWidth()
            self.suppressDetachedTitlebarFallbackPockets()
        }
        splitViewController.onSidebarWillToggle = { [weak self] willCollapse in
            self?.isAnimatingSidebarCollapse = willCollapse
        }
        splitViewController.onSidebarDidToggle = { [weak self] in
            guard let self else { return }
            self.isAnimatingSidebarCollapse = false
            self.updateCompactTabsWidth()
            self.suppressDetachedTitlebarFallbackPockets()
        }
        splitViewController.onPreviewDidToggle = { [weak self] in
            guard let self else { return }
            self.updateCompactTabsWidth()
            self.refreshTitlebarAndScrollPocket()
        }
        let editorView = splitViewController.textEditorViewController.view
        editorView.postsFrameChangedNotifications = true
        editorFrameObserver = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification,
            object: editorView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateCompactTabsWidth()
            }
        }
        if let window {
            windowResizeObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didResizeNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.updateCompactTabsWidth()
                }
            }
        }
        sidebarCollapseObservation = splitViewController.sidebarItem.observe(\.isCollapsed, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateCompactTabsWidth()
                self.suppressDetachedTitlebarFallbackPockets()
            }
        }
        previewCollapseObservation = splitViewController.previewItem.observe(\.isCollapsed, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateCompactTabsWidth()
                self.suppressDetachedTitlebarFallbackPockets()
            }
        }
    }

    private func computeCompactTabsWidth() -> CGFloat {
        guard AppSettings.shared.windowToolbarStyle == .unifiedCompact,
              !ctexDocument.state.openBuffers.isEmpty else {
            return 0
        }
        let editorView = splitViewController.textEditorViewController.view
        let trailingPreviewChrome = trailingPreviewToolbarChromeWidth()
        let availableSpan: CGFloat
        var leftInset: CGFloat = 4
        if editorView.window != nil, editorView.bounds.width > 0 {
            let editorFrameInWindow = editorView.convert(editorView.bounds, to: nil)
            let effectiveLeadingX = max(editorFrameInWindow.minX, leadingToolbarChromeMaxX())
            let windowWidth = window?.contentView?.bounds.width ?? editorFrameInWindow.maxX
            let effectiveTrailingX = min(editorFrameInWindow.maxX, windowWidth - trailingPreviewChrome)
            availableSpan = max(0, effectiveTrailingX - effectiveLeadingX)
            if let tabsView = editorTabsView, tabsView.window != nil, !tabsView.isHidden {
                let tabsMinX = tabsView.convert(tabsView.bounds, to: nil).minX
                let measured = tabsMinX - effectiveLeadingX
                if measured >= 0 && measured <= 24 {
                    leftInset = measured
                }
            }
        } else {
            let effectivePaneWidth = editorView.bounds.width > 0
                ? editorView.bounds.width
                : splitViewController.textItem.minimumThickness
            let leadingChrome: CGFloat = splitViewController.isSidebarCollapsed ? leadingToolbarChromeMaxX() : 0
            let trailingChrome: CGFloat = splitViewController.isPreviewCollapsed ? trailingPreviewChrome : 0
            availableSpan = max(0, effectivePaneWidth - leadingChrome - trailingChrome)
        }
        return max(80, floor(availableSpan - leftInset * 2))
    }

    private func leadingToolbarChromeMaxX() -> CGFloat {
        guard let zoomButton = window?.standardWindowButton(.zoomButton),
              zoomButton.frame.maxX > 0 else {
            return 140
        }
        let toggleView = window?.toolbar?.items
            .first(where: { $0.itemIdentifier == ToolbarItemID.toggleSidebar })?
            .view
        let toggleWidth = max(28, toggleView?.fittingSize.width ?? 28)
        // Account for traffic-lights-to-toggle gap (~26pt) + toggle-to-tabs gap (~10pt) + margin.
        var leadingMaxX = ceil(zoomButton.frame.maxX + toggleWidth + 44)
        if splitViewController.isSidebarCollapsed,
           let toggleView,
           toggleView.window != nil {
            let toggleFrameInWindow = toggleView.convert(toggleView.bounds, to: nil)
            if toggleFrameInWindow.maxX > 0 && toggleFrameInWindow.maxX < 220 {
                leadingMaxX = max(leadingMaxX, ceil(toggleFrameInWindow.maxX + 12))
            }
        }
        return leadingMaxX
    }

    private func trailingPreviewToolbarChromeWidth() -> CGFloat {
        guard let items = window?.toolbar?.items,
              let previewIdx = items.firstIndex(where: { $0.itemIdentifier == ToolbarItemID.previewTrackingSeparator }),
              previewIdx + 1 < items.count else {
            return 0
        }

        var itemCount = 0
        var totalWidth: CGFloat = 0
        for item in items[(previewIdx + 1)...] {
            let id = item.itemIdentifier
            if id == .flexibleSpace || id == .space {
                continue
            }
            itemCount += 1
            if let group = item as? NSToolbarItemGroup {
                let subWidth = group.subitems.reduce(CGFloat(0)) { total, sub in
                    let w = sub.view?.fittingSize.width ?? 26
                    return total + max(24, w)
                }
                totalWidth += subWidth + CGFloat(max(0, group.subitems.count - 1)) * 4
            } else if let view = item.view {
                totalWidth += max(24, view.fittingSize.width)
            } else {
                totalWidth += 28
            }
        }
        guard itemCount > 0 else { return 0 }
        return ceil(totalWidth + CGFloat(itemCount) * 14 + 16)
    }

    private func updateCompactTabsWidth() {
        let width = computeCompactTabsWidth()
        let shouldHide = width <= 0
        let layoutWidth = shouldHide ? 1 : width
        guard let tabsView = editorTabsView else { return }
        if isAnimatingSidebarCollapse,
           let currentTarget = tabsView.targetWidth,
           layoutWidth > currentTarget {
            return
        }
        tabsView.isHidden = shouldHide
        let widthChanged = abs((tabsView.targetWidth ?? 0) - layoutWidth) > 0.5
        if widthChanged {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0
                context.allowsImplicitAnimation = false
                tabsView.targetWidth = layoutWidth
                editorTabsWidthConstraint?.constant = layoutWidth
                tabsView.invalidateIntrinsicContentSize()
                tabsView.needsLayout = true
            }
        }
    }

    private func applyToolbarStyle() {
        let style = AppSettings.shared.windowToolbarStyle
        let targetStyle = style.nsToolbarStyle
        let didSwapToolbar: Bool
        if let window, window.toolbarStyle != targetStyle {
            didSwapToolbar = true
            let wasVisible = window.toolbar?.isVisible ?? true
            let hideTitleForCompactTabs = style == .unifiedCompact && !ctexDocument.state.openBuffers.isEmpty
            window.titleVisibility = hideTitleForCompactTabs ? .hidden : .visible
            window.toolbarStyle = targetStyle
            let toolbar = makeToolbar()
            toolbar.isVisible = wasVisible
            window.toolbar = toolbar
            splitViewController.textEditorViewController.updateHeaderVisibility()
            window.contentView?.needsLayout = true
            splitViewController.previewViewController.view.needsLayout = true
            splitViewController.textEditorViewController.editorTextViewController.view.needsLayout = true
            window.contentView?.layoutSubtreeIfNeeded()
            window.layoutIfNeeded()
        } else {
            didSwapToolbar = false
            splitViewController.textEditorViewController.updateHeaderVisibility()
        }
        updateWindowTitle()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if didSwapToolbar {
                self.reattachTopAlignedAccessoriesIfNeeded()
            }
            self.updateCompactTabsWidth()
            self.refreshTitlebarAndScrollPocket()
        }
    }

    private func reattachTopAlignedAccessoriesIfNeeded() {
        // Re-attach top-aligned accessories after AppKit finishes installing the new
        // NSToolbarView so NSScrollPocket re-binds to the new titlebar immediately.
        splitViewController.reattachTopAlignedAccessories(for: splitViewController.textItem)
        splitViewController.reattachTopAlignedAccessories(for: splitViewController.previewItem)
    }

    private func suppressDetachedTitlebarFallbackPockets() {
        guard #available(macOS 26.0, *),
              let themeFrame = window?.contentView?.superview else {
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        func walk(_ view: NSView) {
            if NSStringFromClass(type(of: view)) == "NSTitlebarBackgroundView" {
                for subview in view.subviews where NSStringFromClass(type(of: subview)) == "NSScrollPocket" {
                    if !subview.isHidden || subview.alphaValue != 0 {
                        subview.alphaValue = 0
                        subview.isHidden = true
                    }
                }
            }
            for subview in view.subviews {
                walk(subview)
            }
        }
        walk(themeFrame)
    }

    private func refreshTitlebarAndScrollPocket() {
        if let window {
            window.contentView?.superview?.needsLayout = true
            window.contentView?.superview?.layoutSubtreeIfNeeded()
            suppressDetachedTitlebarFallbackPockets()
            window.contentView?.superview?.needsDisplay = true
            window.displayIfNeeded()
        }
        if let scrollView = splitViewController.textEditorViewController.editorTextViewController.scrollView {
            scrollView.tile()
            scrollView.reflectScrolledClipView(scrollView.contentView)
            scrollView.needsDisplay = true
        }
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

    @objc func showTabActionsMenu(_ sender: Any?) {
        let buffers = ctexDocument.state.openBuffers
        let hasCleanBuffers = buffers.contains { !$0.isDirty }

        let menu = NSMenu()
        menu.autoenablesItems = false

        func addItem(title: String, action: Selector, isEnabled: Bool) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = isEnabled
            menu.addItem(item)
        }

        addItem(title: "Save All", action: #selector(saveAllDocuments(_:)), isEnabled: ctexDocument.state.hasDirtyBuffers)
        menu.addItem(.separator())
        if ctexDocument.state.activeBufferID != nil {
            addItem(title: "Close Others", action: #selector(closeOtherTabs(_:)), isEnabled: buffers.count > 1)
        }
        addItem(title: "Close Saved", action: #selector(closeSavedTabs(_:)), isEnabled: hasCleanBuffers)
        addItem(title: "Close All", action: #selector(closeAllTabs(_:)), isEnabled: !buffers.isEmpty)

        if let anchor = sender as? NSView {
            let origin = NSPoint(x: 0, y: anchor.isFlipped ? anchor.bounds.maxY + 2 : -2)
            menu.popUp(positioning: nil, at: origin, in: anchor)
        } else if let window, let contentView = window.contentView {
            let windowPoint = window.convertPoint(fromScreen: NSEvent.mouseLocation)
            let viewPoint = contentView.convert(windowPoint, from: nil)
            menu.popUp(positioning: nil, at: viewPoint, in: contentView)
        }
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
        ctexDocument.state.togglePreviewAutoFit()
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
        guard exportPDFTask == nil else {
            NSSound.beep()
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        let defaultBaseName = ctexDocument.state.projectRootURL?.lastPathComponent
            ?? ctexDocument.fileURL?.deletingPathExtension().lastPathComponent
            ?? "book"
        panel.nameFieldStringValue = "\(defaultBaseName).pdf"

        let handleSave: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, let outputURL = panel.url, let self, self.exportPDFTask == nil else { return }
            let source = self.ctexDocument.state.text
            let activeURL = self.ctexDocument.state.fileURL
            let projectRoot = self.ctexDocument.state.projectRootURL
            let fileOverrides = self.ctexDocument.state.unsavedFileOverrides()
            self.exportPDFTask = Task { @MainActor [weak self] in
                defer { self?.exportPDFTask = nil }
                do {
                    try await NodePreviewRenderService().exportPDF(
                        ctexSource: source,
                        activeFileURL: activeURL,
                        projectRoot: projectRoot,
                        outputURL: outputURL,
                        fileOverrides: fileOverrides
                    )
                    guard !Task.isCancelled else { return }
                    NSWorkspace.shared.activateFileViewerSelecting([outputURL])
                } catch is CancellationError {
                    return
                } catch {
                    let alert = NSAlert(error: error)
                    if let window = self?.window {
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
        if let result = validateViewAndPreviewMenuItem(menuItem) {
            return result
        }
        if let result = validateTabAndFileMenuItem(menuItem) {
            return result
        }
        if let result = validateEditorMenuItem(menuItem) {
            return result
        }
        return true
    }

    private func validateViewAndPreviewMenuItem(_ menuItem: NSMenuItem) -> Bool? {
        switch menuItem.action {
        case #selector(toggleSidebar(_:)):
            menuItem.title = splitViewController.isSidebarCollapsed ? "Show Sidebar" : "Hide Sidebar"
            return true
        case #selector(togglePreview(_:)):
            menuItem.title = splitViewController.isPreviewCollapsed ? "Show Preview" : "Hide Preview"
            return true
        case #selector(toggleToolbar(_:)):
            let isVisible = window?.toolbar?.isVisible ?? true
            menuItem.title = isVisible ? "Hide Toolbar" : "Show Toolbar"
            return window?.toolbar != nil
        case #selector(zoomInPreview(_:)):
            return !splitViewController.isPreviewCollapsed
                && ctexDocument.state.hasPreviewPages
                && ctexDocument.state.canZoomInPreview
        case #selector(zoomOutPreview(_:)):
            return !splitViewController.isPreviewCollapsed
                && ctexDocument.state.hasPreviewPages
                && ctexDocument.state.canZoomOutPreview
        case #selector(resetPreviewZoom(_:)):
            return !splitViewController.isPreviewCollapsed
                && ctexDocument.state.hasPreviewPages
        case #selector(fitPreviewToWidth(_:)):
            menuItem.state = ctexDocument.state.isPreviewAutoScaling ? .on : .off
            return !splitViewController.isPreviewCollapsed
                && ctexDocument.state.hasPreviewPages
                && ctexDocument.state.previewViewportWidth > 64
        case #selector(togglePreviewDebugOverlays(_:)):
            menuItem.title = ctexDocument.state.previewDebugOptions.enabled
                ? "Hide Debug Overlays"
                : "Show Debug Overlays"
            return !splitViewController.isPreviewCollapsed
        default:
            return nil
        }
    }

    private func validateTabAndFileMenuItem(_ menuItem: NSMenuItem) -> Bool? {
        switch menuItem.action {
        case #selector(newFileInProject(_:)):
            return ctexDocument.state.projectRootURL != nil
        case #selector(closeOtherTabs(_:)),
             #selector(selectPreviousTab(_:)),
             #selector(selectNextTab(_:)):
            return ctexDocument.state.openBuffers.count > 1
        case #selector(closeSavedTabs(_:)):
            return ctexDocument.state.openBuffers.contains { !$0.isDirty }
        case #selector(closeAllTabs(_:)):
            return !ctexDocument.state.openBuffers.isEmpty
        case #selector(saveAllDocuments(_:)):
            return ctexDocument.state.hasDirtyBuffers
        case #selector(exportPDF(_:)):
            return exportPDFTask == nil
        case #selector(revealActiveFileInFinder(_:)):
            return (ctexDocument.state.fileURL ?? ctexDocument.fileURL) != nil
        case #selector(selectTabByIndex(_:)):
            if menuItem.tag == 9 {
                return !ctexDocument.state.openBuffers.isEmpty
            }
            return menuItem.tag >= 1 && menuItem.tag <= ctexDocument.state.openBuffers.count
        default:
            return nil
        }
    }

    private func validateEditorMenuItem(_ menuItem: NSMenuItem) -> Bool? {
        let editor = splitViewController.textEditorViewController
        switch menuItem.action {
        case #selector(foldCurrentBlock(_:)):
            return editor.canFoldCurrent
        case #selector(unfoldCurrentBlock(_:)):
            return editor.canUnfoldCurrent
        case #selector(foldAllBlocks(_:)):
            return editor.hasFoldableRegions
        case #selector(unfoldAllBlocks(_:)):
            return editor.hasFoldedRegions
        case #selector(performEditorTextFinderAction(_:)):
            guard let action = TextFinder.Action(rawValue: menuItem.tag) else { return false }
            return editor.textView.textFinder.validateAction(action)
        case #selector(matchNext(_:)):
            return editor.textView.textFinder.validateAction(.nextMatch)
        case #selector(matchPrevious(_:)):
            return editor.textView.textFinder.validateAction(.previousMatch)
        default:
            return nil
        }
    }

    // MARK: - NSToolbarDelegate

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        if AppSettings.shared.windowToolbarStyle == .unifiedCompact {
            return [
                .flexibleSpace,
                ToolbarItemID.toggleSidebar,
                .sidebarTrackingSeparator,
                ToolbarItemID.editorTabs,
                ToolbarItemID.previewTrackingSeparator,
                ToolbarItemID.renderPreview,
                ToolbarItemID.exportPDF,
                .flexibleSpace,
                ToolbarItemID.togglePreview
            ]
        }
        return [
            .flexibleSpace,
            ToolbarItemID.toggleSidebar,
            .sidebarTrackingSeparator,
            .flexibleSpace,
            ToolbarItemID.saveDocument,
            ToolbarItemID.findInDocument,
            ToolbarItemID.undoRedo,
            ToolbarItemID.previewTrackingSeparator,
            ToolbarItemID.renderPreview,
            ToolbarItemID.exportPDF,
            .flexibleSpace,
            ToolbarItemID.togglePreview
        ]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        var identifiers: [NSToolbarItem.Identifier] = [
            ToolbarItemID.toggleSidebar,
            .sidebarTrackingSeparator,
            ToolbarItemID.saveDocument,
            ToolbarItemID.findInDocument,
            ToolbarItemID.undoRedo,
            ToolbarItemID.previewTrackingSeparator,
            ToolbarItemID.renderPreview,
            ToolbarItemID.exportPDF,
            ToolbarItemID.togglePreview,
            .flexibleSpace,
            .space
        ]
        if AppSettings.shared.windowToolbarStyle == .unifiedCompact {
            identifiers.insert(ToolbarItemID.editorTabs, at: 2)
        }
        return identifiers
    }

    func toolbarImmovableItemIdentifiers(_ toolbar: NSToolbar) -> Set<NSToolbarItem.Identifier> {
        AppSettings.shared.windowToolbarStyle == .unifiedCompact
            ? [.sidebarTrackingSeparator, ToolbarItemID.editorTabs, ToolbarItemID.previewTrackingSeparator]
            : []
    }

    func toolbar(
        _ toolbar: NSToolbar,
        itemIdentifier: NSToolbarItem.Identifier,
        canBeInsertedAt index: Int
    ) -> Bool {
        guard AppSettings.shared.windowToolbarStyle == .unifiedCompact else {
            return true
        }
        guard itemIdentifier != ToolbarItemID.editorTabs && itemIdentifier != ToolbarItemID.previewTrackingSeparator else {
            return true
        }
        let items = toolbar.items
        guard let sidebarIdx = items.firstIndex(where: { $0.itemIdentifier == .sidebarTrackingSeparator }),
              let previewIdx = items.firstIndex(where: { $0.itemIdentifier == ToolbarItemID.previewTrackingSeparator }) else {
            return true
        }
        return !(index > sidebarIdx && index <= previewIdx)
    }

    func toolbarWillAddItem(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.updateCompactTabsWidth()
        }
    }

    func toolbarDidRemoveItem(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.updateCompactTabsWidth()
        }
    }

    private struct StandardToolbarItemSpec {
        let label: String
        let paletteLabel: String
        let toolTip: String
        let symbolName: String
        let action: Selector
        var visibilityPriority: NSToolbarItem.VisibilityPriority = .standard
    }

    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        switch itemIdentifier {
        case ToolbarItemID.previewTrackingSeparator:
            return NSTrackingSeparatorToolbarItem(
                identifier: itemIdentifier,
                splitView: splitViewController.splitView,
                dividerIndex: 1
            )
        case ToolbarItemID.editorTabs:
            return makeEditorTabsToolbarItem(identifier: itemIdentifier, willBeInsertedIntoToolbar: flag)
        case ToolbarItemID.undoRedo:
            return makeUndoRedoToolbarItem(identifier: itemIdentifier)
        default:
            guard let spec = standardToolbarItemSpec(for: itemIdentifier) else { return nil }
            let item = makeToolbarItem(
                identifier: itemIdentifier,
                label: spec.label,
                paletteLabel: spec.paletteLabel,
                toolTip: spec.toolTip,
                symbolName: spec.symbolName,
                action: spec.action
            )
            item.visibilityPriority = spec.visibilityPriority
            return item
        }
    }

    private func standardToolbarItemSpec(for identifier: NSToolbarItem.Identifier) -> StandardToolbarItemSpec? {
        switch identifier {
        case ToolbarItemID.toggleSidebar:
            return StandardToolbarItemSpec(
                label: "Sidebar", paletteLabel: "Toggle Sidebar",
                toolTip: "Show or hide the project sidebar",
                symbolName: "sidebar.left", action: #selector(toggleSidebar(_:))
            )
        case ToolbarItemID.saveDocument:
            return StandardToolbarItemSpec(
                label: "Save", paletteLabel: "Save",
                toolTip: "Save (⌘S)",
                symbolName: "square.and.arrow.down", action: #selector(saveDocumentAction(_:))
            )
        case ToolbarItemID.findInDocument:
            return StandardToolbarItemSpec(
                label: "Find in File", paletteLabel: "Find & Replace in File",
                toolTip: "Find & Replace in File (⌘F)",
                symbolName: "doc.text.magnifyingglass", action: #selector(findInDocument(_:))
            )
        case ToolbarItemID.renderPreview:
            return StandardToolbarItemSpec(
                label: "Render", paletteLabel: "Render Preview",
                toolTip: "Render layout preview (⌘R)",
                symbolName: "play.fill", action: #selector(renderPreview(_:))
            )
        case ToolbarItemID.exportPDF:
            return StandardToolbarItemSpec(
                label: "Export", paletteLabel: "Export PDF",
                toolTip: "Export book layout as PDF (⇧⌘E)",
                symbolName: "square.and.arrow.up", action: #selector(exportPDF(_:))
            )
        case ToolbarItemID.togglePreview:
            return StandardToolbarItemSpec(
                label: "Preview", paletteLabel: "Toggle Preview",
                toolTip: "Show or hide the layout preview",
                symbolName: "rectangle.split.2x1", action: #selector(togglePreview(_:))
            )
        default:
            return nil
        }
    }

    private func makeUndoRedoToolbarItem(identifier: NSToolbarItem.Identifier) -> NSToolbarItem {
        let group = NSToolbarItemGroup(itemIdentifier: identifier)
        group.label = "Undo / Redo"
        group.paletteLabel = "Undo / Redo"
        group.isBordered = false
        group.subitems = [
            makeToolbarItem(
                identifier: NSToolbarItem.Identifier("undoEdit"),
                label: "Undo",
                paletteLabel: "Undo",
                toolTip: "Undo (⌘Z)",
                symbolName: "arrow.uturn.backward",
                action: #selector(undoEdit(_:))
            ),
            makeToolbarItem(
                identifier: NSToolbarItem.Identifier("redoEdit"),
                label: "Redo",
                paletteLabel: "Redo",
                toolTip: "Redo (⇧⌘Z)",
                symbolName: "arrow.uturn.forward",
                action: #selector(redoEdit(_:))
            )
        ]
        return group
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
            let button = NSButton(
                image: image ?? NSImage(),
                target: self,
                action: action
            )
            button.bezelStyle = .accessoryBar
            button.isBordered = true
            button.showsBorderOnlyWhileMouseInside = true
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleNone
            button.controlSize = .small
            button.symbolConfiguration = Self.compactToolbarSymbolConfiguration
            button.toolTip = toolTip
            button.setAccessibilityLabel(paletteLabel)
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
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

    private func makeEditorTabsToolbarItem(
        identifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem {
        let item = NSToolbarItem(itemIdentifier: identifier)
        item.label = "Editor Tabs"
        item.paletteLabel = "Editor Tabs"
        item.isBordered = false
        item.visibilityPriority = .high

        if !flag {
            let label = NSTextField(labelWithString: "Editor Tabs")
            label.font = .systemFont(ofSize: 11, weight: .medium)
            label.textColor = .secondaryLabelColor
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            let preview = NSView()
            preview.translatesAutoresizingMaskIntoConstraints = false
            preview.addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: preview.centerXAnchor),
                label.centerYAnchor.constraint(equalTo: preview.centerYAnchor),
                preview.widthAnchor.constraint(equalToConstant: 110),
                preview.heightAnchor.constraint(equalToConstant: EditorTabBarView.compactHeight)
            ])
            item.view = preview
            return item
        }

        let initialWidth = computeCompactTabsWidth()
        let layoutWidth = initialWidth <= 0 ? 1 : initialWidth
        let tabsView = EditorTabBarView(
            state: ctexDocument.state,
            actions: splitViewController.textEditorViewController.makeTabBarActions(),
            style: .compactToolbar
        )
        tabsView.translatesAutoresizingMaskIntoConstraints = false
        tabsView.targetWidth = layoutWidth
        tabsView.frame = NSRect(x: 0, y: 0, width: layoutWidth, height: EditorTabBarView.compactHeight)
        tabsView.isHidden = initialWidth <= 0

        let widthConstraint = tabsView.widthAnchor.constraint(equalToConstant: layoutWidth)
        widthConstraint.priority = .defaultHigh
        NSLayoutConstraint.activate([
            tabsView.heightAnchor.constraint(equalToConstant: EditorTabBarView.compactHeight),
            widthConstraint
        ])

        self.editorTabsView = tabsView
        self.editorTabsWidthConstraint = widthConstraint

        item.view = tabsView
        return item
    }
}
