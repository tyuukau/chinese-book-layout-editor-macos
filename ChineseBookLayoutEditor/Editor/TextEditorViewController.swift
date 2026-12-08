import AppKit
import SwiftUI

private struct TextScrollViewRepresentable: NSViewRepresentable {
    let scrollView: NSScrollView

    func makeNSView(context: Context) -> NSScrollView {
        scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {}
}

private struct EditorPaneContainerView: View {
    let state: CtexDocumentState
    let scrollView: NSScrollView
    let onSave: () -> Void
    let onFind: () -> Void
    let onUndo: () -> Void
    let onRedo: () -> Void
    let onInsertSnippet: (String, Int) -> Void
    let onWrapSelection: (String, String) -> Void
    let onToggleComment: () -> Void
    let onOpenFontPicker: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            EditorToolsBarView(
                onSave: onSave,
                onFind: onFind,
                onUndo: onUndo,
                onRedo: onRedo,
                onInsertSnippet: onInsertSnippet,
                onWrapSelection: onWrapSelection,
                onToggleComment: onToggleComment,
                onOpenFontPicker: onOpenFontPicker
            )

            Divider()

            TextScrollViewRepresentable(scrollView: scrollView)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            StatusBarView(state: state)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

@MainActor
final class TextEditorViewController: NSViewController, NSTextViewDelegate {
    private let document: CtexDocument
    private let scrollView = NSScrollView()
    private let textView = NSTextView()

    init(document: CtexDocument) {
        self.document = document
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        configureTextView()
        configureScrollView()

        let rootView = EditorPaneContainerView(
            state: document.state,
            scrollView: scrollView,
            onSave: { [weak self] in self?.document.save(nil) },
            onFind: { [weak self] in self?.showFindBar() },
            onUndo: { [weak self] in self?.performUndo() },
            onRedo: { [weak self] in self?.performRedo() },
            onInsertSnippet: { [weak self] snippet, offset in
                self?.insertSnippet(snippet, cursorOffsetFromEnd: offset)
            },
            onWrapSelection: { [weak self] prefix, suffix in
                self?.wrapSelection(prefix: prefix, suffix: suffix)
            },
            onToggleComment: { [weak self] in self?.toggleLineComment() },
            onOpenFontPicker: { [weak self] in self?.openNativeFontPicker() }
        )

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        addChild(hostingController)
        hostingController.view.autoresizingMask = [.width, .height]
        self.view = hostingController.view
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        textView.string = document.state.text
        applyEditorFontSize()
        applyLineWrap()
        updateCursorPosition()
        observeAppSettings()
        observeActiveFileSwitch()
    }

    private func observeActiveFileSwitch() {
        withObservationTracking {
            _ = document.state.fileURL
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.textView.string != self.document.state.text {
                    self.textView.string = self.document.state.text
                    self.textView.setSelectedRange(NSRange(location: 0, length: 0))
                    self.updateCursorPosition()
                }
                self.observeActiveFileSwitch()
            }
        }
    }

    private func observeAppSettings() {
        withObservationTracking {
            _ = AppSettings.shared.editorFontSize
            _ = AppSettings.shared.editorLineWrap
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.document.state.editorFontSize = AppSettings.shared.editorFontSize
                self.document.state.isLineWrapEnabled = AppSettings.shared.editorLineWrap
                self.applyEditorFontSize()
                self.applyLineWrap()
                self.observeAppSettings()
            }
        }
    }

    // MARK: - Setup

    private func configureTextView() {
        textView.delegate = self
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.isRichText = false
        textView.importsGraphics = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.usesFindBar = true
        textView.usesFontPanel = false
        textView.isIncrementalSearchingEnabled = true
        textView.font = NSFont.monospacedSystemFont(ofSize: document.state.editorFontSize, weight: .regular)
        textView.textColor = .textColor
        textView.backgroundColor = .textBackgroundColor
        textView.textContainerInset = NSSize(width: 12, height: 12)
        textView.isVerticallyResizable = true
    }

    private func configureScrollView() {
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor
    }

    // MARK: - Editor Actions

    func performUndo() {
        textView.undoManager?.undo()
    }

    func performRedo() {
        textView.undoManager?.redo()
    }

    func showFindBar() {
        let item = NSMenuItem()
        item.tag = Int(NSTextFinder.Action.showFindInterface.rawValue)
        textView.performFindPanelAction(item)
    }

    func decreaseFontSize() {
        document.state.editorFontSize = max(10, document.state.editorFontSize - 1)
        applyEditorFontSize()
    }

    func increaseFontSize() {
        document.state.editorFontSize = min(28, document.state.editorFontSize + 1)
        applyEditorFontSize()
    }

    func toggleLineWrap() {
        document.state.isLineWrapEnabled.toggle()
        applyLineWrap()
    }

    func jumpTo(line targetLine: Int) {
        let clampedLine = max(1, targetLine)
        let nsText = textView.string as NSString
        var currentLine = 1
        var index = 0

        while currentLine < clampedLine && index < nsText.length {
            let lineRange = nsText.lineRange(for: NSRange(location: index, length: 0))
            index = NSMaxRange(lineRange)
            currentLine += 1
        }

        let targetRange = NSRange(location: min(index, nsText.length), length: 0)
        textView.setSelectedRange(targetRange)
        textView.scrollRangeToVisible(targetRange)
        view.window?.makeFirstResponder(textView)
        updateCursorPosition()
    }

