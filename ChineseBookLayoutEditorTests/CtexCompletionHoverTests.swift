import AppKit
import XCTest
@testable import ChineseBookLayoutEditor

final class CtexCompletionHoverTests: XCTestCase {

    // MARK: - Autocomplete Engine Tests

    func testCommandCompletionAndSnippetPlaceholder() async throws {
        let doc = "\\se"
        let result = try await WoodblockJSEngine.shared.completions(
            docText: doc,
            pos: (doc as NSString).length
        )
        let unwrapped = try XCTUnwrap(result)
        XCTAssertEqual(unwrapped.from, 0)
        XCTAssertEqual(unwrapped.to, 3)

        let setupItem = try XCTUnwrap(unwrapped.items.first(where: { $0.label == "\\setup" }))
        XCTAssertEqual(setupItem.kind, "keyword")
        XCTAssertEqual(setupItem.insertText, "\\setup[layout][]")
        XCTAssertEqual(setupItem.selectionOffset, 7)
        XCTAssertEqual(setupItem.selectionLength, 6)
    }

    func testSetupTargetAndEnumValueCompletions() async throws {
        let targetDoc = "\\setup[lay"
        let targetResult = try await WoodblockJSEngine.shared.completions(
            docText: targetDoc,
            pos: (targetDoc as NSString).length
        )
        XCTAssertTrue(targetResult?.items.contains(where: { $0.label == "layout" }) == true)

        let enumDoc = "\\setup[layout][format:."
        let enumResult = try await WoodblockJSEngine.shared.completions(
            docText: enumDoc,
            pos: (enumDoc as NSString).length
        )
        let enumLabels = Set(enumResult?.items.map(\.label) ?? [])
        XCTAssertTrue(enumLabels.contains(".folio"))
        XCTAssertTrue(enumLabels.contains(".page"))
    }

    func testAnnotationModifiersAndCrossFileReferences() async throws {
        let mDoc = "\\m[sl, ."
        let mResult = try await WoodblockJSEngine.shared.completions(
            docText: mDoc,
            pos: (mDoc as NSString).length
        )
        let mLabels = Set(mResult?.items.map(\.label) ?? [])
        XCTAssertTrue(mLabels.contains(".l"))
        XCTAssertTrue(mLabels.contains(".r"))
        XCTAssertTrue(mLabels.contains(".red"))

        let hfrDoc = "\\m[hfr, ."
        let hfrResult = try await WoodblockJSEngine.shared.completions(
            docText: hfrDoc,
            pos: (hfrDoc as NSString).length
        )
        let hfrLabels = Set(hfrResult?.items.map(\.label) ?? [])
        XCTAssertTrue(hfrLabels.contains(".c"))
        XCTAssertTrue(hfrLabels.contains(".bl"))
        XCTAssertTrue(hfrLabels.contains(".red"))

        let hfrProblems = await CtexDiagnosticsService.diagnose(
            text: "\\begin{document}\n\\m[hfr, .c]{甲}\n\\end{document}\n",
            fileURL: nil,
            projectRootURL: nil
        )
        XCTAssertTrue(hfrProblems.filter { $0.severity == .error }.isEmpty)

        let preamble = """
        \\setup[font][
          mySong[installed:{Songti SC};];
        ]
        \\setup[profile][commentary][layout:.main;]
        """
        let fontDoc = "\\text[font:."
        let fontResult = try await WoodblockJSEngine.shared.completions(
            docText: fontDoc,
            pos: (fontDoc as NSString).length,
            extraSources: [preamble]
        )
        XCTAssertTrue(fontResult?.items.contains(where: { $0.label == ".mySong" }) == true)

        let profileDoc = "\\useprofile[."
        let profileResult = try await WoodblockJSEngine.shared.completions(
            docText: profileDoc,
            pos: (profileDoc as NSString).length,
            extraSources: [preamble]
        )
        XCTAssertTrue(profileResult?.items.contains(where: { $0.label == ".commentary" }) == true)
    }

    func testProjectFilePathCompletions() async throws {
        let files = ["preamble.ctex", "chapters/ch1.ctex", "images/seal.svg", "notes.txt"]

        let inputDoc = "\\input{"
        let inputResult = try await WoodblockJSEngine.shared.completions(
            docText: inputDoc,
            pos: (inputDoc as NSString).length,
            explicit: true,
            projectFiles: files
        )
        let inputLabels = Set(inputResult?.items.map(\.label) ?? [])
        XCTAssertTrue(inputLabels.contains("preamble.ctex"))
        XCTAssertTrue(inputLabels.contains("chapters/ch1.ctex"))
        XCTAssertFalse(inputLabels.contains("images/seal.svg"))
        XCTAssertFalse(inputLabels.contains("notes.txt"))

        let imageDoc = "\\image[path:{"
        let imageResult = try await WoodblockJSEngine.shared.completions(
            docText: imageDoc,
            pos: (imageDoc as NSString).length,
            explicit: true,
            projectFiles: files
        )
        let imageLabels = Set(imageResult?.items.map(\.label) ?? [])
        XCTAssertEqual(imageLabels, ["images/seal.svg"])
    }

