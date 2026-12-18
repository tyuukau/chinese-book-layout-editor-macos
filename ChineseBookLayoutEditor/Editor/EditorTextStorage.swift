import AppKit
import CoreText

/// Plain-text `NSTextStorage` subclass that replaces AppKit's greedy `fixFontAttribute(in:)`
/// with deterministic per-character font resolution along `baseFont` + its `.cascadeList`.
///
/// AppKit's default `fixFontAttribute(in:)` retains a resolved system fallback font across
/// subsequent characters that the fallback font also happens to cover (e.g. `"一　二"` bleeds
/// `.HiraKakuInterface-W4` from `"　"` onto `"二"`, bypassing `PlangothicP1`). Resolving each
/// composed character sequence independently against `preferredFonts` guarantees fallback fonts
/// never bleed onto neighboring characters while still providing TextKit 1 concrete `.font` runs.
final class EditorTextStorage: NSTextStorage {
    private let backing = NSMutableAttributedString()
    private var preferredFonts: [NSFont] = []
    private var fallbackCache: [String: NSFont] = [:]
    private let maxFallbackCacheEntries = 4096

    var baseFont: NSFont = .monospacedSystemFont(ofSize: 13, weight: .regular) {
        didSet {
            if oldValue != baseFont || preferredFonts.isEmpty {
                rebuildPreferredFonts()
            }
        }
    }

    override init() {
        super.init()
        rebuildPreferredFonts()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        rebuildPreferredFonts()
    }

    required init?(pasteboardPropertyList propertyList: Any, ofType type: NSPasteboard.PasteboardType) {
        super.init(pasteboardPropertyList: propertyList, ofType: type)
        rebuildPreferredFonts()
    }

    // MARK: - NSTextStorage Primitives

    override var string: String {
        backing.string
    }

    override func attributes(at location: Int, effectiveRange range: NSRangePointer?) -> [NSAttributedString.Key: Any] {
        backing.attributes(at: location, effectiveRange: range)
    }

    override func replaceCharacters(in range: NSRange, with str: String) {
        beginEditing()
        backing.replaceCharacters(in: range, with: str)
        edited(.editedCharacters, range: range, changeInLength: (str as NSString).length - range.length)
        endEditing()
    }

    override func setAttributes(_ attrs: [NSAttributedString.Key: Any]?, range: NSRange) {
        beginEditing()
        backing.setAttributes(attrs, range: range)
        edited(.editedAttributes, range: range, changeInLength: 0)
        endEditing()
    }

    // MARK: - Non-Bleeding Font Fixing

    override func fixAttributes(in range: NSRange) {
        // Intentionally skip `fixFontAttribute(in:)` so AppKit cannot greedily extend
        // a system fallback font across subsequent characters covered by `preferredFonts`.
        fixParagraphStyleAttribute(in: range)
        fixAttachmentAttribute(in: range)
        fixFontsNonBleeding(in: range)
    }

    private func rebuildPreferredFonts() {
        var chain: [NSFont] = [baseFont]
        let size = baseFont.pointSize
        if let descriptors = baseFont.fontDescriptor.object(forKey: .cascadeList) as? [NSFontDescriptor] {
            for descriptor in descriptors {
                if let font = NSFont(descriptor: descriptor, size: size), !chain.contains(font) {
                    chain.append(font)
                }
            }
        }
        preferredFonts = chain
        fallbackCache.removeAll(keepingCapacity: true)
    }

    private func fixFontsNonBleeding(in range: NSRange) {
        let totalLength = backing.length
        guard totalLength > 0, range.length > 0, range.location >= 0 else { return }
        let clampedStart = min(range.location, totalLength)
        let clampedEnd = min(NSMaxRange(range), totalLength)
        guard clampedStart < clampedEnd, !preferredFonts.isEmpty else { return }

        let nsString = backing.string as NSString
        // Avoid splitting a composed character sequence at the start boundary.
        let alignedStart = nsString.rangeOfComposedCharacterSequence(at: clampedStart).location
        var pos = alignedStart

        var runStart = pos
        var runFont: NSFont?

        while pos < clampedEnd {
            let unit = nsString.character(at: pos)
            let clusterRange: NSRange
            let resolvedFont: NSFont

            // Fast path: plain ASCII not followed by a combining mark / variation selector.
            if unit < 0x80 && (pos + 1 >= totalLength || nsString.character(at: pos + 1) < 0x0300) {
                clusterRange = NSRange(location: pos, length: 1)
                resolvedFont = preferredFonts[0]
            } else {
                clusterRange = nsString.rangeOfComposedCharacterSequence(at: pos)
                resolvedFont = resolveFont(for: clusterRange, in: nsString)
            }

            if let currentFont = runFont {
                if currentFont != resolvedFont {
                    applyFontIfNeeded(currentFont, range: NSRange(location: runStart, length: pos - runStart))
                    runStart = pos
                    runFont = resolvedFont
                }
            } else {
                runStart = pos
                runFont = resolvedFont
            }

            pos = NSMaxRange(clusterRange)
        }

        if let currentFont = runFont, pos > runStart {
            applyFontIfNeeded(currentFont, range: NSRange(location: runStart, length: pos - runStart))
        }
    }

    private func applyFontIfNeeded(_ font: NSFont, range: NSRange) {
        guard range.length > 0 else { return }
        var effective = NSRange(location: 0, length: 0)
        if let existing = backing.attribute(.font, at: range.location, longestEffectiveRange: &effective, in: range) as? NSFont,
           existing == font,
           effective == range {
            return
        }
        backing.addAttribute(.font, value: font, range: range)
    }

    private func resolveFont(for clusterRange: NSRange, in nsString: NSString) -> NSFont {
        let len = clusterRange.length
        var chars = [UniChar](repeating: 0, count: len)
        nsString.getCharacters(&chars, range: clusterRange)
        var glyphs = [CGGlyph](repeating: 0, count: len)
        for font in preferredFonts {
            if CTFontGetGlyphsForCharacters(font, chars, &glyphs, len) {
                return font
            }
        }

        let clusterString = nsString.substring(with: clusterRange)
        if let cached = fallbackCache[clusterString] {
            return cached
        }

        let fallback = CTFontCreateForString(
            baseFont,
            clusterString as CFString,
            CFRange(location: 0, length: len)
        ) as NSFont
        if fallbackCache.count >= maxFallbackCacheEntries {
            fallbackCache.removeAll(keepingCapacity: true)
        }
        fallbackCache[clusterString] = fallback
        return fallback
    }
}
