import AppKit

/// Three-pane split view controller arranged in an Apple Mail–style layout:
/// `Sidebar | Text | Preview`, where Text and Preview are equal-class content panes
/// that can be freely resized by dragging the divider.
@MainActor
final class MainSplitViewController: NSSplitViewController {
    private let document: CtexDocument
    let sidebarViewController: SidebarViewController
    let textEditorViewController: TextEditorViewController
    let previewViewController: PreviewViewController

    private static let autosaveKey = "MainSplitViewV2"
    private static let hasSavedLayoutDefaultsKey = "MainSplitViewHasSavedLayoutV2"
    private var didApplyInitialProportions = false
    private var goToPreviewTask: Task<Void, Never>?
    private var goToSourceTask: Task<Void, Never>?
    private var sidebarToggleScrollAnchor: EditorScrollAnchor?
    var onSplitViewDidResize: (() -> Void)?
    var onSidebarWillToggle: ((Bool) -> Void)?
    var onSidebarDidToggle: (() -> Void)?
    var onPreviewDidToggle: (() -> Void)?

    private(set) lazy var sidebarItem: NSSplitViewItem = {
        let item = NSSplitViewItem(sidebarWithViewController: sidebarViewController)
        item.minimumThickness = 268
        item.maximumThickness = 400
        item.canCollapse = true
        item.holdingPriority = NSLayoutConstraint.Priority(260)
        item.collapseBehavior = .preferResizingSiblingsWithFixedSplitView
        return item
    }()

    private(set) lazy var textItem: NSSplitViewItem = {
        let item = NSSplitViewItem(viewController: textEditorViewController)
        item.minimumThickness = 480
        item.holdingPriority = NSLayoutConstraint.Priority(250)
        return item
    }()

