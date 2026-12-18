import AppKit

extension NSAttributedString.Key {
    static let syntaxType = NSAttributedString.Key("ChineseBookLayoutEditor.SyntaxType")
}

protocol ValidationIgnorable: NSLayoutManager {
    var ignoresDisplayValidation: Bool { get set }
}

final class LayoutManager: NSLayoutManager, ValidationIgnorable, NSLayoutManagerDelegate {
    var ignoresDisplayValidation = false

    var foldingState: CodeFoldingState?
    var theme: Theme?

    var textFont: NSFont = .monospacedSystemFont(ofSize: 13, weight: .regular) {
        didSet {
            cachedDefaultLineHeight = defaultLineHeight(for: textFont)
            cachedDefaultBaselineOffset = defaultBaselineOffset(for: textFont)
        }
    }

    var lineHeightMultiple: CGFloat = 1.2

    private var cachedDefaultLineHeight: CGFloat = 16
    private var cachedDefaultBaselineOffset: CGFloat = 12

    var lineHeight: CGFloat {
        ceil(lineHeightMultiple * cachedDefaultLineHeight)
    }

    var baselineOffset: CGFloat {
        let capHeight = (textFont.capHeight > 0) ? textFont.capHeight : textFont.ascender
        let diff = textFont.ascender - capHeight
        return (lineHeight + cachedDefaultBaselineOffset - diff) / 2
    }

    override init() {
        super.init()
        self.usesFontLeading = false
        self.delegate = self
        self.cachedDefaultLineHeight = defaultLineHeight(for: textFont)
        self.cachedDefaultBaselineOffset = defaultBaselineOffset(for: textFont)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setExtraLineFragmentRect(_ fragmentRect: NSRect, usedRect: NSRect, textContainer container: NSTextContainer) {
        var fragmentRect = fragmentRect
        fragmentRect.size.height = lineHeight
        var usedRect = usedRect
        usedRect.size.height = lineHeight
        super.setExtraLineFragmentRect(fragmentRect, usedRect: usedRect, textContainer: container)
    }

    // MARK: - Code Folding Invalidation

    func invalidateFolding(for characterRange: NSRange?) {
        let fullLength = attributedString().length
        guard fullLength > 0 else { return }
        let target: NSRange
        if let characterRange {
            let start = max(0, characterRange.location - 1)
            let end = min(fullLength, NSMaxRange(characterRange) + 1)
            target = NSRange(location: start, length: max(0, end - start))
        } else {
            target = NSRange(location: 0, length: fullLength)
        }
        guard target.length > 0 else { return }
        invalidateGlyphs(forCharacterRange: target, changeInLength: 0, actualCharacterRange: nil)
        invalidateLayout(forCharacterRange: target, actualCharacterRange: nil)
        invalidateDisplay(forCharacterRange: target)
    }

    // MARK: - Inline Fold Badge Geometry & Hit-Testing

    private func badgeFont() -> NSFont {
        NSFont.monospacedSystemFont(ofSize: max(9, textFont.pointSize * 0.82), weight: .medium)
    }

    private func badgeWidth(for fold: FoldedRange) -> CGFloat {
        let label = "…" as NSString
        let size = label.size(withAttributes: [.font: badgeFont()])
        return ceil(size.width + 14) // horizontal pill padding + outer breathing room
    }

    private func badgePillRect(for fold: FoldedRange, origin: NSPoint) -> NSRect? {
        guard let textStorage, fold.range.location < textStorage.length else { return nil }
        let glyphIndex = glyphIndexForCharacter(at: fold.range.location)
        guard glyphIndex != NSNotFound, glyphIndex < numberOfGlyphs else { return nil }
        let lineRect = lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil, withoutAdditionalLayout: true)
        guard !lineRect.isEmpty else { return nil }
        let glyphLoc = location(forGlyphAt: glyphIndex)
        let totalWidth = badgeWidth(for: fold)
        let pillWidth = max(16, totalWidth - 4)
        let pillHeight = min(lineHeight - 2, max(12, textFont.pointSize * 1.05))
        let x = origin.x + lineRect.minX + glyphLoc.x + 2
        let y = origin.y + lineRect.minY + (lineRect.height - pillHeight) / 2
        return NSRect(x: x, y: y, width: pillWidth, height: pillHeight)
    }

    func foldedRange(atViewPoint point: NSPoint, textContainerOrigin origin: NSPoint) -> FoldedRange? {
        guard let foldingState, foldingState.hasFoldedRegions else { return nil }
        for fold in foldingState.effectiveFoldedRanges {
            if let rect = badgePillRect(for: fold, origin: origin),
               rect.insetBy(dx: -2, dy: -2).contains(point) {
                return fold
            }
        }
        return nil
    }

    // MARK: - NSLayoutManager Drawing

