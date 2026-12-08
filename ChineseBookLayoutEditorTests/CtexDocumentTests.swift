import AppKit
import SwiftUI
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class CtexDocumentTests: XCTestCase {
    func testUTF8RoundTripAndMetrics() throws {
        let document = CtexDocument()
        let sample = "\\title{論語}\n子曰：「學而時習之，不亦說乎？」"
        let data = try XCTUnwrap(sample.data(using: .utf8))

        try document.read(from: data, ofType: "com.tyuukau.ctex")
        XCTAssertEqual(document.state.text, sample)
        XCTAssertEqual(document.state.outlineItems.count, 1)
        XCTAssertEqual(document.state.outlineItems.first?.title, "\\title{論語}")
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
}
