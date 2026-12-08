import AppKit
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
        let document = CtexDocument()
        let windowController = DocumentWindowController(document: document)
        let projectURL = URL(fileURLWithPath: "/tmp/the_way_of_archery", isDirectory: true)

        document.state.setProjectRoot(projectURL)

        XCTAssertEqual(windowController.windowTitle(forDocumentDisplayName: "main.ctex"), "the_way_of_archery")
    }

    func testProblemDetectionForUnmatchedBraces() {
        let document = CtexDocument()
        document.state.updateText("\\title{測試}\n\\juan{未閉合")
        XCTAssertEqual(document.state.problems.count, 1)
        XCTAssertEqual(document.state.problems.first?.lineNumber, 2)

        document.state.updateText("\\title{測試}\n\\juan{已閉合}")
        XCTAssertTrue(document.state.problems.isEmpty)
    }

    func testUnicodeScalarInspection() {
        let scalars = UnicodeScalarInfo.inspect("天")
        XCTAssertEqual(scalars.count, 1)
        XCTAssertEqual(scalars.first?.codePoint, "U+5929")
        XCTAssertFalse(scalars.first?.utf8Hex.isEmpty ?? true)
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

        let previewHost = NSHostingView(rootView: PreviewView(state: document.state, onRefresh: {}))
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
            onSave: {},
            onFind: {},
            onUndo: {},
            onRedo: {},
            onInsertSnippet: { _, _ in },
            onWrapSelection: { _, _ in },
            onToggleComment: {},
            onOpenFontPicker: {},
            scrollable: false
        )
        let editorToolbarHost = NSHostingView(rootView: editorToolbar)
        let editorToolbarMinNeeded = editorToolbarHost.fittingSize.width
        XCTAssertGreaterThanOrEqual(
            splitVC.textItem.minimumThickness,
            editorToolbarMinNeeded,
            "Editor pane minimumThickness (\(splitVC.textItem.minimumThickness)) must fit EditorToolsBarView (\(editorToolbarMinNeeded))"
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
        \\setup[geometry][width:646; rulecolor:.red; dividers:true; size:25pt;] % line comment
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
        XCTAssertTrue(types.contains(.types))
        XCTAssertTrue(types.contains(.attributes))
        XCTAssertTrue(types.contains(.strings))
        XCTAssertTrue(types.contains(.values))
        XCTAssertTrue(types.contains(.numbers))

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
        let editorSplitVC = splitVC.textEditorViewController
        XCTAssertEqual(editorSplitVC.splitViewItems.count, 3)

        let textView = editorSplitVC.textView
        let scrollView = try XCTUnwrap(editorSplitVC.editorTextViewController.scrollView)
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
        var foundInk = false
        for y in stride(from: 36, to: min(scrollRep.pixelsHigh, 80), by: 1) {
            for x in stride(from: 44, to: min(scrollRep.pixelsWide, 220), by: 1) {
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
        var foundLineNumberInk = false
        for y in stride(from: 2, to: min(rulerRep.pixelsHigh, 48), by: 1) {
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
}
