import AppKit

@MainActor
final class EditorTextView: NSTextView {
    var theme: Theme? {
        didSet { applyTheme() }
    }

    var highlightsCurrentLines: Bool = true {
        didSet { setNeedsDisplay(visibleRect, avoidAdditionalLayout: true) }
    }

    var lineHeightMultiple: CGFloat = 1.2 {
        didSet { if !isBatchingTypography { applyTypography() } }
    }

    var usesAntialias: Bool = true {
        didSet { setNeedsDisplay(visibleRect, avoidAdditionalLayout: true) }
    }

    private var isBatchingTypography = false
    private var currentParagraphStyle: NSParagraphStyle = NSParagraphStyle.default

    func updateTypography(
        font: NSFont,
        lineHeightMultiple: CGFloat,
        usesAntialias: Bool,
        usesLigatures: Bool,
        tabWidth: Int,
        highlightsCurrentLines: Bool,
        wrapsLines: Bool
    ) {
        isBatchingTypography = true
        self.editorFont = font
        self.lineHeightMultiple = lineHeightMultiple
        self.usesAntialias = usesAntialias
        self.usesLigatures = usesLigatures
        self.tabWidth = tabWidth
        self.highlightsCurrentLines = highlightsCurrentLines
        self.wrapsLines = wrapsLines
        isBatchingTypography = false
        applyTypography()
    }

    var usesLigatures: Bool = true {
        didSet { if !isBatchingTypography { applyTypography() } }
    }

    var tabWidth: Int = 2 {
        didSet { if !isBatchingTypography { applyTypography() } }
    }

    var editorFont: NSFont = .monospacedSystemFont(ofSize: 13, weight: .regular) {
        didSet { if !isBatchingTypography { applyTypography() } }
    }

    var onGoToPreview: ((NSRange) -> Void)?
    var onInterceptCommand: ((Selector) -> Bool)?
    var onCompleteRequested: (() -> Void)?
    var onMouseMovedAtPoint: ((NSPoint) -> Void)?
    var onMouseExitedView: (() -> Void)?
    var onWillLoseFocusOrMouseDown: (() -> Void)?
    var onToggleFoldAtLine: ((Int) -> Void)?
    var onWillMutateText: ((NSRange, String?) -> Void)?
    var onSelectMatchRange: ((NSRange) -> Void)?
    var onEffectiveAppearanceChanged: (() -> Void)?
    var foldingState: CodeFoldingState?

    lazy var textFinder: TextFinder = {
        let finder = TextFinder()
        finder.client = self
        return finder
    }()
    private var hoverTrackingArea: NSTrackingArea?

    init(frame frameRect: NSRect = .zero, textStorage: NSTextStorage) {
        let textContainer = NSTextContainer()
        textContainer.widthTracksTextView = true
        textContainer.size.height = .greatestFiniteMagnitude

        let layoutManager = LayoutManager()
        textStorage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(textContainer)

        super.init(frame: frameRect, textContainer: textContainer)

        self.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        self.minSize = .zero
        self.isHorizontallyResizable = false
        self.isVerticallyResizable = true
        self.autoresizingMask = [.width]
        self.textContainerInset = NSSize(width: 2, height: 10)
        self.drawsBackground = true
        self.isEditable = true
        self.isSelectable = true
        self.allowsUndo = true
        self.isRichText = false
        self.importsGraphics = false
        self.isAutomaticQuoteSubstitutionEnabled = false
        self.isAutomaticDashSubstitutionEnabled = false
        self.isAutomaticTextReplacementEnabled = false
        self.isAutomaticSpellingCorrectionEnabled = false
        self.usesFindBar = false
        self.usesFontPanel = false
        self.isIncrementalSearchingEnabled = false
        self.postsFrameChangedNotifications = true
        self.typingAttributes[.font] = self.editorFont
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Line Wrapping

    var contentAreaSize: NSSize {
        guard let clipView = enclosingScrollView?.contentView else { return frame.size }
        let insets = clipView.contentInsets
        return NSSize(
            width: clipView.bounds.width - insets.left - insets.right,
            height: clipView.bounds.height - insets.top - insets.bottom
        )
    }

    var wrapsLines: Bool {
        get { textContainer?.widthTracksTextView ?? true }
        set {
            guard newValue != wrapsLines, let textContainer else { return }

            enclosingScrollView?.hasHorizontalScroller = !newValue
            isHorizontallyResizable = !newValue

            if newValue {
                let width = contentAreaSize.width
                if width > 0 {
                    frame.size.width = width
                    textContainer.size.width = width
                }
                textContainer.widthTracksTextView = true
                autoresizingMask = [.width]
            } else {
                textContainer.widthTracksTextView = false
                textContainer.size = NSSize(
                    width: CGFloat.greatestFiniteMagnitude,
                    height: CGFloat.greatestFiniteMagnitude
                )
                autoresizingMask = [.width, .height]
            }
        }
    }

    // MARK: - Drawing

    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)

