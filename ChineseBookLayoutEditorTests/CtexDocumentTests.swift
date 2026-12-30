import AppKit
import PDFKit
import SwiftUI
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
        let prevAppearance = settings.appearanceMode
        defer {
            settings.themeName = prevTheme
            settings.appearanceMode = prevAppearance
        }

        // Choosing a light theme in dark mode auto-switches appearanceMode to .light and resolves to the light theme
        settings.appearanceMode = .system
        manager.selectTheme(named: "Anura", inDarkMode: true, settings: settings)
        XCTAssertEqual(settings.appearanceMode, .light)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: true, settings: settings), "Anura")

        // Choosing a dark theme in light mode auto-switches appearanceMode to .dark and resolves to the dark theme
        settings.appearanceMode = .system
        manager.selectTheme(named: "Classic (Dark)", inDarkMode: false, settings: settings)
        XCTAssertEqual(settings.appearanceMode, .dark)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: false, settings: settings), "Classic (Dark)")

        // Choosing a matching paired theme in .system preserves .system and adapts to both appearances
        settings.appearanceMode = .system
        manager.selectTheme(named: "Classic (Dark)", inDarkMode: true, settings: settings)
        XCTAssertEqual(settings.appearanceMode, .system)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: true, settings: settings), "Classic (Dark)")
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: false, settings: settings), "Classic")

        // A light-only theme in .system falls back to a dark theme when macOS switches to dark mode
        settings.appearanceMode = .system
        manager.selectTheme(named: "Kawazu", inDarkMode: false, settings: settings)
        XCTAssertEqual(settings.appearanceMode, .system)
        XCTAssertEqual(manager.resolvedThemeName(inDarkMode: false, settings: settings), "Kawazu")
        let darkResolved = manager.resolvedThemeName(inDarkMode: true, settings: settings)
        XCTAssertTrue(manager.theme(named: darkResolved).isDarkTheme)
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
        XCTAssertEqual(AppSettings.defaultCJKVFontName, "HiraginoSans-W3")
        let previous = AppSettings.shared.editorCJKVFontName
        defer { AppSettings.shared.editorCJKVFontName = previous }

        AppSettings.shared.editorCJKVFontName = AppSettings.defaultCJKVFontName
        let font = AppSettings.shared.resolvedEditorFont
        let cascade = font.fontDescriptor.object(forKey: .cascadeList) as? [NSFontDescriptor] ?? []
        let names = cascade.compactMap { $0.postscriptName }

        if NSFont(name: "HiraginoSans-W3", size: 13) != nil {
            XCTAssertEqual(names.first, "HiraginoSans-W3", "Expected HiraginoSans-W3 first in cascadeList: \(names)")
        }
        if NSFont(name: "PlangothicP1", size: 13) != nil {
            XCTAssertTrue(names.contains("PlangothicP1"), "Expected PlangothicP1 in cascadeList: \(names)")
            if NSFont(name: "PlangothicP2", size: 13) != nil {
                XCTAssertTrue(names.contains("PlangothicP2"), "Expected PlangothicP2 in cascadeList: \(names)")
                if let hiraIdx = names.firstIndex(of: "HiraginoSans-W3"),
                   let p1Idx = names.firstIndex(of: "PlangothicP1"),
                   let p2Idx = names.firstIndex(of: "PlangothicP2") {
                    XCTAssertLessThan(hiraIdx, p1Idx)
                    XCTAssertLessThan(p1Idx, p2Idx)
                }
            }
        }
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

    func testFishtailSetupUpsertAndPreviewGeometry() async throws {
        let spec = FishtailSetupSpec(
            shape: "flower",
            fill: "none",
            cutout: "corner-arc",
            topLine: true,
            bottomLine: true,
            topGap: 1.5,
            bottomGap: 1.0,
            high: nil,
            low: nil,
            mid: nil,
            topCircle: FishtailTopCircleSpec(radius: nil, height: nil)
        )

        let preview = try await WoodblockJSEngine.shared.renderFishtailPreview(spec: spec)
        XCTAssertGreaterThan(preview.viewHeight, 0)
        XCTAssertFalse(preview.markup.isEmpty)
        XCTAssertTrue(preview.ctexProps.contains("topline:true;"))
        XCTAssertTrue(preview.ctexProps.contains("topcircle:true;"))
        XCTAssertTrue(preview.ctexProps.contains("topgap:1.5;"))
        XCTAssertFalse(preview.ctexProps.contains(where: { $0.contains(".true") || $0.contains(".false") }))

        // Verify native CoreSVG NSImage(data:) renders both orientations cleanly
        let topImg = FishtailSVGImageBuilder.makeImage(from: preview, flipped: false, width: 34, color: .labelColor)
        let botImg = FishtailSVGImageBuilder.makeImage(from: preview, flipped: true, width: 34, color: .labelColor)
        XCTAssertNotNil(topImg)
        XCTAssertNotNil(botImg)
        XCTAssertGreaterThan(topImg?.size.width ?? 0, 0)
        XCTAssertGreaterThan(botImg?.size.height ?? 0, 0)

        let initial = "% Layout\n\\setup[banxin][\n  width:38;\n]\n"
        let hasBanxin = try await WoodblockJSEngine.shared.hasBanxinSetupBlock(in: initial)
        XCTAssertTrue(hasBanxin)
        let hasFishtailBefore = try await WoodblockJSEngine.shared.hasFishtailSetupBlock(in: initial)
        XCTAssertFalse(hasFishtailBefore)

        let created = try await WoodblockJSEngine.shared.upsertFishtailSetupEntry(
            sourceText: initial,
            request: FishtailSetupEntryRequest(name: "my-flower", spec: spec)
        )
        XCTAssertTrue(created.createdBlock)
        XCTAssertEqual(created.alias, "my-flower")
        let createdNS = created.nextText as NSString
        let createdRange = NSRange(location: created.aliasFrom, length: created.aliasTo - created.aliasFrom)
        XCTAssertEqual(createdNS.substring(with: createdRange), "my-flower")
        let fishtailRange = createdNS.range(of: "\\setup[fishtail][")
        let banxinRange = createdNS.range(of: "\\setup[banxin][")
        XCTAssertNotEqual(fishtailRange.location, NSNotFound)
        XCTAssertLessThan(fishtailRange.location, banxinRange.location)

        let appended = try await WoodblockJSEngine.shared.upsertFishtailSetupEntry(
            sourceText: created.nextText,
            request: FishtailSetupEntryRequest(name: "my-flower", spec: spec)
        )
        XCTAssertFalse(appended.createdBlock)
        XCTAssertEqual(appended.alias, "my-flower-2")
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

            func renderPDFPreview(
                ctexSource: String,
                activeFileURL: URL?,
                projectRoot: URL?,
                debugOptions: PreviewDebugOptions,
                fileOverrides: [URL: String],
                outputURL: URL
            ) async throws -> PreviewRenderOutput {
                if delayNs > 0 {
                    try await Task.sleep(nanoseconds: delayNs)
                }
                return PreviewRenderOutput(
                    pageMetrics: [PreviewPageMetric(index: 0, width: 100, height: 100)],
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

        document.state.previewViewportWidth = 407 // available = 375, baseWidth = 500 * 0.75 = 375 -> 1.00
        windowController.fitPreviewToWidth(nil)
        XCTAssertTrue(document.state.isPreviewAutoScaling)
        XCTAssertEqual(document.state.previewZoom, 1.0, accuracy: 0.01)
        XCTAssertEqual(
            PreviewToolbarView.zoomMenuLabel(zoom: document.state.previewZoom, isAutoFit: document.state.isPreviewAutoScaling),
            "Fit Width"
        )
        windowController.zoomOutPreview(nil)
        XCTAssertFalse(document.state.isPreviewAutoScaling)
        XCTAssertEqual(
            PreviewToolbarView.zoomMenuLabel(zoom: 1.5, isAutoFit: false),
            "150%"
        )

        windowController.togglePreviewDebugOverlays(nil)
        XCTAssertTrue(document.state.previewDebugOptions.enabled)
        XCTAssertTrue(windowController.validateMenuItem(debugItem))
        XCTAssertEqual(debugItem.title, "Hide Debug Overlays")
    }

    func testWindowAppearanceChangeUpdatesEditorAndPreviewSynchronously() throws {
        let settings = AppSettings.shared
        let savedAppearanceMode = settings.appearanceMode
        let savedThemeName = settings.themeName
        let savedAppAppearance = NSApp.appearance
        defer {
            settings.appearanceMode = savedAppearanceMode
            settings.themeName = savedThemeName
            NSApp.appearance = savedAppAppearance
        }

        settings.appearanceMode = .system
        settings.themeName = "Classic"

        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        let window = try XCTUnwrap(windowController.window)
        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let editorTextView = splitVC.textEditorViewController.textView
        let previewVC = splitVC.previewViewController
        let previewPDFView = try XCTUnwrap(previewVC.pdfView)

        window.appearance = NSAppearance(named: .darkAqua)
        window.layoutIfNeeded()

        // Synchronous check (no RunLoop spin): Editor and Preview must already reflect Dark Mode
        XCTAssertTrue(editorTextView.theme?.isDarkTheme == true, "Editor theme should switch to dark synchronously")
        let darkEditorBg = try XCTUnwrap(editorTextView.backgroundColor.usingColorSpace(.sRGB))
        let darkPDFBg = try XCTUnwrap(previewPDFView.backgroundColor.usingColorSpace(.sRGB))
        XCTAssertLessThan(darkPDFBg.brightnessComponent, 0.35, "Preview PDFView background should be dark")
        XCTAssertEqual(darkPDFBg.redComponent, darkEditorBg.redComponent, accuracy: 0.01)
        XCTAssertEqual(darkPDFBg.greenComponent, darkEditorBg.greenComponent, accuracy: 0.01)
        XCTAssertEqual(darkPDFBg.blueComponent, darkEditorBg.blueComponent, accuracy: 0.01)

        window.appearance = NSAppearance(named: .aqua)
        window.layoutIfNeeded()

        // Synchronous check (no RunLoop spin): Editor and Preview must already reflect Light Mode
        XCTAssertTrue(editorTextView.theme?.isDarkTheme == false, "Editor theme should switch to light synchronously")
        let lightEditorBg = try XCTUnwrap(editorTextView.backgroundColor.usingColorSpace(.sRGB))
        let lightPDFBg = try XCTUnwrap(previewPDFView.backgroundColor.usingColorSpace(.sRGB))
        XCTAssertGreaterThan(lightPDFBg.brightnessComponent, 0.85, "Preview PDFView background should be light")
        XCTAssertEqual(lightPDFBg.redComponent, lightEditorBg.redComponent, accuracy: 0.01)
        XCTAssertEqual(lightPDFBg.greenComponent, lightEditorBg.greenComponent, accuracy: 0.01)
        XCTAssertEqual(lightPDFBg.blueComponent, lightEditorBg.blueComponent, accuracy: 0.01)
    }

    func testRawJSONExtractorExtractsTopLevelValues() {
        let json = """
        {
          "type": "result",
          "scene": {"pages":[{"width":400}]},
          "syncGeometry": [{"pageIndex":0,"x":10.5,"y":20,"file":"a\\"b/c.ctex","line":1}],
          "error": null
        }
        """
        let data = Data(json.utf8)

        let syncData = RawJSONExtractor.extractValue(forKey: "syncGeometry", in: data)
        XCTAssertEqual(
            syncData.flatMap { String(data: $0, encoding: .utf8) },
            "[{\"pageIndex\":0,\"x\":10.5,\"y\":20,\"file\":\"a\\\"b/c.ctex\",\"line\":1}]"
        )

        let sceneData = RawJSONExtractor.extractValue(forKey: "scene", in: data)
        XCTAssertEqual(
            sceneData.flatMap { String(data: $0, encoding: .utf8) },
            "{\"pages\":[{\"width\":400}]}"
        )

        XCTAssertNil(RawJSONExtractor.extractValue(forKey: "error", in: data))
        XCTAssertNil(RawJSONExtractor.extractValue(forKey: "missing", in: data))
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

    func testUniversalUTF16SyncGeometryMatchesParlayoutClosingBraceAndPushup() async throws {
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )

        let sample = """
        \\setup[font][main[installed:{Songti TC};];]
        \\setup[geometry][width:646; height:460;]
        \\setup[layout][format:.page; grid[cols:10; rows:20;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        \\section{測試}
        \\subsection[short:{引弓潦草}]{引弓潦草之惑第一}

        {\\parlayout[top:1]
        初學射之人、妄自引弓。
        }
        羿之教、人射必至扵彀。

        {\\parlayout[top:1] 同行文字}

        {\\parlayout[
          top:1;
        ]
        多行修飾文字
        }

        \\pushup[0]
        抬頭文字\\dcol{夾注}。
        \\end{document}
        """

        let previewURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-universal-sync-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: previewURL) }

        let service = NodePreviewRenderService()
        let output = try await service.renderPDFPreview(
            ctexSource: sample,
            activeFileURL: nil,
            projectRoot: nil,
            outputURL: previewURL
        )

        let geom = output.syncGeometry
        XCTAssertFalse(geom.isEmpty)
        XCTAssertTrue(geom.allSatisfy { $0.from != nil && $0.to != nil }, "Every syncGeometry item must carry UTF-16 from/to offsets")

        let nsSample = sample as NSString
        let pageBoundsByIndex: [Int: CGRect] = [0: CGRect(x: 0, y: 0, width: 484.5, height: 345), 1: CGRect(x: 0, y: 0, width: 484.5, height: 345)]

        for phrase in ["引弓潦草之惑第一", "初學射之人", "羿之教", "同行文字", "多行修飾文字", "抬頭文字", "夾注"] {
            let range = nsSample.range(of: phrase)
            XCTAssertNotEqual(range.location, NSNotFound, "Missing phrase \(phrase)")

            let rects = PreviewPDFCoordinator.highlightRects(
                forSourceRange: range,
                activeFile: "main.ctex",
                geometry: geom,
                pageBoundsByIndex: pageBoundsByIndex
            )
            XCTAssertFalse(rects.isEmpty, "Go to Preview must find highlight rects for \(phrase)")

            // Also verify reverse Go to Source offsets reconstruct the exact phrase range.
            let matchedItems = geom.filter { item in
                guard let f = item.from, let t = item.to else { return false }
                return f < NSMaxRange(range) && t > range.location
            }
            let minFrom = try XCTUnwrap(matchedItems.compactMap(\.from).min())
            let maxTo = try XCTUnwrap(matchedItems.compactMap(\.to).max())
            let roundTripped = nsSample.substring(with: NSRange(location: minFrom, length: maxTo - minFrom))
            XCTAssertTrue(roundTripped.contains(phrase), "Round-trip for \(phrase) got \(roundTripped)")
        }
    }

    func testRenderPDFPreviewUsesFastPreviewModeAndPreservesSyncGeometry() async throws {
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
        天地玄黃\\dcol{宇宙}洪荒。
        \\end{document}
        """
        let previewURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-preview-fast-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: previewURL) }

        let service = NodePreviewRenderService()
        let output = try await service.renderPDFPreview(
            ctexSource: sample,
            activeFileURL: nil,
            projectRoot: nil,
            outputURL: previewURL
        )

        XCTAssertEqual(output.pageMetrics.count, 1)
        XCTAssertFalse(output.syncGeometry.isEmpty)
        let pdfData = try Data(contentsOf: previewURL)
        XCTAssertGreaterThan(pdfData.count, 400)
        XCTAssertEqual(String(data: pdfData.prefix(5), encoding: .ascii), "%PDF-")
    }

    func testNativeRenderWorkerClientIdleRecycleAndRespawn() async throws {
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
        天地玄黃。
        \\end{document}
        """
        let payloadJSON = """
        {"hasProjectRoot":false,"entryPath":"main.ctex","activePath":"main.ctex","activeText":\(String(data: try JSONEncoder().encode(sample), encoding: .utf8)!),"sceneOnly":true}
        """
        let outputData = try await WoodblockJSEngine.shared.render(
            payloadJSON: payloadJSON,
            projectRoot: nil,
            engineRoot: engineRoot
        )
        let sceneData = try XCTUnwrap(RawJSONExtractor.extractValue(forKey: "scene", in: outputData))
        let (resolvedFonts, _) = try NativeFontCatalog.shared.resolve(
            names: ["main"],
            definitions: ["main": FontDefinitionInput(file: nil, installed: "Songti TC", face: nil, opticalCorrection: false, substitutions: nil)],
            projectRoot: nil,
            engineRoot: engineRoot
        )

        let client = NativeRenderWorkerClient(idleTimeoutSeconds: 0.25)
        let out1 = FileManager.default.temporaryDirectory.appendingPathComponent("worker-idle-1-\(UUID().uuidString).pdf")
        let out2 = FileManager.default.temporaryDirectory.appendingPathComponent("worker-idle-2-\(UUID().uuidString).pdf")
        defer {
            try? FileManager.default.removeItem(at: out1)
            try? FileManager.default.removeItem(at: out2)
        }

        try await client.exportPDF(sceneData: sceneData, fonts: resolvedFonts, outputURL: out1, preview: true, engineRoot: engineRoot)
        let runningRightAfter = await client.isWorkerRunning
        XCTAssertTrue(runningRightAfter)

        // Wait past the 0.25s idle timeout; worker should terminate cleanly.
        try await Task.sleep(nanoseconds: 550_000_000)
        let runningAfterIdle = await client.isWorkerRunning
        XCTAssertFalse(runningAfterIdle, "Worker should exit after idle timeout")

        // Next call should transparently respawn the worker and succeed.
        try await client.exportPDF(sceneData: sceneData, fonts: resolvedFonts, outputURL: out2, preview: true, engineRoot: engineRoot)
        XCTAssertTrue(FileManager.default.fileExists(atPath: out2.path))
        await client.close()
    }

    func testZeroCopyScenePayloadSpliceAndReadOnlyInspectorCollection() async throws {
        let rawScene = Data("{\"version\":1,\"pages\":[{\"width\":646,\"height\":414}]}".utf8)
        let payload = try NativeRenderWorkerClient.buildPayload(
            envelope: ["op": "pdf", "resolved": false, "preview": true, "output": "/tmp/out.pdf"],
            rawSceneData: rawScene
        )
        let decoded = try XCTUnwrap(JSONSerialization.jsonObject(with: payload) as? [String: Any])
        XCTAssertEqual(decoded["op"] as? String, "pdf")
        XCTAssertEqual(decoded["preview"] as? Bool, true)
        let scene = try XCTUnwrap(decoded["scene"] as? [String: Any])
        XCTAssertEqual(scene["version"] as? Int, 1)

        // Verify pdfPreview still collects substitution and missing glyph inspectorItems with from/to offsets.
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )
        let sample = """
        \\setup[font][main[installed:{Songti TC}; substitutions[{為}:{爲};];];]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        為人也。
        \\end{document}
        """
        let previewURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-readonly-inspector-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: previewURL) }

        let service = NodePreviewRenderService()
        let output = try await service.renderPDFPreview(
            ctexSource: sample,
            activeFileURL: nil,
            projectRoot: nil,
            outputURL: previewURL
        )
        let sub = try XCTUnwrap(output.inspectorItems.first(where: { $0.kind == .substitution && $0.character == "為" }))
        XCTAssertEqual(sub.displayCharacter, "爲")
        XCTAssertNotNil(sub.from)
        XCTAssertNotNil(sub.to)
    }

    @MainActor
    func testPreviewPDFPageCacheIngestAssembleAndEviction() throws {
        func makePDFData(pageCount: Int) throws -> Data {
            let doc = PDFDocument()
            for i in 0..<pageCount {
                let img = NSImage(size: NSSize(width: 40, height: 40), flipped: false) { rect in
                    NSColor.white.setFill()
                    rect.fill()
                    return true
                }
                let page = try XCTUnwrap(PDFPage(image: img))
                doc.insert(page, at: i)
            }
            return try XCTUnwrap(doc.dataRepresentation())
        }

        let cache = PreviewPDFPageCache(maxPages: 3, maxBackingBytes: 1024 * 1024)
        let data2 = try makePDFData(pageCount: 2)
        XCTAssertTrue(cache.ingest(deltaPDFData: data2, pageKeys: ["k1", "k2"], dirtyPageIndices: [0, 1]))
        XCTAssertEqual(cache.cachedPageCount, 2)

        let assembled = try XCTUnwrap(cache.assembleDocument(pageKeys: ["k2", "k1"]))
        XCTAssertEqual(assembled.pageCount, 2)

        // Ingesting 2 more pages should evict the oldest backing doc when over maxPages (3)
        let data2b = try makePDFData(pageCount: 2)
        XCTAssertTrue(cache.ingest(deltaPDFData: data2b, pageKeys: ["k3", "k4"], dirtyPageIndices: [0, 1]))
        XCTAssertEqual(cache.cachedPageCount, 2)
        XCTAssertEqual(cache.knownPageKeys, Set(["k3", "k4"]))
    }

    @MainActor
    func testIncrementalDirtyPagePreviewAndUTF16OffsetUpdate() async throws {
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )
        let baseSample = """
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:4; rows:6;];]
        \\begin{document}
        天地玄黃。
        \\newpage
        宇宙洪荒。
        \\end{document}
        """
        let editedSample = baseSample.replacingOccurrences(of: "天地玄黃。", with: "龍天地玄黃。")

        let service = NodePreviewRenderService()
        let cache = PreviewPDFPageCache()

        // 1. Initial full render (2 pages)
        let url1 = FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-inc-1-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url1) }
        let out1 = try await service.renderPDFPreview(
            ctexSource: baseSample,
            activeFileURL: nil,
            projectRoot: nil,
            knownPageKeys: cache.knownPageKeys,
            outputURL: url1
        )
        XCTAssertEqual(out1.pageKeys.count, 2)
        XCTAssertEqual(out1.dirtyPageIndices, [0, 1])
        let delta1 = try XCTUnwrap(out1.deltaPDFData)
        XCTAssertTrue(cache.ingest(deltaPDFData: delta1, pageKeys: out1.pageKeys, dirtyPageIndices: out1.dirtyPageIndices))

        // 2. Unchanged re-render (simulating tab switch back): 0 dirty pages, worker skipped
        let url2 = FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-inc-2-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url2) }
        let out2 = try await service.renderPDFPreview(
            ctexSource: baseSample,
            activeFileURL: nil,
            projectRoot: nil,
            knownPageKeys: cache.knownPageKeys,
            outputURL: url2
        )
        XCTAssertEqual(out2.pageKeys, out1.pageKeys)
        XCTAssertTrue(out2.dirtyPageIndices.isEmpty)
        XCTAssertNil(out2.deltaPDFData)

        // 3. Edit +1 char on page 1: only page 0 is dirty, page 1 reused from cache,
        //    AND page 1's UTF-16 syncGeometry offset ("宇") shifts by +1 accurately!
        let url3 = FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-inc-3-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: url3) }
        let out3 = try await service.renderPDFPreview(
            ctexSource: editedSample,
            activeFileURL: nil,
            projectRoot: nil,
            knownPageKeys: cache.knownPageKeys,
            outputURL: url3
        )
        XCTAssertEqual(out3.pageKeys.count, 2)
        XCTAssertEqual(out3.dirtyPageIndices, [0], "Only page 0 should be dirty after editing page 1")
        XCTAssertEqual(out3.pageKeys[1], out1.pageKeys[1], "Page 1 visual key should stay unchanged")
        let delta3 = try XCTUnwrap(out3.deltaPDFData)
        XCTAssertEqual(PDFDocument(data: delta3)?.pageCount, 1, "Worker should only render the 1 dirty page")
        XCTAssertTrue(cache.ingest(deltaPDFData: delta3, pageKeys: out3.pageKeys, dirtyPageIndices: out3.dirtyPageIndices))
        XCTAssertEqual(cache.assembleDocument(pageKeys: out3.pageKeys)?.pageCount, 2)

        // Verify UTF-16 offset on unchanged page 2 ("宇") shifted by +1 and matches editedSample exactly
        let geom1 = out1.syncGeometry
        let geom3 = out3.syncGeometry
        let yu1 = try XCTUnwrap(geom1.first(where: { $0.text == "宇" }))
        let yu3 = try XCTUnwrap(geom3.first(where: { $0.text == "宇" }))
        XCTAssertEqual(yu3.from, (yu1.from ?? -1) + 1)
        let yuFrom = try XCTUnwrap(yu3.from)
        let yuTo = try XCTUnwrap(yu3.to)
        let nsEdited = editedSample as NSString
        let sliced = nsEdited.substring(with: NSRange(location: yuFrom, length: yuTo - yuFrom))
        XCTAssertEqual(sliced, "宇")
    }

    @MainActor
    func testNativePDFViewAutoScalesZoomAndDestinationRestore() throws {
        func makePDFData(pageCount: Int, width: CGFloat = 500, height: CGFloat = 700) throws -> Data {
            let doc = PDFDocument()
            for i in 0..<pageCount {
                let img = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
                    NSColor.white.setFill()
                    rect.fill()
                    return true
                }
                let page = try XCTUnwrap(PDFPage(image: img))
                doc.insert(page, at: i)
            }
            return try XCTUnwrap(doc.dataRepresentation())
        }

        var reportedZoom: Double = 1.0
        let coordinator = PreviewPDFCoordinator(
            onVisiblePageChanged: { _ in },
            onZoomChanged: { reportedZoom = $0 },
            onGoToSource: { _ in }
        )
        let pdfView = coordinator.makePDFView()
        pdfView.frame = NSRect(x: 0, y: 0, width: 532, height: 600)

        let data1 = try makePDFData(pageCount: 3)
        coordinator.loadIfNeeded(
            pdfURL: nil,
            pageKeys: ["p1", "p2", "p3"],
            dirtyPageIndices: [0, 1, 2],
            deltaPDFData: data1,
            syncGeometryJSON: PreviewRenderOutput.emptyJSONArray,
            fillColor: .systemYellow,
            outlineColor: .systemOrange,
            zoom: 1.0,
            autoScales: false,
            revision: 1,
            sourceKey: "test.ctex"
        )
        XCTAssertFalse(pdfView.autoScales)

        // Native Fit uses PDFView.autoScales + scaleFactorForSizeToFit
        coordinator.performZoomCommand(PreviewZoomCommand(action: .fitToWidth))
        XCTAssertTrue(pdfView.autoScales)
        XCTAssertEqual(Double(pdfView.scaleFactor), Double(pdfView.scaleFactorForSizeToFit), accuracy: 0.02)
        XCTAssertEqual(reportedZoom, Double(pdfView.scaleFactor), accuracy: 0.01)

        // Reloading preserves autoScales == true
        let data2 = try makePDFData(pageCount: 3)
        coordinator.loadIfNeeded(
            pdfURL: nil,
            pageKeys: ["p1b", "p2", "p3"],
            dirtyPageIndices: [0],
            deltaPDFData: try makePDFData(pageCount: 1),
            syncGeometryJSON: PreviewRenderOutput.emptyJSONArray,
            fillColor: .systemYellow,
            outlineColor: .systemOrange,
            zoom: reportedZoom,
            autoScales: true,
            revision: 2,
            sourceKey: "test.ctex"
        )
        _ = data2
        XCTAssertTrue(pdfView.autoScales)

        // Native zoomIn / zoomOut disables autoScales and changes scaleFactor
        let scaleBeforeZoomIn = pdfView.scaleFactor
        coordinator.performZoomCommand(PreviewZoomCommand(action: .zoomIn))
        XCTAssertFalse(pdfView.autoScales)
        XCTAssertGreaterThan(pdfView.scaleFactor, scaleBeforeZoomIn)

        let scaleBeforeZoomOut = pdfView.scaleFactor
        coordinator.performZoomCommand(PreviewZoomCommand(action: .zoomOut))
        XCTAssertFalse(pdfView.autoScales)
        XCTAssertLessThan(pdfView.scaleFactor, scaleBeforeZoomOut)
    }

    func testCleanupStalePreviewTempSessionsPreservesActiveSessionsAndRemovesOrphans() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("woodblock-cleanup-test-\(UUID().uuidString)", isDirectory: true)
        let previewDir = root.appendingPathComponent("woodblock-pdf-preview", isDirectory: true)
        defer { try? fm.removeItem(at: root) }

        let activeID = "active-session-1"
        let staleID1 = "stale-session-1"
        let staleID2 = "stale-session-2"
        for id in [activeID, staleID1, staleID2] {
            let dir = previewDir.appendingPathComponent(id, isDirectory: true)
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try Data("pdf".utf8).write(to: dir.appendingPathComponent("preview.pdf"))
        }
        let looseStalePDF = root.appendingPathComponent("woodblock-pdf-preview-\(UUID().uuidString).pdf")
        let unrelatedFile = root.appendingPathComponent("keep-me.txt")
        try Data("pdf".utf8).write(to: looseStalePDF)
        try Data("keep".utf8).write(to: unrelatedFile)

        PreviewPDFCoordinator.cleanupStaleTempSessions(
            in: previewDir,
            fallbackTempDirectory: root,
            excluding: [activeID]
        )

        XCTAssertTrue(fm.fileExists(atPath: previewDir.appendingPathComponent(activeID).path))
        XCTAssertFalse(fm.fileExists(atPath: previewDir.appendingPathComponent(staleID1).path))
        XCTAssertFalse(fm.fileExists(atPath: previewDir.appendingPathComponent(staleID2).path))
        XCTAssertFalse(fm.fileExists(atPath: looseStalePDF.path))
        XCTAssertTrue(fm.fileExists(atPath: unrelatedFile.path))
    }

    func testCancellingInFlightRenderKeepsWorkerAliveWithoutRestart() async throws {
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
        天地玄黃宇宙洪荒。
        \\end{document}
        """
        let payloadJSON = """
        {"hasProjectRoot":false,"entryPath":"main.ctex","activePath":"main.ctex","activeText":\(String(data: try JSONEncoder().encode(sample), encoding: .utf8)!),"sceneOnly":true}
        """
        let outputData = try await WoodblockJSEngine.shared.render(
            payloadJSON: payloadJSON,
            projectRoot: nil,
            engineRoot: engineRoot
        )
        let sceneData = try XCTUnwrap(RawJSONExtractor.extractValue(forKey: "scene", in: outputData))
        let (resolvedFonts, _) = try NativeFontCatalog.shared.resolve(
            names: ["main"],
            definitions: ["main": FontDefinitionInput(file: nil, installed: "Songti TC", face: nil, opticalCorrection: false, substitutions: nil)],
            projectRoot: nil,
            engineRoot: engineRoot
        )

        let client = NativeRenderWorkerClient(idleTimeoutSeconds: 30)
        let out1 = FileManager.default.temporaryDirectory.appendingPathComponent("worker-cancel-1-\(UUID().uuidString).pdf")
        let out2 = FileManager.default.temporaryDirectory.appendingPathComponent("worker-cancel-2-\(UUID().uuidString).pdf")
        let out3 = FileManager.default.temporaryDirectory.appendingPathComponent("worker-cancel-3-\(UUID().uuidString).pdf")
        defer {
            try? FileManager.default.removeItem(at: out1)
            try? FileManager.default.removeItem(at: out2)
            try? FileManager.default.removeItem(at: out3)
        }

        // Prime the worker and record its PID.
        try await client.exportPDF(sceneData: sceneData, fonts: resolvedFonts, outputURL: out1, preview: true, engineRoot: engineRoot)
        let rawPidBefore = await client.workerProcessIdentifier
        let pidBefore = try XCTUnwrap(rawPidBefore)

        // Start a render and cancel it immediately; worker must stay alive with the same PID.
        let cancelledTask = Task {
            try await client.exportPDF(sceneData: sceneData, fonts: resolvedFonts, outputURL: out2, preview: true, engineRoot: engineRoot)
        }
        cancelledTask.cancel()
        do {
            try await cancelledTask.value
        } catch is CancellationError {
            // Expected when cancelled before or during the exchange.
        }

        let rawPidAfterCancel = await client.workerProcessIdentifier
        let pidAfterCancel = try XCTUnwrap(rawPidAfterCancel)
        XCTAssertEqual(pidAfterCancel, pidBefore, "Cancelling a render must not kill and restart render-worker")

        // Next render must reuse the exact same worker PID and succeed.
        try await client.exportPDF(sceneData: sceneData, fonts: resolvedFonts, outputURL: out3, preview: true, engineRoot: engineRoot)
        let rawPidAfterNext = await client.workerProcessIdentifier
        let pidAfterNext = try XCTUnwrap(rawPidAfterNext)
        XCTAssertEqual(pidAfterNext, pidBefore)
        XCTAssertTrue(FileManager.default.fileExists(atPath: out3.path))
        await client.close()
    }

    func testPiggybackedDiagnosticsReturnedOnRenderSuccessAndSyntaxError() async throws {
        let engineRoot = try XCTUnwrap(CtexDiagnosticsService.resolveEngineRootURL())
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )

        let service = NodePreviewRenderService()
        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-piggyback-diag-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: outURL) }

        // 1. Valid document with a second unused missing installed font setup: render succeeds and piggybacks the font warning.
        let validWithMissingFont = """
        \\setup[font][
          main[installed:{Songti TC};];
          extra[installed:{__DefinitelyNonExistentFontName__};];
        ]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\begin{document}
        天地玄黃。
        \\end{document}
        """
        let output = try await service.renderPDFPreview(
            ctexSource: validWithMissingFont,
            activeFileURL: nil,
            projectRoot: nil,
            outputURL: outURL
        )
        XCTAssertTrue(
            output.problems.contains { $0.message.contains("__DefinitelyNonExistentFontName__") },
            "Expected piggybacked missing-font problem in PreviewRenderOutput.problems"
        )

        // 2. Syntax error: render throws PreviewRenderError.engineFailed carrying structured problems with line number.
        let brokenSource = """
        \\setup[font][main[installed:{Songti TC};];]
        \\begin{document}
        \\dcol{unclosed brace
        \\end{document}
        """
        do {
            _ = try await service.renderPDFPreview(
                ctexSource: brokenSource,
                activeFileURL: nil,
                projectRoot: nil,
                outputURL: outURL
            )
            XCTFail("Expected syntax error to throw PreviewRenderError.engineFailed")
        } catch let PreviewRenderError.engineFailed(message, problems) {
            XCTAssertFalse(message.isEmpty)
            XCTAssertFalse(problems.isEmpty, "Expected structured CtexProblem on render syntax error")
            XCTAssertEqual(problems.first?.severity, .error)
        } catch {
            XCTFail("Expected PreviewRenderError.engineFailed, got \(error)")
        }

        // 3. When preview pane is visible, scheduleDiagnostics skips standalone JS run; when collapsed, it runs.
        let doc = CtexDocument()
        doc.state.isPreviewPaneVisible = true
        doc.state.updateText(brokenSource)
        try await Task.sleep(nanoseconds: 350_000_000)
        // Quick local regex problems may be empty or immediate, while standalone JS diagnostics were skipped.
        doc.state.applyPiggybackedDiagnostics([
            CtexProblem(id: "piggy-1", severity: .error, source: "parser", file: "main.ctex", lineNumber: 3, column: nil, message: "Unclosed")
        ])
        XCTAssertEqual(doc.state.problems.map(\.id), ["piggy-1"])

        // Collapsing preview pane resumes standalone diagnostics.
        doc.state.isPreviewPaneVisible = false
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertTrue(
            doc.state.problems.contains { $0.severity == .error && $0.id != "piggy-1" },
            "Collapsing preview pane should resume standalone JS diagnostics"
        )
    }

    func testMeipiSidenoteSidetextAndPostNoteBodySourceSyncInIncludedFile() async throws {
        let projectDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-note-sync-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: projectDir) }

        let mainURL = projectDir.appendingPathComponent("main.ctex")
        let chapterURL = projectDir.appendingPathComponent("chapter.ctex")

        let mainSource = """
        \\setup[font][main[installed:{Songti TC};];]
        \\setup[geometry][width:646; height:414;]
        \\setup[layout][format:.page; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\setup[meipi][rows: 4;]
        \\setup[sidetext][rowratio: 2.5;]
        \\setup[sidenote][rowratio: 2.5;]
        \\include{chapter.ctex}
        """
        let chapterSource = """
        % header comment
        天\\meipi{眉批甲}地\\sidenote{旁註乙}\\sidetext[r:{右文}; l:{左文};]{玄黃}宇宙。
        """
        try mainSource.write(to: mainURL, atomically: true, encoding: .utf8)
        try chapterSource.write(to: chapterURL, atomically: true, encoding: .utf8)

        let outURL = projectDir.appendingPathComponent("preview.pdf")
        let service = NodePreviewRenderService()
        let output = try await service.renderPDFPreview(
            ctexSource: mainSource,
            activeFileURL: mainURL,
            projectRoot: projectDir,
            outputURL: outURL
        )
        let geom = output.syncGeometry
        let nsChapter = chapterSource as NSString

        // Verify exact file + UTF-16 (from, to) for meipi ("批"), sidenote ("註"),
        // sidetext right ("文"), sidetext left ("左"), and post-note body ("宇").
        let expectedChars = ["批", "註", "文", "左", "宇"]
        for ch in expectedChars {
            let expectedRange = nsChapter.range(of: ch)
            XCTAssertNotEqual(expectedRange.location, NSNotFound)
            let expectedEnd = NSMaxRange(expectedRange)
            let matched = geom.first { item in
                item.text == ch
                    && item.file == "chapter.ctex"
                    && item.from == expectedRange.location
                    && item.to == expectedEnd
            }
            let candidates = geom.filter { $0.text == ch }
            XCTAssertNotNil(
                matched,
                "Expected syncGeometry entry for '\(ch)' in chapter.ctex at UTF-16 \(expectedRange); got: \(candidates)"
            )
        }
    }

    func testExportedPDFContainsOutlineBookmarksAndMetadata() async throws {
        let engineRoot = CtexDiagnosticsService.resolveEngineRootURL()
        try XCTSkipUnless(
            NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot),
            "render-worker binary not built"
        )

        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-outline-\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: outURL) }

        let source = """
        \\setup[font][main[installed:{Songti TC};];]
        \\setup[geometry][width:646; height:414;]
        \\setup[metadata][work-title:{射學入門}; author:{弓盟}; edition:{改訂增補};]
        \\setup[layout][format:.folio; grid[cols:8; rows:18;]; text[full[normal[font:.main;];];];]
        \\setup[banxin][width:38; ratios:2,4,2;]
        \\setup[section][break:.folio; repeatopening:.juan;]
        \\begin{document}
        \\juan[short:{卷一};]{射學入門卷之一}
        \\section[short:{甲};]{第一章射法}
        \\subsection[short:{一};]{第一節持弓}
        正文一。
        \\section[short:{乙};]{第二章箭法}
        正文二。
        \\end{document}
        """

        let service = NodePreviewRenderService()
        try await service.exportPDF(
            ctexSource: source,
            activeFileURL: nil,
            projectRoot: nil,
            outputURL: outURL
        )

        let pdf = try XCTUnwrap(PDFDocument(url: outURL))
        XCTAssertEqual(pdf.pageCount, 2)

        let attrs = try XCTUnwrap(pdf.documentAttributes)
        XCTAssertEqual(attrs[PDFDocumentAttribute.titleAttribute] as? String, "射學入門")
        XCTAssertEqual(attrs[PDFDocumentAttribute.authorAttribute] as? String, "弓盟")
        XCTAssertEqual(attrs[PDFDocumentAttribute.subjectAttribute] as? String, "改訂增補")

        let root = try XCTUnwrap(pdf.outlineRoot, "Exported PDF should contain an outline root")
        XCTAssertEqual(root.numberOfChildren, 1)

        let juan = try XCTUnwrap(root.child(at: 0))
        XCTAssertEqual(juan.label, "射學入門卷之一")
        XCTAssertEqual(juan.destination?.page.map { pdf.index(for: $0) }, 0)
        XCTAssertEqual(juan.numberOfChildren, 2)

        let sec1 = try XCTUnwrap(juan.child(at: 0))
        XCTAssertEqual(sec1.label, "第一章射法")
        XCTAssertEqual(sec1.destination?.page.map { pdf.index(for: $0) }, 0)
        XCTAssertEqual(sec1.numberOfChildren, 1)

        let sub1 = try XCTUnwrap(sec1.child(at: 0))
        XCTAssertEqual(sub1.label, "第一節持弓")
        XCTAssertEqual(sub1.destination?.page.map { pdf.index(for: $0) }, 0)

        let sec2 = try XCTUnwrap(juan.child(at: 1))
        XCTAssertEqual(sec2.label, "第二章箭法")
        XCTAssertEqual(sec2.destination?.page.map { pdf.index(for: $0) }, 1)
    }
}