    override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        super.drawGlyphs(forGlyphRange: glyphsToShow, at: origin)

        guard let foldingState, foldingState.hasFoldedRegions, glyphsToShow.length > 0 else { return }
        let charRange = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
        guard charRange.length > 0 else { return }

        let baseColor = theme?.text.color ?? NSColor.labelColor
        let isDark = theme?.isDarkTheme ?? false
        let fillColor = baseColor.withAlphaComponent(isDark ? 0.14 : 0.09)
        let strokeColor = baseColor.withAlphaComponent(isDark ? 0.28 : 0.20)
        let textColor = baseColor.withAlphaComponent(0.75)

        let font = badgeFont()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor,
        ]
        let label = "…" as NSString
        let labelSize = label.size(withAttributes: attrs)

        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        for fold in foldingState.effectiveFoldedRanges {
            let anchor = fold.range.location
            if anchor < charRange.location { continue }
            if anchor >= NSMaxRange(charRange) { break }

            guard let pillRect = badgePillRect(for: fold, origin: origin) else { continue }
            let path = NSBezierPath(roundedRect: pillRect, xRadius: 3.5, yRadius: 3.5)
            fillColor.setFill()
            path.fill()
            strokeColor.setStroke()
            path.lineWidth = 0.75
            path.stroke()

            let textOrigin = NSPoint(
                x: pillRect.midX - labelSize.width / 2,
                y: pillRect.midY - labelSize.height / 2
            )
            label.draw(at: textOrigin, withAttributes: attrs)
        }
    }

    // MARK: - NSLayoutManagerDelegate

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldGenerateGlyphs glyphs: UnsafePointer<CGGlyph>,
        properties props: UnsafePointer<NSLayoutManager.GlyphProperty>,
        characterIndexes charIndexes: UnsafePointer<Int>,
        font aFont: NSFont,
        forGlyphRange glyphRange: NSRange
    ) -> Int {
        guard let foldingState,
              let firstFold = foldingState.effectiveFoldedRanges.first,
              let lastFold = foldingState.effectiveFoldedRanges.last,
              glyphRange.length > 0 else {
            return 0
        }

        // Fast O(1) skip when this glyph chunk does not overlap any folded range.
        let chunkFirstChar = charIndexes[0]
        let chunkLastChar = charIndexes[glyphRange.length - 1]
        if chunkLastChar < firstFold.range.location || chunkFirstChar >= NSMaxRange(lastFold.range) {
            return 0
        }

        let nsString = textStorage?.string as NSString?
        var modifiedProps: [NSLayoutManager.GlyphProperty]?
        for i in 0..<glyphRange.length {
            let charIndex = charIndexes[i]
            if let fold = foldingState.foldedRange(containing: charIndex) {
                if modifiedProps == nil {
                    modifiedProps = Array(UnsafeBufferPointer(start: props, count: glyphRange.length))
                }
                if charIndex == fold.range.location {
                    modifiedProps?[i] = .controlCharacter
                } else if let nsString, charIndex < nsString.length {
                    let ch = nsString.character(at: charIndex)
                    // Keep interior newlines as line breaks for large folds (and block/heading folds)
                    // so NSATSTypesetter never overflows its 8192-glyph run buffer; `shouldSetLineFragmentRect`
                    // collapses those hidden line fragments to 0 height.
                    let isNewline = (ch == 0x0A || ch == 0x0D)
                    let isLastCharOfFold = (charIndex == NSMaxRange(fold.range) - 1)
                    if isNewline && (!isLastCharOfFold || fold.range.length > 2048) {
                        // Preserve original line-break control property
                    } else {
                        modifiedProps?[i] = .null
                    }
                } else {
                    modifiedProps?[i] = .null
                }
            }
        }

        guard let modifiedProps else { return 0 }
        modifiedProps.withUnsafeBufferPointer { ptr in
            layoutManager.setGlyphs(
                glyphs,
                properties: ptr.baseAddress!,
                characterIndexes: charIndexes,
                font: aFont,
                forGlyphRange: glyphRange
            )
        }
        return glyphRange.length
    }

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldUse action: NSLayoutManager.ControlCharacterAction,
        forControlCharacterAt charIndex: Int
    ) -> NSLayoutManager.ControlCharacterAction {
        if foldingState?.foldedRange(atAnchor: charIndex) != nil {
            return .whitespace
        }
        return action
    }

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        boundingBoxForControlGlyphAt glyphIndex: Int,
        for textContainer: NSTextContainer,
        proposedLineFragment proposedRect: NSRect,
        glyphPosition: NSPoint,
        characterIndex charIndex: Int
    ) -> NSRect {
        if let fold = foldingState?.foldedRange(atAnchor: charIndex) {
            return NSRect(x: 0, y: 0, width: badgeWidth(for: fold), height: lineHeight)
        }
        return .zero
    }

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldSetLineFragmentRect lineFragmentRect: UnsafeMutablePointer<NSRect>,
        lineFragmentUsedRect: UnsafeMutablePointer<NSRect>,
        baselineOffset: UnsafeMutablePointer<CGFloat>,
        in textContainer: NSTextContainer,
        forGlyphRange glyphRange: NSRange
    ) -> Bool {
        // Collapse phantom line fragments that TextKit 1 splits across >8192 consecutive `.null` glyphs.
        if let foldingState, foldingState.hasFoldedRegions, glyphRange.length > 0 {
            let charRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
            if charRange.length > 0,
               let fold = foldingState.foldedRange(containing: charRange.location),
               charRange.location > fold.range.location,
               NSMaxRange(charRange) <= NSMaxRange(fold.range) {
                lineFragmentRect.pointee.size.height = 0
                lineFragmentUsedRect.pointee.size.height = 0
                baselineOffset.pointee = 0
                return true
            }
        }
        lineFragmentRect.pointee.size.height = lineHeight
        lineFragmentUsedRect.pointee.size.height = lineHeight
        baselineOffset.pointee = self.baselineOffset
        return true
    }

    override func invalidateDisplay(forCharacterRange charRange: NSRange) {
        if ignoresDisplayValidation { return }
        super.invalidateDisplay(forCharacterRange: charRange)
    }
}

