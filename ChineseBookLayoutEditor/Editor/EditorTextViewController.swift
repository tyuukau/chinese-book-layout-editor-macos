import AppKit

/// Pure AppKit text view controller hosting `EditorTextView` and `LineNumberView`.
struct EditorScrollAnchor: Equatable {
    let characterIndex: Int
    let offsetInLine: CGFloat
    let isAtTop: Bool
}

@MainActor
final class EditorTextViewController: NSViewController, NSTextViewDelegate {
    let document: CtexDocument
    private(set) var textView: EditorTextView!
    private(set) var scrollView: NSScrollView!
    private var lineNumberView: LineNumberView?
    var scrollBoundsObserver: NSObjectProtocol?

    let completionController = CtexCompletionPopoverController()
    let hoverController = CtexHoverPopoverController()
    var completionTask: Task<Void, Never>?
    var completionRequestID: UInt64 = 0
    var hoverDwellTask: Task<Void, Never>?
    var hoverRequestID: UInt64 = 0
    var fontSetupTask: Task<Void, Never>?
    var fishtailSetupTask: Task<Void, Never>?
    var isApplyingCompletion = false
    private var isSwitchingBuffer = false
    private var undoManagersByBufferID: [UUID: UndoManager] = [:]
    private let fallbackUndoManager = UndoManager()
    let foldingState = CodeFoldingState()
    private var foldedLinesByBufferID: [UUID: Set<Int>] = [:]

    var topBarHeight: CGFloat = EditorToolsBarView.height {
        didSet {
            guard isViewLoaded, abs(oldValue - topBarHeight) > 0.5 else { return }
            updateScrollViewTopInset()
        }
    }

    init(document: CtexDocument) {
        self.document = document
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    isolated deinit {
        completionTask?.cancel()
        hoverDwellTask?.cancel()
        fontSetupTask?.cancel()
        fishtailSetupTask?.cancel()
        completionController.dismiss()
        hoverController.dismiss()
        if let scrollBoundsObserver {
            NotificationCenter.default.removeObserver(scrollBoundsObserver)
        }
        guard isViewLoaded else { return }
        if let textStorage = textView.textStorage, let layoutManager = textView.layoutManager {
            textStorage.removeLayoutManager(layoutManager)
        }
    }

    override func loadView() {
        let textView = EditorTextView(textStorage: document.textStorage)
        textView.delegate = self

        let scrollView = NSScrollView()
        scrollView.wantsLayer = true
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        if #available(macOS 26.0, *) {
            scrollView.automaticallyAdjustsContentInsets = true
        } else {
            scrollView.automaticallyAdjustsContentInsets = false
            scrollView.contentInsets = NSEdgeInsets(top: topBarHeight, left: 0, bottom: 0, right: 0)
        }
        scrollView.contentView.postsBoundsChangedNotifications = true
        scrollView.documentView = textView

        let ruler = LineNumberView(textView: textView, scrollView: scrollView)
        scrollView.verticalRulerView = ruler
        scrollView.hasVerticalRuler = true
        scrollView.rulersVisible = AppSettings.shared.showsLineNumbers
        scrollView.autoresizingMask = [.width, .height]

        let view = NSView()
        view.wantsLayer = true
        scrollView.frame = view.bounds
        view.addSubview(scrollView)

        self.view = view
        self.scrollView = scrollView
        self.textView = textView
        self.lineNumberView = ruler

        wireCodeFolding()
        wireCompletionAndHover()
        textView.onSelectMatchRange = { [weak self] range in
            self?.unfoldEnclosingFolds(at: range.location)
        }
        textView.onEffectiveAppearanceChanged = { [weak self] in
            self?.applyAppearanceAndTheme()
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        applyAppearanceAndTheme()
        applyEditorSettings()
        refreshFoldableRegions()
        document.syntaxController.highlightAll()
        lineNumberView?.updateThickness()
        updateCursorPosition()
        observeAppSettings()
        observeThemeSettings()
        observeActiveFileSwitch()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        applyAppearanceAndTheme()
        document.syntaxController.scheduleHighlight()
        lineNumberView?.updateThickness()
    }

    override func viewWillDisappear() {
        super.viewWillDisappear()
        dismissEditorPopovers()
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        updateScrollViewTopInset()
    }

    private func updateScrollViewTopInset() {
        if #available(macOS 26.0, *) {
            return
        }
        let topInset = view.safeAreaInsets.top + topBarHeight
        if abs(scrollView.contentInsets.top - topInset) > 0.5 {
            scrollView.contentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
        }
    }

