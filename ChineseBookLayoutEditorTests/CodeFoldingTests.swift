import AppKit
import XCTest
@testable import ChineseBookLayoutEditor

final class CodeFoldingTests: XCTestCase {

    // MARK: - CtexFoldDetector Tests

    func testBeginEndEnvironmentFoldingAndNesting() throws {
        let source = """
        \\begin{document}
        line 2
        \\begin{document}
        nested line
        \\end{document}
        % \\end{document}
        \\end{document}
        after
        """

        let regions = CtexFoldDetector.detectRegions(in: source)
        let outer = try XCTUnwrap(regions.first(where: { $0.startLine == 1 }))
        XCTAssertEqual(outer.kind, .environment("document"))
        XCTAssertEqual(outer.endLine, 6) // stops before line 7's \end{document}

        let inner = try XCTUnwrap(regions.first(where: { $0.startLine == 3 }))
        XCTAssertEqual(inner.kind, .environment("document"))
        XCTAssertEqual(inner.endLine, 4) // stops before line 5's \end{document}

        let foldedSlice = (source as NSString).substring(with: outer.foldRange)
        XCTAssertTrue(foldedSlice.hasPrefix("\nline 2"))
        XCTAssertTrue(foldedSlice.hasSuffix("% \\end{document}"))
        XCTAssertFalse(foldedSlice.contains("\n\\end{document}\nafter"))
    }

    func testHeadingHierarchyAndTrailingBlankLines() throws {
        let source = """
        \\juan{卷一}
        intro text
        \\section{第一節}
        section body

        \\subsection{子節}
        sub body


        \\section{第二節}
        second body
        """

        let regions = CtexFoldDetector.detectRegions(in: source)
        let juan = try XCTUnwrap(regions.first(where: { $0.startLine == 1 }))
        XCTAssertEqual(juan.kind, .heading(level: 1))
        XCTAssertEqual(juan.endLine, 11) // runs to EOF

        let sec1 = try XCTUnwrap(regions.first(where: { $0.startLine == 3 }))
        XCTAssertEqual(sec1.kind, .heading(level: 2))
        XCTAssertEqual(sec1.endLine, 7) // trims lines 8-9 blank lines before line 10 \section

        let sub = try XCTUnwrap(regions.first(where: { $0.startLine == 6 }))
        XCTAssertEqual(sub.kind, .heading(level: 3))
        XCTAssertEqual(sub.endLine, 7)

        let sec2 = try XCTUnwrap(regions.first(where: { $0.startLine == 10 }))
        XCTAssertEqual(sec2.kind, .heading(level: 2))
        XCTAssertEqual(sec2.endLine, 11)
    }

    func testMultiLineDelimitersIgnoreEscapesCommentsAndSingleLine() throws {
        let source = """
        \\setup[layout][
          format: .folio;
          % ignored ] bracket
          note: \\[escaped\\];
        ]
        \\setup[inline][a: 1;]
        \\dcol{
          雙行小註
        }
        """

        let regions = CtexFoldDetector.detectRegions(in: source)
        let setup = try XCTUnwrap(regions.first(where: { $0.startLine == 1 }))
        XCTAssertEqual(setup.kind, .delimiter("["))
        XCTAssertEqual(setup.endLine, 5)
        let setupSlice = (source as NSString).substring(with: setup.foldRange)
        XCTAssertTrue(setupSlice.hasPrefix("\n  format: .folio;"))
        XCTAssertTrue(setupSlice.hasSuffix("\n"))
        XCTAssertEqual((source as NSString).substring(with: NSRange(location: NSMaxRange(setup.foldRange), length: 1)), "]")

        // Single-line \setup[inline][a: 1;] is not foldable
        XCTAssertNil(regions.first(where: { $0.startLine == 6 }))

        let dcol = try XCTUnwrap(regions.first(where: { $0.startLine == 7 }))
        XCTAssertEqual(dcol.kind, .delimiter("{"))
        XCTAssertEqual(dcol.endLine, 9)
    }

    // MARK: - CodeFoldingState Tests

    @MainActor
    func testNestedFoldsNormalizeAndUnfoldCleanly() {
        let source = """
        \\begin{document}
        \\setup[layout][
          format: .folio;
        ]
        body
        \\end{document}
        """

        let state = CodeFoldingState()
        state.updateFoldableRegions(for: source)

        // Fold inner setup first, then outer document
        XCTAssertNotNil(state.fold(atLine: 2))
        XCTAssertEqual(state.effectiveFoldedRanges.count, 1)
        XCTAssertTrue(state.isLineHidden(3))
        XCTAssertTrue(state.isLineHidden(4))
        XCTAssertFalse(state.isLineHidden(5))

        XCTAssertNotNil(state.fold(atLine: 1))
        // Outer fold subsumes inner fold in effectiveFoldedRanges
        XCTAssertEqual(state.effectiveFoldedRanges.count, 1)
        XCTAssertEqual(state.effectiveFoldedRanges[0].startLine, 1)
        XCTAssertTrue(state.isLineHidden(2))
        XCTAssertTrue(state.isLineHidden(5))
        XCTAssertFalse(state.isLineHidden(6)) // \end{document} stays visible

        // Unfolding outer restores the inner fold
        XCTAssertNotNil(state.unfold(atLine: 1))
        XCTAssertEqual(state.effectiveFoldedRanges.count, 1)
        XCTAssertEqual(state.effectiveFoldedRanges[0].startLine, 2)
    }