        guard highlightsCurrentLines,
              let lineHighlightColor = theme?.lineHighlight.color,
              let layoutManager,
              let textContainer
        else { return }

        let nsText = string as NSString
        var highlightedRects: [NSRect] = []
        let origin = textContainerOrigin

        for selectedRangeValue in selectedRanges {
            let selectedRange = selectedRangeValue.rangeValue
            let clampedLocation = min(selectedRange.location, nsText.length)
            let lineRange = nsText.lineRange(for: NSRange(location: clampedLocation, length: 0))
            let glyphRange = layoutManager.glyphRange(forCharacterRange: lineRange, actualCharacterRange: nil)

            if glyphRange.length > 0 {
                let boundingRect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
                var lineRect = NSRect(
                    x: bounds.minX,
                    y: boundingRect.minY + origin.y,
                    width: bounds.width,
                    height: boundingRect.height
                )
                lineRect = lineRect.intersection(rect)
                if !lineRect.isNull {
                    highlightedRects.append(lineRect)
                }
            } else if nsText.length == 0 || clampedLocation == nsText.length {
                let extraRect = layoutManager.extraLineFragmentRect
                if !extraRect.isEmpty {
                    var lineRect = NSRect(
                        x: bounds.minX,
                        y: extraRect.minY + origin.y,
                        width: bounds.width,
                        height: extraRect.height
                    )
                    lineRect = lineRect.intersection(rect)
                    if !lineRect.isNull {
                        highlightedRects.append(lineRect)
                    }
                }
            }
        }

