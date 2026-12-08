import AppKit

extension NSAttributedString.Key {
    static let syntaxType = NSAttributedString.Key("ChineseBookLayoutEditor.SyntaxType")
}

protocol ValidationIgnorable: NSLayoutManager {
    var ignoresDisplayValidation: Bool { get set }
}

final class LayoutManager: NSLayoutManager, ValidationIgnorable, NSLayoutManagerDelegate {
    var ignoresDisplayValidation = false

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
        lineHeightMultiple * cachedDefaultLineHeight
    }

    var baselineOffset: CGFloat {
        let capHeight = (textFont.capHeight > 0) ? textFont.capHeight : textFont.ascender
        let diff = textFont.ascender - capHeight
        return (lineHeight + cachedDefaultBaselineOffset - diff) / 2
    }

    override init() {
        super.init()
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

    func layoutManager(
        _ layoutManager: NSLayoutManager,
        shouldSetLineFragmentRect lineFragmentRect: UnsafeMutablePointer<NSRect>,
        lineFragmentUsedRect: UnsafeMutablePointer<NSRect>,
        baselineOffset: UnsafeMutablePointer<CGFloat>,
        in textContainer: NSTextContainer,
        forGlyphRange glyphRange: NSRange
    ) -> Bool {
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
