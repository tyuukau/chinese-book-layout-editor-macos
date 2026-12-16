import AppKit
import CoreText

@MainActor
final class LineNumberView: NSRulerView {
    private struct DrawingInfo: Equatable {
        var fontSize: CGFloat
        var highContrast: Bool
        var charWidth: CGFloat
        var normalFont: CGFont
        var boldFont: CGFont
        var normalDigitGlyphs: [CGGlyph]
        var boldDigitGlyphs: [CGGlyph]

        static func == (lhs: DrawingInfo, rhs: DrawingInfo) -> Bool {
            lhs.fontSize == rhs.fontSize
                && lhs.highContrast == rhs.highContrast
                && lhs.charWidth == rhs.charWidth
                && lhs.normalDigitGlyphs == rhs.normalDigitGlyphs
                && lhs.boldDigitGlyphs == rhs.boldDigitGlyphs
        }

        init(normalNSFont: NSFont, boldNSFont: NSFont, highContrast: Bool) {
            self.fontSize = normalNSFont.pointSize
            self.highContrast = highContrast
            self.normalFont = CTFontCopyGraphicsFont(normalNSFont, nil)
            self.boldFont = CTFontCopyGraphicsFont(boldNSFont, nil)
            self.normalDigitGlyphs = Self.digitGlyphs(for: normalNSFont)
            self.boldDigitGlyphs = Self.digitGlyphs(for: boldNSFont)

            var advance = CGSize.zero
            var glyph8 = self.normalDigitGlyphs[8]
            CTFontGetAdvancesForGlyphs(normalNSFont, .horizontal, &glyph8, &advance, 1)
            self.charWidth = max(advance.width, 4)
        }

        private static func digitGlyphs(for font: NSFont) -> [CGGlyph] {
            var chars: [UniChar] = (0...9).map { UniChar(0x30 + $0) }
            var glyphs = [CGGlyph](repeating: 0, count: 10)
            CTFontGetGlyphsForCharacters(font, &chars, &glyphs, 10)
            return glyphs
        }
    }

    private let minimumDigits = 4
    /// Fixed horizontal lane reserved on the right side of the ruler for fold chevrons,
    /// so neither line numbers nor editor text ever shift on fold/unfold or hover.
    private let foldGutterWidth: CGFloat = 16
    private let digitToChevronGap: CGFloat = 4

    private weak var observedTextView: NSTextView?
    nonisolated(unsafe) private var observers: [NSObjectProtocol] = []
    private var dragStartLineRange: NSRange?
    private var cachedDrawingInfo: DrawingInfo?
    private var cachedLineCounter: (text: String, counter: LineCounter)?
    private var gutterTrackingArea: NSTrackingArea?
    private var isHoveringGutter = false
    private var visibleChevronHitTargets: [(lineNumber: Int, rect: NSRect)] = []

    var theme: Theme? {
        didSet { needsDisplay = true }
    }

    var foldingState: CodeFoldingState? {
        didSet { needsDisplay = true }
    }

    var onToggleFold: ((Int) -> Void)?

