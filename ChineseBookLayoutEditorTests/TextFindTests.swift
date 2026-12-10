import XCTest
@testable import ChineseBookLayoutEditor

final class TextFindTests: XCTestCase {

    // MARK: - Textual Search

    func testTextualFindForwardBackwardAndWrap() throws {
        let text = "alpha beta alpha gamma alpha"
        let pattern = try TextFind.Pattern(findString: "alpha", mode: .textual(options: [], fullWord: false))
        let find = try TextFind(for: text, pattern: pattern, selectedRanges: [NSRange(location: 0, length: 5)])
        let matches = try find.matches
        XCTAssertEqual(matches.count, 3)

        let next = find.find(in: matches, forward: true, wraps: true)
        XCTAssertEqual(next?.range, NSRange(location: 11, length: 5))
        XCTAssertEqual(next?.wrapped, false)

        let prevWrapped = find.find(in: matches, forward: false, wraps: true)
        XCTAssertEqual(prevWrapped?.range, NSRange(location: 23, length: 5))
        XCTAssertEqual(prevWrapped?.wrapped, true)

        let prevNoWrap = find.find(in: matches, forward: false, wraps: false)
        XCTAssertNil(prevNoWrap)
    }

    func testWholeWordMatching() throws {
        let text = "cat caterpillar scatter cat!"
        let pattern = try TextFind.Pattern(findString: "cat", mode: .textual(options: [], fullWord: true))
        let find = TextFind(for: text, pattern: pattern)
        let matches = try find.matches
        XCTAssertEqual(matches, [NSRange(location: 0, length: 3), NSRange(location: 24, length: 3)])
    }

    func testWidthAndCaseInsensitiveCJK() throws {
        let text = "ＡＢＣ abc １２３ 123"
        let pattern = try TextFind.Pattern(
            findString: "abc",
            mode: .textual(options: [.caseInsensitive, .widthInsensitive], fullWord: false)
        )
        let find = TextFind(for: text, pattern: pattern)
        let matches = try find.matches
        XCTAssertEqual(matches.count, 2)
    }

    // MARK: - Regular Expression Search & Replace

    func testInvalidRegularExpressionThrows() {
        XCTAssertThrowsError(
            try TextFind.Pattern(findString: "(unclosed", mode: .regularExpression(options: [], unescapesReplacement: true))
        ) { error in
            guard case TextFind.Error.regularExpression = error else {
                return XCTFail("Expected .regularExpression error, got \(error)")
            }
        }
    }