    func testUTF16OffsetsWithSurrogatePairCJK() async throws {
        // U+20000 occupies 2 UTF-16 code units in both NSString and JavaScript
        let doc = "𠀀\\se"
        let nsLen = (doc as NSString).length
        XCTAssertEqual(nsLen, 5)
        let result = try await WoodblockJSEngine.shared.completions(docText: doc, pos: nsLen)
        let unwrapped = try XCTUnwrap(result)
        XCTAssertEqual(unwrapped.from, 2)
        XCTAssertEqual(unwrapped.to, 5)
    }

    // MARK: - Hover Engine Tests

    func testCommandAndSetupTargetHoverInfo() async throws {
        let doc = "\\setup[layout][format:.folio;]\n\\meipi{note}"
        let setupHover = try await WoodblockJSEngine.shared.hoverInfo(docText: doc, pos: 3)
        let unwrappedSetup = try XCTUnwrap(setupHover)
        XCTAssertTrue(unwrappedSetup.syntax.contains("\\setup[layout]"))
        XCTAssertTrue(unwrappedSetup.body.contains("```ctex"))

        let meipiPos = (doc as NSString).range(of: "\\meipi").location + 2
        let meipiHover = try await WoodblockJSEngine.shared.hoverInfo(docText: doc, pos: meipiPos)
        let unwrappedMeipi = try XCTUnwrap(meipiHover)
        XCTAssertTrue(unwrappedMeipi.syntax.contains("\\meipi"))
        XCTAssertTrue(unwrappedMeipi.body.contains("眉批"))
    }

    func testVariableMetaUnitAndCrossFileNamedSetupHoverInfo() async throws {
        let doc = """
        \\setup[metadata][book:{論語};]
        \\setup[banxin][
          width:20pt;
          part[1][xiangbi[width:0.5 .banxin.width;];];
        ]
        \\begin{document}
        \\meta[.book]
        \\useprofile[.custom]
        \\end{document}
        """
        let extra = "\\setup[profile][custom][layout:.compact;]"

        let unitPos = (doc as NSString).range(of: ".banxin.width").location + 3
        let unitHover = try await WoodblockJSEngine.shared.hoverInfo(docText: doc, pos: unitPos)
        let unwrappedUnit = try XCTUnwrap(unitHover)
        XCTAssertEqual(unwrappedUnit.syntax, ".banxin.width")
        XCTAssertTrue(unwrappedUnit.body.contains("10pt"))

        let metaPos = (doc as NSString).range(of: ".book").location + 2
        let metaHover = try await WoodblockJSEngine.shared.hoverInfo(docText: doc, pos: metaPos)
        let unwrappedMeta = try XCTUnwrap(metaHover)
        XCTAssertEqual(unwrappedMeta.syntax, "\\meta[.book]")
        XCTAssertTrue(unwrappedMeta.body.contains("論語"))

        let profilePos = (doc as NSString).range(of: ".custom").location + 2
        let profileHover = try await WoodblockJSEngine.shared.hoverInfo(
            docText: doc,
            pos: profilePos,
            extraSources: [extra]
        )
        let unwrappedProfile = try XCTUnwrap(profileHover)
        XCTAssertEqual(unwrappedProfile.syntax, "\\setup[profile][custom]")
        XCTAssertTrue(unwrappedProfile.body.contains("layout:.compact;"))
    }

    // MARK: - Markup Parser & EditorTextView Tests

    func testHoverMarkupParserSplitsProseAndCodeBlocks() {
        let body = "Intro with `\\meta[.key]`.\n```ctex\nformat:.folio;\n```\nFooter text"
        let segments = CtexHoverMarkupParser.parseBodySegments(body)
        XCTAssertEqual(segments, [
            .prose("Intro with `\\meta[.key]`."),
            .codeBlock("format:.folio;"),
            .prose("Footer text"),
        ])
    }

    @MainActor
    func testApplyCompletionSelectsPlaceholderAndSupportsUndo() {
        let storage = NSTextStorage(string: "\\se")
        let textView = EditorTextView(frame: NSRect(x: 0, y: 0, width: 400, height: 200), textStorage: storage)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.contentView = textView

        let item = CtexCompletionItem(
            label: "\\setup",
            kind: "keyword",
            detail: "preamble",
            insertText: "\\setup[layout][]",
            selectionOffset: 7,
            selectionLength: 6
        )

        let applied = textView.applyCompletion(item, replacing: NSRange(location: 0, length: 3))
        XCTAssertTrue(applied)
        XCTAssertEqual(textView.string, "\\setup[layout][]")
        XCTAssertEqual(textView.selectedRange(), NSRange(location: 7, length: 6))

        XCTAssertNotNil(textView.undoManager)
        textView.undoManager?.undo()
        XCTAssertEqual(textView.string, "\\se")
    }

    func testSyntaxHighlightingParsesNumberBeforeLengthUnit() {
        let source = "width:3.5pt; height:10mm; id:ch1;"
        let tokens = CtexSyntax.parser.parseHighlights(in: source)
        let nsSource = source as NSString

        let numberTokens = tokens
            .filter { $0.type == .numbers }
            .map { nsSource.substring(with: $0.range) }
        let valueTokens = tokens
            .filter { $0.type == .values }
            .map { nsSource.substring(with: $0.range) }

        XCTAssertEqual(numberTokens, ["3.5", "10"])
        XCTAssertEqual(valueTokens, ["pt", "mm"])
    }
}
