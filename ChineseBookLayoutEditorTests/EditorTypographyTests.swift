import AppKit
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class EditorTypographyTests: XCTestCase {
    private func makeCascadeEditorFont(size: CGFloat = 13) -> NSFont {
        let base = NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
        var cascade: [NSFontDescriptor] = []
        if NSFont(name: "PlangothicP1", size: size) != nil {
            cascade.append(NSFontDescriptor(name: "PlangothicP1", size: size))
        }
        if NSFont(name: "PlangothicP2", size: size) != nil {
            cascade.append(NSFontDescriptor(name: "PlangothicP2", size: size))
        }
        guard !cascade.isEmpty else { return base }
        let descriptor = base.fontDescriptor.addingAttributes([.cascadeList: cascade])
        return NSFont(descriptor: descriptor, size: size) ?? base
    }

    func testFallbackCharacterDoesNotBleedOntoSubsequentTextAndRendersValidGlyphs() throws {
        let editorFont = makeCascadeEditorFont(size: 13)
        let baseFontName = editorFont.fontName
        let hasPlangothicP1 = NSFont(name: "PlangothicP1", size: 13) != nil

        let storage = EditorTextStorage()
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 400), textStorage: storage)
        textView.editorFont = editorFont

        let sample = "abc 一\u{3000}二 𠀀第一章 😀 def"
        storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: sample)
        textView.applyTypography()

        let nsSample = sample as NSString
        let idxAbc = nsSample.range(of: "abc ").location
        let idxOne = nsSample.range(of: "一").location
        let idxIdeographicSpace = nsSample.range(of: "\u{3000}").location
        let idxTwo = nsSample.range(of: "二").location
        let idxExtB = nsSample.range(of: "𠀀").location
        let idxDef = nsSample.range(of: " def").location

        let fontAbc = try XCTUnwrap(storage.attribute(.font, at: idxAbc, effectiveRange: nil) as? NSFont)
        let fontOne = try XCTUnwrap(storage.attribute(.font, at: idxOne, effectiveRange: nil) as? NSFont)
        let fontSpace = try XCTUnwrap(storage.attribute(.font, at: idxIdeographicSpace, effectiveRange: nil) as? NSFont)
        let fontTwo = try XCTUnwrap(storage.attribute(.font, at: idxTwo, effectiveRange: nil) as? NSFont)
        let fontExtB = try XCTUnwrap(storage.attribute(.font, at: idxExtB, effectiveRange: nil) as? NSFont)
        let fontDef = try XCTUnwrap(storage.attribute(.font, at: idxDef, effectiveRange: nil) as? NSFont)

        XCTAssertEqual(fontAbc.fontName, baseFontName)
        XCTAssertEqual(fontDef.fontName, baseFontName)
        if hasPlangothicP1 {
            XCTAssertEqual(fontOne.fontName, "PlangothicP1")
            XCTAssertNotEqual(fontSpace.fontName, "PlangothicP1", "Ideographic space should trigger system fallback")
            XCTAssertEqual(fontTwo.fontName, "PlangothicP1", "Character after fallback must return to PlangothicP1 without bleed")
            XCTAssertEqual(fontExtB.fontName, "PlangothicP1")
        }

        // Verify TextKit 1 generates non-zero glyphs for every visible character (no tofu boxes).
        let layoutManager = try XCTUnwrap(textView.layoutManager)
        let textContainer = try XCTUnwrap(textView.textContainer)
        layoutManager.ensureLayout(for: textContainer)
        for glyphIndex in 0..<layoutManager.numberOfGlyphs {
            let charIndex = layoutManager.characterIndexForGlyph(at: glyphIndex)
            let prop = layoutManager.propertyForGlyph(at: glyphIndex)
            if prop == .null || prop == .controlCharacter { continue }
            XCTAssertNotEqual(
                layoutManager.cgGlyph(at: glyphIndex),
                0,
                "Unexpected .notdef glyph at charIndex \(charIndex)"
            )
        }
    }

    func testTypingAndInsertingAfterFallbackCharacterPreservesBaseFont() throws {
        let editorFont = makeCascadeEditorFont(size: 13)
        let hasPlangothicP1 = NSFont(name: "PlangothicP1", size: 13) != nil

        let storage = EditorTextStorage()
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 400), textStorage: storage)
        textView.editorFont = editorFont

        storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: "一\u{3000}😀")
        textView.applyTypography()

        // Move caret immediately after the emoji fallback character.
        let endLoc = (storage.string as NSString).length
        textView.setSelectedRange(NSRange(location: endLoc, length: 0))

        let typingFont = try XCTUnwrap(textView.typingAttributes[.font] as? NSFont)
        XCTAssertEqual(typingFont, editorFont, "Caret after fallback character must not poison typingAttributes[.font]")

        // Insert ASCII + CJK text right after the fallback character.
        textView.insertText("hello二", replacementRange: NSRange(location: NSNotFound, length: 0))

        let nsText = storage.string as NSString
        let helloLoc = nsText.range(of: "hello").location
        let twoLoc = nsText.range(of: "二").location
        let helloFont = try XCTUnwrap(storage.attribute(.font, at: helloLoc, effectiveRange: nil) as? NSFont)
        let twoFont = try XCTUnwrap(storage.attribute(.font, at: twoLoc, effectiveRange: nil) as? NSFont)

        XCTAssertEqual(helloFont.fontName, editorFont.fontName)
        if hasPlangothicP1 {
            XCTAssertEqual(twoFont.fontName, "PlangothicP1")
        }
    }

    func testLineHeightRemainsUniformAcrossFallbackCharacters() throws {
        let editorFont = makeCascadeEditorFont(size: 13)
        let storage = EditorTextStorage()
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 400), textStorage: storage)
        let layoutManager = try XCTUnwrap(textView.layoutManager as? LayoutManager)
        let textContainer = try XCTUnwrap(textView.textContainer)

        XCTAssertFalse(layoutManager.usesFontLeading, "usesFontLeading must be disabled to prevent fallback leading gaps")

        let sample = "line1 ascii only\nline2 一\u{3000}二\nline3 𠀀第一章\nline4 😀 emoji\nline5 ascii tail"
        storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: sample)

        for multiple in [CGFloat(1.0), CGFloat(1.2), CGFloat(1.5)] {
            textView.updateTypography(
                font: editorFont,
                lineHeightMultiple: multiple,
                usesAntialias: true,
                usesLigatures: true,
                tabWidth: 2,
                highlightsCurrentLines: true,
                wrapsLines: true
            )
            layoutManager.ensureLayout(for: textContainer)

            let expectedHeight = layoutManager.lineHeight
            var fragments: [NSRect] = []
            layoutManager.enumerateLineFragments(
                forGlyphRange: NSRange(location: 0, length: layoutManager.numberOfGlyphs)
            ) { rect, _, _, _, _ in
                fragments.append(rect)
            }

            XCTAssertEqual(fragments.count, 5)
            for (index, rect) in fragments.enumerated() {
                XCTAssertEqual(rect.height, expectedHeight, accuracy: 0.01, "Line \(index) height mismatch at multiple \(multiple)")
                XCTAssertEqual(rect.minY, CGFloat(index) * expectedHeight, accuracy: 0.01, "Line \(index) minY drift at multiple \(multiple)")
            }
        }
    }
}
