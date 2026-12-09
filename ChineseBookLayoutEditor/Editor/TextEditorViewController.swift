import AppKit
import SwiftUI

/// Vertical split container for the editor toolbar, text view, and status bar:
/// `[ToolsBar (NSHostingController)] / [EditorTextViewController (pure AppKit)] / [StatusBar (NSHostingController)]`
@MainActor
final class TextEditorViewController: NSSplitViewController {
    private let document: CtexDocument
    let editorTextViewController: EditorTextViewController

    var textView: EditorTextView {
        editorTextViewController.textView
    }

    init(document: CtexDocument) {
        self.document = document
        self.editorTextViewController = EditorTextViewController(document: document)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        splitView.isVertical = false
        splitView.dividerStyle = .thin

        let editorItem = NSSplitViewItem(viewController: editorTextViewController)
        editorItem.holdingPriority = NSLayoutConstraint.Priority(200)

        let statusBarController = NSHostingController(rootView: StatusBarView(state: document.state))
        statusBarController.sizingOptions = []
        let statusBarItem = NSSplitViewItem(viewController: statusBarController)
        statusBarItem.minimumThickness = 24
        statusBarItem.maximumThickness = 24
        statusBarItem.holdingPriority = .required

        addSplitViewItem(editorItem)
        addSplitViewItem(statusBarItem)

        // Float the frosted tools bar over the top of the scrolling editor view
        let toolsBarView = EditorToolsBarView(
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
            }
        )
        let toolsBarController = NSHostingController(rootView: toolsBarView)
        toolsBarController.sizingOptions = []
        editorTextViewController.addChild(toolsBarController)

        let blurBar = NSVisualEffectView()
        blurBar.material = .headerView
        blurBar.blendingMode = .withinWindow
        blurBar.state = .followsWindowActiveState
        blurBar.translatesAutoresizingMaskIntoConstraints = false

        let barView = toolsBarController.view
        barView.translatesAutoresizingMaskIntoConstraints = false
        blurBar.addSubview(barView)
        NSLayoutConstraint.activate([
            barView.bottomAnchor.constraint(equalTo: blurBar.bottomAnchor),
            barView.leadingAnchor.constraint(equalTo: blurBar.leadingAnchor),
            barView.trailingAnchor.constraint(equalTo: blurBar.trailingAnchor),
            barView.heightAnchor.constraint(equalToConstant: 32)
        ])

        editorTextViewController.view.addSubview(blurBar, positioned: .above, relativeTo: editorTextViewController.scrollView)
        NSLayoutConstraint.activate([
            blurBar.topAnchor.constraint(equalTo: editorTextViewController.view.topAnchor),
            blurBar.leadingAnchor.constraint(equalTo: editorTextViewController.view.leadingAnchor),
            blurBar.trailingAnchor.constraint(equalTo: editorTextViewController.view.trailingAnchor),
            blurBar.bottomAnchor.constraint(equalTo: editorTextViewController.view.safeAreaLayoutGuide.topAnchor, constant: 32)
        ])
    }

    // Keep the toolbar and status bar separators non-draggable 1pt hairlines.
    override func splitView(
        _ splitView: NSSplitView,
        effectiveRect proposedEffectiveRect: NSRect,
        forDrawnRect drawnRect: NSRect,
        ofDividerAt dividerIndex: Int
    ) -> NSRect {
        .zero
    }

    // MARK: - Public Forwarding API

    func performUndo() {
        editorTextViewController.performUndo()
    }

    func performRedo() {
        editorTextViewController.performRedo()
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

    var onGoToPreview: ((NSRange) -> Void)? {
        get { textView.onGoToPreview }
        set { textView.onGoToPreview = newValue }
    }
}