    private(set) lazy var previewItem: NSSplitViewItem = {
        let item = NSSplitViewItem(viewController: previewViewController)
        item.minimumThickness = 460
        item.maximumThickness = NSSplitViewItem.unspecifiedDimension
        item.canCollapse = true
        item.holdingPriority = NSLayoutConstraint.Priority(250)
        item.collapseBehavior = .preferResizingSiblingsWithFixedSplitView
        if #available(macOS 26.0, *) {
            item.allowsFullHeightLayout = true
        }
        return item
    }()

    var isSidebarCollapsed: Bool {
        sidebarItem.isCollapsed
    }

    var isPreviewCollapsed: Bool {
        previewItem.isCollapsed
    }

    init(document: CtexDocument) {
        self.document = document
        let textVC = TextEditorViewController(document: document)
        self.textEditorViewController = textVC
        self.sidebarViewController = SidebarViewController(document: document) { [weak textVC] line in
            textVC?.jumpTo(line: line)
        }
        self.sidebarViewController.onSelectRangeInActiveBuffer = { [weak textVC] range in
            guard let textVC else { return }
            textVC.selectAndRevealRange(range)
            textVC.textView.showFindIndicator(for: range)
        }
        self.sidebarViewController.onReplaceInActiveBuffer = { [weak textVC] strings, ranges, actionName in
            guard let textVC else { return false }
            return textVC.textView.replace(with: strings, ranges: ranges, selectedRanges: nil, actionName: actionName)
        }
        self.previewViewController = PreviewViewController(document: document)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        splitView.isVertical = true
        splitView.dividerStyle = .thin
        splitView.autosaveName = Self.autosaveKey

        addSplitViewItem(sidebarItem)
        addSplitViewItem(textItem)
        addSplitViewItem(previewItem)

        if #available(macOS 26.0, *) {
            textItem.titlebarSeparatorStyle = .none
            textItem.addTopAlignedAccessoryViewController(textEditorViewController.makeTopAccessoryViewController())

            previewItem.titlebarSeparatorStyle = .none
            previewItem.addTopAlignedAccessoryViewController(previewViewController.makeTopAccessoryViewController())
        }

        textEditorViewController.onGoToPreview = { [weak self] range in
            self?.goToPreview(for: range)
        }
        previewViewController.onGoToSource = { [weak self] sources in
            self?.goToSource(for: sources)
        }
        sidebarViewController.onSelectInspectorItem = { [weak self] item in
            self?.jumpToInspectorItem(item)
        }
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        applyInitialProportionsIfNeeded()
    }

    private func applyInitialProportionsIfNeeded() {
        guard !didApplyInitialProportions else { return }
        if UserDefaults.standard.bool(forKey: Self.hasSavedLayoutDefaultsKey) {
            didApplyInitialProportions = true
            return
        }

        let totalWidth = splitView.bounds.width
        guard totalWidth > 700 else { return }

        didApplyInitialProportions = true
        let sidebarWidth: CGFloat = 268
        let remainingWidth = totalWidth - sidebarWidth
        let textDividerPosition = sidebarWidth + floor(remainingWidth * 0.5)

        splitView.setPosition(sidebarWidth, ofDividerAt: 0)
        splitView.setPosition(textDividerPosition, ofDividerAt: 1)
        onSplitViewDidResize?()
    }

    override func splitViewDidResizeSubviews(_ notification: Notification) {
        super.splitViewDidResizeSubviews(notification)
        if didApplyInitialProportions, view.window != nil {
            UserDefaults.standard.set(true, forKey: Self.hasSavedLayoutDefaultsKey)
        }
        if let sidebarToggleScrollAnchor {
            textEditorViewController.editorTextViewController.restoreTopScrollAnchor(sidebarToggleScrollAnchor)
        }
        onSplitViewDidResize?()
    }

    override func toggleSidebar(_ sender: Any?) {
        let willCollapse = !sidebarItem.isCollapsed
        sidebarToggleScrollAnchor = textEditorViewController.editorTextViewController.captureTopScrollAnchor()
        onSidebarWillToggle?(willCollapse)
        NSAnimationContext.runAnimationGroup { _ in
            sidebarItem.animator().isCollapsed.toggle()
        } completionHandler: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let anchor = self.sidebarToggleScrollAnchor {
                    self.textEditorViewController.editorTextViewController.restoreTopScrollAnchor(anchor)
                    self.sidebarToggleScrollAnchor = nil
                }
                self.onSidebarDidToggle?()
            }
        }
    }

    func togglePreview(_ sender: Any?) {
        let anchor = textEditorViewController.editorTextViewController.captureTopScrollAnchor()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewItem.isCollapsed.toggle()
        view.window?.contentView?.superview?.layoutSubtreeIfNeeded()
        if let anchor {
            textEditorViewController.editorTextViewController.restoreTopScrollAnchor(anchor)
        }
        onPreviewDidToggle?()
        CATransaction.commit()
    }

    func reattachTopAlignedAccessories(for item: NSSplitViewItem) {
        guard #available(macOS 26.0, *) else { return }
        let accessories = item.topAlignedAccessoryViewControllers
        guard !accessories.isEmpty else { return }
        for index in accessories.indices.reversed() {
            item.removeTopAlignedAccessoryViewController(at: index)
        }
        for accessory in accessories {
            item.addTopAlignedAccessoryViewController(accessory)
        }
    }

    // MARK: - Bidirectional Sync (Go to Preview / Go to Source)

    func goToPreviewFromCurrentSelection() {
        let range = textEditorViewController.textView.selectedRange()
        goToPreview(for: range)
    }

    private func activeRelativeFilePath() -> String? {
        ProjectFileService.displayRelativePath(of: document.state.fileURL, from: document.state.projectRootURL)
    }

    func goToPreview(for range: NSRange) {
        guard document.state.isActiveFileCtex else { return }
        if previewItem.isCollapsed {
            togglePreview(nil)
        }
        let expectedBufferID = document.state.activeBufferID
        let docText = document.state.text
        let activeFile = activeRelativeFilePath()
        let from = range.location
        let to = range.location + range.length
        goToPreviewTask?.cancel()
        goToPreviewTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let targets = (try? await WoodblockJSEngine.shared.findPreviewTargets(
                docText: docText,
                from: from,
                to: to,
                activeFile: activeFile
            )) ?? []
            guard !Task.isCancelled,
                  self.document.state.activeBufferID == expectedBufferID,
                  self.document.state.text == docText,
                  !targets.isEmpty else {
                return
            }
            self.previewViewController.highlightTargets(
                targets,
                activeFile: activeFile,
                showOverlay: true
            )
        }
    }

    func goToSource(for sources: [PreviewSyncTarget]) {
        guard !sources.isEmpty else { return }
        let activePath = activeRelativeFilePath()
        let targetFile = sources.first(where: { $0.file != nil })?.file ?? activePath

        let switchedFile: Bool
        if let targetFile, targetFile != activePath, let root = document.state.projectRootURL {
            let targetURL = root.appendingPathComponent(targetFile).standardizedFileURL
            if FileManager.default.fileExists(atPath: targetURL.path) {
                do {
                    try document.switchToProjectFile(at: targetURL)
                    switchedFile = true
                } catch {
                    NSApp.presentError(error)
                    return
                }
            } else {
                switchedFile = false
            }
        } else {
            switchedFile = false
        }

        let fileSources = sources.filter { ($0.file ?? targetFile) == targetFile }
        let effectiveSources = fileSources.isEmpty ? sources : fileSources

        if switchedFile {
            previewViewController.highlightTargets(
                effectiveSources,
                activeFile: targetFile,
                showOverlay: false
            )
        }

        let expectedBufferID = document.state.activeBufferID
        let docText = document.state.text
        goToSourceTask?.cancel()
        goToSourceTask = Task { @MainActor [weak self] in
            guard let self else { return }
            guard let range = try? await WoodblockJSEngine.shared.findSourceRange(
                docText: docText,
                sources: effectiveSources
            ) else { return }

            guard !Task.isCancelled,
                  self.document.state.activeBufferID == expectedBufferID,
                  self.document.state.text == docText else {
                return
            }

            let textView = self.textEditorViewController.textView
            guard let lineRectInTextView = self.textEditorViewController.selectAndRevealRange(range) else { return }

            // Show the 3-second orbiting pointer arrow straddling the editor's right edge
            let hostView = self.view
            let lineRectInHost = textView.convert(lineRectInTextView, to: hostView)
            let editorFrameInHost = self.textEditorViewController.view.convert(
                self.textEditorViewController.view.bounds,
                to: hostView
            )
            GoToSourceIndicatorView.show(
                in: hostView,
                editorFrameInHost: editorFrameInHost,
                lineRectInHost: lineRectInHost
            )
        }
    }

    func jumpToInspectorItem(_ item: GlyphInspectorItem) {
        let activePath = activeRelativeFilePath()
        let targetFile = item.file ?? activePath
        switchToProjectFileIfNeeded(relativePath: targetFile, activePath: activePath)

        guard let line = item.line, line > 0 else {
            if let pageIndex = item.pageIndex {
                document.state.currentPage = pageIndex + 1
                document.state.requestedScrollPage = pageIndex + 1
            }
            return
        }

        let syncTarget = PreviewSyncTarget(
            file: item.file,
            line: line,
            charIndex: item.charIndex
        )
        previewViewController.highlightTargets(
            [syncTarget],
            activeFile: targetFile,
            showOverlay: true
        )
        if let pageIndex = item.pageIndex {
            document.state.currentPage = pageIndex + 1
        }

        revealInspectorSourceLocation(
            syncTarget: syncTarget,
            targetChar: item.character,
            fallbackLine: item.effectiveDisplayLine ?? line
        )
    }

    private func switchToProjectFileIfNeeded(relativePath: String?, activePath: String?) {
        guard let relativePath, relativePath != activePath, let root = document.state.projectRootURL else {
            return
        }
        let targetURL = root.appendingPathComponent(relativePath).standardizedFileURL
        if FileManager.default.fileExists(atPath: targetURL.path) {
            try? document.switchToProjectFile(at: targetURL)
        }
    }

    private func revealInspectorSourceLocation(
        syncTarget: PreviewSyncTarget,
        targetChar: String,
        fallbackLine: Int
    ) {
        let expectedBufferID = document.state.activeBufferID
        let docText = document.state.text

        goToSourceTask?.cancel()
        goToSourceTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let resolvedRange = try? await WoodblockJSEngine.shared.findSourceRange(
                docText: docText,
                sources: [syncTarget]
            )
            guard !Task.isCancelled,
                  self.document.state.activeBufferID == expectedBufferID,
                  self.document.state.text == docText else {
                return
            }

            let finalRange = resolvedRange ?? Self.characterRange(
                of: targetChar,
                onLine: fallbackLine,
                in: docText
            )

            guard let range = finalRange else {
                self.textEditorViewController.jumpTo(line: fallbackLine)
                return
            }
            let textView = self.textEditorViewController.textView
            guard let lineRectInTextView = self.textEditorViewController.selectAndRevealRange(range) else { return }
            textView.showFindIndicator(for: range)
            let hostView = self.view
            let lineRectInHost = textView.convert(lineRectInTextView, to: hostView)
            let editorFrameInHost = self.textEditorViewController.view.convert(
                self.textEditorViewController.view.bounds,
                to: hostView
            )
            GoToSourceIndicatorView.show(
                in: hostView,
                editorFrameInHost: editorFrameInHost,
                lineRectInHost: lineRectInHost
            )
        }
    }

    private static func characterRange(of character: String, onLine targetLine: Int, in text: String) -> NSRange? {
        guard targetLine > 0, !character.isEmpty else { return nil }
        let nsText = text as NSString
        var currentLine = 1
        var index = 0
        while currentLine < targetLine && index < nsText.length {
            let lineRange = nsText.lineRange(for: NSRange(location: index, length: 0))
            index = NSMaxRange(lineRange)
            currentLine += 1
        }
        guard currentLine == targetLine, index <= nsText.length else { return nil }
        let lineRange = nsText.lineRange(for: NSRange(location: min(index, nsText.length), length: 0))
        let found = nsText.range(of: character, options: [], range: lineRange)
        return found.location != NSNotFound ? found : nil
    }
}