    func captureTopScrollAnchor() -> EditorScrollAnchor? {
        guard isViewLoaded,
              let scrollView,
              let textView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer,
              let textStorage = textView.textStorage else {
            return nil
        }
        guard textStorage.length > 0 else {
            return EditorScrollAnchor(characterIndex: 0, offsetInLine: 0, isAtTop: true)
        }
        let topInset = scrollView.contentInsets.top
        let visibleTopY = scrollView.contentView.bounds.origin.y + topInset
        let containerOriginY = textView.textContainerOrigin.y
        if visibleTopY <= containerOriginY + 0.5 {
            return EditorScrollAnchor(characterIndex: 0, offsetInLine: 0, isAtTop: true)
        }
        let yInContainer = max(0, visibleTopY - containerOriginY)
        let charIndex = layoutManager.characterIndex(
            for: NSPoint(x: 0, y: yInContainer),
            in: textContainer,
            fractionOfDistanceBetweenInsertionPoints: nil
        )
        let safeCharIndex = min(charIndex, textStorage.length - 1)
        let glyphIndex = layoutManager.glyphIndexForCharacter(at: safeCharIndex)
        let lineRect = layoutManager.lineFragmentRect(
            forGlyphAt: glyphIndex,
            effectiveRange: nil,
            withoutAdditionalLayout: false
        )
        let offsetInLine = max(0, min(lineRect.height, yInContainer - lineRect.minY))
        return EditorScrollAnchor(characterIndex: safeCharIndex, offsetInLine: offsetInLine, isAtTop: false)
    }