        if !highlightedRects.isEmpty {
            lineHighlightColor.setFill()
            for lineRect in highlightedRects {
                lineRect.fill()
            }
        }
    }

    override func setSelectedRanges(_ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting stillSelectingFlag: Bool) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelectingFlag)
        enforceBaseTypingAttributes()
        if highlightsCurrentLines {
            setNeedsDisplay(visibleRect, avoidAdditionalLayout: true)
        }
    }

    private func enforceBaseTypingAttributes() {
        var typing = typingAttributes
        var changed = false
        if (typing[.font] as? NSFont) != editorFont {
            typing[.font] = editorFont
            changed = true
        }
        if (typing[.paragraphStyle] as? NSParagraphStyle) != currentParagraphStyle {
            typing[.paragraphStyle] = currentParagraphStyle
            changed = true
        }
        let expectedLigature = usesLigatures ? 1 : 0
        if (typing[.ligature] as? Int) != expectedLigature {
            typing[.ligature] = expectedLigature
            changed = true
        }
        if let theme, (typing[.foregroundColor] as? NSColor) != theme.text.color {
            typing[.foregroundColor] = theme.text.color
            changed = true
        }
        if changed {
            typingAttributes = typing
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        onEffectiveAppearanceChanged?()
    }

    // MARK: - Theme & Typography

    func applyTheme() {
        guard let theme else { return }

        if textColor != theme.text.color {
            textColor = theme.text.color
            if let textStorage, textStorage.length > 0 {
                let fullRange = NSRange(location: 0, length: textStorage.length)
                textStorage.addAttribute(.font, value: editorFont, range: fullRange)
            }
        } else if typingAttributes[.foregroundColor] as? NSColor != theme.text.color {
            typingAttributes[.foregroundColor] = theme.text.color
        }

        backgroundColor = theme.background.color
        insertionPointColor = theme.insertionPointColor

        var selectedAttrs = selectedTextAttributes
        selectedAttrs[.backgroundColor] = theme.selectionColor
        selectedAttrs[.foregroundColor] = nil
        selectedTextAttributes = selectedAttrs

        enclosingScrollView?.backgroundColor = theme.background.color
        enclosingScrollView?.scrollerKnobStyle = theme.isDarkTheme ? .light : .dark
        enclosingScrollView?.verticalRulerView?.needsDisplay = true

        if let customLM = layoutManager as? LayoutManager {
            customLM.theme = theme
        }
        layoutManager?.invalidateHighlight(theme: theme)
        setNeedsDisplay(visibleRect, avoidAdditionalLayout: true)
    }

    func applyTypography() {
        let clampedMultiple = max(0.8, lineHeightMultiple)
        if let customLM = layoutManager as? LayoutManager {
            customLM.textFont = editorFont
            customLM.lineHeightMultiple = clampedMultiple
        }

        let targetLineHeight: CGFloat
        if let customLM = layoutManager as? LayoutManager {
            targetLineHeight = customLM.lineHeight
        } else {
            let baseLineHeight = layoutManager?.defaultLineHeight(for: editorFont)
                ?? ceil(editorFont.ascender - editorFont.descender)
            targetLineHeight = ceil(clampedMultiple * baseLineHeight)
        }

        let paragraphStyle = NSMutableParagraphStyle()
        let spaceWidth = (" " as NSString).size(withAttributes: [.font: editorFont]).width
        paragraphStyle.tabStops = []
        paragraphStyle.defaultTabInterval = max(spaceWidth * CGFloat(max(1, tabWidth)), 8)
        paragraphStyle.minimumLineHeight = targetLineHeight
        paragraphStyle.maximumLineHeight = targetLineHeight
        paragraphStyle.lineSpacing = 0
        currentParagraphStyle = paragraphStyle

        if let editorStorage = textStorage as? EditorTextStorage {
            editorStorage.baseFont = editorFont
        }

        font = editorFont
        defaultParagraphStyle = paragraphStyle

        var typing = typingAttributes
        typing[.font] = editorFont
        typing[.paragraphStyle] = paragraphStyle
        typing[.ligature] = usesLigatures ? 1 : 0
        if let theme {
            typing[.foregroundColor] = theme.text.color
        }
        typingAttributes = typing

        if let textStorage, textStorage.length > 0 {
            let fullRange = NSRange(location: 0, length: textStorage.length)
            textStorage.beginEditing()
            textStorage.addAttributes([
                .font: editorFont,
                .paragraphStyle: paragraphStyle,
                .ligature: usesLigatures ? 1 : 0
            ], range: fullRange)
            if let theme {
                textStorage.addAttribute(.foregroundColor, value: theme.text.color, range: fullRange)
            }
            textStorage.endEditing()
            if let theme {
                layoutManager?.invalidateHighlight(theme: theme)
            }
        } else if let layoutManager, let textContainer {
            layoutManager.ensureLayout(for: textContainer)
        }

        enclosingScrollView?.verticalRulerView?.needsDisplay = true
        setNeedsDisplay(visibleRect, avoidAdditionalLayout: true)
    }

    // MARK: - Context Menu (Go to Preview)

    override func menu(for event: NSEvent) -> NSMenu? {
        let baseMenu = super.menu(for: event) ?? NSMenu()
        let selected = selectedRange()
        let targetRange: NSRange?
        if selected.length > 0 {
            targetRange = selected
        } else {
            let point = convert(event.locationInWindow, from: nil)
            let charIdx = characterIndexForInsertion(at: point)
            let len = (string as NSString).length
            if len > 0 {
                let clamped = min(max(0, charIdx), len - 1)
                targetRange = NSRange(location: clamped, length: 1)
            } else {
                targetRange = nil
            }
        }

        let item = NSMenuItem(
            title: "Go to Preview",
            action: #selector(handleContextMenuGoToPreview(_:)),
            keyEquivalent: ""
        )
        item.target = self
        if let targetRange {
            item.representedObject = NSValue(range: targetRange)
        }
        baseMenu.insertItem(NSMenuItem.separator(), at: 0)

        if let targetLoc = targetRange?.location, let foldingState {
            let lineNum = lineNumber(atUTF16Index: targetLoc)
            if let activeFold = foldingState.activeFold(atOrContainingLine: lineNum) {
                let unfoldItem = NSMenuItem(
                    title: "Unfold",
                    action: #selector(handleContextMenuToggleFold(_:)),
                    keyEquivalent: ""
                )
                unfoldItem.target = self
                unfoldItem.representedObject = activeFold.startLine
                baseMenu.insertItem(unfoldItem, at: 0)
            } else if let region = foldingState.innermostFoldableRegion(atLine: lineNum) {
                let foldItem = NSMenuItem(
                    title: "Fold",
                    action: #selector(handleContextMenuToggleFold(_:)),
                    keyEquivalent: ""
                )
                foldItem.target = self
                foldItem.representedObject = region.startLine
                baseMenu.insertItem(foldItem, at: 0)
            }
        }

        baseMenu.insertItem(item, at: 0)
        return baseMenu
    }

    @objc private func handleContextMenuGoToPreview(_ sender: NSMenuItem) {
        let range = (sender.representedObject as? NSValue)?.rangeValue ?? selectedRange()
        onGoToPreview?(range)
    }

    @objc private func handleContextMenuToggleFold(_ sender: NSMenuItem) {
        guard let line = sender.representedObject as? Int else { return }
        onToggleFoldAtLine?(line)
    }

    private func lineNumber(atUTF16Index index: Int) -> Int {
        CtexTextUtilities.lineAndColumn(in: string, atUTF16Offset: index).line
    }

    // MARK: - Autocomplete & Hover Support

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        let point = convert(event.locationInWindow, from: nil)
        if let customLM = layoutManager as? LayoutManager,
           customLM.foldedRange(atViewPoint: point, textContainerOrigin: textContainerOrigin) != nil {
            NSCursor.pointingHand.set()
            return
        }
        onMouseMovedAtPoint?(point)
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onMouseExitedView?()
    }

    override func mouseDown(with event: NSEvent) {
        onWillLoseFocusOrMouseDown?()
        let point = convert(event.locationInWindow, from: nil)
        if let customLM = layoutManager as? LayoutManager,
           let fold = customLM.foldedRange(atViewPoint: point, textContainerOrigin: textContainerOrigin) {
            onToggleFoldAtLine?(fold.startLine)
            return
        }
        super.mouseDown(with: event)
    }

    override func shouldChangeText(in affectedCharRange: NSRange, replacementString: String?) -> Bool {
        let allowed = super.shouldChangeText(in: affectedCharRange, replacementString: replacementString)
        if allowed {
            onWillMutateText?(affectedCharRange, replacementString)
        }
        return allowed
    }

    override func resignFirstResponder() -> Bool {
        onWillLoseFocusOrMouseDown?()
        return super.resignFirstResponder()
    }

    override func complete(_ sender: Any?) {
        if let onCompleteRequested {
            onCompleteRequested()
        } else {
            super.complete(sender)
        }
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        // Control+Space triggers explicit CTEX completion
        if flags == .control && event.charactersIgnoringModifiers == " " {
            onCompleteRequested?()
            return
        }
        super.keyDown(with: event)
    }

    override func doCommand(by commandSelector: Selector) {
        if onInterceptCommand?(commandSelector) == true {
            return
        }
        super.doCommand(by: commandSelector)
    }

    /// Returns the UTF-16 character index strictly under `viewPoint`, or `nil` if the
    /// pointer is over empty margin/whitespace past a line's last glyph.
    func characterIndexUnderMouse(at viewPoint: NSPoint) -> Int? {
        guard let layoutManager, let textContainer else { return nil }
        let nsText = string as NSString
        guard nsText.length > 0 else { return nil }

        let containerPoint = NSPoint(
            x: viewPoint.x - textContainerOrigin.x,
            y: viewPoint.y - textContainerOrigin.y
        )
        guard containerPoint.x >= 0, containerPoint.y >= 0 else { return nil }

        var fraction: CGFloat = 0
        let glyphIndex = layoutManager.glyphIndex(
            for: containerPoint,
            in: textContainer,
            fractionOfDistanceThroughGlyph: &fraction
        )
        guard glyphIndex < layoutManager.numberOfGlyphs else { return nil }

        let glyphRect = layoutManager.boundingRect(
            forGlyphRange: NSRange(location: glyphIndex, length: 1),
            in: textContainer
        )
        guard glyphRect.insetBy(dx: -2, dy: -2).contains(containerPoint) else { return nil }

        let charIndex = layoutManager.characterIndexForGlyph(at: glyphIndex)
        guard charIndex < nsText.length else { return nil }
        return charIndex
    }

    /// Applies `item` over `range` via `NSTextView` undo-aware replacement and selects
    /// the snippet's first placeholder range (if any).
    @discardableResult
    func applyCompletion(_ item: CtexCompletionItem, replacing range: NSRange) -> Bool {
        let nsText = string as NSString
        let safeLoc = max(0, min(nsText.length, range.location))
        let safeLen = max(0, min(nsText.length - safeLoc, range.length))
        let safeRange = NSRange(location: safeLoc, length: safeLen)

        guard shouldChangeText(in: safeRange, replacementString: item.insertText) else {
            return false
        }
        replaceCharacters(in: safeRange, with: item.insertText)
        didChangeText()

        let updatedLength = (string as NSString).length
        let targetLoc = max(0, min(updatedLength, safeLoc + item.selectionOffset))
        let targetLen = max(0, min(updatedLength - targetLoc, item.selectionLength))
        setSelectedRange(NSRange(location: targetLoc, length: targetLen))
        return true
    }

    // MARK: - TextFinderClient

    override func performTextFinderAction(_ sender: Any?) {
        performEditorTextFinderAction(sender)
    }

    override func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(performTextFinderAction(_:))
            || item.action == #selector(performEditorTextFinderAction(_:))
        {
            guard let action = TextFinder.Action(rawValue: item.tag) else { return false }
            return textFinder.validateAction(action)
        }
        if item.action == #selector(matchNext(_:)) {
            return textFinder.validateAction(.nextMatch)
        }
        if item.action == #selector(matchPrevious(_:)) {
            return textFinder.validateAction(.previousMatch)
        }
        return super.validateUserInterfaceItem(item)
    }
}

extension EditorTextView: TextFinderClient {
    @objc func performEditorTextFinderAction(_ sender: Any?) {
        guard let tag = (sender as? any NSValidatedUserInterfaceItem)?.tag ?? (sender as? NSControl)?.tag,
              let action = TextFinder.Action(rawValue: tag)
        else { return }
        textFinder.performAction(action)
    }

    @objc func matchNext(_ sender: Any?) {
        textFinder.performAction(.nextMatch)
    }

    @objc func matchPrevious(_ sender: Any?) {
        textFinder.performAction(.previousMatch)
    }

    @objc func incrementalSearch(_ sender: Any?) {
        textFinder.incrementalSearch()
    }
}
