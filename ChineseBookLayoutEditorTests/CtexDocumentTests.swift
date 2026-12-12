import AppKit
import SwiftUI
import WebKit
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class CtexDocumentTests: XCTestCase {
    func testOutlineExtractionMatchesCtexCommands() {
        let sample = """
        \\begin{titlepage}
        \\topbox{書名}
        \\end{titlepage}
        \\sectionsetup[indent:2;]
        \\juan[short:{序};]{弓譜射法扇序} % comment
        \\section[indent:1;]{第一章}
        \\subsection{第一節}
        % \\juan{Commented Out}
        """
        let state = CtexDocumentState(text: sample)
        XCTAssertEqual(state.outlineItems.map(\.title), ["Title Page", "弓譜射法扇序", "第一章", "第一節"])
        XCTAssertEqual(state.outlineItems.map(\.level), [0, 0, 1, 2])
        XCTAssertEqual(state.outlineItems.map(\.lineNumber), [1, 5, 6, 7])
    }

    func testUTF8RoundTripAndMetrics() throws {
        let document = CtexDocument()
        let sample = "\\title{論語}\n子曰：「學而時習之，不亦說乎？」"
        let data = try XCTUnwrap(sample.data(using: .utf8))

        try document.read(from: data, ofType: "com.tyuukau.ctex")
        XCTAssertEqual(document.state.text, sample)
        XCTAssertEqual(document.state.outlineItems.count, 1)
        XCTAssertEqual(document.state.outlineItems.first?.title, "論語")
        XCTAssertGreaterThan(document.state.cjkCharacterCount, 0)

        let written = try document.data(ofType: "com.tyuukau.ctex")
        XCTAssertEqual(String(data: written, encoding: .utf8), sample)
    }

    func testThreePaneSplitConfiguration() {
        let document = CtexDocument()
        let splitVC = MainSplitViewController(document: document)
        splitVC.loadView()
        splitVC.viewDidLoad()

        XCTAssertEqual(splitVC.splitViewItems.count, 3)
        XCTAssertEqual(splitVC.previewItem.maximumThickness, NSSplitViewItem.unspecifiedDimension)
        XCTAssertFalse(splitVC.isSidebarCollapsed)
        XCTAssertFalse(splitVC.isPreviewCollapsed)

        splitVC.toggleSidebar(nil)
        splitVC.togglePreview(nil)
        XCTAssertTrue(splitVC.isSidebarCollapsed)
        XCTAssertTrue(splitVC.isPreviewCollapsed)
    }

    func testWindowTitleShowsProjectFolder() {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        let projectURL = URL(fileURLWithPath: "/tmp/the_way_of_archery", isDirectory: true)

        document.state.setProjectRoot(projectURL)

        AppSettings.shared.windowToolbarStyle = .unified
        XCTAssertEqual(windowController.windowTitle(forDocumentDisplayName: "main.ctex"), "the_way_of_archery")

        AppSettings.shared.windowToolbarStyle = .unifiedCompact
        XCTAssertEqual(windowController.windowTitle(forDocumentDisplayName: "main.ctex"), "the_way_of_archery — main.ctex")
    }

    func testProblemDetectionForUnmatchedBraces() {
        let document = CtexDocument()
        document.state.updateText("\\title{測試}\n\\juan{未閉合")
        XCTAssertEqual(document.state.problems.count, 1)
        XCTAssertEqual(document.state.problems.first?.lineNumber, 2)

        document.state.updateText("\\title{測試}\n\\juan{已閉合}")
        XCTAssertTrue(document.state.problems.isEmpty)
    }

    func testOutlineAndSyntaxHighlightingOnlyRunForCtexFiles() {
        let source = "\\title{測試}\n\\juan{卷一}\n\\section{第一節}\n% comment\n正文"

        // Untitled (nil URL) and .ctex files get outline + syntax highlighting.
        let doc = CtexDocument()
        let layoutManager = NSLayoutManager()
        doc.textStorage.addLayoutManager(layoutManager)
        doc.textStorage.replaceCharacters(in: NSRange(location: 0, length: doc.textStorage.length), with: source)
        doc.state.updateText(source)
        doc.syntaxController.highlightAll()
        XCTAssertEqual(doc.state.outlineItems.count, 3)
        XCTAssertNotNil(layoutManager.temporaryAttribute(.syntaxType, atCharacterIndex: 0, effectiveRange: nil))

        // Switching to a non-.ctex file clears both outline and syntax highlighting.
        doc.state.fileURL = URL(fileURLWithPath: "/tmp/notes.txt")
        doc.syntaxController.highlightAll()
        XCTAssertTrue(doc.state.outlineItems.isEmpty)
        XCTAssertNil(layoutManager.temporaryAttribute(.syntaxType, atCharacterIndex: 0, effectiveRange: nil))

        // Switching back to a .ctex file restores both.
        doc.state.fileURL = URL(fileURLWithPath: "/tmp/main.ctex")
        doc.syntaxController.highlightAll()
        XCTAssertEqual(doc.state.outlineItems.count, 3)
        XCTAssertNotNil(layoutManager.temporaryAttribute(.syntaxType, atCharacterIndex: 0, effectiveRange: nil))
    }

    func testProblemsEngineDiagnosticsAndGrouping() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let sample = """
        \\setup[font][
          missingfont[
            installed:{NoSuchInstalledFont_XYZ_999};
          ];
        ]
        \\setup[geometry][
          invalidprop:123;
        ]
        \\begin{document}
        測試
        \\end{document}
        """
        try sample.write(to: mainURL, atomically: true, encoding: .utf8)

        let problems = await CtexDiagnosticsService.diagnose(
            text: sample,
            fileURL: mainURL,
            projectRootURL: tempDir
        )

        XCTAssertTrue(problems.contains { $0.severity == .warning && $0.source == "font" && $0.lineNumber == 3 })
        if CtexDiagnosticsService.resolveEngineRootURL() != nil {
            XCTAssertTrue(problems.contains { $0.severity == .error && $0.source == "parser" })
        }

        let allGroups = CtexDiagnosticsService.groupedAndSorted(problems, filter: .all)
        XCTAssertEqual(allGroups.count, 1)
        XCTAssertEqual(allGroups[0].fileName, "main.ctex")
        // Errors must sort before warnings
        if allGroups[0].items.count >= 2 {
            XCTAssertEqual(allGroups[0].items.first?.severity, .error)
            XCTAssertEqual(allGroups[0].items.last?.severity, .warning)
        }

        let warningsOnly = CtexDiagnosticsService.groupedAndSorted(problems, filter: .warning)
        XCTAssertEqual(warningsOnly.flatMap(\.items).allSatisfy { $0.severity == .warning }, true)

        if let fontWarning = warningsOnly.first?.items.first {
            XCTAssertTrue(fontWarning.formattedDiagnostic.hasPrefix("[warning] [font] main.ctex:3: "))
        }
    }

    func testNodePreviewRenderServiceProducesSVGPages() async throws {
        guard CtexDiagnosticsService.resolveEngineRootURL() != nil else { return }

        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let sample = """
        \\setup[geometry][
          width:646pt;
          height:460pt;
        ]
        \\setup[layout][
          format:.page;
          grid[cols:8; rows:18;];
        ]
        \\begin{document}
        \\juan{射學入門}
        天地玄黃、宇宙洪荒。
        \\end{document}
        """
        try sample.write(to: mainURL, atomically: true, encoding: .utf8)

        let service = NodePreviewRenderService()
        let output = try await service.render(
            ctexSource: sample,
            activeFileURL: mainURL,
            projectRoot: tempDir
        )

        XCTAssertGreaterThanOrEqual(output.pages.count, 1)
        let firstPage = try XCTUnwrap(output.pages.first)
        XCTAssertGreaterThan(firstPage.width, 0)
        XCTAssertGreaterThan(firstPage.height, 0)
        XCTAssertTrue(firstPage.svg.contains("<svg"))
    }

    func testGlyphInspectorAnalysisFilteringAndGrouping() {
        let missingChar = "\u{E000}"
        let subSource = "\u{E001}"
        let sample = """
        \\setup[font][
          testfont[
            installed:{Helvetica};
            substitutions[
              {\(subSource)}:{A};
              {B}:{C};
            ];
          ];
        ]
        \\begin{document}
        B\(subSource)\(missingChar)
        \\end{document}
        """

        let items = GlyphInspectorAnalyzer.analyze(
            text: sample,
            fileURL: URL(fileURLWithPath: "/tmp/project/main.ctex"),
            projectRootURL: URL(fileURLWithPath: "/tmp/project")
        )

        // B is present in Helvetica (nominal-glyph-first: ignored),
        // U+E001 substitutes to A, and U+E000 is missing.
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].kind, .substitution)
        XCTAssertEqual(items[0].codePoint, "U+E001")
        XCTAssertEqual(items[0].targetCodePoint, "U+0041")
        XCTAssertEqual(items[0].font, "testfont")
        XCTAssertEqual(items[0].file, "main.ctex")
        XCTAssertEqual(items[0].line, 11)

        XCTAssertEqual(items[1].kind, .missing)
        XCTAssertEqual(items[1].codePoint, "U+E000")
        XCTAssertEqual(items[1].displayCharacter, "〇")
        XCTAssertEqual(items[1].line, 11)

        // Filtering and grouping
        let missingOnly = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .missing)
        XCTAssertEqual(missingOnly.count, 1)
        XCTAssertEqual(missingOnly[0].fileName, "main.ctex")
        XCTAssertEqual(missingOnly[0].items.map(\.kind), [.missing])

        let subOnly = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .substitution)
        XCTAssertEqual(subOnly.count, 1)
        XCTAssertEqual(subOnly[0].items.map(\.kind), [.substitution])
    }

    func testGlyphInspectorFollowsInputIncludeAndLayoutFonts() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let juansDir = tempDir.appendingPathComponent("juans", isDirectory: true)
        try FileManager.default.createDirectory(at: juansDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fontsText = """
        \\setup[font][
          opticalcorrection:false;
          mainfont[
            installed:{Helvetica};
            substitutions[
              {\u{E001}}:{A};
            ];
          ];
          altfont[
            installed:{Courier};
            substitutions[
              {\u{E002}}:{B};
            ];
          ];
        ]
        """
        let layoutsText = """
        \\setup[layout][
          text[font:.mainfont;];
        ]
        \\setup[layout][alt][
          text[font:.altfont;];
        ]
        """
        let mainText = """
        \\input{fonts.ctex}
        \\input{layouts.ctex}
        \\begin{document}
        \\include{juans/01.ctex}
        \\end{document}
        """
        let juanText = """
        \\juan[layout:.alt;]{Title}
        \u{E002}\u{E003}
        """

        try fontsText.write(to: tempDir.appendingPathComponent("fonts.ctex"), atomically: true, encoding: .utf8)
        try layoutsText.write(to: tempDir.appendingPathComponent("layouts.ctex"), atomically: true, encoding: .utf8)
        let mainURL = tempDir.appendingPathComponent("main.ctex")
        try mainText.write(to: mainURL, atomically: true, encoding: .utf8)
        try juanText.write(to: juansDir.appendingPathComponent("01.ctex"), atomically: true, encoding: .utf8)

        let items = GlyphInspectorAnalyzer.analyze(
            text: mainText,
            fileURL: mainURL,
            projectRootURL: tempDir
        )

        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].file, "juans/01.ctex")
        XCTAssertEqual(items[0].font, "altfont")
        XCTAssertEqual(items[0].kind, .substitution)
        XCTAssertEqual(items[0].codePoint, "U+E002")
        XCTAssertEqual(items[0].targetCodePoint, "U+0042")

        XCTAssertEqual(items[1].file, "juans/01.ctex")
        XCTAssertEqual(items[1].font, "altfont")
        XCTAssertEqual(items[1].kind, .missing)
        XCTAssertEqual(items[1].codePoint, "U+E003")
    }

    func testSwitchProjectFileInSameDocument() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileA = tempDir.appendingPathComponent("a.ctex")
        let fileB = tempDir.appendingPathComponent("b.ctex")
        try "\\title{甲}".write(to: fileA, atomically: true, encoding: .utf8)
        try "\\title{乙}".write(to: fileB, atomically: true, encoding: .utf8)

        let document = CtexDocument()
        try document.switchToProjectFile(at: fileA)
        XCTAssertEqual(document.fileURL, fileA)
        XCTAssertEqual(document.state.text, "\\title{甲}")

        try document.switchToProjectFile(at: fileB)
        XCTAssertEqual(document.fileURL, fileB)
        XCTAssertEqual(document.state.text, "\\title{乙}")
    }

    func testPaneMinimumWidthsFitToolbars() {
        let document = CtexDocument()
        document.state.currentPage = 100
        document.state.totalPages = 999

        let splitVC = MainSplitViewController(document: document)
        splitVC.loadView()
        splitVC.viewDidLoad()

        let previewHost = NSHostingView(rootView: PreviewToolbarView(state: document.state))
        let previewMinNeeded = previewHost.fittingSize.width
        XCTAssertGreaterThanOrEqual(
            splitVC.previewItem.minimumThickness,
            previewMinNeeded,
            "Preview pane minimumThickness (\(splitVC.previewItem.minimumThickness)) must fit previewHeader (\(previewMinNeeded))"
        )

        let statusHost = NSHostingView(rootView: StatusBarView(state: document.state))
        let statusMinNeeded = statusHost.fittingSize.width
        XCTAssertGreaterThanOrEqual(
            splitVC.textItem.minimumThickness,
            statusMinNeeded,
            "Editor pane minimumThickness (\(splitVC.textItem.minimumThickness)) must fit StatusBarView (\(statusMinNeeded))"
        )

        let editorToolbar = EditorToolsBarView(
            onInsertSnippet: { _, _ in },
            onWrapSelection: { _, _ in },
            onToggleComment: {},
            svgFilesProvider: { [] },
            configuredFontsProvider: { [:] },
            onSelectFont: { _ in },
            scrollable: false
        )
        let editorToolbarMinNeeded = editorToolbar.fittingSize.width
        XCTAssertGreaterThanOrEqual(
            splitVC.textItem.minimumThickness,
            editorToolbarMinNeeded,
            "Editor pane minimumThickness (\(splitVC.textItem.minimumThickness)) must fit EditorToolsBarView (\(editorToolbarMinNeeded))"
        )

        let inspectorFilterPicker = Picker("Filter", selection: .constant(GlyphInspectorFilter.all)) {
            ForEach(GlyphInspectorFilter.allCases) { option in
                Text(option.label).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .fixedSize()
        .padding(.horizontal, 10)
        let inspectorFilterHost = NSHostingView(rootView: inspectorFilterPicker)
        let inspectorFilterMinNeeded = inspectorFilterHost.fittingSize.width
        XCTAssertGreaterThanOrEqual(
            splitVC.sidebarItem.minimumThickness,
            inspectorFilterMinNeeded,
            "Sidebar minimumThickness (\(splitVC.sidebarItem.minimumThickness)) must fit 3-pill inspector filter (\(inspectorFilterMinNeeded))"
        )
    }

    func testBundledThemesLoadAndResolveAppearance() {
        let manager = ThemeManager.shared
        XCTAssertTrue(manager.bundledThemeNames.contains("Classic"))
        XCTAssertTrue(manager.bundledThemeNames.contains("Classic (Dark)"))
        XCTAssertEqual(manager.equivalentThemeName(to: "Classic", forDark: true), "Classic (Dark)")
        XCTAssertEqual(manager.equivalentThemeName(to: "Classic (Dark)", forDark: false), "Classic")

        let classic = manager.theme(named: "Classic")
        let classicDark = manager.theme(named: "Classic (Dark)")
        XCTAssertFalse(classic.isDarkTheme)
        XCTAssertTrue(classicDark.isDarkTheme)

        let settings = AppSettings.shared
        let prevTheme = settings.themeName
        let prevPinned = settings.pinsThemeAppearance
        let prevAppearance = settings.appearanceMode
        defer {
            settings.themeName = prevTheme
            settings.pinsThemeAppearance = prevPinned
            settings.appearanceMode = prevAppearance
        }

        // Choosing a light paired theme in dark mode pins and resolves to the light version
        settings.appearanceMode = .dark
        settings.pinsThemeAppearance = false
        manager.selectTheme(named: "Anura", inDarkMode: true, settings: settings)
        XCTAssertTrue(settings.pinsThemeAppearance)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: true, settings: settings), "Anura")

        // Choosing a dark paired theme in light mode pins and resolves to the dark version
        settings.appearanceMode = .light
        settings.pinsThemeAppearance = false
        manager.selectTheme(named: "Classic (Dark)", inDarkMode: false, settings: settings)
        XCTAssertTrue(settings.pinsThemeAppearance)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: false, settings: settings), "Classic (Dark)")

        // Choosing a matching paired theme does not auto-pin
        settings.appearanceMode = .system
        settings.pinsThemeAppearance = false
        manager.selectTheme(named: "Classic (Dark)", inDarkMode: true, settings: settings)
        XCTAssertFalse(settings.pinsThemeAppearance)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: true, settings: settings), "Classic (Dark)")
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: false, settings: settings), "Classic")
    }

    func testThemeManagerCRUDAndRestore() throws {
        let manager = ThemeManager.shared
        let initialRevision = manager.revision

        // Create untitled, rename, duplicate, remove
        let created = try manager.createUntitledTheme()
        defer { try? manager.remove(themeNamed: created) }
        XCTAssertTrue(manager.themeNames.contains(created))
        XCTAssertEqual(manager.state(of: created)?.isBundled, false)
        XCTAssertEqual(manager.state(of: created)?.isCustomized, true)
        XCTAssertGreaterThan(manager.revision, initialRevision)

        let renamed = try manager.rename(themeNamed: created, to: "\(created) Renamed")
        defer { try? manager.remove(themeNamed: renamed) }
        XCTAssertFalse(manager.themeNames.contains(created))
        XCTAssertTrue(manager.themeNames.contains(renamed))

        let copy = try manager.duplicate(themeNamed: renamed)
        defer { try? manager.remove(themeNamed: copy) }
        XCTAssertTrue(manager.themeNames.contains(copy))

        try manager.remove(themeNamed: copy)
        XCTAssertFalse(manager.themeNames.contains(copy))

        try manager.remove(themeNamed: renamed)
        XCTAssertFalse(manager.themeNames.contains(renamed))

        // Customizing a bundled theme makes it restorable, and restoring reverts it
        let originalClassic = manager.theme(named: "Classic")
        var editedClassic = originalClassic
        editedClassic.keywords = Theme.Style(colorHex: "#123456")
        try manager.save(theme: editedClassic, name: "Classic")
        defer { try? manager.restore(themeNamed: "Classic") }

        XCTAssertEqual(manager.state(of: "Classic")?.isBundled, true)
        XCTAssertEqual(manager.state(of: "Classic")?.isRestorable, true)
        XCTAssertEqual(manager.theme(named: "Classic").keywords.colorHex, "#123456")

        try manager.restore(themeNamed: "Classic")
        XCTAssertEqual(manager.state(of: "Classic")?.isRestorable, false)
        XCTAssertEqual(manager.theme(named: "Classic"), originalClassic)
    }

    func testCtexSyntaxHighlightingTokens() {
        let sample = """
        \\setup[geometry][width:646; borderstyle:.all; rulecolor:.red; dividers:true; size:25pt; font:.song;] % line comment
        \\include{juans/序.ctex}
        \\juan{射學入門}
        \\dcol{甲\\%乙}
        """

        let highlights = CtexSyntax.parser.parseHighlights(in: sample)
        let types = Set(highlights.map(\.type))

        XCTAssertTrue(types.contains(.comments))
        XCTAssertTrue(types.contains(.characters))
        XCTAssertTrue(types.contains(.keywords))
        XCTAssertTrue(types.contains(.commands))
        XCTAssertTrue(types.contains(.variables))
        XCTAssertTrue(types.contains(.types))
        XCTAssertTrue(types.contains(.attributes))
        XCTAssertTrue(types.contains(.strings))
        XCTAssertTrue(types.contains(.values))
        XCTAssertTrue(types.contains(.numbers))

        for pair in zip(highlights, highlights.dropFirst()) {
            XCTAssertLessThanOrEqual(NSMaxRange(pair.0.range), pair.1.range.location)
        }
    }

    func testCtexSyntaxHighlightingColorsNumbersAndUnits() {
        let sample = """
        rulecolor:.red; color:.blue; color:#7c1823; color:#f0a;
        rulecolor:rgb[140,24,35]; rulecolor:cmyk[0,80,70,20];
        top:-1; delta:+50; x:.5; ratios:1,2.5,1; width:150mm; gap:2cm; pad:16px; id:ch1;
        """

        let highlights = CtexSyntax.parser.parseHighlights(in: sample)
        let ns = sample as NSString
        func tokens(of type: SyntaxType) -> [String] {
            highlights.filter { $0.type == type }.map { ns.substring(with: $0.range) }
        }

        XCTAssertEqual(
            tokens(of: .values),
            [".red", ".blue", "#7c1823", "#f0a", "rgb", "cmyk", "mm", "cm", "px"]
        )
        XCTAssertEqual(
            tokens(of: .numbers),
            ["140", "24", "35", "0", "80", "70", "20", "-1", "+50", ".5", "1", "2.5", "1", "150", "2", "16"]
        )
        XCTAssertFalse(tokens(of: .attributes).contains("rgb"))
        XCTAssertFalse(tokens(of: .attributes).contains("cmyk"))
    }

    func testCtexSyntaxHighlightingReferencesEnumsStringsAndCommands() {
        let sample = """
        \\fontsetup[song[file:{fonts/宋刻.otf};];]
        \\setup[banxin][
          width:0.25 .banxin.width;
          text[full[font:.宋刻; size:0.5 .text.full.size;];];
          part[1][tail:.flower-solid; full[valign:.center; text:{\\meta[.work-title]};];];
        ]
        \\begin{titlepage}
        \\useprofile[.main-text]
        \\juan[short:{卷一}; layout:.large;]{射學入門}
        \\meipi[preset:.note; label:{眉批};]{正文}
        \\image{fig.png}
        \\newpage
        \\newfolio
        \\entry{校訂}
        \\end{titlepage}
        """

        let highlights = CtexSyntax.parser.parseHighlights(in: sample)
        let ns = sample as NSString
        func tokens(of type: SyntaxType) -> [String] {
            highlights.filter { $0.type == type }.map { ns.substring(with: $0.range) }
        }

        XCTAssertEqual(
            tokens(of: .variables),
            [".banxin.width", ".宋刻", ".text.full.size", ".work-title", ".main-text", ".large", ".note"]
        )
        XCTAssertEqual(
            tokens(of: .types),
            [".flower-solid", ".center", "titlepage", "titlepage"]
        )
        XCTAssertEqual(
            tokens(of: .strings),
            ["{fonts/宋刻.otf}", "{卷一}", "{眉批}"]
        )
        XCTAssertEqual(
            tokens(of: .commands),
            ["\\meta", "\\meipi"]
        )
        XCTAssertTrue(tokens(of: .keywords).contains("\\fontsetup"))
        XCTAssertTrue(tokens(of: .keywords).contains("\\image"))
        XCTAssertTrue(tokens(of: .keywords).contains("\\newpage"))
        XCTAssertTrue(tokens(of: .keywords).contains("\\newfolio"))
        XCTAssertTrue(tokens(of: .keywords).contains("\\entry"))

        for pair in zip(highlights, highlights.dropFirst()) {
            XCTAssertLessThanOrEqual(NSMaxRange(pair.0.range), pair.1.range.location)
        }
    }

    func testLayoutManagerAppliesTemporaryHighlightsWithoutMutatingText() {
        let sample = "\\juan{論語} % comment"
        let textStorage = NSTextStorage(string: sample)
        let layoutManager = LayoutManager()
        let textContainer = NSTextContainer()
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        let theme = ThemeManager.shared.theme(named: "Classic")
        let controller = SyntaxController(textStorage: textStorage, theme: theme)
        controller.highlightAll()

        XCTAssertEqual(textStorage.string, sample)
        let applied = layoutManager.syntaxHighlights()
        XCTAssertTrue(applied.contains { $0.type == .keywords })
        XCTAssertTrue(applied.contains { $0.type == .comments })
    }

    func testEditorSplitAndRendering() throws {
        let document = CtexDocument()
        let sample = "\\juan{測試}\n天地玄黃"
        document.state.updateText(sample)
        document.replaceTextStorageContent(with: sample)

        let windowController = DocumentWindowController(document: document)
        let window = try XCTUnwrap(windowController.window)
        window.orderFront(nil)
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let editorContainerVC = splitVC.textEditorViewController
        let statusBarView = editorContainerVC.statusBarViewController.view
        let editorView = editorContainerVC.editorTextViewController.view
        XCTAssertNotNil(statusBarView.window, "StatusBarView should be attached to the window")
        XCTAssertFalse(statusBarView.isHidden, "StatusBarView should not be hidden")
        XCTAssertEqual(statusBarView.frame.height, StatusBarView.height, accuracy: 0.5)
        XCTAssertEqual(statusBarView.frame.minY, 0, accuracy: 0.5)
        XCTAssertEqual(statusBarView.frame.width, editorContainerVC.view.bounds.width, accuracy: 0.5)
        XCTAssertGreaterThanOrEqual(editorView.frame.minY, statusBarView.frame.maxY)

        let textView = editorContainerVC.textView
        let scrollView = try XCTUnwrap(editorContainerVC.editorTextViewController.scrollView)
        XCTAssertNil(textView.textLayoutManager, "EditorTextView should use TextKit 1")
        XCTAssertTrue(textView.layoutManager is LayoutManager)
        XCTAssertEqual(textView.string, sample)
        XCTAssertGreaterThan(textView.frame.width, 100)
        XCTAssertGreaterThan(textView.frame.height, 100)
        XCTAssertGreaterThan(textView.visibleRect.width, 100)
        XCTAssertGreaterThan(textView.visibleRect.height, 100)
        XCTAssertGreaterThan(textView.textContainer?.containerSize.width ?? 0, 100)
        XCTAssertGreaterThan(textView.layoutManager?.numberOfGlyphs ?? 0, 0)

        let fg = textView.textColor?.usingColorSpace(.sRGB) ?? .black
        let bg = textView.backgroundColor.usingColorSpace(.sRGB) ?? .white
        XCTAssertGreaterThan(abs(fg.brightnessComponent - bg.brightnessComponent), 0.3)

        // Verify visible text ink in the full scrollView (guards against NSRulerView overdraw on macOS 27 SDK)
        let scrollRep = try XCTUnwrap(scrollView.bitmapImageRepForCachingDisplay(in: scrollView.bounds))
        scrollView.cacheDisplay(in: scrollView.bounds, to: scrollRep)
        let scrollScale = max(1, Int(round(CGFloat(scrollRep.pixelsHigh) / max(1, scrollView.bounds.height))))
        let scrollTopInsetPx = Int(scrollView.contentInsets.top) * scrollScale
        var foundInk = false
        for y in stride(from: max(0, scrollTopInsetPx), to: min(scrollRep.pixelsHigh, scrollTopInsetPx + 80 * scrollScale), by: 1) {
            for x in stride(from: 44 * scrollScale, to: min(scrollRep.pixelsWide, 220 * scrollScale), by: 1) {
                if let px = scrollRep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) {
                    let diff = abs(px.redComponent - bg.redComponent)
                        + abs(px.greenComponent - bg.greenComponent)
                        + abs(px.blueComponent - bg.blueComponent)
                    if diff > 0.05 {
                        foundInk = true
                        break
                    }
                }
            }
            if foundInk { break }
        }
        XCTAssertTrue(foundInk, "Expected visible text ink to the right of LineNumberView in NSScrollView")

        // Verify visible line number ink inside LineNumberView
        let ruler = try XCTUnwrap(scrollView.verticalRulerView)
        let rulerRep = try XCTUnwrap(ruler.bitmapImageRepForCachingDisplay(in: ruler.bounds))
        ruler.cacheDisplay(in: ruler.bounds, to: rulerRep)
        let rulerScale = max(1, Int(round(CGFloat(rulerRep.pixelsHigh) / max(1, ruler.bounds.height))))
        let rulerTopInsetPx = Int(scrollView.contentInsets.top) * rulerScale
        var foundLineNumberInk = false
        for y in stride(from: max(2, rulerTopInsetPx), to: min(rulerRep.pixelsHigh, rulerTopInsetPx + 60 * rulerScale), by: 1) {
            for x in stride(from: 2, to: max(3, rulerRep.pixelsWide - 2), by: 1) {
                if let px = rulerRep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) {
                    let diff = abs(px.redComponent - bg.redComponent)
                        + abs(px.greenComponent - bg.greenComponent)
                        + abs(px.blueComponent - bg.blueComponent)
                    if diff > 0.05 {
                        foundLineNumberInk = true
                        break
                    }
                }
            }
            if foundLineNumberInk { break }
        }
        XCTAssertTrue(foundLineNumberInk, "Expected visible line number ink inside LineNumberView")
    }

    func testAppearanceSettingsMinimumWidth() throws {
        let host = NSHostingView(rootView: AppearanceSettingsView(settings: AppSettings.shared))
        XCTAssertGreaterThanOrEqual(host.fittingSize.width, AppearanceSettingsView.minimumWidth)
        XCTAssertEqual(AppearanceSettingsView.minimumWidth, 660)

        let settingsWindow = try XCTUnwrap(SettingsWindowController.shared.window)
        XCTAssertGreaterThanOrEqual(settingsWindow.minSize.width, AppearanceSettingsView.minimumWidth)
        XCTAssertGreaterThanOrEqual(settingsWindow.contentMinSize.width, AppearanceSettingsView.minimumWidth)

        let tabVC = try XCTUnwrap(settingsWindow.contentViewController as? NSTabViewController)
        XCTAssertEqual(tabVC.tabViewItems.map(\.label), ["General", "Appearance", "Editor", "Preview"])
        for item in tabVC.tabViewItems {
            let paneView = try XCTUnwrap(item.viewController?.view)
            paneView.layoutSubtreeIfNeeded()
            XCTAssertGreaterThanOrEqual(
                paneView.fittingSize.width,
                AppearanceSettingsView.minimumWidth,
                "Settings pane \(item.label) width (\(paneView.fittingSize.width)) must be >= \(AppearanceSettingsView.minimumWidth)"
            )
        }
    }

    func testDefaultCJKVFontUsesPlangothicCascade() {
        XCTAssertEqual(AppSettings.defaultCJKVFontName, "PlangothicP1")
        let previous = AppSettings.shared.editorCJKVFontName
        defer { AppSettings.shared.editorCJKVFontName = previous }

        AppSettings.shared.editorCJKVFontName = AppSettings.defaultCJKVFontName
        let font = AppSettings.shared.resolvedEditorFont

        if NSFont(name: "PlangothicP1", size: 13) != nil {
            let cascade = font.fontDescriptor.object(forKey: .cascadeList) as? [NSFontDescriptor] ?? []
            let names = cascade.compactMap { $0.postscriptName }
            XCTAssertTrue(names.contains("PlangothicP1"), "Expected PlangothicP1 in cascadeList: \(names)")
            if NSFont(name: "PlangothicP2", size: 13) != nil {
                XCTAssertTrue(names.contains("PlangothicP2"), "Expected PlangothicP2 in cascadeList: \(names)")
            }
        }
    }

    func testNodePreviewRenderServiceRendersFolioWithNonVerticalTextNodes() async throws {
        let service = NodePreviewRenderService()
        let sampleRoot = URL(fileURLWithPath: "/Users/tyuukau/Developer/hieu/kanbun/chinese-book-layout-editor/sample-project")
        let sampleMain = sampleRoot.appendingPathComponent("main.ctex")
        if FileManager.default.fileExists(atPath: sampleMain.path) {
            let source = try String(contentsOf: sampleMain, encoding: .utf8)
            let output = try await service.render(
                ctexSource: source,
                activeFileURL: sampleMain,
                projectRoot: sampleRoot
            )
            XCTAssertGreaterThan(output.pages.count, 1)
            for page in output.pages {
                XCTAssertTrue(page.svg.contains("<svg"), "Page \(page.index) should contain SVG markup")
                XCTAssertFalse(page.svg.contains("undefined"), "Page \(page.index) SVG should not contain 'undefined'")
            }
        } else {
            let sample = """
            \\setup[layout][format:.folio; grid[cols:8; rows:18;];]
            \\setup[banxin][width:30; ratios[top:0.25; middle:0.5; bottom:0.25;];]
            \\startdocument
            \\juan{射學入門}
            夫射者，君子之事也。
            \\stopdocument
            """
            let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
            XCTAssertGreaterThanOrEqual(output.pages.count, 1)
            XCTAssertTrue(output.pages[0].svg.contains("<svg"))
            XCTAssertFalse(output.pages[0].svg.contains("undefined"))
        }
    }

    func testNodePreviewRenderServiceResolvesMarkAnchorAndSubstitutions() async throws {
        let service = NodePreviewRenderService()
        let sample = """
        \\setup[font][main[installed:{Songti TC}; substitutions[{為}:{爲};];];]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        為人也。
        \\end{document}
        """
        let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
        XCTAssertEqual(output.pages.count, 1)
        let svg = output.pages[0].svg
        XCTAssertTrue(svg.contains("data-source-original=\"為\""), "Expected substituted char markup in SVG")
        XCTAssertTrue(svg.contains("爲"), "Expected replacement glyph 爲 in SVG")
        XCTAssertFalse(svg.contains("<svg x=\"0\" y=\"0\""), "Trailing punctuation SVG should be positioned via markAnchor, not stuck at (0,0)")
        XCTAssertTrue(output.inspectorItems.contains { $0.kind == .substitution && $0.character == "為" && $0.displayCharacter == "爲" })
    }

    func testNodePreviewRenderServicePreviewsIndividualIncludedFile() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ctex-individual-preview-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let fontsURL = tmpDir.appendingPathComponent("fonts.ctex")
        let ch1URL = tmpDir.appendingPathComponent("ch1.ctex")
        let ch2URL = tmpDir.appendingPathComponent("ch2.ctex")
        let draftURL = tmpDir.appendingPathComponent("draft.ctex")
        let mainURL = tmpDir.appendingPathComponent("main.ctex")

        let fontsText = """
        \\setup[font][main[installed:{Songti TC};];]
        """
        let ch1Text = """
        \\juan{甲卷}
        天地玄黃宇宙洪荒。
        """
        let ch2Text = """
        \\juan{乙卷}
        日月盈昃辰宿列張。
        """
        let draftText = """
        \\juan{草稿}
        寒來暑往秋收冬藏。
        """
        let mainText = """
        \\input{fonts.ctex}
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        \\include{ch1.ctex}
        \\include{ch2.ctex}
        \\end{document}
        """

        try fontsText.write(to: fontsURL, atomically: true, encoding: .utf8)
        try ch1Text.write(to: ch1URL, atomically: true, encoding: .utf8)
        try ch2Text.write(to: ch2URL, atomically: true, encoding: .utf8)
        try draftText.write(to: draftURL, atomically: true, encoding: .utf8)
        try mainText.write(to: mainURL, atomically: true, encoding: .utf8)

        let service = NodePreviewRenderService()

        // 1. Full entry renders both chapters
        let fullOutput = try await service.render(ctexSource: mainText, activeFileURL: mainURL, projectRoot: tmpDir)
        XCTAssertEqual(fullOutput.pages.count, 2)

        // 2. Included chapter renders only its own page(s)
        let ch2Output = try await service.render(ctexSource: ch2Text, activeFileURL: ch2URL, projectRoot: tmpDir)
        XCTAssertEqual(ch2Output.pages.count, 1)
        XCTAssertTrue(ch2Output.pages[0].svg.contains("日"))
        XCTAssertFalse(ch2Output.pages[0].svg.contains("玄"))

        // 3. Standalone unincluded file inherits setup from main.ctex
        let draftOutput = try await service.render(ctexSource: draftText, activeFileURL: draftURL, projectRoot: tmpDir)
        XCTAssertEqual(draftOutput.pages.count, 1)
        XCTAssertTrue(draftOutput.pages[0].svg.contains("寒"))

        // 4. Configuration-only file previews the full project
        let fontsOutput = try await service.render(ctexSource: fontsText, activeFileURL: fontsURL, projectRoot: tmpDir)
        XCTAssertEqual(fontsOutput.pages.count, 2)
    }

    func testNodePreviewRenderServicePreviewsSVGAndRasterImages() async throws {
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ctex-asset-preview-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let service = NodePreviewRenderService()

        // 1. SVG file renders itself directly
        let svgURL = tmpDir.appendingPathComponent("diagram.svg")
        let svgContent = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 240">
          <circle cx="160" cy="120" r="80" fill="#224466"/>
        </svg>
        """
        let svgOutput = try await service.render(ctexSource: svgContent, activeFileURL: svgURL, projectRoot: tmpDir)
        XCTAssertEqual(svgOutput.pages.count, 1)
        XCTAssertEqual(svgOutput.pages[0].width, 320, accuracy: 0.01)
        XCTAssertEqual(svgOutput.pages[0].height, 240, accuracy: 0.01)
        XCTAssertTrue(svgOutput.pages[0].svg.contains("data:image/svg+xml;base64,"))

        // 2. PNG raster image renders itself as an embedded SVG image sheet
        let pngURL = tmpDir.appendingPathComponent("sample.png")
        let rep = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 120,
            pixelsHigh: 90,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ))
        let pngData = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try pngData.write(to: pngURL)

        let pngOutput = try await service.render(ctexSource: "", activeFileURL: pngURL, projectRoot: tmpDir)
        XCTAssertEqual(pngOutput.pages.count, 1)
        XCTAssertEqual(pngOutput.pages[0].width, 120, accuracy: 0.01)
        XCTAssertEqual(pngOutput.pages[0].height, 90, accuracy: 0.01)
        XCTAssertTrue(pngOutput.pages[0].svg.contains("data:image/png;base64,"))
    }

    func testNativeFontCatalogAndBoundsServiceWithCoreText() throws {
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        let defs: [String: FontDefinitionInput] = [
            "song": FontDefinitionInput(
                file: nil,
                installed: "Songti TC",
                face: nil,
                opticalCorrection: true,
                substitutions: ["為": "爲"]
            )
        ]

        let (resolved, _) = try NativeFontCatalog.shared.resolve(
            names: ["ouyang", "song"],
            definitions: defs,
            projectRoot: nil,
            engineRoot: engineRoot
        )
        let ouyang = try XCTUnwrap(resolved["ouyang"])
        XCTAssertTrue(FileManager.default.fileExists(atPath: ouyang.path))
        XCTAssertTrue(ouyang.identity.contains(":"))

        let song = try XCTUnwrap(resolved["song"])
        XCTAssertTrue(FileManager.default.fileExists(atPath: song.path))
        XCTAssertTrue(song.identity.contains(":"))

        let boundsResponse = try NativeFontBoundsService.shared.computeBounds(
            queries: [FontBoundsQuery(font: "song", chars: "射學", runs: ["射學"])],
            fontDefinitions: defs,
            projectRoot: nil,
            engineRoot: engineRoot
        )
        let songBounds = try XCTUnwrap(boundsResponse.fonts["song"])
        XCTAssertGreaterThan(songBounds.unitsPerEm, 0)
        let glyphBounds = try XCTUnwrap(songBounds.glyphs["射"] ?? nil)
        XCTAssertLessThan(glyphBounds.yMin, glyphBounds.yMax)
        let runAdvances = try XCTUnwrap(songBounds.runs["射學"])
        XCTAssertEqual(runAdvances.count, 2)
        XCTAssertTrue(runAdvances.allSatisfy { $0 > 0 })
    }

    func testNodePreviewRenderServiceWithCoreTextBoundsSpacing() async throws {
        let sample = """
        \\setup[font][main[installed:{Songti TC};];]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\setup[titlepage][
          ratios: 1, 2.5, 1;
          col[2][valign:.center; font:.main; size:42pt; spacing:.bounds;];
        ]
        \\begin{document}
        \\begin{titlepage}
        \\col[2]{射學入門}
        \\end{titlepage}
        天地玄黃。
        \\end{document}
        """
        let service = NodePreviewRenderService()
        let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
        XCTAssertGreaterThanOrEqual(output.pages.count, 2)
        XCTAssertTrue(output.pages[0].svg.contains("<svg"))
    }

    func testExportPDFWithNativeRenderWorker() async throws {
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )

        let sample = """
        \\setup[font][main[installed:{Songti TC};];]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        天地玄黃，宇宙洪荒。
        \\end{document}
        """
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-test-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: outputURL) }

        let service = NodePreviewRenderService()
        try await service.exportPDF(ctexSource: sample, activeFileURL: nil, projectRoot: nil, outputURL: outputURL)

        let pdfData = try Data(contentsOf: outputURL)
        XCTAssertGreaterThan(pdfData.count, 500)
        XCTAssertEqual(String(data: pdfData.prefix(5), encoding: .ascii), "%PDF-")
    }

    func testBidirectionalSourceSyncRoundTrip() async throws {
        let sample = """
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;];]
        \\begin{document}
        天地玄黃\\dcol{宇宙}洪荒。
        \\end{document}
        """
        let service = NodePreviewRenderService()
        let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
        XCTAssertFalse(output.syncGeometry.isEmpty, "Expected syncGeometry from live preview render")

        // Find UTF-16 range of "宇宙" inside \dcol{宇宙}
        let nsSample = sample as NSString
        let targetRange = nsSample.range(of: "宇宙")
        XCTAssertNotEqual(targetRange.location, NSNotFound)

        let targets = try await WoodblockJSEngine.shared.findPreviewTargets(
            docText: sample,
            from: targetRange.location,
            to: NSMaxRange(targetRange),
            activeFile: "main.ctex"
        )
        XCTAssertEqual(targets.count, 2, "Expected 2 char targets for 宇宙")
        XCTAssertEqual(targets.first?.line, 4)

        // Round-trip back from preview targets -> source UTF-16 NSRange
        let roundTripRange = try await WoodblockJSEngine.shared.findSourceRange(
            docText: sample,
            sources: targets
        )
        let unwrapped = try XCTUnwrap(roundTripRange)
        XCTAssertEqual(nsSample.substring(with: unwrapped), "宇宙")
    }

    func testGoToSourceIndicatorViewCreatesAndCleansUp() {
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 900, height: 600))
        host.wantsLayer = true
        let editorFrame = NSRect(x: 200, y: 0, width: 350, height: 600)
        let lineRect = NSRect(x: 220, y: 240, width: 300, height: 18)

        let indicator = GoToSourceIndicatorView.show(
            in: host,
            editorFrameInHost: editorFrame,
            lineRectInHost: lineRect
        )
        XCTAssertTrue(indicator.superview === host)
        XCTAssertNil(indicator.hitTest(NSPoint(x: 10, y: 10)), "Indicator must be click-through")
        XCTAssertNotNil(indicator.layer?.animation(forKey: "cm-goto-fade"))
        XCTAssertEqual(indicator.frame.size, GoToSourceIndicatorView.indicatorSize)

        indicator.dismiss()
        XCTAssertNil(indicator.superview)
    }

    func testPreviewDebugOverlaysRenderWhenEnabled() async throws {
        let sample = """
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;];]
        \\begin{document}
        天地玄黃，宇宙洪荒。
        \\end{document}
        """
        let service = NodePreviewRenderService()

        let defaultOpts = PreviewDebugOptions()
        XCTAssertFalse(defaultOpts.enabled)
        XCTAssertTrue(defaultOpts.cells)
        XCTAssertTrue(defaultOpts.grid)
        XCTAssertTrue(defaultOpts.margins)
        XCTAssertTrue(defaultOpts.reserved)
        XCTAssertTrue(defaultOpts.guides)

        let offOutput = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil, debugOptions: defaultOpts)
        XCTAssertEqual(offOutput.pages.count, 1)
        XCTAssertEqual(offOutput.pages[0].debugOverlaySvg, "")

        var onOpts = defaultOpts
        onOpts.enabled = true
        let onOutput = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil, debugOptions: onOpts)
        XCTAssertEqual(onOutput.pages.count, 1)
        let overlay = onOutput.pages[0].debugOverlaySvg
        XCTAssertTrue(overlay.contains("<rect "), "Expected margin/cell/reserved rect overlays")
        XCTAssertTrue(overlay.contains("<line "), "Expected grid/guide line overlays")
    }

    func testPreviewSelectionModelReadingOrderExcludesBanxinAndPreservesOriginalChars() async throws {
        let sample = """
        \\setup[font][
          main[
            installed:{Songti TC};
            substitutions[{黃}:{黄};];
          ];
        ]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][
          format:.folio;
          grid[cols:8; rows:18;];
          text[full[normal[font:.main;];];];
        ]
        \\setup[banxin][width:38; ratios:1; part[1][full[text:{版心標題};];];]
        \\begin{document}
        天地玄黃\\dcol{宇宙}洪荒。

        日月盈昃。
        \\end{document}
        """
        let service = NodePreviewRenderService()
        let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
        XCTAssertFalse(output.selectionModel.isEmpty, "Expected selectionModel from preview render")

        let fullText = try await WoodblockJSEngine.shared.formatPreviewSelection(
            entries: output.selectionModel,
            startIndex: 0,
            startOffset: 0,
            endIndex: output.selectionModel.count - 1,
            endOffset: output.selectionModel.last?.text.utf16.count ?? 0
        )

        XCTAssertFalse(fullText.contains("版心標題"), "Banxin text must be excluded from selection model")
        XCTAssertTrue(fullText.contains("天地玄黃宇宙洪荒"), "Expected vertical + dcol reading order with original 黃, got: \(fullText)")
        XCTAssertFalse(fullText.contains("黄"), "Expected original Unicode 黃 rather than substituted glyph 黄")
        XCTAssertTrue(fullText.contains("\n日月盈昃"), "Expected paragraph break between paragraphs, got: \(fullText)")
    }

    func testPreviewWebViewSelectionCopyReturnsReadingOrderText() async throws {
        let sample = """
        \\setup[font][
          main[
            installed:{Songti TC};
            substitutions[{黃}:{黄};];
          ];
        ]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][
          format:.folio;
          grid[cols:8; rows:18;];
          text[full[normal[font:.main;];];];
        ]
        \\setup[banxin][width:38; ratios:1; part[1][full[text:{版心標題};];];]
        \\begin{document}
        天地玄黃\\dcol{宇宙}洪荒。

        日月盈昃。
        \\end{document}
        """
        let service = NodePreviewRenderService()
        let output = try await service.render(ctexSource: sample, activeFileURL: nil, projectRoot: nil)
        let html = PreviewWebViewCoordinator.buildHTML(
            pages: output.pages,
            syncGeometry: output.syncGeometry,
            selectionModel: output.selectionModel,
            fontFaceCSS: output.fontFaceCSS,
            highlightFillCSS: "rgba(10,132,255,0.24)",
            highlightOutlineCSS: "rgba(10,132,255,0.95)",
            zoom: 1.0,
            topInset: 32
        )

        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
        final class NavWaiter: NSObject, WKNavigationDelegate {
            var continuation: CheckedContinuation<Void, Never>?
            func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
                continuation?.resume()
                continuation = nil
            }
        }
        let waiter = NavWaiter()
        webView.navigationDelegate = waiter
        await withCheckedContinuation { continuation in
            waiter.continuation = continuation
            webView.loadHTMLString(html, baseURL: nil)
        }

        // Select all via DOM Range on .pages and verify reading-order text extraction
        let allCopied = try await webView.evaluateJavaScript("""
        (() => {
          const root = document.querySelector('.pages');
          const range = document.createRange();
          range.selectNodeContents(root);
          const sel = window.getSelection();
          sel.removeAllRanges();
          sel.addRange(range);
          return window.__getPreviewSelectionText();
        })()
        """) as? String ?? ""

        XCTAssertFalse(allCopied.contains("版心標題"), "Select All copy must exclude banxin")
        XCTAssertTrue(allCopied.contains("天地玄黃宇宙洪荒"), "Expected reading-order vertical + dcol text, got: \(allCopied)")
        XCTAssertFalse(allCopied.contains("黄"), "Expected original Unicode 黃, got: \(allCopied)")
        XCTAssertTrue(allCopied.contains("\n日月盈昃"), "Expected paragraph break, got: \(allCopied)")
    }

    func testFontSetupUpsertCreatesAndAppendsEntries() async throws {
        let initial = """
        % Leading comment
        \\begin{document}
        天地玄黃
        \\end{document}
        """
        let fontInfo = FontSetupFontInfo(
            postscriptName: "SongtiTC-Regular",
            chineseName: "宋體-繁",
            englishName: "Songti TC Regular"
        )

        let created = try await WoodblockJSEngine.shared.upsertFontSetupEntry(
            sourceText: initial,
            fontInfo: fontInfo
        )
        XCTAssertTrue(created.createdBlock)
        XCTAssertEqual(created.alias, "songtitc-regular")
        XCTAssertTrue(created.nextText.hasPrefix("% Leading comment\n\\setup[font][\n"))
        XCTAssertTrue(created.nextText.contains("installed:{SongtiTC-Regular};"))

        let createdNS = created.nextText as NSString
        let createdRange = NSRange(location: created.aliasFrom, length: created.aliasTo - created.aliasFrom)
        XCTAssertEqual(createdNS.substring(with: createdRange), created.alias)

        let appended = try await WoodblockJSEngine.shared.upsertFontSetupEntry(
            sourceText: created.nextText,
            fontInfo: fontInfo
        )
        XCTAssertFalse(appended.createdBlock)
        XCTAssertEqual(appended.alias, "songtitc-regular-2")

        let appendedNS = appended.nextText as NSString
        let appendedRange = NSRange(location: appended.aliasFrom, length: appended.aliasTo - appended.aliasFrom)
        XCTAssertEqual(appendedNS.substring(with: appendedRange), appended.alias)
    }

    func testConfiguredInstalledFontsParsing() async throws {
        let sample = """
        \\setup[font][
          % commented[installed:{IgnoredFont};];
          bodyfont[
            installed:{STSongti-TC-Regular};
          ];
          notefont[
            installed:{KaitiTC-Regular};
          ];
        ]
        """
        let hasBlock = try await WoodblockJSEngine.shared.hasFontSetupBlock(in: sample)
        XCTAssertTrue(hasBlock)

        let configured = try await WoodblockJSEngine.shared.configuredInstalledFonts(in: sample)
        XCTAssertEqual(configured["STSongti-TC-Regular"], "bodyfont")
        XCTAssertEqual(configured["KaitiTC-Regular"], "notefont")
        XCTAssertNil(configured["IgnoredFont"])

        let noBlock = try await WoodblockJSEngine.shared.hasFontSetupBlock(in: "\\begin{document}Hi\\end{document}")
        XCTAssertFalse(noBlock)
    }

    func testProjectSVGFileDiscovery() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let imagesDir = tempDir.appendingPathComponent("images", isDirectory: true)
        try FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let rootSVG = tempDir.appendingPathComponent("seal.svg")
        let nestedSVG = imagesDir.appendingPathComponent("diagram.svg")
        let nonSVG = imagesDir.appendingPathComponent("photo.png")
        try "<svg viewBox=\"0 0 10 10\"></svg>".write(to: rootSVG, atomically: true, encoding: .utf8)
        try "<svg viewBox=\"0 0 10 10\"></svg>".write(to: nestedSVG, atomically: true, encoding: .utf8)
        try Data().write(to: nonSVG)

        let state = CtexDocumentState(text: "")
        state.setProjectRoot(tempDir)
        let svgs = state.projectSVGFiles()
        XCTAssertEqual(svgs.map(\.relativePath), ["images/diagram.svg", "seal.svg"])
        XCTAssertEqual(svgs.map(\.name), ["diagram.svg", "seal.svg"])
    }

    func testInstalledCJKFontCatalogAndMissingGlyphs() {
        let fonts = NativeFontCatalog.shared.installedCJKFonts()
        XCTAssertFalse(fonts.isEmpty, "macOS should expose installed CJK fonts")
        XCTAssertTrue(fonts.allSatisfy { !$0.postscriptName.isEmpty && !$0.postscriptName.hasPrefix(".") })

        if let first = fonts.first {
            // Private Use Area codepoint should be missing from standard CJK fonts
            let sample = "天\u{F0000}"
            let missing = NativeFontCatalog.shared.missingCharacters(in: sample, postscriptName: first.postscriptName)
            XCTAssertTrue(missing.contains("\u{F0000}"))
        }
    }

    @MainActor
    func testWindowToolbarStyleSettingAndSettingsTabOrder() async throws {
        XCTAssertEqual(WindowToolbarStyle.unified.nsToolbarStyle, .unified)
        XCTAssertEqual(WindowToolbarStyle.unifiedCompact.nsToolbarStyle, .unifiedCompact)

        let settings = AppSettings.shared
        let previous = settings.windowToolbarStyle
        defer { settings.windowToolbarStyle = previous }

        settings.windowToolbarStyle = .unified
        let doc = CtexDocument()
        doc.state.setProjectRoot(URL(fileURLWithPath: "/tmp/the_way_of_archery", isDirectory: true))
        let windowController = DocumentWindowController(document: doc)
        XCTAssertEqual(windowController.window?.toolbarStyle, .unified)
        XCTAssertEqual(windowController.windowTitle(forDocumentDisplayName: "main.ctex"), "the_way_of_archery")

        settings.windowToolbarStyle = .unifiedCompact
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(windowController.window?.toolbarStyle, .unifiedCompact)
        XCTAssertEqual(windowController.windowTitle(forDocumentDisplayName: "main.ctex"), "the_way_of_archery — main.ctex")
        XCTAssertEqual(windowController.window?.subtitle, "")
        XCTAssertEqual(
            UserDefaults.standard.string(forKey: "settings.appearance.toolbarStyle"),
            WindowToolbarStyle.unifiedCompact.rawValue
        )

        let tabController = try XCTUnwrap(SettingsWindowController.shared.contentViewController as? NSTabViewController)
        XCTAssertEqual(tabController.tabViewItems.map(\.label), ["General", "Appearance", "Editor", "Preview"])
    }

    func testCountCJKVCharactersIgnoresCommentsSetupAndSyntax() {
        let sample = """
        % 註釋不計
        \\setup[font][
          main[
            installed:{宋體};
            substitutions[
              {為}:{爲};
            ];
          ];
        ]
        \\include{chapters/卷一.ctex}
        \\image[path:{插圖.svg}]
        \\begin{document}
        \\juan[short:{序};]{卷一}
        子曰：\\small{學而時習之}，hello 123!
        \\m[oc.red]{圈}
        𡨸喃、かな、カナ、한글、〇
        \\end{document}
        """

        // 卷一 (2) + 子曰 (2) + 學而時習之 (5) + 圈 (1) + 𡨸喃 (2) + かな (2) + カナ (2) + 한글 (2) + 〇 (1) = 19
        XCTAssertEqual(CtexDocumentState.countCJKVCharacters(in: sample), 19)
    }

    func testProjectWideCJKVCountPrefersOpenBuffersOverDisk() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let chaptersDir = tempDir.appendingPathComponent("chapters", isDirectory: true)
        try FileManager.default.createDirectory(at: chaptersDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let ch1URL = chaptersDir.appendingPathComponent("ch1.ctex")
        let notesURL = tempDir.appendingPathComponent("notes.md")
        let svgURL = tempDir.appendingPathComponent("seal.svg")

        let mainDisk = "\\begin{document}\n天地玄黃\n\\end{document}" // 4 CJKV
        let ch1Disk = "\\juan{卷一}\n宇宙洪荒。" // 6 CJKV
        try mainDisk.write(to: mainURL, atomically: true, encoding: .utf8)
        try ch1Disk.write(to: ch1URL, atomically: true, encoding: .utf8)
        try "筆記不算字數".write(to: notesURL, atomically: true, encoding: .utf8)
        try "<svg><text>印章</text></svg>".write(to: svgURL, atomically: true, encoding: .utf8)

        let document = CtexDocument()
        document.fileURL = mainURL
        try document.read(from: Data(mainDisk.utf8), ofType: "com.tyuukau.ctex")

        XCTAssertEqual(document.state.currentCJKVCount, 4)
        XCTAssertEqual(document.state.projectCJKVCount, 10)

        // Unsaved edit in main.ctex updates both current and project totals
        document.state.updateText("\\begin{document}\n天地玄黃日月\n\\end{document}") // 6 CJKV
        XCTAssertEqual(document.state.currentCJKVCount, 6)
        XCTAssertEqual(document.state.projectCJKVCount, 12)

        // Switch to ch1.ctex while main.ctex stays dirty in openBuffers
        try document.switchToProjectFile(at: ch1URL)
        XCTAssertEqual(document.state.currentCJKVCount, 6)
        XCTAssertEqual(document.state.projectCJKVCount, 12)

        // Unsaved edit in ch1.ctex reflects both dirty buffers in project total
        document.state.updateText("\\juan{卷一}\n宇宙洪荒盈昃。") // 8 CJKV
        XCTAssertEqual(document.state.currentCJKVCount, 8)
        XCTAssertEqual(document.state.projectCJKVCount, 14)

        // Closing dirty main.ctex reverts its contribution back to disk (4 + 8 = 12)
        let mainBuffer = try XCTUnwrap(document.state.buffer(for: mainURL))
        document.closeBuffers(ids: [mainBuffer.id])
        XCTAssertEqual(document.state.currentCJKVCount, 8)
        XCTAssertEqual(document.state.projectCJKVCount, 12)
    }

    func testCJKVCountHandlesNonCtexActiveFile() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let notesURL = tempDir.appendingPathComponent("notes.md")
        try "天地玄黃".write(to: mainURL, atomically: true, encoding: .utf8)
        try "這不是ctex".write(to: notesURL, atomically: true, encoding: .utf8)

        let document = CtexDocument()
        document.fileURL = mainURL
        try document.read(from: Data("天地玄黃".utf8), ofType: "com.tyuukau.ctex")
        XCTAssertEqual(document.state.currentCJKVCount, 4)
        XCTAssertEqual(document.state.projectCJKVCount, 4)

        try document.switchToProjectFile(at: notesURL)
        XCTAssertNil(document.state.currentCJKVCount)
        XCTAssertEqual(document.state.projectCJKVCount, 4)
    }

    func testToggleToolbarActionAndMenuValidation() {
        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        let toolbarItem = NSMenuItem(
            title: "Hide Toolbar",
            action: #selector(DocumentWindowController.toggleToolbar(_:)),
            keyEquivalent: "t"
        )

        XCTAssertTrue(windowController.validateMenuItem(toolbarItem))
        XCTAssertEqual(toolbarItem.title, "Hide Toolbar")
        XCTAssertEqual(windowController.window?.toolbar?.isVisible, true)

        windowController.toggleToolbar(nil)
        XCTAssertEqual(windowController.window?.toolbar?.isVisible, false)
        XCTAssertTrue(windowController.validateMenuItem(toolbarItem))
        XCTAssertEqual(toolbarItem.title, "Show Toolbar")

        windowController.toggleToolbar(nil)
        XCTAssertEqual(windowController.window?.toolbar?.isVisible, true)
        XCTAssertTrue(windowController.validateMenuItem(toolbarItem))
        XCTAssertEqual(toolbarItem.title, "Hide Toolbar")
    }

    func testGlyphInspectorParsesSetupAfterNonBMPCJKAndCRLF() {
        let sample = "% \u{20000}\u{20001}\r\n" +
            "\\title{\u{20002}\u{20003}}\r\n" +
            "\\setup[font][\r\n" +
            "  testfont[\r\n" +
            "    installed:{Helvetica};\r\n" +
            "    substitutions[\r\n" +
            "      {\u{E001}}:{A};\r\n" +
            "    ];\r\n" +
            "  ];\r\n" +
            "]\r\n" +
            "\\setup[layout][\r\n" +
            "  text[font:.testfont;];\r\n" +
            "]\r\n" +
            "\\begin{document}\r\n" +
            "\u{E001}\r\n" +
            "\\end{document}\r\n"

        let defs = GlyphInspectorAnalyzer.parseFontDefinitions(from: sample)
        XCTAssertEqual(defs.count, 1)
        XCTAssertEqual(defs.first?.alias, "testfont")
        XCTAssertEqual(defs.first?.installedName, "Helvetica")
        XCTAssertEqual(defs.first?.substitutions[Unicode.Scalar(0xE001)!], Unicode.Scalar("A"))

        let items = GlyphInspectorAnalyzer.analyze(
            text: sample,
            fileURL: URL(fileURLWithPath: "/tmp/project/main.ctex"),
            projectRootURL: URL(fileURLWithPath: "/tmp/project")
        )
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.kind, .substitution)
        XCTAssertEqual(items.first?.font, "testfont")
    }

    func testToggleLineCommentOnlyRemovesLeadingMarker() {
        XCTAssertEqual(
            EditorTextViewController.toggledLineComment(for: "  %foo % bar\n"),
            "  foo % bar\n"
        )
        XCTAssertEqual(
            EditorTextViewController.toggledLineComment(for: "  % foo % bar\n"),
            "  foo % bar\n"
        )
        XCTAssertEqual(
            EditorTextViewController.toggledLineComment(for: "foo % bar\n"),
            "% foo % bar\n"
        )
    }

    func testNativeFontBoundsCacheKeyDistinguishesSubstitutions() {
        let base = ResolvedFontSpec(
            path: "/System/Library/Fonts/Helvetica.ttc",
            index: 0,
            identity: "abc:0",
            opticalCorrection: false,
            substitutions: ["65": 66]
        )
        let altered = ResolvedFontSpec(
            path: "/System/Library/Fonts/Helvetica.ttc",
            index: 0,
            identity: "abc:0",
            opticalCorrection: false,
            substitutions: ["65": 67]
        )
        let empty = ResolvedFontSpec(
            path: "/System/Library/Fonts/Helvetica.ttc",
            index: 0,
            identity: "abc:0",
            opticalCorrection: false,
            substitutions: [:]
        )

        XCTAssertNotEqual(
            NativeFontBoundsService.cacheKey(for: base),
            NativeFontBoundsService.cacheKey(for: altered)
        )
        XCTAssertNotEqual(
            NativeFontBoundsService.cacheKey(for: base),
            NativeFontBoundsService.cacheKey(for: empty)
        )
    }

    func testNonSRGBColorHexStringDoesNotCrash() {
        let patternImage = NSImage(size: NSSize(width: 2, height: 2))
        let patternColor = NSColor(patternImage: patternImage)
        XCTAssertEqual(patternColor.hexStringWithOptionalAlpha, "#000000")
    }

    func testCoreTextFontResolutionIsThreadSafeOffMainActor() async {
        let results = await Task.detached(priority: .utility) { () -> (Bool, Bool) in
            let helvetica = NativeFontCatalog.resolveInstalledCTFont(named: "Helvetica", size: 16)
            let missing = NativeFontCatalog.resolveInstalledCTFont(named: "NoSuchFont_XYZ_9999", size: 16)
            return (helvetica != nil, missing == nil)
        }.value

        XCTAssertTrue(results.0, "Expected Helvetica to resolve via CoreText off main thread")
        XCTAssertTrue(results.1, "Expected missing font to return nil without Helvetica fallback")
    }

    func testWoodblockJSEngineSerializesConcurrentCallsCleanly() async throws {
        let sample = "\\setup[geometry][\n  width:646pt;\n]\n\\begin{document}\n測試\n\\end{document}\n"
        let payload = try String(
            data: JSONEncoder().encode(["source": sample, "entryPath": "main.ctex"]),
            encoding: .utf8
        )!

        async let diag1 = WoodblockJSEngine.shared.diagnose(payloadJSON: payload, projectRoot: nil)
        async let diag2 = WoodblockJSEngine.shared.diagnose(payloadJSON: payload, projectRoot: nil)
        async let comp = WoodblockJSEngine.shared.completions(docText: "\\sec", pos: 4, explicit: true)
        async let hover = WoodblockJSEngine.shared.hoverInfo(docText: "\\setup[geometry][]", pos: 3)

        let (d1, d2, c, h) = try await (diag1, diag2, comp, hover)
        XCTAssertFalse(d1.isEmpty)
        XCTAssertFalse(d2.isEmpty)
        XCTAssertNotNil(c)
        XCTAssertNotNil(h)
    }

    func testPreviewViewControllerClearsRenderingFlagAndStaleInspectorItems() async throws {
        struct MockRenderService: PreviewRenderService {
            let delayNs: UInt64
            let items: [GlyphInspectorItem]

            func render(
                ctexSource: String,
                activeFileURL: URL?,
                projectRoot: URL?,
                debugOptions: PreviewDebugOptions,
                fileOverrides: [URL: String]
            ) async throws -> PreviewRenderOutput {
                if delayNs > 0 {
                    try await Task.sleep(nanoseconds: delayNs)
                }
                return PreviewRenderOutput(
                    pages: [PreviewPageSVG(index: 0, width: 100, height: 100, svg: "<svg/>")],
                    inspectorItems: items
                )
            }
        }

        let doc = CtexDocument()
        doc.state.applySceneInspectorItems([
            GlyphInspectorItem(
                kind: .missing,
                character: "\u{E000}",
                displayCharacter: "〇",
                codePoint: "U+E000",
                targetCodePoint: nil,
                font: "main",
                file: "main.ctex",
                line: 1
            )
        ])
        XCTAssertEqual(doc.state.glyphInspectorItems.count, 1)

        // Rapidly supersede a slow render with a fast empty-inspector render;
        // spinner must reset and stale inspector items must clear.
        let vc = PreviewViewController(
            document: doc,
            renderService: MockRenderService(delayNs: 20_000_000, items: [])
        )
        vc.refreshPreview(debounceMs: 0)
        try await Task.sleep(nanoseconds: 5_000_000)
        vc.refreshPreview(debounceMs: 0)
        try await Task.sleep(nanoseconds: 80_000_000)

        XCTAssertFalse(doc.state.isRenderingPreview)
        XCTAssertTrue(doc.state.glyphInspectorItems.isEmpty)
    }

    func testStage3OptimizationsCorrectness() throws {
        // 1. Zero-allocation line counting matches components(separatedBy: "\n").count
        let samples = ["", "abc", "a\nb", "a\nb\n", "\n\n\n", "甲\n乙\n丙"]
        for sample in samples {
            XCTAssertEqual(
                LineNumberView.countLines(in: sample),
                (sample as NSString).components(separatedBy: "\n").count
            )
        }

        // 2. Streaming SHA-256 in NativeFontCatalog matches CryptoKit SHA256
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("stage3-sha-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let fileURL = tempDir.appendingPathComponent("sample.ttf")
        let payload = Data(repeating: 0x5A, count: 200_000) // spans >3 streaming 64 KiB chunks
        try payload.write(to: fileURL)
        let catalog = NativeFontCatalog()
        let (resolved, _) = try catalog.resolve(
            names: ["sample"],
            definitions: ["sample": FontDefinitionInput(file: "sample.ttf", installed: nil, face: 0, opticalCorrection: false, substitutions: nil)],
            projectRoot: tempDir,
            engineRoot: nil
        )
        let identity = try XCTUnwrap(resolved["sample"]?.identity)
        XCTAssertTrue(identity.hasSuffix(":0"))
        XCTAssertEqual(identity.count, 64 + 2)

        // 3. Cached multi-buffer CJKV metrics stay accurate across edits
        let projDir = FileManager.default.temporaryDirectory.appendingPathComponent("stage3-cjkv-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: projDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: projDir) }
        let u1 = projDir.appendingPathComponent("a.ctex")
        let u2 = projDir.appendingPathComponent("b.ctex")
        try "天地玄黃".write(to: u1, atomically: true, encoding: .utf8)
        try "宇宙洪荒".write(to: u2, atomically: true, encoding: .utf8)
        let doc = CtexDocument()
        doc.state.setProjectRoot(projDir)
        try doc.switchToProjectFile(at: u1)
        try doc.switchToProjectFile(at: u2)
        doc.state.reloadProjectFiles()
        XCTAssertEqual(doc.state.projectCJKVCount, 8)
        doc.state.updateText("宇宙洪荒日月")
        XCTAssertEqual(doc.state.currentCJKVCount, 6)
        XCTAssertEqual(doc.state.projectCJKVCount, 10)
    }

    func testRenderSVGAssetSandboxesScriptsAndPreservesDimensions() throws {
        let svgWithScript = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!-- <svg width="1" height="1"> -->
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 240" fill="red">
          <script>window.webkit.messageHandlers.previewGoToSource.postMessage("x");</script>
          <rect width="320" height="240"/>
        </svg>
        """
        let page = try NodePreviewRenderService.renderSVGAsset(svgText: svgWithScript)
        XCTAssertEqual(page.width, 320)
        XCTAssertEqual(page.height, 240)
        XCTAssertTrue(page.svg.contains("data:image/svg+xml;base64,"))
        XCTAssertFalse(page.svg.contains("<script>"))
    }

    func testGoToSourceIndicatorIsScopedPerHostView() {
        let hostA = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 400))
        let hostB = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 400))
        let editorFrame = NSRect(x: 0, y: 0, width: 300, height: 400)
        let lineRect = NSRect(x: 0, y: 100, width: 200, height: 20)

        let indA = GoToSourceIndicatorView.show(in: hostA, editorFrameInHost: editorFrame, lineRectInHost: lineRect)
        let indB = GoToSourceIndicatorView.show(in: hostB, editorFrameInHost: editorFrame, lineRectInHost: lineRect)

        XCTAssertTrue(indA.superview === hostA)
        XCTAssertTrue(indB.superview === hostB)

        indA.dismiss()
        indB.dismiss()
    }

    func testCommentedDocumentBeginAndInputAreIgnored() throws {
        // 1. Commented % \begin{document} must not suppress GlyphInspector body scanning
        let sample = """
        \\setup[font][
          testfont[installed:{Helvetica};];
        ]
        % \\begin{document}
        \u{E000}
        """
        let items = GlyphInspectorAnalyzer.analyze(
            text: sample,
            fileURL: URL(fileURLWithPath: "/tmp/project/main.ctex"),
            projectRootURL: URL(fileURLWithPath: "/tmp/project")
        )
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.codePoint, "U+E000")

        // 2. Commented % \input{old.ctex} must not be scanned by CtexDiagnosticsService
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("stage5-comment-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let oldURL = tempDir.appendingPathComponent("old.ctex")
        try "\\setup[font][\n  bad[installed:{NoSuchFont_Commented_XYZ};];\n]\n".write(to: oldURL, atomically: true, encoding: .utf8)
        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let mainText = "% \\input{old.ctex}\n\\begin{document}\n測試\n\\end{document}\n"
        try mainText.write(to: mainURL, atomically: true, encoding: .utf8)

        let warnings = CtexDiagnosticsService.detectMissingInstalledFonts(
            activeText: mainText,
            fileURL: mainURL,
            projectRootURL: tempDir
        )
        XCTAssertTrue(warnings.isEmpty, "Commented \\input must not trigger font warnings: \(warnings)")

        // 3. Unified NSColor hex round-trip
        let color = try XCTUnwrap(AppSettings.nsColor(fromHex: "#0A84FF80"))
        XCTAssertEqual(AppSettings.hexString(from: color), "#0A84FF80")
        XCTAssertEqual(color.hexStringWithOptionalAlpha, "#0a84ff80")
    }

    func testFileMenuValidationForRevealAndRevert() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("file-menu-validation-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileA = tempDir.appendingPathComponent("a.ctex")
        let fileB = tempDir.appendingPathComponent("b.ctex")
        try "A".write(to: fileA, atomically: true, encoding: .utf8)
        try "B".write(to: fileB, atomically: true, encoding: .utf8)

        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)

        let revealItem = NSMenuItem(
            title: "Reveal in Finder",
            action: #selector(DocumentWindowController.revealActiveFileInFinder(_:)),
            keyEquivalent: ""
        )
        let revertItem = NSMenuItem(
            title: "Revert to Saved",
            action: #selector(NSDocument.revertToSaved(_:)),
            keyEquivalent: ""
        )

        // Untitled document: Reveal in Finder disabled
        XCTAssertFalse(windowController.validateMenuItem(revealItem))

        // Open two files; make fileA dirty, keep fileB clean & active
        document.state.fileURL = fileB
        document.state.ensureOpenBuffer(url: fileA, content: "A edited", savedContent: "A")
        let bufferB = document.state.ensureOpenBuffer(url: fileB, content: "B", savedContent: "B")
        document.state.activeBufferID = bufferB.id

        XCTAssertTrue(windowController.validateMenuItem(revealItem))
        XCTAssertTrue(windowController.hasMultipleOpenTabs)
        XCTAssertFalse(document.validateUserInterfaceItem(revertItem), "Clean active buffer should not enable Revert to Saved even when another tab is dirty")

        // Dirty active buffer enables Revert to Saved
        document.state.openBuffers[1].content = "B edited"
        XCTAssertTrue(document.validateUserInterfaceItem(revertItem))
    }

    func testFileMenuDeduplicatesOpenRecentAndCloseWindow() throws {
        let appDelegate = AppDelegate()
        let mainMenu = appDelegate.buildMainMenu()
        let fileMenu = try XCTUnwrap(mainMenu.items.compactMap(\.submenu).first(where: { $0.title == "File" }))

        // Simulate AppKit's NSDocumentController auto-injecting its basic Open Recent submenu
        let injectedOpenRecent = NSMenuItem(title: "Open Recent", action: nil, keyEquivalent: "")
        let injectedSubmenu = NSMenu(title: "Open Recent")
        injectedSubmenu.addItem(withTitle: "Clear Menu", action: #selector(NSDocumentController.clearRecentDocuments(_:)), keyEquivalent: "")
        injectedOpenRecent.submenu = injectedSubmenu
        fileMenu.insertItem(injectedOpenRecent, at: 3)

        appDelegate.menuNeedsUpdate(fileMenu)

        let openRecentItems = fileMenu.items.filter { $0.title == "Open Recent" }
        XCTAssertEqual(openRecentItems.count, 1)
        XCTAssertTrue(openRecentItems.first !== injectedOpenRecent)

        // Single-tab document: only one visible "Close Window"
        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        appDelegate.updateCloseMenuItems(for: windowController.window)

        let visibleCloseItemsSingle = fileMenu.items.filter { !$0.isHidden && ($0.title == "Close Window" || $0.title == "Close Tab") }
        XCTAssertEqual(visibleCloseItemsSingle.map(\.title), ["Close Window"])

        // Multi-tab document: "Close Tab" and "Close Window" both visible
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("close-menu-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        document.state.ensureOpenBuffer(url: tempDir.appendingPathComponent("a.ctex"), content: "A", savedContent: "A")
        document.state.ensureOpenBuffer(url: tempDir.appendingPathComponent("b.ctex"), content: "B", savedContent: "B")
        appDelegate.updateCloseMenuItems(for: windowController.window)

        let visibleCloseItemsMulti = fileMenu.items.filter { !$0.isHidden && ($0.title == "Close Window" || $0.title == "Close Tab") }
        XCTAssertEqual(visibleCloseItemsMulti.map(\.title), ["Close Tab", "Close Window"])
    }

    func testMainMenuHasNoDuplicateShortcutsAndIncludesNewItems() throws {
        let appDelegate = AppDelegate()
        let mainMenu = appDelegate.buildMainMenu()

        func collectItems(from menu: NSMenu) -> [NSMenuItem] {
            var all: [NSMenuItem] = []
            for item in menu.items {
                all.append(item)
                if let submenu = item.submenu {
                    all.append(contentsOf: collectItems(from: submenu))
                }
            }
            return all
        }

        let allItems = collectItems(from: mainMenu)
        var seenShortcuts: [String: String] = [:]
        for item in allItems where !item.keyEquivalent.isEmpty {
            let key = "\(item.keyEquivalentModifierMask.rawValue):\(item.keyEquivalent)"
            if let existing = seenShortcuts[key] {
                XCTFail("Duplicate shortcut \(key) shared by '\(existing)' and '\(item.title)'")
            }
            seenShortcuts[key] = item.title
        }

        let topTitles = mainMenu.items.compactMap { $0.submenu?.title }
        XCTAssertTrue(topTitles.contains("Help"))
        XCTAssertEqual(NSApp.helpMenu?.title, "Help")

        let allTitles = Set(allItems.map(\.title))
        XCTAssertTrue(allTitles.contains("New File in Project"))
        XCTAssertTrue(allTitles.contains("Close Other Tabs"))
        XCTAssertTrue(allTitles.contains("Toggle Comment"))
        XCTAssertTrue(allTitles.contains("Customize Toolbar…"))
        XCTAssertTrue(allTitles.contains("Preview Zoom In"))
        XCTAssertTrue(allTitles.contains("Preview Zoom Out"))
        XCTAssertTrue(allTitles.contains("Preview Actual Size"))
        XCTAssertTrue(allTitles.contains("Preview Fit Width"))
        XCTAssertTrue(allTitles.contains("Show Debug Overlays"))
        XCTAssertTrue(allTitles.contains("Bring All to Front"))
    }

    func testPreviewZoomAndDebugOverlaysMenuActionsAndValidation() throws {
        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)

        let zoomInItem = NSMenuItem(title: "Preview Zoom In", action: #selector(DocumentWindowController.zoomInPreview(_:)), keyEquivalent: "=")
        let zoomOutItem = NSMenuItem(title: "Preview Zoom Out", action: #selector(DocumentWindowController.zoomOutPreview(_:)), keyEquivalent: "-")
        let actualSizeItem = NSMenuItem(title: "Preview Actual Size", action: #selector(DocumentWindowController.resetPreviewZoom(_:)), keyEquivalent: "0")
        let fitWidthItem = NSMenuItem(title: "Preview Fit Width", action: #selector(DocumentWindowController.fitPreviewToWidth(_:)), keyEquivalent: "9")
        let debugItem = NSMenuItem(title: "Show Debug Overlays", action: #selector(DocumentWindowController.togglePreviewDebugOverlays(_:)), keyEquivalent: "d")
        let newFileItem = NSMenuItem(title: "New File in Project", action: #selector(DocumentWindowController.newFileInProject(_:)), keyEquivalent: "n")

        // No preview pages & no project root yet
        XCTAssertFalse(windowController.validateMenuItem(zoomInItem))
        XCTAssertFalse(windowController.validateMenuItem(zoomOutItem))
        XCTAssertFalse(windowController.validateMenuItem(actualSizeItem))
        XCTAssertFalse(windowController.validateMenuItem(fitWidthItem))
        XCTAssertFalse(windowController.validateMenuItem(newFileItem))
        XCTAssertTrue(windowController.validateMenuItem(debugItem))
        XCTAssertEqual(debugItem.title, "Show Debug Overlays")

        // Populate a preview page and viewport width
        document.state.previewPageMetrics = [PreviewPageMetric(index: 0, width: 500, height: 700)]
        document.state.previewViewportWidth = 548
        document.state.previewZoom = 1.0

        XCTAssertTrue(windowController.validateMenuItem(zoomInItem))
        XCTAssertTrue(windowController.validateMenuItem(zoomOutItem))
        XCTAssertTrue(windowController.validateMenuItem(actualSizeItem))
        XCTAssertTrue(windowController.validateMenuItem(fitWidthItem))

        windowController.zoomInPreview(nil)
        XCTAssertEqual(document.state.previewZoom, 1.1, accuracy: 0.001)

        windowController.zoomOutPreview(nil)
        XCTAssertEqual(document.state.previewZoom, 1.0, accuracy: 0.001)

        document.state.previewZoom = 1.5
        windowController.resetPreviewZoom(nil)
        XCTAssertEqual(document.state.previewZoom, 1.0, accuracy: 0.001)

        document.state.previewViewportWidth = 298 // available = 250, baseWidth = 500 -> 0.50
        windowController.fitPreviewToWidth(nil)
        XCTAssertEqual(document.state.previewZoom, 0.5, accuracy: 0.001)

        windowController.togglePreviewDebugOverlays(nil)
        XCTAssertTrue(document.state.previewDebugOptions.enabled)
        XCTAssertTrue(windowController.validateMenuItem(debugItem))
        XCTAssertEqual(debugItem.title, "Hide Debug Overlays")
    }

    func testWindowAppearanceChangeUpdatesEditorAndPreviewSynchronously() throws {
        let settings = AppSettings.shared
        let savedAppearanceMode = settings.appearanceMode
        let savedThemeName = settings.themeName
        let savedPinsThemeAppearance = settings.pinsThemeAppearance
        let savedAppAppearance = NSApp.appearance
        defer {
            settings.appearanceMode = savedAppearanceMode
            settings.themeName = savedThemeName
            settings.pinsThemeAppearance = savedPinsThemeAppearance
            NSApp.appearance = savedAppAppearance
        }

        settings.appearanceMode = .system
        settings.themeName = "Classic"
        settings.pinsThemeAppearance = false

        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        let window = try XCTUnwrap(windowController.window)
        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let editorTextView = splitVC.textEditorViewController.textView
        let previewVC = splitVC.previewViewController
        let previewWebView = try XCTUnwrap(previewVC.webView)

        window.appearance = NSAppearance(named: .darkAqua)
        window.layoutIfNeeded()

        // Synchronous check (no RunLoop spin): Editor and Preview must already reflect Dark Mode
        XCTAssertTrue(editorTextView.theme?.isDarkTheme == true, "Editor theme should switch to dark synchronously")
        if #available(macOS 26.0, *) {
            XCTAssertEqual(previewWebView.underPageBackgroundColor?.alphaComponent ?? -1, 0, accuracy: 0.01)
            XCTAssertNil(previewVC.view.layer?.backgroundColor)
        } else {
            let darkUnderPage = try XCTUnwrap(previewWebView.underPageBackgroundColor?.usingColorSpace(.sRGB))
            let darkCanvasCG = try XCTUnwrap(previewVC.view.layer?.backgroundColor)
            let darkCanvas = try XCTUnwrap(NSColor(cgColor: darkCanvasCG)?.usingColorSpace(.sRGB))
            XCTAssertLessThan(darkUnderPage.brightnessComponent, 0.35, "Preview underPageBackgroundColor should be dark")
            XCTAssertLessThan(darkCanvas.brightnessComponent, 0.35, "Preview container background should be dark")
        }

        window.appearance = NSAppearance(named: .aqua)
        window.layoutIfNeeded()

        // Synchronous check (no RunLoop spin): Editor and Preview must already reflect Light Mode
        XCTAssertTrue(editorTextView.theme?.isDarkTheme == false, "Editor theme should switch to light synchronously")
        if #available(macOS 26.0, *) {
            XCTAssertEqual(previewWebView.underPageBackgroundColor?.alphaComponent ?? -1, 0, accuracy: 0.01)
            XCTAssertNil(previewVC.view.layer?.backgroundColor)
        } else {
            let lightUnderPage = try XCTUnwrap(previewWebView.underPageBackgroundColor?.usingColorSpace(.sRGB))
            let lightCanvasCG = try XCTUnwrap(previewVC.view.layer?.backgroundColor)
            let lightCanvas = try XCTUnwrap(NSColor(cgColor: lightCanvasCG)?.usingColorSpace(.sRGB))
            XCTAssertGreaterThan(lightUnderPage.brightnessComponent, 0.85, "Preview underPageBackgroundColor should be light")
            XCTAssertGreaterThan(lightCanvas.brightnessComponent, 0.85, "Preview container background should be light")
        }
    }

    func testRawJSONExtractorExtractsTopLevelArraysAndEscapesScriptEnd() {
        let json = """
        {
          "type": "result",
          "pages": [{"svg": "<svg>{\\"syncGeometry\\":[]}</svg>"}],
          "syncGeometry": [{"pageIndex":0,"x":10.5,"y":20,"file":"a\\"b/c.ctex","line":1}],
          "selectionModel": [{"id":"n1","text":"</script>測試","suffix":"","breakAfter":true}],
          "error": null
        }
        """
        let data = Data(json.utf8)

        let syncData = RawJSONExtractor.extractValue(forKey: "syncGeometry", in: data)
        XCTAssertEqual(
            syncData.flatMap { String(data: $0, encoding: .utf8) },
            "[{\"pageIndex\":0,\"x\":10.5,\"y\":20,\"file\":\"a\\\"b/c.ctex\",\"line\":1}]"
        )

        let selData = RawJSONExtractor.extractValue(forKey: "selectionModel", in: data)
        XCTAssertEqual(
            selData.flatMap { String(data: $0, encoding: .utf8) },
            "[{\"id\":\"n1\",\"text\":\"</script>測試\",\"suffix\":\"\",\"breakAfter\":true}]"
        )

        XCTAssertNil(RawJSONExtractor.extractValue(forKey: "error", in: data))
        XCTAssertNil(RawJSONExtractor.extractValue(forKey: "missing", in: data))

        if let selData {
            let escaped = RawJSONExtractor.escapeForInlineScript(selData)
            let escapedStr = String(data: escaped, encoding: .utf8) ?? ""
            XCTAssertFalse(escapedStr.contains("</script>"))
            XCTAssertTrue(escapedStr.contains("<\\/script>"))
        }
    }

    func testPreviewWebViewCoordinatorStreamsHTMLAndCleansUpTempFiles() throws {
        let coordinator = PreviewWebViewCoordinator(
            onVisiblePageChanged: { _ in },
            onZoomChanged: { _ in },
            onGoToSource: { _ in }
        )
        _ = coordinator.makeWebView()

        let sessionDir = coordinator.sessionDirectory
        coordinator.loadIfNeeded(
            pages: [PreviewPageSVG(index: 0, width: 400, height: 600, svg: "<svg><text>天地</text></svg>")],
            syncGeometryJSON: Data("[{\"pageIndex\":0,\"x\":10,\"y\":20,\"size\":18}]".utf8),
            selectionModelJSON: Data("[{\"id\":\"s1\",\"text\":\"天地\",\"suffix\":\"\",\"breakAfter\":false}]".utf8),
            fontFaceCSS: "",
            highlightFillCSS: "rgba(0,0,0,0.1)",
            highlightOutlineCSS: "rgba(0,0,0,0.5)",
            zoom: 1.0,
            revision: 1,
            sourceKey: "/tmp/test.ctex",
            topInset: 28
        )

        let renderDirs = try FileManager.default.contentsOfDirectory(at: sessionDir, includingPropertiesForKeys: nil)
        XCTAssertEqual(renderDirs.count, 1)
        let renderDir = try XCTUnwrap(renderDirs.first)

        let indexHTML = try String(contentsOf: renderDir.appendingPathComponent("index.html"), encoding: .utf8)
        XCTAssertTrue(indexHTML.contains("window.__useFetchAssets = true;"))
        XCTAssertFalse(indexHTML.contains("<svg><text>天地</text></svg>"))

        let pageSVG = try String(contentsOf: renderDir.appendingPathComponent("page-0.svg"), encoding: .utf8)
        XCTAssertEqual(pageSVG, "<svg><text>天地</text></svg>")

        let syncJSON = try String(contentsOf: renderDir.appendingPathComponent("sync.json"), encoding: .utf8)
        XCTAssertEqual(syncJSON, "[{\"pageIndex\":0,\"x\":10,\"y\":20,\"size\":18}]")

        // Verify URL scheme handler path validation
        let validURL = try XCTUnwrap(URL(string: "woodblock-preview://session/\(renderDir.lastPathComponent)/page-0.svg"))
        XCTAssertEqual(
            PreviewURLSchemeHandler.resolveFileURL(for: validURL, inside: sessionDir)?.standardizedFileURL,
            renderDir.appendingPathComponent("page-0.svg").standardizedFileURL
        )
        let traversalURL = try XCTUnwrap(URL(string: "woodblock-preview://session/..%2Fetc/passwd"))
        XCTAssertNil(PreviewURLSchemeHandler.resolveFileURL(for: traversalURL, inside: sessionDir))

        coordinator.teardown()
        XCTAssertFalse(FileManager.default.fileExists(atPath: sessionDir.path))
    }

    func testStreamedPreviewRenderWritesPerPageAssetsAndDigest() async throws {
        let streamDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-stream-test-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: streamDir) }

        let service = NodePreviewRenderService()
        let output = try await service.render(
            ctexSource: "\\begin{document}\n天地玄黃，宇宙洪荒。\n\\end{document}\n",
            activeFileURL: nil,
            projectRoot: nil,
            debugOptions: PreviewDebugOptions(),
            fileOverrides: [:],
            streamDirectory: streamDir
        )

        XCTAssertTrue(output.pages.isEmpty, "Streamed render should not retain full SVG strings in Swift")
        XCTAssertFalse(output.pageMetrics.isEmpty)
        XCTAssertEqual(output.streamedDirectory, streamDir)
        XCTAssertEqual(output.baseSVGsDigest?.count, 32)
        XCTAssertTrue(FileManager.default.fileExists(atPath: streamDir.appendingPathComponent("page-0.svg").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: streamDir.appendingPathComponent("sync.json").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: streamDir.appendingPathComponent("selection.json").path))
        XCTAssertFalse(output.syncGeometry.isEmpty)
        XCTAssertFalse(output.selectionModel.isEmpty)
    }

    func testGlyphInspectorGroupingByCharacterAndFileAcrossFilters() {
        let items = [
            GlyphInspectorItem(
                kind: .missing,
                character: "\u{F0000}",
                displayCharacter: "〇",
                codePoint: "U+F0000",
                font: "main",
                pageIndex: 0,
                pageLabel: "Pg 1",
                file: "ch1.ctex",
                line: 2,
                displayLine: 4,
                charIndex: 5
            ),
            GlyphInspectorItem(
                kind: .missing,
                character: "\u{F0001}",
                displayCharacter: "〇",
                codePoint: "U+F0001",
                font: "main",
                pageIndex: 0,
                pageLabel: "Pg 1",
                file: "ch1.ctex",
                line: 2,
                displayLine: 5,
                charIndex: 8
            ),
            GlyphInspectorItem(
                kind: .missing,
                character: "\u{F0001}",
                displayCharacter: "〇",
                codePoint: "U+F0001",
                font: "main",
                pageIndex: 1,
                pageLabel: "Pg 2",
                file: "ch2.ctex",
                line: 1,
                displayLine: 3,
                charIndex: 2
            ),
            GlyphInspectorItem(
                kind: .substitution,
                character: "為",
                displayCharacter: "爲",
                codePoint: "U+70BA",
                targetCodePoint: "U+7232",
                font: "main",
                pageIndex: 0,
                pageLabel: "Pg 1",
                file: "ch2.ctex",
                line: 1,
                displayLine: 2,
                charIndex: 1
            )
        ]

        let byFileAll = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .all, groupBy: .file)
        XCTAssertEqual(byFileAll.map(\.title), ["ch1.ctex", "ch2.ctex"])
        XCTAssertEqual(byFileAll[0].items.count, 2)
        XCTAssertEqual(byFileAll[1].items.count, 2)

        let byCharAll = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .all, groupBy: .character)
        XCTAssertEqual(byCharAll.map(\.character), ["\u{F0001}", "\u{F0000}", "為"])
        XCTAssertEqual(byCharAll[0].items.count, 2)
        XCTAssertEqual(byCharAll[0].subtitle, "U+F0001")

        let byCharMissing = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .missing, groupBy: .character)
        XCTAssertEqual(byCharMissing.map(\.character), ["\u{F0001}", "\u{F0000}"])

        let byCharSub = GlyphInspectorAnalyzer.groupedAndSorted(items, filter: .substitution, groupBy: .character)
        XCTAssertEqual(byCharSub.map(\.character), ["為"])
        XCTAssertEqual(byCharSub[0].items.first?.effectiveDisplayLine, 2)
    }

    func testGlyphInspectorCRLFAccurateLineNumbersAndFileOverrides() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-glyph-crlf-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let mainURL = tempDir.appendingPathComponent("main.ctex")
        let ch1URL = tempDir.appendingPathComponent("ch1.ctex")
        let mainText = [
            "\\setup[font][",
            "  testfont[",
            "    installed:{Helvetica};",
            "  ];",
            "]",
            "\\setup[layout][",
            "  text[font:.testfont;];",
            "]",
            "\\begin{document}",
            "\\include{ch1.ctex}",
            "\\end{document}"
        ].joined(separator: "\r\n")
        try mainText.write(to: mainURL, atomically: true, encoding: .utf8)
        try "A\r\nB\r\n".write(to: ch1URL, atomically: true, encoding: .utf8)

        let unsavedCh1 = "A\r\nB\r\nC\u{F0000}\r\n"
        let items = GlyphInspectorAnalyzer.analyze(
            text: mainText,
            fileURL: mainURL,
            projectRootURL: tempDir,
            fileOverrides: [ch1URL: unsavedCh1]
        )

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.kind, .missing)
        XCTAssertEqual(items.first?.file, "ch1.ctex")
        XCTAssertEqual(items.first?.line, 3, "CRLF must not inflate line numbers")
    }

    func testSceneRenderReportsExactDisplayLineForMissingAndSubstitutedInMultilineParagraph() async throws {
        let sample = [
            "\\setup[font][",
            "  testfont[",
            "    installed:{Helvetica};",
            "    substitutions[",
            "      {\u{E001}}:{A};",
            "    ];",
            "  ];",
            "]",
            "\\setup[geometry][width:646; height:414;]",
            "\\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.testfont;];];];]",
            "\\begin{document}",
            "ABC",             // line 12 (paragraph start)
            "DE\u{E001}F",     // line 13 (substituted)
            "GH\u{F0000}I",    // line 14 (missing)
            "\\end{document}"
        ].joined(separator: "\n")

        let service = NodePreviewRenderService()
        let output = try await service.render(
            ctexSource: sample,
            activeFileURL: nil,
            projectRoot: nil
        )

        let subItem = try XCTUnwrap(output.inspectorItems.first(where: { $0.kind == .substitution }))
        XCTAssertEqual(subItem.character, "\u{E001}")
        XCTAssertEqual(subItem.displayLine, 13)
        XCTAssertNotNil(subItem.pageIndex)

        let missingItem = try XCTUnwrap(output.inspectorItems.first(where: { $0.kind == .missing }))
        XCTAssertEqual(missingItem.character, "\u{F0000}")
        XCTAssertEqual(missingItem.displayLine, 14)
        XCTAssertNotNil(missingItem.pageIndex)

        let subLine = try XCTUnwrap(subItem.line)
        let rawSubRange = try await WoodblockJSEngine.shared.findSourceRange(
            docText: sample,
            sources: [PreviewSyncTarget(file: subItem.file, line: subLine, charIndex: subItem.charIndex)]
        )
        let subRange = try XCTUnwrap(rawSubRange)
        XCTAssertEqual((sample as NSString).substring(with: subRange), "\u{E001}")

        let missingLine = try XCTUnwrap(missingItem.line)
        let rawMissingRange = try await WoodblockJSEngine.shared.findSourceRange(
            docText: sample,
            sources: [PreviewSyncTarget(file: missingItem.file, line: missingLine, charIndex: missingItem.charIndex)]
        )
        let missingRange = try XCTUnwrap(rawMissingRange)
        XCTAssertEqual((sample as NSString).substring(with: missingRange), "\u{F0000}")
    }
}