    init(textView: NSTextView, scrollView: NSScrollView) {
        self.observedTextView = textView
        super.init(scrollView: scrollView, orientation: .verticalRuler)
        self.reservedThicknessForMarkers = 0
        self.clientView = textView
        self.ruleThickness = 48
        observe(textView: textView, scrollView: scrollView)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func observe(textView: NSTextView, scrollView: NSScrollView) {
        let center = NotificationCenter.default
        observers.append(center.addObserver(
            forName: NSText.didChangeNotification,
            object: textView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cachedLineCounter = nil
                self?.updateThickness()
                self?.needsDisplay = true
            }
        })
        observers.append(center.addObserver(
            forName: NSTextView.didChangeSelectionNotification,
            object: textView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.needsDisplay = true
            }
        })
        observers.append(center.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: scrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.needsDisplay = true
            }
        })
        observers.append(center.addObserver(
            forName: NSView.frameDidChangeNotification,
            object: textView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateThickness()
                self?.needsDisplay = true
            }
        })
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let gutterTrackingArea {
            removeTrackingArea(gutterTrackingArea)
        }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        gutterTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        if !isHoveringGutter {
            isHoveringGutter = true
            needsDisplay = true
        }
    }

    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        if isHoveringGutter {
            isHoveringGutter = false
            needsDisplay = true
        }
    }

    static func countLines(in string: String) -> Int {
        var count = 1
        for unit in string.utf16 where unit == 0x0A {
            count += 1
        }
        return count
    }

    func updateThickness() {
        guard let textView = observedTextView else { return }
        let info = currentDrawingInfo()
        let lineCount = Self.countLines(in: textView.string)
        let digits = max(minimumDigits, String(lineCount).count)
        // Always reserve the fixed fold-chevron lane so line numbers and editor text never shift.
        let numberWidth = CGFloat(digits + 1) * info.charWidth
        let width = max(numberWidth + digitToChevronGap + foldGutterWidth, 44).rounded(.up)
        if abs(ruleThickness - width) > 0.5 {
            ruleThickness = width
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        drawHashMarksAndLabels(in: dirtyRect)
    }

    private struct LineDrawingContext {
        let relativeOriginY: CGFloat
        let uniformBaseline: CGFloat
        let info: DrawingInfo
        let baseColor: NSColor
        let normalColor: NSColor
        let activeColor: NSColor
        let activeLineLocation: Int
        let cgContext: CGContext
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let textView = observedTextView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer,
              let scrollView
        else { return }

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        let clippedRect = rect.intersection(bounds)
        guard !clippedRect.isEmpty else { return }
        NSBezierPath(rect: bounds).addClip()

        let bgColor = theme?.background.color ?? textView.backgroundColor
        bgColor.setFill()
        clippedRect.fill()

        guard let cgContext = NSGraphicsContext.current?.cgContext else { return }

        let nsText = textView.string as NSString
        let drawContext = makeLineDrawingContext(
            for: textView,
            layoutManager: layoutManager,
            nsText: nsText,
            cgContext: cgContext
        )

        let visibleRect = scrollView.contentView.bounds
        let visibleGlyphRange = layoutManager.glyphRange(forBoundingRect: visibleRect, in: textContainer)
        let visibleCharRange = layoutManager.characterRange(forGlyphRange: visibleGlyphRange, actualGlyphRange: nil)

        var lineNumber = lineNumberAt(index: visibleCharRange.location, in: nsText)
        var charIndex = nsText.lineRange(for: NSRange(location: visibleCharRange.location, length: 0)).location
        let maxVisibleChar = NSMaxRange(visibleCharRange)
        visibleChevronHitTargets.removeAll(keepingCapacity: true)

        while charIndex <= maxVisibleChar && charIndex < nsText.length {
            let lineRange = nsText.lineRange(for: NSRange(location: charIndex, length: 0))
            if foldingState?.isLineHidden(lineNumber) != true {
                drawLineRow(
                    lineNumber: lineNumber,
                    lineRange: lineRange,
                    layoutManager: layoutManager,
                    context: drawContext
                )
            }
            charIndex = NSMaxRange(lineRange)
            lineNumber += 1
        }

        drawTrailingExtraLineIfNeeded(
            lineNumber: lineNumber,
            nsText: nsText,
            layoutManager: layoutManager,
            context: drawContext
        )
    }

    private func makeLineDrawingContext(
        for textView: NSTextView,
        layoutManager: NSLayoutManager,
        nsText: NSString,
        cgContext: CGContext
    ) -> LineDrawingContext {
        let baseColor = theme?.text.color ?? .secondaryLabelColor
        let highContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        let normalColor = baseColor.withAlphaComponent(highContrast ? 0.6 : 0.4)
        let info = currentDrawingInfo()
        let editorFont = textView.font ?? NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        let uniformBaseline = (layoutManager as? LayoutManager)?.baselineOffset
            ?? layoutManager.defaultBaselineOffset(for: editorFont)

        cgContext.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        cgContext.setFont(info.normalFont)
        cgContext.setFontSize(info.fontSize)
        cgContext.setFillColor(normalColor.cgColor)

        let selectedRange = textView.selectedRange()
        let activeLineRange = nsText.lineRange(for: NSRange(location: min(selectedRange.location, nsText.length), length: 0))

        return LineDrawingContext(
            relativeOriginY: convert(.zero, from: textView).y + textView.textContainerOrigin.y,
            uniformBaseline: uniformBaseline,
            info: info,
            baseColor: baseColor,
            normalColor: normalColor,
            activeColor: baseColor,
            activeLineLocation: activeLineRange.location,
            cgContext: cgContext
        )
    }

    private func drawLineRow(
        lineNumber: Int,
        lineRange: NSRange,
        layoutManager: NSLayoutManager,
        context: LineDrawingContext
    ) {
        let glyphRange = layoutManager.glyphRange(forCharacterRange: lineRange, actualCharacterRange: nil)
        guard glyphRange.location != NSNotFound, glyphRange.location < layoutManager.numberOfGlyphs else { return }
        let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphRange.location, effectiveRange: nil, withoutAdditionalLayout: true)
        guard !lineRect.isEmpty else { return }

        let baselineY = context.relativeOriginY + lineRect.minY + context.uniformBaseline
        let isActive = lineRange.location == context.activeLineLocation
        drawLineNumber(
            lineNumber,
            baselineY: baselineY,
            isActive: isActive,
            info: context.info,
            normalColor: context.normalColor,
            activeColor: context.activeColor,
            in: context.cgContext
        )

        if foldingState?.foldableRegion(atLine: lineNumber) != nil {
            let isFolded = foldingState?.isFolded(atLine: lineNumber) == true
            let chevronCenterY = context.relativeOriginY + lineRect.midY
            drawFoldChevron(
                isFolded: isFolded,
                centerY: chevronCenterY,
                baseColor: context.baseColor,
                activeColor: context.activeColor,
                in: context.cgContext
            )
            let hitRect = NSRect(
                x: bounds.maxX - foldGutterWidth - 2,
                y: context.relativeOriginY + lineRect.minY,
                width: foldGutterWidth + 2,
                height: lineRect.height
            )
            visibleChevronHitTargets.append((lineNumber: lineNumber, rect: hitRect))
        }
    }

    private func drawTrailingExtraLineIfNeeded(
        lineNumber: Int,
        nsText: NSString,
        layoutManager: NSLayoutManager,
        context: LineDrawingContext
    ) {
        guard nsText.length == 0 || (nsText.length > 0 && nsText.character(at: nsText.length - 1) == 10) else {
            return
        }
        let extraRect = layoutManager.extraLineFragmentRect
        guard !extraRect.isEmpty else { return }

        let isActive = context.activeLineLocation == nsText.length
        let baselineY = context.relativeOriginY + extraRect.minY + context.uniformBaseline
        drawLineNumber(
            lineNumber,
            baselineY: baselineY,
            isActive: isActive,
            info: context.info,
            normalColor: context.normalColor,
            activeColor: context.activeColor,
            in: context.cgContext
        )
    }

    override func mouseDown(with event: NSEvent) {
        guard let textView = observedTextView else { return }
        let point = convert(event.locationInWindow, from: nil)

        // Direct hit-test against drawn chevron rects (immune to wrapped lines and folded .null glyphs).
        if let hit = visibleChevronHitTargets.first(where: { $0.rect.contains(point) }) {
            onToggleFold?(hit.lineNumber)
            return
        }

        // Fallback if clicked in the chevron lane before a draw pass refreshed hit targets.
        if point.x >= bounds.maxX - foldGutterWidth,
           let lineRange = lineRange(atRulerY: point.y) {
            let lineNumber = lineNumberAt(index: lineRange.location, in: textView.string as NSString)
            if foldingState?.foldableRegion(atLine: lineNumber) != nil {
                onToggleFold?(lineNumber)
                return
            }
        }

        guard let lineRange = lineRange(atRulerY: point.y) else { return }
        dragStartLineRange = lineRange
        textView.setSelectedRange(lineRange)
        window?.makeFirstResponder(textView)
    }

    override func mouseDragged(with event: NSEvent) {
        guard let textView = observedTextView, let startRange = dragStartLineRange else { return }
        let point = convert(event.locationInWindow, from: nil)
        guard let currentLineRange = lineRange(atRulerY: point.y) else { return }
        let start = min(startRange.location, currentLineRange.location)
        let end = max(NSMaxRange(startRange), NSMaxRange(currentLineRange))
        textView.setSelectedRange(NSRange(location: start, length: end - start))
    }

    override func mouseUp(with event: NSEvent) {
        dragStartLineRange = nil
    }

    private func lineRange(atRulerY y: CGFloat) -> NSRange? {
        guard let textView = observedTextView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer
        else { return nil }

        let nsText = textView.string as NSString
        guard nsText.length > 0, layoutManager.numberOfGlyphs > 0 else {
            return NSRange(location: 0, length: 0)
        }
        let relativeOriginY = convert(.zero, from: textView).y + textView.textContainerOrigin.y
        let textY = max(0, y - relativeOriginY)
        let glyphIndex = layoutManager.glyphIndex(for: NSPoint(x: 0, y: textY), in: textContainer)
        guard glyphIndex < layoutManager.numberOfGlyphs else {
            return nsText.lineRange(for: NSRange(location: nsText.length, length: 0))
        }
        let charIndex = layoutManager.characterIndexForGlyph(at: glyphIndex)
        guard charIndex <= nsText.length else { return nil }
        return nsText.lineRange(for: NSRange(location: min(charIndex, nsText.length), length: 0))
    }

    private func drawLineNumber(
        _ number: Int,
        baselineY: CGFloat,
        isActive: Bool,
        info: DrawingInfo,
        normalColor: NSColor,
        activeColor: NSColor,
        in context: CGContext
    ) {
        var digits: [Int] = []
        var value = max(0, number)
        repeat {
            digits.append(value % 10)
            value /= 10
        } while value > 0

        let rightEdge = bounds.maxX - foldGutterWidth - digitToChevronGap
        let glyphTable = isActive ? info.boldDigitGlyphs : info.normalDigitGlyphs
        let glyphs = digits.map { glyphTable[$0] }
        let positions = digits.indices.map { index in
            // textMatrix has y-scale -1 in flipped view, so negate baselineY to land at +baselineY
            CGPoint(x: rightEdge - CGFloat(index + 1) * info.charWidth, y: -baselineY)
        }

        if isActive {
            context.setFillColor(activeColor.cgColor)
            context.setFont(info.boldFont)
        }
        context.showGlyphs(glyphs, at: positions)
        if isActive {
            context.setFillColor(normalColor.cgColor)
            context.setFont(info.normalFont)
        }
    }

    private func drawFoldChevron(
        isFolded: Bool,
        centerY: CGFloat,
        baseColor: NSColor,
        activeColor: NSColor,
        in context: CGContext
    ) {
        let centerX = bounds.maxX - foldGutterWidth / 2
        let halfSpan: CGFloat = 3.0
        let depth: CGFloat = 2.0

        let color: NSColor
        if isFolded {
            color = activeColor.withAlphaComponent(0.85)
        } else {
            let alpha: CGFloat = isHoveringGutter ? 0.65 : 0.25
            color = baseColor.withAlphaComponent(alpha)
        }

        context.saveGState()
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(1.25)
        context.setLineCap(.round)
        context.setLineJoin(.round)

        if isFolded {
            // Right-pointing chevron ›
            context.move(to: CGPoint(x: centerX - depth * 0.6, y: centerY - halfSpan))
            context.addLine(to: CGPoint(x: centerX + depth, y: centerY))
            context.addLine(to: CGPoint(x: centerX - depth * 0.6, y: centerY + halfSpan))
        } else {
            // Down-pointing chevron ⌄
            context.move(to: CGPoint(x: centerX - halfSpan, y: centerY - depth * 0.6))
            context.addLine(to: CGPoint(x: centerX, y: centerY + depth))
            context.addLine(to: CGPoint(x: centerX + halfSpan, y: centerY - depth * 0.6))
        }
        context.strokePath()
        context.restoreGState()
    }

    private func currentDrawingInfo() -> DrawingInfo {
        let size = observedTextView?.font?.pointSize ?? 13
        let highContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
        if let cached = cachedDrawingInfo,
           abs(cached.fontSize - size) < 0.01,
           cached.highContrast == highContrast {
            return cached
        }
        let info = DrawingInfo(
            normalNSFont: lineNumberFont(bold: false),
            boldNSFont: lineNumberFont(bold: true),
            highContrast: highContrast
        )
        cachedDrawingInfo = info
        return info
    }

    private func lineNumberAt(index: Int, in nsText: NSString) -> Int {
        guard index > 0 else { return 1 }
        let clamped = min(index, nsText.length)
        let string = nsText as String
        let counter: LineCounter
        if let cached = cachedLineCounter, cached.text == string {
            counter = cached.counter
        } else {
            let built = LineCounter(string: string)
            cachedLineCounter = (string, built)
            counter = built
        }
        return counter.lineNumber(at: clamped)
    }

    private func lineNumberFont(bold: Bool) -> NSFont {
        let size = observedTextView?.font?.pointSize ?? 13
        let postScriptName: String
        let fallbackWeight: NSFont.Weight
        if bold {
            let highContrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
            postScriptName = highContrast ? "AvenirNextCondensed-DemiBold" : "AvenirNextCondensed-Medium"
            fallbackWeight = highContrast ? .semibold : .medium
        } else {
            postScriptName = "AvenirNextCondensed-Regular"
            fallbackWeight = .regular
        }
        return NSFont(name: postScriptName, size: size)
            ?? NSFont.monospacedDigitSystemFont(ofSize: size, weight: fallbackWeight)
    }
}