extension NSTextStorage {
    @MainActor
    func apply(highlights: [Highlight], theme: Theme?, in range: NSRange) {
        guard length > 0 else { return }
        for layoutManager in layoutManagers {
            layoutManager.apply(highlights: highlights, theme: theme, in: range)
        }
    }
}

extension NSLayoutManager {
    @MainActor
    func groupTemporaryAttributesUpdate(in range: NSRange, work: () -> Void) {
        if let ignorable = self as? any ValidationIgnorable {
            ignorable.ignoresDisplayValidation = true
            defer {
                ignorable.ignoresDisplayValidation = false
                invalidateDisplay(forCharacterRange: range)
            }
            work()
        } else {
            work()
            invalidateDisplay(forCharacterRange: range)
        }
    }

    @MainActor
    func apply(highlights: [Highlight], theme: Theme?, in range: NSRange) {
        let fullLength = attributedString().length
        guard fullLength > 0 else { return }
        let clampedRange = NSIntersectionRange(range, NSRange(location: 0, length: fullLength))
        guard clampedRange.length > 0 else { return }

        groupTemporaryAttributesUpdate(in: clampedRange) {
            removeTemporaryAttribute(.foregroundColor, forCharacterRange: clampedRange)
            removeTemporaryAttribute(.syntaxType, forCharacterRange: clampedRange)

            for highlight in highlights {
                let target = NSIntersectionRange(highlight.range, clampedRange)
                guard target.length > 0 else { continue }

                addTemporaryAttribute(.syntaxType, value: highlight.type.rawValue, forCharacterRange: target)
                if let color = theme?.style(for: highlight.type).color {
                    addTemporaryAttribute(.foregroundColor, value: color, forCharacterRange: target)
                }
            }
        }
    }

    @MainActor
    func invalidateHighlight(theme: Theme) {
        let targetRange = NSRange(location: 0, length: attributedString().length)
        guard targetRange.length > 0 else { return }

        groupTemporaryAttributesUpdate(in: targetRange) {
            var index = 0
            while index < targetRange.length {
                var effectiveRange = NSRange(location: 0, length: 0)
                let value = temporaryAttribute(
                    .syntaxType,
                    atCharacterIndex: index,
                    longestEffectiveRange: &effectiveRange,
                    in: targetRange
                ) as? String

                if let value, let type = SyntaxType(rawValue: value) {
                    addTemporaryAttribute(.foregroundColor, value: theme.style(for: type).color, forCharacterRange: effectiveRange)
                } else {
                    removeTemporaryAttribute(.foregroundColor, forCharacterRange: effectiveRange)
                }
                index = max(NSMaxRange(effectiveRange), index + 1)
            }
        }
    }

    @MainActor
    func syntaxHighlights() -> [Highlight] {
        let targetRange = NSRange(location: 0, length: attributedString().length)
        var result: [Highlight] = []
        var index = 0
        while index < targetRange.length {
            var effectiveRange = NSRange(location: 0, length: 0)
            let value = temporaryAttribute(
                .syntaxType,
                atCharacterIndex: index,
                longestEffectiveRange: &effectiveRange,
                in: targetRange
            ) as? String

            if let value, let type = SyntaxType(rawValue: value) {
                result.append(Highlight(type: type, range: effectiveRange))
            }
            index = max(NSMaxRange(effectiveRange), index + 1)
        }
        return result
    }
}