    @MainActor
    func testEditBeforeFoldShiftsLineNumberAndPreservesFold() {
        let original = """
        header
        \\setup[layout][
          format: .folio;
        ]
        """

        let state = CodeFoldingState()
        state.updateFoldableRegions(for: original)
        XCTAssertNotNil(state.fold(atLine: 2))
        XCTAssertEqual(state.foldedStartLines, [2])

        // Insert a newline at the very start of the document
        let inserted = "\n" + original
        state.adjustForEdit(range: NSRange(location: 0, length: 0), changeInLength: 1)
        state.updateFoldableRegions(for: inserted)

        XCTAssertEqual(state.foldedStartLines, [3])
        XCTAssertEqual(state.effectiveFoldedRanges.count, 1)
        XCTAssertEqual(state.effectiveFoldedRanges[0].startLine, 3)
    }

    @MainActor
    func testSelectionSkipsOverFoldedRange() throws {
        let source = """
        \\setup[layout][
          format: .folio;
          columns: 10;
        ]
        next
        """

        let state = CodeFoldingState()
        state.updateFoldableRegions(for: source)
        state.fold(atLine: 1)
        let fold = try XCTUnwrap(state.effectiveFoldedRanges.first)

        // Stepping forward into the fold jumps to NSMaxRange(fold.range)
        let forward = state.adjustedSelection(
            from: NSRange(location: fold.range.location, length: 0),
            to: NSRange(location: fold.range.location + 1, length: 0)
        )
        XCTAssertEqual(forward.location, NSMaxRange(fold.range))

        // Stepping backward into the fold jumps to fold.range.location
        let backward = state.adjustedSelection(
            from: NSRange(location: NSMaxRange(fold.range), length: 0),
            to: NSRange(location: NSMaxRange(fold.range) - 1, length: 0)
        )
        XCTAssertEqual(backward.location, fold.range.location)
    }

    // MARK: - LayoutManager & LineNumberView Integration