    func testRegexFindAllCaptureGroupsAndReplaceAllWithUnescape() throws {
        let text = "\\chapter{第一} and \\chapter{第二}"
        let pattern = try TextFind.Pattern(
            findString: #"\\chapter\{([^}]+)\}"#,
            mode: .regularExpression(options: [], unescapesReplacement: true)
        )
        let find = TextFind(for: text, pattern: pattern)
        XCTAssertEqual(find.numberOfCaptureGroups, 1)

        var capturedGroups: [[NSRange]] = []
        try find.findAll { ranges, _ in
            capturedGroups.append(ranges)
        }
        XCTAssertEqual(capturedGroups.count, 2)
        XCTAssertEqual(capturedGroups[0].count, 2)

        let (items, _) = try find.replaceAll(with: "[$1]\\n")
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].value, "[第一]\n and [第二]\n")
    }

    // MARK: - In Selection

    func testInSelectionThrowsWhenEmpty() throws {
        let pattern = try TextFind.Pattern(findString: "foo", mode: .textual(options: [], fullWord: false))
        XCTAssertThrowsError(
            try TextFind(for: "foo bar foo", pattern: pattern, inSelection: true, selectedRanges: [NSRange(location: 0, length: 0)])
        ) { error in
            XCTAssertEqual(error as? TextFind.Error, .emptyInSelectionSearch)
        }
    }

    func testReplaceAllInSelectionPreservesSelection() throws {
        let text = "foo bar foo baz foo"
        let selection = NSRange(location: 4, length: 11) // "bar foo baz"
        let pattern = try TextFind.Pattern(findString: "foo", mode: .textual(options: [], fullWord: false))
        let find = try TextFind(for: text, pattern: pattern, inSelection: true, selectedRanges: [selection])

        let (items, newSelections) = try find.replaceAll(with: "QUUX")
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].range, selection)
        XCTAssertEqual(items[0].value, "bar QUUX baz")
        XCTAssertEqual(newSelections, [NSRange(location: 4, length: 12)])
    }

    // MARK: - LineCounter & RegexHighlighting

    func testLineCounterWithCJKAndMixedLineEndings() {
        let text = "第一行\n第二行\r\n第三行"
        let counter = LineCounter(string: text)
        XCTAssertEqual(counter.lineNumber(at: 0), 1)
        XCTAssertEqual(counter.lineNumber(at: 4), 2)
        XCTAssertEqual(counter.lineNumber(at: 9), 3)

        let line2Range = counter.lineContentsRange(for: NSRange(location: 4, length: 1))
        XCTAssertEqual((text as NSString).substring(with: line2Range), "第二行")
    }

    func testRegexSyntaxTypeExtraction() {
        let pattern = #"^(\d+)+[a-z]\1$"#
        XCTAssertFalse(RegexSyntaxType.anchor.ranges(in: pattern, mode: .search).isEmpty)
        XCTAssertFalse(RegexSyntaxType.quantifier.ranges(in: pattern, mode: .search).isEmpty)
        XCTAssertFalse(RegexSyntaxType.symbol.ranges(in: pattern, mode: .search).isEmpty)
        XCTAssertFalse(RegexSyntaxType.character.ranges(in: pattern, mode: .search).isEmpty)
        XCTAssertFalse(RegexSyntaxType.backReference.ranges(in: pattern, mode: .search).isEmpty)

        let replacement = #"$1\n"#
        XCTAssertEqual(RegexSyntaxType.backReference.ranges(in: replacement, mode: .replacement(unescapes: true)), [NSRange(location: 0, length: 2)])
        XCTAssertEqual(RegexSyntaxType.character.ranges(in: replacement, mode: .replacement(unescapes: true)), [NSRange(location: 2, length: 2)])
        XCTAssertTrue(RegexSyntaxType.character.ranges(in: replacement, mode: .replacement(unescapes: false)).isEmpty)
    }

    func testSidebarSearchPreservesFileOrderWhenActiveFileChanges() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-search-order-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let fileA = dir.appendingPathComponent("01_alpha.ctex")
        let fileB = dir.appendingPathComponent("02_beta.ctex")
        let fileC = dir.appendingPathComponent("03_gamma.ctex")
        try "hello A".write(to: fileA, atomically: true, encoding: .utf8)
        try "hello B".write(to: fileB, atomically: true, encoding: .utf8)
        try "hello C".write(to: fileC, atomically: true, encoding: .utf8)

        let pattern = try TextFind.Pattern(findString: "hello", mode: .textual(options: [], fullWord: false))
        let urls = [fileA, fileB, fileC]

        let whenAActive = SidebarSearchView.performSearch(
            pattern: pattern,
            activeText: "hello A",
            activeURL: fileA,
            activeCanonical: ProjectFileService.canonicalURL(fileA),
            activeName: fileA.lastPathComponent,
            projectCtexURLs: urls,
            openOverrides: [:]
        )

        let whenCActive = SidebarSearchView.performSearch(
            pattern: pattern,
            activeText: "hello C",
            activeURL: fileC,
            activeCanonical: ProjectFileService.canonicalURL(fileC),
            activeName: fileC.lastPathComponent,
            projectCtexURLs: urls,
            openOverrides: [:]
        )

        XCTAssertEqual(whenAActive.map(\.fileName), ["01_alpha.ctex", "02_beta.ctex", "03_gamma.ctex"])
        XCTAssertEqual(whenCActive.map(\.fileName), ["01_alpha.ctex", "02_beta.ctex", "03_gamma.ctex"])
        XCTAssertEqual(whenAActive.map(\.isCurrentBuffer), [true, false, false])
        XCTAssertEqual(whenCActive.map(\.isCurrentBuffer), [false, false, true])
    }
}
