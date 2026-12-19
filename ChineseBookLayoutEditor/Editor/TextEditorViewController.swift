import AppKit
import SwiftUI

/// Vertical container for the editor header (macOS 15 overlay or macOS 26+ accessory),
/// text view (`EditorTextViewController`), and bottom status bar (`StatusBarView`).
@MainActor
final class TextEditorViewController: NSViewController {
    private let document: CtexDocument
    let editorTextViewController: EditorTextViewController
    let statusBarViewController: NSHostingController<StatusBarView>
    private var headerBottomConstraint: NSLayoutConstraint?
    private var headerHeightConstraint: NSLayoutConstraint?
    private var tabBarHeightConstraint: NSLayoutConstraint?
    private weak var tabBarView: NSView?
    private(set) weak var toolsBarView: EditorToolsBarView?
    private weak var fallbackTopDivider: NSView?
    private var updateTopAccessoryHeight: ((CGFloat) -> Void)?
    var onShowTabActions: ((NSView) -> Void)?

    var textView: EditorTextView {
        editorTextViewController.textView
    }

    init(document: CtexDocument) {
        self.document = document
        self.editorTextViewController = EditorTextViewController(document: document)
        self.statusBarViewController = NSHostingController(rootView: StatusBarView(state: document.state))
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var showsTabBarInHeader: Bool {
        !document.state.openBuffers.isEmpty
            && AppSettings.shared.windowToolbarStyle != .unifiedCompact
    }

    private var currentHeaderHeight: CGFloat {
        showsTabBarInHeader
            ? (EditorTabBarView.height + EditorToolsBarView.height)
            : EditorToolsBarView.height
    }

    override func loadView() {
        let container = NSView()
        container.wantsLayer = true

        addChild(editorTextViewController)
        let editorView = editorTextViewController.view
        editorView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(editorView)

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(separator)

        statusBarViewController.sizingOptions = []
        statusBarViewController.safeAreaRegions = []
        addChild(statusBarViewController)
        let statusBarView = statusBarViewController.view
        statusBarView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(statusBarView)

        NSLayoutConstraint.activate([
            editorView.topAnchor.constraint(equalTo: container.topAnchor),
            editorView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            editorView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            editorView.bottomAnchor.constraint(equalTo: separator.topAnchor),

            separator.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            separator.bottomAnchor.constraint(equalTo: statusBarView.topAnchor),
            separator.heightAnchor.constraint(equalToConstant: 1),

            statusBarView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            statusBarView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            statusBarView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            statusBarView.heightAnchor.constraint(equalToConstant: StatusBarView.height)
        ])

        self.view = container
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        if #available(macOS 26.0, *) {
            // Top header (tab bar + tools bar) is hosted natively via NSSplitViewItemAccessoryViewController
            // attached in MainSplitViewController; safeAreaInsets.top already accounts for its height.
            editorTextViewController.topBarHeight = 0
        } else {
            let blurBar = NSVisualEffectView()
            blurBar.material = .titlebar
            blurBar.blendingMode = .withinWindow
            blurBar.state = .followsWindowActiveState
            blurBar.translatesAutoresizingMaskIntoConstraints = false

            let initialHeight = currentHeaderHeight
            editorTextViewController.topBarHeight = initialHeight

            let barView = makeHeaderContainerView()
            blurBar.addSubview(barView)
            let heightConstraint = barView.heightAnchor.constraint(equalToConstant: initialHeight)
            self.headerHeightConstraint = heightConstraint
            NSLayoutConstraint.activate([
                barView.bottomAnchor.constraint(equalTo: blurBar.bottomAnchor),
                barView.leadingAnchor.constraint(equalTo: blurBar.leadingAnchor),
                barView.trailingAnchor.constraint(equalTo: blurBar.trailingAnchor),
                heightConstraint
            ])

            editorTextViewController.view.addSubview(blurBar, positioned: .above, relativeTo: editorTextViewController.scrollView)
            let bottomConstraint = blurBar.bottomAnchor.constraint(
                equalTo: editorTextViewController.view.safeAreaLayoutGuide.topAnchor,
                constant: initialHeight
            )
            self.headerBottomConstraint = bottomConstraint
            NSLayoutConstraint.activate([
                blurBar.topAnchor.constraint(equalTo: editorTextViewController.view.topAnchor),
                blurBar.leadingAnchor.constraint(equalTo: editorTextViewController.view.leadingAnchor),
                blurBar.trailingAnchor.constraint(equalTo: editorTextViewController.view.trailingAnchor),
                bottomConstraint
            ])
        }

        observeTabBarVisibility()
    }