    func restoreTopScrollAnchor(_ anchor: EditorScrollAnchor) {
        guard isViewLoaded,
              let scrollView,
              let textView,
              let layoutManager = textView.layoutManager,
              let textStorage = textView.textStorage else {
            return
        }
        let clipView = scrollView.contentView
        let topInset = scrollView.contentInsets.top
        let targetY: CGFloat
        if anchor.isAtTop || textStorage.length == 0 {
            targetY = -topInset
        } else {
            let safeCharIndex = min(anchor.characterIndex, textStorage.length - 1)
            layoutManager.ensureLayout(forCharacterRange: NSRange(location: 0, length: safeCharIndex + 1))
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: safeCharIndex)
            let lineRect = layoutManager.lineFragmentRect(
                forGlyphAt: glyphIndex,
                effectiveRange: nil,
                withoutAdditionalLayout: false
            )
            let clampedOffset = max(0, min(lineRect.height, anchor.offsetInLine))
            targetY = textView.textContainerOrigin.y + lineRect.minY + clampedOffset - topInset
        }
        let proposedRect = NSRect(
            x: clipView.bounds.origin.x,
            y: targetY,
            width: clipView.bounds.width,
            height: clipView.bounds.height
        )
        let clampedOrigin = clipView.constrainBoundsRect(proposedRect).origin
        clipView.setBoundsOrigin(clampedOrigin)
        scrollView.reflectScrolledClipView(clipView)
        lineNumberView?.needsDisplay = true
    }

    func captureActiveBufferViewState() {
        guard isViewLoaded, !isSwitchingBuffer,
              let activeID = document.state.activeBufferID else {
            return
        }
        let range = textView.selectedRange()
        let scrollY = scrollView.contentView.bounds.origin.y
        document.state.setViewState(
            BufferViewState(selectedRange: range, scrollOriginY: scrollY),
            for: activeID
        )
        foldedLinesByBufferID[activeID] = foldingState.foldedStartLines
    }

    private func pruneClosedUndoManagers() {
        let openIDs = Set(document.state.openBuffers.map(\.id))
        undoManagersByBufferID = undoManagersByBufferID.filter { openIDs.contains($0.key) }
        foldedLinesByBufferID = foldedLinesByBufferID.filter { openIDs.contains($0.key) }
    }

    // MARK: - Observation

    private func observeActiveFileSwitch() {
        withObservationTracking {
            _ = document.state.activeBufferID
            _ = document.state.fileURL
            _ = document.state.bufferReloadToken
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSwitchingBuffer = true
                self.dismissEditorPopovers()
                self.textView.textFinder.clearTemporaryHighlights()
                self.pruneClosedUndoManagers()

                let nextText = self.document.state.text
                self.foldingState.reset()
                self.document.replaceTextStorageContent(with: nextText)
                if let activeID = self.document.state.activeBufferID,
                   let savedFolds = self.foldedLinesByBufferID[activeID] {
                    self.foldingState.restoreFoldedStartLines(
                        savedFolds,
                        for: nextText,
                        enabled: self.document.state.isActiveFileCtex
                    )
                } else {
                    self.foldingState.updateFoldableRegions(
                        for: nextText,
                        enabled: self.document.state.isActiveFileCtex
                    )
                }
                (self.textView.layoutManager as? LayoutManager)?.invalidateFolding(for: nil)
                self.textView.applyTypography()
                self.textView.applyTheme()
                self.document.syntaxController.highlightAll()
                self.lineNumberView?.updateThickness()
                self.lineNumberView?.needsDisplay = true

                let nsLen = (nextText as NSString).length
                if let activeID = self.document.state.activeBufferID {
                    let saved = self.document.state.viewState(for: activeID)
                    let safeLoc = max(0, min(nsLen, saved.selectedRange.location))
                    let safeLen = max(0, min(nsLen - safeLoc, saved.selectedRange.length))
                    self.textView.setSelectedRange(NSRange(location: safeLoc, length: safeLen))

                    let clipView = self.scrollView.contentView
                    let proposed = NSRect(
                        origin: NSPoint(x: clipView.bounds.origin.x, y: saved.scrollOriginY),
                        size: clipView.bounds.size
                    )
                    let constrained = clipView.constrainBoundsRect(proposed)
                    clipView.scroll(to: constrained.origin)
                    self.scrollView.reflectScrolledClipView(clipView)
                } else {
                    self.textView.setSelectedRange(NSRange(location: 0, length: 0))
                }

                self.updateCursorPosition()
                self.isSwitchingBuffer = false
                self.observeActiveFileSwitch()
            }
        }
    }

    private func observeAppSettings() {
        withObservationTracking {
            let settings = AppSettings.shared
            _ = settings.editorFontName
            _ = settings.editorCJKVFontName
            _ = settings.editorFontSize
            _ = settings.editorLineHeight
            _ = settings.editorAntialias
            _ = settings.editorLigatures
            _ = settings.editorLineWrap
            _ = settings.editorTabWidth
            _ = settings.showsLineNumbers
            _ = settings.highlightsCurrentLine
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.document.state.editorFontSize = AppSettings.shared.editorFontSize
                self.document.state.isLineWrapEnabled = AppSettings.shared.editorLineWrap
                self.applyEditorSettings()
                self.observeAppSettings()
            }
        }
    }

    private func observeThemeSettings() {
        withObservationTracking {
            let settings = AppSettings.shared
            _ = settings.themeName
            _ = ThemeManager.shared.revision
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.applyAppearanceAndTheme()
                self.observeThemeSettings()
            }
        }
    }

    // MARK: - Settings & Theme

    func applyAppearanceAndTheme() {
        let appearance = textView?.effectiveAppearance ?? view.window?.effectiveAppearance ?? NSApp.effectiveAppearance
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let themeName = ThemeManager.shared.resolvedThemeName(inDarkMode: isDark)
        let theme = ThemeManager.shared.theme(named: themeName)

        guard textView.theme != theme else { return }

        textView.theme = theme
        lineNumberView?.theme = theme
        document.syntaxController.theme = theme
        completionController.applyTheme(theme)
        hoverController.applyTheme(theme)
    }

    func applyEditorSettings() {
        let settings = AppSettings.shared
        textView.updateTypography(
            font: settings.resolvedEditorFont,
            lineHeightMultiple: settings.editorLineHeight,
            usesAntialias: settings.editorAntialias,
            usesLigatures: settings.editorLigatures,
            tabWidth: settings.editorTabWidth,
            highlightsCurrentLines: settings.highlightsCurrentLine,
            wrapsLines: settings.editorLineWrap
        )
        scrollView.rulersVisible = settings.showsLineNumbers
        lineNumberView?.updateThickness()
    }

    // MARK: - Actions

    func performUndo() {
        textView.undoManager?.undo()
    }

    func performRedo() {
        textView.undoManager?.redo()
    }

    func showFindBar() {
        textView.textFinder.performAction(.showFindInterface)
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

        let targetLoc = min(index, nsText.length)
        unfoldEnclosingFolds(at: targetLoc)
        let targetRange = NSRange(location: targetLoc, length: 0)
        textView.setSelectedRange(targetRange)
        textView.scrollRangeToVisible(targetRange)
        view.window?.makeFirstResponder(textView)
        updateCursorPosition()
    }

    /// Selects `range`, centers it vertically in the editor scroll view, focuses the editor,
    /// and returns the target line's bounding rect in `textView` coordinates.
    @discardableResult
    func selectAndRevealRange(_ range: NSRange) -> NSRect? {
        let nsText = textView.string as NSString
        let length = nsText.length
        let safeLoc = max(0, min(length, range.location))
        let safeLen = max(0, min(length - safeLoc, range.length))
        let safeRange = NSRange(location: safeLoc, length: safeLen)

        unfoldEnclosingFolds(at: safeLoc)
        if safeLen > 0 {
            unfoldEnclosingFolds(at: safeLoc + safeLen - 1)
        }
        textView.setSelectedRange(safeRange)
        view.window?.makeFirstResponder(textView)
        updateCursorPosition()

        guard let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer else {
            textView.scrollRangeToVisible(safeRange)
            return nil
        }

        layoutManager.ensureLayout(for: textContainer)
        let glyphRange = layoutManager.glyphRange(forCharacterRange: safeRange, actualCharacterRange: nil)

        var rect: NSRect
        if layoutManager.numberOfGlyphs > 0 && glyphRange.location < layoutManager.numberOfGlyphs {
            rect = layoutManager.lineFragmentRect(forGlyphAt: glyphRange.location, effectiveRange: nil)
        } else {
            rect = layoutManager.extraLineFragmentRect
        }
        rect.origin.x += textView.textContainerOrigin.x
        rect.origin.y += textView.textContainerOrigin.y

        if let clipView = scrollView?.contentView {
            let visibleHeight = clipView.bounds.height - clipView.contentInsets.top - clipView.contentInsets.bottom
            let centeredY = rect.midY - visibleHeight / 2 - clipView.contentInsets.top
            let proposed = NSRect(
                origin: NSPoint(x: clipView.bounds.origin.x, y: centeredY),
                size: clipView.bounds.size
            )
            let constrained = clipView.constrainBoundsRect(proposed)
            clipView.scroll(to: constrained.origin)
            scrollView?.reflectScrolledClipView(clipView)
        } else {
            textView.scrollRangeToVisible(safeRange)
        }

        return rect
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

    static func toggledLineComment(for block: String) -> String {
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
                guard let firstNonWS = line.firstIndex(where: { !$0.isWhitespace }),
                      line[firstNonWS] == "%" else {
                    return line
                }
                let afterPercent = line.index(after: firstNonWS)
                let removeEnd: String.Index
                if afterPercent < line.endIndex, line[afterPercent] == " " {
                    removeEnd = line.index(after: afterPercent)
                } else {
                    removeEnd = afterPercent
                }
                var copy = line
                copy.removeSubrange(firstNonWS..<removeEnd)
                return copy
            } else {
                return "% " + line
            }
        }

        return updatedLines.joined(separator: "\n") + (hasTrailingNewline ? "\n" : "")
    }

    func toggleLineComment() {
        let nsText = textView.string as NSString
        let selectedRange = textView.selectedRange()
        let lineRange = nsText.lineRange(for: selectedRange)
        let block = nsText.substring(with: lineRange)
        let replacement = Self.toggledLineComment(for: block)
        if textView.shouldChangeText(in: lineRange, replacementString: replacement) {
            textView.replaceCharacters(in: lineRange, with: replacement)
            textView.didChangeText()
            textView.setSelectedRange(NSRange(location: lineRange.location, length: (replacement as NSString).length))
            view.window?.makeFirstResponder(textView)
        }
    }

    // MARK: - Code Folding

    var canFoldCurrent: Bool {
        guard document.state.isActiveFileCtex else { return false }
        let line = document.state.cursorLine
        guard let region = foldingState.innermostFoldableRegion(atLine: line) else { return false }
        return !foldingState.isFolded(atLine: region.startLine)
    }

    var canUnfoldCurrent: Bool {
        guard document.state.isActiveFileCtex else { return false }
        return foldingState.activeFold(atOrContainingLine: document.state.cursorLine) != nil
    }

    var hasFoldableRegions: Bool {
        document.state.isActiveFileCtex && foldingState.hasFoldableRegions
    }

    var hasFoldedRegions: Bool {
        document.state.isActiveFileCtex && foldingState.hasFoldedRegions
    }

    private func wireCodeFolding() {
        textView.foldingState = foldingState
        (textView.layoutManager as? LayoutManager)?.foldingState = foldingState
        lineNumberView?.foldingState = foldingState

        lineNumberView?.onToggleFold = { [weak self] line in
            self?.toggleFold(atLine: line)
        }
        textView.onToggleFoldAtLine = { [weak self] line in
            self?.toggleFold(atLine: line)
        }
        textView.onWillMutateText = { [weak self] affectedRange, replacement in
            guard let self else { return }
            if let unfoldedRange = self.foldingState.unfoldRanges(intersecting: affectedRange) {
                (self.textView.layoutManager as? LayoutManager)?.invalidateFolding(for: unfoldedRange)
            }
            let replacementLen = (replacement as NSString?)?.length ?? 0
            let delta = replacementLen - affectedRange.length
            self.foldingState.adjustForEdit(range: affectedRange, changeInLength: delta)
        }
    }

    private func refreshFoldableRegions() {
        foldingState.updateFoldableRegions(
            for: textView.string,
            enabled: document.state.isActiveFileCtex
        )
        lineNumberView?.needsDisplay = true
    }

    private func applyFoldingInvalidation(_ range: NSRange?) {
        guard let range,
              let layoutManager = textView.layoutManager as? LayoutManager,
              let textContainer = textView.textContainer else { return }
        layoutManager.invalidateFolding(for: range)
        layoutManager.ensureLayout(for: textContainer)
        textView.sizeToFit()
        if let clipView = scrollView?.contentView {
            let constrained = clipView.constrainBoundsRect(clipView.bounds)
            if constrained.origin != clipView.bounds.origin {
                clipView.scroll(to: constrained.origin)
            }
            scrollView?.reflectScrolledClipView(clipView)
        }
        textView.needsDisplay = true
        lineNumberView?.needsDisplay = true
    }

    private func relocateCaretIfHiddenByFold() {
        let sel = textView.selectedRange()
        if sel.length == 0, let fold = foldingState.foldedRange(containing: sel.location) {
            textView.setSelectedRange(NSRange(location: fold.range.location, length: 0))
        }
    }

    func toggleFold(atLine line: Int) {
        let wasFolded = foldingState.isFolded(atLine: line)
        guard let invalidated = foldingState.toggleFold(atLine: line) else { return }
        if !wasFolded {
            relocateCaretIfHiddenByFold()
        }
        applyFoldingInvalidation(invalidated)
    }

    func foldCurrent() {
        let line = document.state.cursorLine
        guard let region = foldingState.innermostFoldableRegion(atLine: line),
              let invalidated = foldingState.fold(atLine: region.startLine) else {
            return
        }
        relocateCaretIfHiddenByFold()
        applyFoldingInvalidation(invalidated)
    }

    func unfoldCurrent() {
        let line = document.state.cursorLine
        guard let active = foldingState.activeFold(atOrContainingLine: line),
              let invalidated = foldingState.unfold(atLine: active.startLine) else {
            return
        }
        applyFoldingInvalidation(invalidated)
    }

    func foldAll() {
        guard let invalidated = foldingState.foldAll() else { return }
        relocateCaretIfHiddenByFold()
        applyFoldingInvalidation(invalidated)
    }

    func unfoldAll() {
        guard let invalidated = foldingState.unfoldAll() else { return }
        applyFoldingInvalidation(invalidated)
    }

    private func unfoldEnclosingFolds(at location: Int) {
        if let invalidated = foldingState.unfoldRanges(containing: location) {
            applyFoldingInvalidation(invalidated)
        }
    }

    // MARK: - NSTextViewDelegate

    func textView(
        _ textView: NSTextView,
        willChangeSelectionFromCharacterRange oldSelectedCharRange: NSRange,
        toCharacterRange newSelectedCharRange: NSRange
    ) -> NSRange {
        foldingState.adjustedSelection(from: oldSelectedCharRange, to: newSelectedCharRange)
    }

    func undoManager(for view: NSTextView) -> UndoManager? {
        guard let activeID = document.state.activeBufferID else {
            return fallbackUndoManager
        }
        if let existing = undoManagersByBufferID[activeID] {
            return existing
        }
        let manager = UndoManager()
        undoManagersByBufferID[activeID] = manager
        return manager
    }

    func textDidChange(_ notification: Notification) {
        guard !isSwitchingBuffer else { return }
        document.state.updateText(textView.string)
        if document.state.openBuffers.isEmpty {
            document.updateChangeCount(.changeDone)
        } else {
            document.syncChangeCount()
        }
        document.syntaxController.scheduleHighlight()
        refreshFoldableRegions()
        lineNumberView?.updateThickness()
        updateCursorPosition()

        hoverDwellTask?.cancel()
        hoverController.dismiss()
        if !isApplyingCompletion {
            maybeTriggerAutoCompletion()
        }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        updateCursorPosition()
        captureActiveBufferViewState()
        if !isApplyingCompletion, let active = completionController.currentResult {
            let sel = textView.selectedRange()
            if sel.length > 0 || sel.location < active.from || sel.location > active.to + 1 {
                completionController.dismiss()
            }
        }
    }

    func updateCursorPosition() {
        let pos = CtexTextUtilities.lineAndColumn(
            in: textView.string,
            atUTF16Offset: textView.selectedRange().location
        )
        document.state.cursorLine = pos.line
        document.state.cursorColumn = pos.column
    }
}
