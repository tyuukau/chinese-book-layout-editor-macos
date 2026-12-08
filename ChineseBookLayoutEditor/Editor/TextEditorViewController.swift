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

        let toolsBarView = EditorToolsBarView(
            onSave: { [weak self] in self?.document.save(nil) },
            onFind: { [weak self] in self?.showFindBar() },
            onUndo: { [weak self] in self?.performUndo() },
            onRedo: { [weak self] in self?.performRedo() },
            onInsertSnippet: { [weak self] snippet, offset in
                self?.editorTextViewController.insertSnippet(snippet, cursorOffsetFromEnd: offset)
            },
            onWrapSelection: { [weak self] prefix, suffix in
                self?.editorTextViewController.wrapSelection(prefix: prefix, suffix: suffix)
            },
            onToggleComment: { [weak self] in self?.editorTextViewController.toggleLineComment() },
            onOpenFontPicker: { [weak self] in self?.editorTextViewController.openNativeFontPicker() }
        )
        let toolsBarController = NSHostingController(rootView: toolsBarView)
        toolsBarController.sizingOptions = []
        let toolsBarItem = NSSplitViewItem(viewController: toolsBarController)
        toolsBarItem.minimumThickness = 32
        toolsBarItem.maximumThickness = 32
        toolsBarItem.holdingPriority = .required

        let editorItem = NSSplitViewItem(viewController: editorTextViewController)
        editorItem.holdingPriority = NSLayoutConstraint.Priority(200)

        let statusBarController = NSHostingController(rootView: StatusBarView(state: document.state))
        statusBarController.sizingOptions = []
        let statusBarItem = NSSplitViewItem(viewController: statusBarController)
        statusBarItem.minimumThickness = 24
        statusBarItem.maximumThickness = 24
        statusBarItem.holdingPriority = .required

        addSplitViewItem(toolsBarItem)
        addSplitViewItem(editorItem)
        addSplitViewItem(statusBarItem)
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
}
