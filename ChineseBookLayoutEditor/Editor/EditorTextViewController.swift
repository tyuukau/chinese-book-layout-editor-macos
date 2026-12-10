import AppKit

/// Pure AppKit text view controller hosting `EditorTextView` and `LineNumberView`.
@MainActor
final class EditorTextViewController: NSViewController, NSTextViewDelegate {
    let document: CtexDocument
    private(set) var textView: EditorTextView!
    private(set) var scrollView: NSScrollView!
    private var lineNumberView: LineNumberView?
    private var appearanceObservation: NSKeyValueObservation?
    private var scrollBoundsObserver: NSObjectProtocol?

    private let completionController = CtexCompletionPopoverController()
    private let hoverController = CtexHoverPopoverController()
    private var completionTask: Task<Void, Never>?
    private var completionRequestID: UInt64 = 0
    private var hoverDwellTask: Task<Void, Never>?
    private var hoverRequestID: UInt64 = 0
    private var isApplyingCompletion = false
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
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentInsets = NSEdgeInsets(top: topBarHeight, left: 0, bottom: 0, right: 0)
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
        observeSystemAppearance()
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
        let topInset = view.safeAreaInsets.top + topBarHeight
        if abs(scrollView.contentInsets.top - topInset) > 0.5 {
            scrollView.contentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
        }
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
            _ = settings.appearanceMode
            _ = settings.themeName
            _ = settings.pinsThemeAppearance
            _ = ThemeManager.shared.revision
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.document.state.editorFontSize = AppSettings.shared.editorFontSize
                self.document.state.isLineWrapEnabled = AppSettings.shared.editorLineWrap
                self.applyAppearanceAndTheme()
                self.applyEditorSettings()
                self.observeAppSettings()
            }
        }
    }

    private func observeSystemAppearance() {
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.applyAppearanceAndTheme()
            }
        }
    }

    // MARK: - Settings & Theme

    func applyAppearanceAndTheme() {
        let isDark = (view.window?.effectiveAppearance ?? NSApp.effectiveAppearance)
            .bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let themeName = ThemeManager.shared.resolvedThemeName(inDarkMode: isDark)
        let theme = ThemeManager.shared.theme(named: themeName)

        textView.theme = theme
        lineNumberView?.theme = theme
        document.syntaxController.theme = theme
        completionController.applyTheme(theme)
        hoverController.applyTheme(theme)
    }

    func applyEditorSettings() {
        let settings = AppSettings.shared
        textView.editorFont = settings.resolvedEditorFont
        textView.lineHeightMultiple = settings.editorLineHeight
        textView.usesAntialias = settings.editorAntialias
        textView.usesLigatures = settings.editorLigatures
        textView.tabWidth = settings.editorTabWidth
        textView.highlightsCurrentLines = settings.highlightsCurrentLine
        textView.wrapsLines = settings.editorLineWrap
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
        let item = NSMenuItem()
        item.tag = Int(NSTextFinder.Action.showFindInterface.rawValue)
        textView.performFindPanelAction(item)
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

    func configuredInstalledFonts() async -> [String: String] {
        var merged: [String: String] = [:]
        if document.state.isActiveFileCtex {
            if let activeConfigured = try? await WoodblockJSEngine.shared.configuredInstalledFonts(in: textView.string) {
                for (ps, alias) in activeConfigured {
                    merged[ps] = alias
                }
            }
        }
        let activeURL = document.state.fileURL?.standardizedFileURL
        let openContents = document.state.openBufferContentsByCanonicalURL()
        for url in document.state.projectCtexFileURLs() {
            if url.standardizedFileURL == activeURL { continue }
            let canonical = ProjectFileService.canonicalURL(url)
            guard let content = openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)),
                  let configured = try? await WoodblockJSEngine.shared.configuredInstalledFonts(in: content) else {
                continue
            }
            for (ps, alias) in configured where merged[ps] == nil {
                merged[ps] = alias
            }
        }
        return merged
    }

    func applyFontSetupSelection(_ font: InstalledCJKFont) {
        let fontInfo = FontSetupFontInfo(
            postscriptName: font.postscriptName,
            chineseName: font.chineseName,
            englishName: font.englishName
        )

        Task { @MainActor [weak self] in
            guard let self else { return }
            let targetURL = await self.resolveFontSetupTargetURL()
            if let targetURL,
               targetURL.standardizedFileURL != self.document.state.fileURL?.standardizedFileURL {
                do {
                    try self.document.switchToProjectFile(at: targetURL)
                } catch {
                    NSApp.presentError(error)
                    return
                }
            }

            let expectedBufferID = self.document.state.activeBufferID
            let currentText = self.document.state.text
            guard let result = try? await WoodblockJSEngine.shared.upsertFontSetupEntry(
                sourceText: currentText,
                fontInfo: fontInfo
            ) else {
                return
            }

            guard self.document.state.activeBufferID == expectedBufferID,
                  self.textView.string == currentText else {
                return
            }

            let fullRange = NSRange(location: 0, length: (currentText as NSString).length)
            if self.textView.shouldChangeText(in: fullRange, replacementString: result.nextText) {
                self.textView.replaceCharacters(in: fullRange, with: result.nextText)
                self.textView.didChangeText()
                let aliasRange = NSRange(
                    location: result.aliasFrom,
                    length: max(0, result.aliasTo - result.aliasFrom)
                )
                self.selectAndRevealRange(aliasRange)
            }
        }
    }

    private func resolveFontSetupTargetURL() async -> URL? {
        let candidates = document.state.projectCtexFileURLs()
        let activeURL = document.state.fileURL?.standardizedFileURL
        let openContents = document.state.openBufferContentsByCanonicalURL()

        for url in candidates {
            let content: String
            if url.standardizedFileURL == activeURL {
                content = textView.string
            } else {
                let canonical = ProjectFileService.canonicalURL(url)
                content = openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            }
            if (try? await WoodblockJSEngine.shared.hasFontSetupBlock(in: content)) == true {
                return url
            }
        }

        if let mainURL = candidates.first(where: { $0.lastPathComponent == "main.ctex" }) {
            return mainURL
        }
        if document.state.isActiveFileCtex, let activeURL {
            return activeURL
        }
        return candidates.first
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

    func toggleFold(atLine line: Int) {
        let wasFolded = foldingState.isFolded(atLine: line)
        guard let invalidated = foldingState.toggleFold(atLine: line) else { return }
        // If folding hid the current caret, move caret to the fold anchor so it stays visible.
        if !wasFolded {
            let sel = textView.selectedRange()
            if sel.length == 0, let fold = foldingState.foldedRange(containing: sel.location) {
                textView.setSelectedRange(NSRange(location: fold.range.location, length: 0))
            }
        }
        applyFoldingInvalidation(invalidated)
    }

    func foldCurrent() {
        let line = document.state.cursorLine
        guard let region = foldingState.innermostFoldableRegion(atLine: line),
              let invalidated = foldingState.fold(atLine: region.startLine) else {
            return
        }
        let sel = textView.selectedRange()
        if sel.length == 0, let fold = foldingState.foldedRange(containing: sel.location) {
            textView.setSelectedRange(NSRange(location: fold.range.location, length: 0))
        }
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
        let sel = textView.selectedRange()
        if sel.length == 0, let fold = foldingState.foldedRange(containing: sel.location) {
            textView.setSelectedRange(NSRange(location: fold.range.location, length: 0))
        }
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

    private func updateCursorPosition() {
        let string = textView.string
        let selected = textView.selectedRange()
        let utf16 = string.utf16
        let clampedUTF16 = min(selected.location, utf16.count)
        var line = 1
        var lastNewlineOffset = -1
        var offset = 0
        for unit in utf16 {
            if offset >= clampedUTF16 { break }
            if unit == 0x0A {
                line += 1
                lastNewlineOffset = offset
            }
            offset += 1
        }
        let lineStartUTF16 = lastNewlineOffset + 1
        let startIdx = utf16.index(utf16.startIndex, offsetBy: lineStartUTF16)
        let caretIdx = utf16.index(utf16.startIndex, offsetBy: clampedUTF16)
        let colCount = string[startIdx..<caretIdx].count
        document.state.cursorLine = line
        document.state.cursorColumn = colCount + 1
    }

    // MARK: - Autocomplete & Hover

    private func wireCompletionAndHover() {
        completionController.onCommit = { [weak self] item, result in
            guard let self else { return }
            self.isApplyingCompletion = true
            _ = self.textView.applyCompletion(item, replacing: result.replacementRange)
            self.isApplyingCompletion = false
            self.updateCursorPosition()
        }

        textView.onCompleteRequested = { [weak self] in
            guard let self, self.document.state.isActiveFileCtex else { return }
            self.hoverDwellTask?.cancel()
            self.hoverController.dismiss()
            self.requestCompletions(explicit: true)
        }

        textView.onInterceptCommand = { [weak self] selector in
            guard let self else { return false }
            if self.completionController.isVisible {
                switch selector {
                case #selector(NSResponder.moveDown(_:)):
                    self.completionController.moveSelection(by: 1)
                    return true
                case #selector(NSResponder.moveUp(_:)):
                    self.completionController.moveSelection(by: -1)
                    return true
                case #selector(NSResponder.insertNewline(_:)),
                     #selector(NSResponder.insertTab(_:)):
                    return self.completionController.commitSelected()
                case #selector(NSResponder.cancelOperation(_:)):
                    self.completionController.dismiss()
                    return true
                default:
                    return false
                }
            }
            if self.hoverController.isVisible && selector == #selector(NSResponder.cancelOperation(_:)) {
                self.hoverController.dismiss()
                return true
            }
            return false
        }

        textView.onMouseMovedAtPoint = { [weak self] point in
            self?.handleMouseMoved(at: point)
        }

        textView.onMouseExitedView = { [weak self] in
            guard let self else { return }
            self.hoverDwellTask?.cancel()
            if self.hoverController.isVisible && !self.hoverController.isMouseInsidePanel {
                self.hoverController.dismiss()
            }
        }

        textView.onWillLoseFocusOrMouseDown = { [weak self] in
            self?.dismissEditorPopovers()
        }

        scrollBoundsObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: scrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.captureActiveBufferViewState()
                self?.dismissEditorPopovers()
            }
        }
    }

    private func dismissEditorPopovers() {
        completionTask?.cancel()
        hoverDwellTask?.cancel()
        completionController.dismiss()
        hoverController.dismiss()
    }

    private func maybeTriggerAutoCompletion() {
        guard document.state.isActiveFileCtex else {
            completionController.dismiss()
            return
        }
        let sel = textView.selectedRange()
        guard sel.length == 0 else {
            completionController.dismiss()
            return
        }
        let nsText = textView.string as NSString
        guard sel.location > 0, sel.location <= nsText.length else {
            completionController.dismiss()
            return
        }

        let prevScalar = nsText.character(at: sel.location - 1)
        let triggerChars: Set<unichar> = [
            0x5C, // \
            0x5B, // [
            0x2E, // .
            0x3A, // :
            0x2C, // ,
            0x7B, // {
        ]
        let isTrigger = triggerChars.contains(prevScalar)
        let isIdentifierChar = CharacterSet.alphanumerics.contains(UnicodeScalar(prevScalar) ?? UnicodeScalar(0x20)!)
            || prevScalar == 0x2D // -
            || prevScalar == 0x5F // _
            || prevScalar == 0x2F // /

        if isTrigger {
            // Triggering right after `[`, `:`, `,`, `{` should act like explicit completion
            let explicit = prevScalar == 0x5B || prevScalar == 0x3A || prevScalar == 0x2C || prevScalar == 0x7B
            requestCompletions(explicit: explicit)
        } else if completionController.isVisible && isIdentifierChar {
            requestCompletions(explicit: false)
        } else if isIdentifierChar && isTypingCommandPrefix(in: nsText, before: sel.location) {
            requestCompletions(explicit: false)
        } else {
            completionController.dismiss()
        }
    }

    private func isTypingCommandPrefix(in nsText: NSString, before location: Int) -> Bool {
        var idx = location
        while idx > 0 {
            let ch = nsText.character(at: idx - 1)
            if (ch >= 0x41 && ch <= 0x5A) || (ch >= 0x61 && ch <= 0x7A) {
                idx -= 1
            } else {
                return ch == 0x5C // '\'
            }
        }
        return false
    }

    private func requestCompletions(explicit: Bool) {
        guard let window = view.window else { return }
        let docText = textView.string
        let pos = textView.selectedRange().location
        let snapshot = snapshotProjectContext()

        completionRequestID &+= 1
        let requestID = completionRequestID
        completionTask?.cancel()

        completionTask = Task { [weak self] in
            let extraSources = await Task.detached(priority: .userInitiated) {
                Self.loadExtraSources(from: snapshot)
            }.value
            guard !Task.isCancelled else { return }
            let result = try? await WoodblockJSEngine.shared.completions(
                docText: docText,
                pos: pos,
                explicit: explicit,
                extraSources: extraSources,
                projectFiles: snapshot.projectFiles
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self,
                      self.completionRequestID == requestID,
                      self.textView.string == docText,
                      self.textView.selectedRange().location == pos else {
                    return
                }
                guard let result, !result.items.isEmpty else {
                    self.completionController.dismiss()
                    return
                }
                let anchorRange = NSRange(location: min(result.from, (docText as NSString).length), length: 0)
                let anchorRect = self.textView.firstRect(forCharacterRange: anchorRange, actualRange: nil)
                self.completionController.show(
                    result: result,
                    anchorRectInScreen: anchorRect,
                    in: window,
                    theme: self.textView.theme ?? Theme()
                )
            }
        }
    }

    private func handleMouseMoved(at viewPoint: NSPoint) {
        guard document.state.isActiveFileCtex, !completionController.isVisible else {
            hoverDwellTask?.cancel()
            hoverController.dismiss()
            return
        }

        guard let charIndex = textView.characterIndexUnderMouse(at: viewPoint) else {
            hoverDwellTask?.cancel()
            if hoverController.isVisible && !hoverController.isMouseInsidePanel {
                hoverController.dismiss()
            }
            return
        }

        if let current = hoverController.currentInfo,
           hoverController.isVisible,
           charIndex >= current.from,
           charIndex < current.to {
            return
        }

        hoverDwellTask?.cancel()
        hoverRequestID &+= 1
        let requestID = hoverRequestID
        let docText = textView.string

        hoverDwellTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            let snapshot = await MainActor.run { self?.snapshotProjectContext() }
            let extraSources: [String]
            if let snapshot {
                extraSources = await Task.detached(priority: .utility) {
                    Self.loadExtraSources(from: snapshot)
                }.value
            } else {
                extraSources = []
            }
            guard !Task.isCancelled else { return }
            let info = try? await WoodblockJSEngine.shared.hoverInfo(
                docText: docText,
                pos: charIndex,
                extraSources: extraSources
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self,
                      self.hoverRequestID == requestID,
                      !self.completionController.isVisible,
                      self.textView.string == docText,
                      let window = self.view.window else {
                    return
                }
                guard let info else {
                    if !self.hoverController.isMouseInsidePanel {
                        self.hoverController.dismiss()
                    }
                    return
                }
                let nsLen = (docText as NSString).length
                let safeLoc = max(0, min(nsLen, info.from))
                let safeLen = max(1, min(nsLen - safeLoc, max(1, info.to - info.from)))
                let anchorRect = self.textView.firstRect(
                    forCharacterRange: NSRange(location: safeLoc, length: safeLen),
                    actualRange: nil
                )
                self.hoverController.show(
                    info: info,
                    anchorRectInScreen: anchorRect,
                    in: window,
                    theme: self.textView.theme ?? Theme()
                )
            }
        }
    }

    private struct ProjectContextSnapshot: Sendable {
        let ctexURLs: [URL]
        let openContents: [URL: String]
        let projectFiles: [String]
    }

    private func snapshotProjectContext() -> ProjectContextSnapshot {
        guard let root = document.state.projectRootURL?.standardizedFileURL else {
            return ProjectContextSnapshot(ctexURLs: [], openContents: [:], projectFiles: [])
        }
        let activePath = document.state.fileURL?.standardizedFileURL.path
        let rootPrefix = root.path.hasSuffix("/") ? root.path : root.path + "/"

        var relativePaths: [String] = []
        var ctexURLs: [URL] = []

        func walk(_ nodes: [ProjectFileNode]) {
            for node in nodes {
                if node.isDirectory {
                    if let children = node.children {
                        walk(children)
                    }
                } else {
                    let stdPath = node.url.standardizedFileURL.path
                    if stdPath.hasPrefix(rootPrefix) {
                        let rel = String(stdPath.dropFirst(rootPrefix.count))
                        relativePaths.append(rel)
                    }
                    if node.url.pathExtension.lowercased() == "ctex" && stdPath != activePath {
                        ctexURLs.append(node.url)
                    }
                }
            }
        }
        walk(document.state.projectFiles)

        return ProjectContextSnapshot(
            ctexURLs: ctexURLs,
            openContents: document.state.openBufferContentsByCanonicalURL(),
            projectFiles: relativePaths
        )
    }

    private nonisolated static func loadExtraSources(from snapshot: ProjectContextSnapshot) -> [String] {
        var extraSources: [String] = []
        var totalBytes = 0
        let maxFiles = 20
        let maxBytes = 512 * 1024
        for url in snapshot.ctexURLs.prefix(maxFiles) {
            if Task.isCancelled { return [] }
            guard totalBytes < maxBytes else { break }
            let canonical = ProjectFileService.canonicalURL(url)
            if let text = snapshot.openContents[canonical] ?? (try? String(contentsOf: url, encoding: .utf8)) {
                totalBytes += text.utf8.count
                extraSources.append(text)
            }
        }
        return extraSources
    }
}