    @MainActor
    func testLayoutManagerCollapsesHeightWithoutMutatingStorage() throws {
        let source = """
        \\setup[layout][
          line1: 1;
          line2: 2;
          line3: 3;
          line4: 4;
        ]
        after
        """

        let storage = NSTextStorage(string: source)
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 600, height: 400), textStorage: storage)
        let layoutManager = try XCTUnwrap(textView.layoutManager as? LayoutManager)
        let textContainer = try XCTUnwrap(textView.textContainer)

        let foldingState = CodeFoldingState()
        foldingState.updateFoldableRegions(for: source)
        layoutManager.foldingState = foldingState
        textView.foldingState = foldingState

        layoutManager.ensureLayout(for: textContainer)
        let expandedHeight = layoutManager.usedRect(for: textContainer).height

        let invalidated = foldingState.fold(atLine: 1)
        layoutManager.invalidateFolding(for: invalidated)
        layoutManager.ensureLayout(for: textContainer)
        let collapsedHeight = layoutManager.usedRect(for: textContainer).height

        XCTAssertLessThan(collapsedHeight, expandedHeight)
        XCTAssertEqual(storage.string, source)

        let unfolded = foldingState.unfold(atLine: 1)
        layoutManager.invalidateFolding(for: unfolded)
        layoutManager.ensureLayout(for: textContainer)
        let restoredHeight = layoutManager.usedRect(for: textContainer).height

        XCTAssertEqual(restoredHeight, expandedHeight, accuracy: 0.5)
    }

    @MainActor
    func testLineNumberViewThicknessIsConstantAcrossFoldingStates() {
        let source = """
        \\setup[layout][
          a: 1;
          b: 2;
        ]
        """
        let storage = NSTextStorage(string: source)
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 300), textStorage: storage)
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 500, height: 300))
        scrollView.documentView = textView

        let ruler = LineNumberView(textView: textView, scrollView: scrollView)
        let foldingState = CodeFoldingState()
        foldingState.updateFoldableRegions(for: source)
        ruler.foldingState = foldingState

        ruler.updateThickness()
        let thicknessBefore = ruler.ruleThickness

        foldingState.fold(atLine: 1)
        ruler.updateThickness()
        let thicknessFolded = ruler.ruleThickness

        foldingState.reset()
        ruler.updateThickness()
        let thicknessNoFolds = ruler.ruleThickness

        XCTAssertEqual(thicknessBefore, thicknessFolded, accuracy: 0.01)
        XCTAssertEqual(thicknessBefore, thicknessNoFolds, accuracy: 0.01)
    }

    @MainActor
    func testLargeCJKFoldExceeding8192GlyphsCollapsesToSingleLineHeight() throws {
        var lines: [String] = [
            "\\juan[short:{射學正宗};]{楊修齡先生較定武經射學正宗}",
            "",
            "\\section{辨惑門}",
        ]
        let longPara = String(repeating: "初習射之人、挟弓矢升場、𭛁矢輕鬆脆裂、𨿽其學法既成之後、", count: 40)
        for i in 1...10 {
            lines.append("\\subsection[short:{惑\(i)};]{第\(i)惑}")
            lines.append(longPara)
        }
        let source = lines.joined(separator: "\n")
        XCTAssertGreaterThan((source as NSString).length, 10_000)

        let storage = NSTextStorage(string: source)
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 500, height: 400), textStorage: storage)
        let layoutManager = try XCTUnwrap(textView.layoutManager as? LayoutManager)
        let textContainer = try XCTUnwrap(textView.textContainer)

        let foldingState = CodeFoldingState()
        foldingState.updateFoldableRegions(for: source)
        layoutManager.foldingState = foldingState
        textView.foldingState = foldingState

        layoutManager.ensureLayout(for: textContainer)
        let expandedHeight = layoutManager.usedRect(for: textContainer).height
        XCTAssertGreaterThan(expandedHeight, 1000)

        // Fold \juan (line 1 to EOF, >10,000 UTF-16 chars / >8192 glyphs)
        let invalidated = foldingState.fold(atLine: 1)
        layoutManager.invalidateFolding(for: invalidated)
        layoutManager.ensureLayout(for: textContainer)
        let collapsedHeight = layoutManager.usedRect(for: textContainer).height

        // Phantom line fragments beyond 8192 `.null` glyphs must collapse to 0 height.
        var nonZeroFrags: [(NSRect, NSRange)] = []
        layoutManager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: layoutManager.numberOfGlyphs)) { rect, _, _, gRange, _ in
            if rect.height > 0.1 {
                nonZeroFrags.append((rect, layoutManager.characterRange(forGlyphRange: gRange, actualGlyphRange: nil)))
            }
        }
        XCTAssertEqual(nonZeroFrags.count, 1, "Expected 1 visible line fragment, got: \(nonZeroFrags)")
        XCTAssertEqual(nonZeroFrags[0].0.height, layoutManager.lineHeight, accuracy: 0.5)
        XCTAssertLessThanOrEqual(collapsedHeight, layoutManager.lineHeight * 2 + 1.0)

        let unfolded = foldingState.unfold(atLine: 1)
        layoutManager.invalidateFolding(for: unfolded)
        layoutManager.ensureLayout(for: textContainer)
        let restoredHeight = layoutManager.usedRect(for: textContainer).height
        XCTAssertEqual(restoredHeight, expandedHeight, accuracy: 0.5)
    }

    @MainActor
    func testUnfoldAllDoesNotResurrectFoldsOnSubsequentEdit() {
        let original = """
        header
        \\setup[layout][
          format: .folio;
        ]
        """

        let state = CodeFoldingState()
        state.updateFoldableRegions(for: original)
        XCTAssertNotNil(state.fold(atLine: 2))
        XCTAssertEqual(state.foldedStartLines, [2])

        XCTAssertNotNil(state.unfoldAll())
        XCTAssertTrue(state.foldedStartLines.isEmpty)
        XCTAssertTrue(state.effectiveFoldedRanges.isEmpty)

        // Editing after unfoldAll must not resurrect the previously folded block.
        let edited = "\n" + original
        state.adjustForEdit(range: NSRange(location: 0, length: 0), changeInLength: 1)
        state.updateFoldableRegions(for: edited)

        XCTAssertTrue(state.foldedStartLines.isEmpty)
        XCTAssertTrue(state.effectiveFoldedRanges.isEmpty)
    }

    func testEscapedSurrogatePairDoesNotBreakDelimiterDetection() throws {
        // U+20000 (𠀀) is a UTF-16 surrogate pair; escaping it must skip both surrogates.
        let source = """
        \\setup[layout][
          note: \\\u{20000}% ];
          format: .folio;
        ]
        """

        let regions = CtexFoldDetector.detectRegions(in: source)
        let setup = try XCTUnwrap(regions.first(where: { $0.startLine == 1 }))
        XCTAssertEqual(setup.kind, .delimiter("["))
        XCTAssertEqual(setup.endLine, 4)

        let stripped = CtexFoldDetector.stripLineComment("text \\\u{20000}% comment")
        XCTAssertEqual(stripped, "text \\\u{20000}")
    }
}