    func openNativeFontPicker() {
        let fontManager = NSFontManager.shared
        fontManager.target = self
        fontManager.action = #selector(insertSelectedFontFromPanel(_:))
        fontManager.orderFrontFontPanel(self)
    }

    @objc private func insertSelectedFontFromPanel(_ sender: Any?) {
        let baseFont = NSFontManager.shared.selectedFont ?? NSFont.systemFont(ofSize: 16)
        let manager = (sender as? NSFontManager) ?? NSFontManager.shared
        let converted = manager.convert(baseFont)
        let fontName = converted.familyName ?? converted.fontName
        insertSnippet(fontName, cursorOffsetFromEnd: 0)
    }

    func insertSnippet(_ snippet: String, cursorOffsetFromEnd: Int = 0) {
        let range = textView.selectedRange()
        if textView.shouldChangeText(in: range, replacementString: snippet) {
            textView.replaceCharacters(in: range, with: snippet)
            textView.didChangeText()
            let newPos = max(0, range.location + (snippet as NSString).length - cursorOffsetFromEnd)
            textView.setSelectedRange(NSRange(location: newPos, length: 0))
            view.window?.makeFirstResponder(textView)
        }
    }

    func wrapSelection(prefix: String, suffix: String) {
        let range = textView.selectedRange()
        let selected = (textView.string as NSString).substring(with: range)
        let replacement = "\(prefix)\(selected)\(suffix)"
        if textView.shouldChangeText(in: range, replacementString: replacement) {
            textView.replaceCharacters(in: range, with: replacement)
            textView.didChangeText()
            let cursorPos = range.location + (prefix as NSString).length + (selected as NSString).length
            textView.setSelectedRange(NSRange(location: cursorPos, length: 0))
            view.window?.makeFirstResponder(textView)
        }
    }

    func toggleLineComment() {
        let nsText = textView.string as NSString
        let selectedRange = textView.selectedRange()
        let lineRange = nsText.lineRange(for: selectedRange)
        let block = nsText.substring(with: lineRange)
        let hasTrailingNewline = block.hasSuffix("\n")
        var lines = block.components(separatedBy: "\n")
        if hasTrailingNewline, lines.last == "" {
            lines.removeLast()
        }

        let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let allCommented = !nonEmpty.isEmpty && nonEmpty.allSatisfy {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix("%")
        }

        let updatedLines = lines.map { line -> String in
            if allCommented {
                if let range = line.range(of: "% ") {
                    return line.replacingCharacters(in: range, with: "")
                }
                if let range = line.range(of: "%") {
                    return line.replacingCharacters(in: range, with: "")
                }
                return line
            } else {
                return "% " + line
            }
        }

        let replacement = updatedLines.joined(separator: "\n") + (hasTrailingNewline ? "\n" : "")
        if textView.shouldChangeText(in: lineRange, replacementString: replacement) {
            textView.replaceCharacters(in: lineRange, with: replacement)
            textView.didChangeText()
            textView.setSelectedRange(NSRange(location: lineRange.location, length: (replacement as NSString).length))
            view.window?.makeFirstResponder(textView)
        }
    }

    private func applyEditorFontSize() {
        textView.font = NSFont.monospacedSystemFont(ofSize: document.state.editorFontSize, weight: .regular)
    }

    private func applyLineWrap() {
        let wrap = document.state.isLineWrapEnabled
        scrollView.hasHorizontalScroller = !wrap
        textView.isHorizontallyResizable = !wrap
        textView.autoresizingMask = wrap ? [.width] : [.width, .height]
        textView.textContainer?.widthTracksTextView = wrap
        textView.textContainer?.containerSize = NSSize(
            width: wrap ? scrollView.contentSize.width : CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        if !wrap {
            textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        }
    }

    // MARK: - NSTextViewDelegate

    func textDidChange(_ notification: Notification) {
        document.state.updateText(textView.string)
        document.updateChangeCount(.changeDone)
        updateCursorPosition()
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        updateCursorPosition()
    }

    private func updateCursorPosition() {
        let nsText = textView.string as NSString
        let selected = textView.selectedRange()
        let location = min(selected.location, nsText.length)
        let prefix = nsText.substring(to: location)
        let lines = prefix.components(separatedBy: "\n")
        document.state.cursorLine = max(1, lines.count)
        document.state.cursorColumn = (lines.last?.count ?? 0) + 1

        if selected.length > 0, NSMaxRange(selected) <= nsText.length {
            let selectedStr = nsText.substring(with: selected)
            document.state.selectedCharacterText = String(selectedStr.prefix(8))
        } else if location < nsText.length {
            let charRange = nsText.rangeOfComposedCharacterSequence(at: location)
            document.state.selectedCharacterText = nsText.substring(with: charRange)
        } else if location > 0 {
            let charRange = nsText.rangeOfComposedCharacterSequence(at: location - 1)
            document.state.selectedCharacterText = nsText.substring(with: charRange)
        } else {
            document.state.selectedCharacterText = ""
        }
    }
}