    @available(macOS 26.0, *)
    func makeTopAccessoryViewController() -> NSSplitViewItemAccessoryViewController {
        let accessory = NSSplitViewItemAccessoryViewController()
        accessory.automaticallyAppliesContentInsets = false
        if #available(macOS 26.1, *) {
            accessory.preferredScrollEdgeEffectStyle = .hard
        }

        let initialHeight = currentHeaderHeight
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: initialHeight))
        let barView = makeHeaderContainerView()
        container.addSubview(barView)
        let heightConstraint = container.heightAnchor.constraint(equalToConstant: initialHeight)
        self.headerHeightConstraint = heightConstraint
        NSLayoutConstraint.activate([
            barView.topAnchor.constraint(equalTo: container.topAnchor),
            barView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            barView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            barView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            heightConstraint
        ])
        accessory.preferredContentSize = NSSize(width: 0, height: initialHeight)
        self.updateTopAccessoryHeight = { [weak accessory, weak container] height in
            container?.frame.size.height = height
            accessory?.preferredContentSize = NSSize(width: 0, height: height)
        }
        accessory.view = container
        return accessory
    }

    func makeTabBarActions() -> EditorTabBarActions {
        EditorTabBarActions(
            onActivate: { [weak self] id in
                guard let self else { return }
                self.editorTextViewController.captureActiveBufferViewState()
                self.document.activateBuffer(id: id)
            },
            onClose: { [weak self] id in
                self?.closeBuffer(id: id)
            },
            onCloseOthers: { [weak self] keepID in
                self?.closeOtherBuffers(keeping: keepID)
            },
            onCloseSaved: { [weak self] in
                self?.closeSavedBuffers()
            },
            onCloseAll: { [weak self] in
                self?.closeAllBuffers()
            },
            onSave: { [weak self] id in
                guard let self else { return }
                do {
                    try self.document.saveBuffer(id: id)
                } catch {
                    NSApp.presentError(error)
                }
            },
            onSaveAll: { [weak self] in
                self?.saveAllBuffers()
            },
            onRevealInFinder: { url in
                NSWorkspace.shared.activateFileViewerSelecting([url])
            },
            onReorder: { [weak self] sourceID, targetID in
                self?.document.state.moveBuffer(id: sourceID, toID: targetID)
            }
        )
    }

    private func makeHeaderContainerView() -> NSView {
        let tabActions = makeTabBarActions()

        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let hasTabs = showsTabBarInHeader
        let tabView = EditorTabBarView(state: document.state, actions: tabActions, style: .standard)
        tabView.translatesAutoresizingMaskIntoConstraints = false
        tabView.isHidden = !hasTabs
        container.addSubview(tabView)
        let tabHeightConstraint = tabView.heightAnchor.constraint(equalToConstant: hasTabs ? EditorTabBarView.height : 0)
        self.tabBarView = tabView
        self.tabBarHeightConstraint = tabHeightConstraint

        let toolsBar = EditorToolsBarView(
            onInsertSnippet: { [weak self] snippet, offset in
                self?.editorTextViewController.insertSnippet(snippet, cursorOffsetFromEnd: offset)
            },
            onWrapSelection: { [weak self] prefix, suffix in
                self?.editorTextViewController.wrapSelection(prefix: prefix, suffix: suffix)
            },
            onToggleComment: { [weak self] in self?.editorTextViewController.toggleLineComment() },
            svgFilesProvider: { [weak self] in
                self?.document.state.projectSVGFiles() ?? []
            },
            configuredFontsProvider: { [weak self] in
                await self?.editorTextViewController.configuredInstalledFonts() ?? [:]
            },
            onSelectFont: { [weak self] font in
                self?.editorTextViewController.applyFontSetupSelection(font)
            },
            fishtailTargetFileProvider: { [weak self] in
                await self?.editorTextViewController.fishtailSetupTargetDisplayName()
            },
            onAddFishtail: { [weak self] request in
                self?.editorTextViewController.applyFishtailSetupSelection(request)
            },
            onShowTabActions: { [weak self] anchor in
                self?.onShowTabActions?(anchor)
            }
        )
        toolsBar.showsTabActionsButton = showsCompactTabActionsInToolsBar
        self.toolsBarView = toolsBar
        container.addSubview(toolsBar)

        NSLayoutConstraint.activate([
            tabView.topAnchor.constraint(equalTo: container.topAnchor),
            tabView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            tabView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tabHeightConstraint,

            toolsBar.topAnchor.constraint(equalTo: tabView.bottomAnchor),
            toolsBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            toolsBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            toolsBar.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        if #unavailable(macOS 26.0) {
            let topDivider = NSBox()
            topDivider.boxType = .separator
            topDivider.translatesAutoresizingMaskIntoConstraints = false
            topDivider.isHidden = hasTabs
            container.addSubview(topDivider)
            NSLayoutConstraint.activate([
                topDivider.topAnchor.constraint(equalTo: container.topAnchor),
                topDivider.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                topDivider.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                topDivider.heightAnchor.constraint(equalToConstant: 1)
            ])
            self.fallbackTopDivider = topDivider
        }

        return container
    }

    private var showsCompactTabActionsInToolsBar: Bool {
        AppSettings.shared.windowToolbarStyle == .unifiedCompact
            && !document.state.openBuffers.isEmpty
    }

    func updateHeaderVisibility() {
        let hasTabs = showsTabBarInHeader
        tabBarView?.isHidden = !hasTabs
        tabBarHeightConstraint?.constant = hasTabs ? EditorTabBarView.height : 0
        toolsBarView?.showsTabActionsButton = showsCompactTabActionsInToolsBar
        fallbackTopDivider?.isHidden = hasTabs

        let nextHeight = currentHeaderHeight
        headerHeightConstraint?.constant = nextHeight
        updateTopAccessoryHeight?(nextHeight)
        if #unavailable(macOS 26.0) {
            headerBottomConstraint?.constant = nextHeight
            editorTextViewController.topBarHeight = nextHeight
        }
    }

    private func observeTabBarVisibility() {
        withObservationTracking {
            _ = document.state.openBuffers.isEmpty
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateHeaderVisibility()
                self.view.window?.contentView?.needsLayout = true
                self.view.window?.layoutIfNeeded()
                self.observeTabBarVisibility()
            }
        }
    }

    // MARK: - Buffer Actions

    func closeBuffer(id: UUID) {
        editorTextViewController.captureActiveBufferViewState()
        document.requestCloseBuffers(ids: [id], window: view.window)
    }

    func closeActiveBuffer() {
        guard let activeID = document.state.activeBufferID else { return }
        closeBuffer(id: activeID)
    }

    func closeOtherBuffers(keeping keepID: UUID? = nil) {
        guard let targetKeepID = keepID ?? document.state.activeBufferID else { return }
        let ids = Set(document.state.openBuffers.map(\.id).filter { $0 != targetKeepID })
        guard !ids.isEmpty else { return }
        editorTextViewController.captureActiveBufferViewState()
        document.requestCloseBuffers(ids: ids, window: view.window)
    }

    func closeSavedBuffers() {
        let ids = Set(document.state.openBuffers.filter { !$0.isDirty }.map(\.id))
        guard !ids.isEmpty else { return }
        editorTextViewController.captureActiveBufferViewState()
        document.requestCloseBuffers(ids: ids, window: view.window)
    }

    func closeAllBuffers() {
        let ids = Set(document.state.openBuffers.map(\.id))
        guard !ids.isEmpty else { return }
        editorTextViewController.captureActiveBufferViewState()
        document.requestCloseBuffers(ids: ids, window: view.window)
    }

    func saveAllBuffers() {
        do {
            try document.saveAllDirtyBuffers()
        } catch {
            NSApp.presentError(error)
        }
    }

    // MARK: - Public Forwarding API

    func performUndo() {
        editorTextViewController.performUndo()
    }

    func performRedo() {
        editorTextViewController.performRedo()
    }

    func toggleLineComment() {
        editorTextViewController.toggleLineComment()
    }

    func showFindBar() {
        editorTextViewController.showFindBar()
    }

    func jumpTo(line targetLine: Int) {
        editorTextViewController.jumpTo(line: targetLine)
    }

    @discardableResult
    func selectAndRevealRange(_ range: NSRange) -> NSRect? {
        editorTextViewController.selectAndRevealRange(range)
    }

    func foldCurrent() {
        editorTextViewController.foldCurrent()
    }

    func unfoldCurrent() {
        editorTextViewController.unfoldCurrent()
    }

    func foldAll() {
        editorTextViewController.foldAll()
    }

    func unfoldAll() {
        editorTextViewController.unfoldAll()
    }

    var canFoldCurrent: Bool { editorTextViewController.canFoldCurrent }
    var canUnfoldCurrent: Bool { editorTextViewController.canUnfoldCurrent }
    var hasFoldableRegions: Bool { editorTextViewController.hasFoldableRegions }
    var hasFoldedRegions: Bool { editorTextViewController.hasFoldedRegions }

    var onGoToPreview: ((NSRange) -> Void)? {
        get { textView.onGoToPreview }
        set { textView.onGoToPreview = newValue }
    }
}
