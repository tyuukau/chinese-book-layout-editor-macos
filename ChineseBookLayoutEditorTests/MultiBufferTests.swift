import AppKit
import PDFKit
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class MultiBufferTests: XCTestCase {
    private var tempDir: URL!

    override func setUpWithError() throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("WoodblockMultiBufferTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempDir {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    private func writeFile(_ relPath: String, content: String) throws -> URL {
        let url = tempDir.appendingPathComponent(relPath)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data(content.utf8).write(to: url)
        return url
    }

    func testOpeningAndSwitchingPreservesUnsavedEditsWithoutAutoSaving() throws {
        let mainURL = try writeFile("main.ctex", content: "\\title{主檔}\n正文。")
        let ch1URL = try writeFile("ch1.ctex", content: "\\section{第一章}\n初稿。")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)

        try doc.switchToProjectFile(at: mainURL)
        XCTAssertEqual(doc.state.openBuffers.count, 1)
        XCTAssertFalse(doc.state.hasDirtyBuffers)

        // Edit main.ctex without saving
        doc.state.updateText("\\title{主檔}\n已修改未存檔。")
        doc.syncChangeCount()
        XCTAssertTrue(doc.state.hasDirtyBuffers)
        XCTAssertEqual(doc.state.dirtyBuffers.count, 1)
        XCTAssertTrue(doc.isDocumentEdited)

        // Switch to ch1.ctex — main.ctex must NOT be auto-written to disk
        try doc.switchToProjectFile(at: ch1URL)
        XCTAssertEqual(doc.state.openBuffers.count, 2)
        XCTAssertEqual(doc.state.fileURL?.lastPathComponent, "ch1.ctex")
        XCTAssertEqual(try String(contentsOf: mainURL, encoding: .utf8), "\\title{主檔}\n正文。")
        XCTAssertTrue(doc.state.hasDirtyBuffers)
        XCTAssertTrue(doc.isDocumentEdited)

        // Switching back to main.ctex restores the unsaved edits without duplicating the tab
        try doc.switchToProjectFile(at: mainURL)
        XCTAssertEqual(doc.state.openBuffers.count, 2)
        XCTAssertEqual(doc.state.text, "\\title{主檔}\n已修改未存檔。")

        // Editing back to original saved content clears dirty state automatically
        doc.state.updateText("\\title{主檔}\n正文。")
        doc.syncChangeCount()
        XCTAssertFalse(doc.state.hasDirtyBuffers)
        XCTAssertFalse(doc.isDocumentEdited)
    }

    func testSaveSingleBufferAndSaveAllDirtyBuffers() throws {
        let mainURL = try writeFile("main.ctex", content: "A")
        let ch1URL = try writeFile("ch1.ctex", content: "B")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: mainURL)
        doc.state.updateText("A-edited")
        try doc.switchToProjectFile(at: ch1URL)
        doc.state.updateText("B-edited")
        doc.syncChangeCount()

        XCTAssertEqual(doc.state.dirtyBuffers.count, 2)

        // Save only active buffer (ch1.ctex)
        try doc.saveActiveBuffer()
        XCTAssertEqual(try String(contentsOf: ch1URL, encoding: .utf8), "B-edited")
        XCTAssertEqual(try String(contentsOf: mainURL, encoding: .utf8), "A")
        XCTAssertEqual(doc.state.dirtyBuffers.count, 1)
        XCTAssertTrue(doc.state.hasDirtyBuffers)
        XCTAssertTrue(doc.isDocumentEdited)

        // Save all remaining dirty buffers
        try doc.saveAllDirtyBuffers()
        XCTAssertEqual(try String(contentsOf: mainURL, encoding: .utf8), "A-edited")
        XCTAssertFalse(doc.state.hasDirtyBuffers)
        XCTAssertFalse(doc.isDocumentEdited)
    }

    func testNeighborSelectionAndCloseBatchOperations() throws {
        let f1 = try writeFile("a.ctex", content: "1")
        let f2 = try writeFile("b.ctex", content: "2")
        let f3 = try writeFile("c.ctex", content: "3")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)
        try doc.switchToProjectFile(at: f3)

        let id1 = doc.state.openBuffers[0].id
        let id2 = doc.state.openBuffers[1].id
        let id3 = doc.state.openBuffers[2].id

        // Closing active middle tab selects next neighbor (f3)
        doc.activateBuffer(id: id2)
        doc.closeBuffers(ids: [id2])
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [id1, id3])
        XCTAssertEqual(doc.state.activeBufferID, id3)

        // Closing active last tab selects previous neighbor (f1)
        doc.closeBuffers(ids: [id3])
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [id1])
        XCTAssertEqual(doc.state.activeBufferID, id1)

        // Closing final tab clears active buffer and text
        doc.closeBuffers(ids: [id1])
        XCTAssertTrue(doc.state.openBuffers.isEmpty)
        XCTAssertNil(doc.state.activeBufferID)
        XCTAssertNil(doc.state.fileURL)
        XCTAssertEqual(doc.state.text, "")
    }

    func testDisplayTitlesDisambiguateDuplicateFilenames() throws {
        let f1 = try writeFile("ch1/notes.ctex", content: "one")
        let f2 = try writeFile("ch2/notes.ctex", content: "two")
        let f3 = try writeFile("main.ctex", content: "root")

        let b1 = EditorBuffer(url: f1, content: "one")
        let b2 = EditorBuffer(url: f2, content: "two")
        let b3 = EditorBuffer(url: f3, content: "root")

        let titles = EditorBuffer.displayTitles(for: [b1, b2, b3], projectRoot: tempDir)
        XCTAssertEqual(titles[b1.id], "ch1/notes.ctex")
        XCTAssertEqual(titles[b2.id], "ch2/notes.ctex")
        XCTAssertEqual(titles[b3.id], "main.ctex")
    }

    func testMoveAndTrashUpdateAllOpenBuffers() throws {
        let mainURL = try writeFile("main.ctex", content: "main")
        let subFileURL = try writeFile("chapters/ch1.ctex", content: "ch1")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: mainURL)
        try doc.switchToProjectFile(at: subFileURL)
        doc.state.updateText("ch1-unsaved")

        // Switch back to main.ctex so ch1.ctex is an inactive dirty buffer
        try doc.switchToProjectFile(at: mainURL)

        let renamedURL = tempDir.appendingPathComponent("chapters/chapter-01.ctex")
        try FileManager.default.moveItem(at: subFileURL, to: renamedURL)
        doc.handleMovedProjectItem(from: subFileURL, to: renamedURL)

        let movedBuffer = doc.state.buffer(for: renamedURL)
        XCTAssertNotNil(movedBuffer)
        XCTAssertEqual(movedBuffer?.content, "ch1-unsaved")
        XCTAssertEqual(movedBuffer?.isDirty, true)

        // Trash the renamed file — removes it from openBuffers
        try FileManager.default.removeItem(at: renamedURL)
        doc.handleTrashedProjectItem(at: renamedURL)
        XCTAssertEqual(doc.state.openBuffers.count, 1)
        XCTAssertEqual(doc.state.openBuffers.first?.fileName, "main.ctex")
    }

    func testUnsavedFileOverridesExposeOnlyDirtyBuffers() throws {
        let mainURL = try writeFile("main.ctex", content: "\\include{ch1.ctex}")
        let ch1URL = try writeFile("ch1.ctex", content: "original")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: mainURL)
        try doc.switchToProjectFile(at: ch1URL)
        doc.state.updateText("updated-in-memory")

        let overrides = doc.state.unsavedFileOverrides()
        XCTAssertEqual(overrides.count, 1)
        XCTAssertEqual(overrides[ProjectFileService.canonicalURL(ch1URL)], "updated-in-memory")

        try doc.saveActiveBuffer()
        XCTAssertTrue(doc.state.unsavedFileOverrides().isEmpty)
    }

    func testTabCyclingWrapsAround() throws {
        let f1 = try writeFile("a.ctex", content: "1")
        let f2 = try writeFile("b.ctex", content: "2")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)

        let id1 = doc.state.openBuffers[0].id
        let id2 = doc.state.openBuffers[1].id
        XCTAssertEqual(doc.state.activeBufferID, id2)

        doc.activateNextBuffer()
        XCTAssertEqual(doc.state.activeBufferID, id1)

        doc.activatePreviousBuffer()
        XCTAssertEqual(doc.state.activeBufferID, id2)
    }

    func testTabBarHeightMatchesPreviewToolbarHeight() {
        XCTAssertEqual(EditorTabBarView.height, 28)
        XCTAssertEqual(EditorToolsBarView.height, 28)
        XCTAssertEqual(PreviewToolbarView.height, 28)
    }

    func testMoveBufferReordersOpenBuffersAndPreservesActiveSelection() throws {
        let f1 = try writeFile("a.ctex", content: "1")
        let f2 = try writeFile("b.ctex", content: "2")
        let f3 = try writeFile("c.ctex", content: "3")

        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)
        try doc.switchToProjectFile(at: f3)

        let id1 = doc.state.openBuffers[0].id
        let id2 = doc.state.openBuffers[1].id
        let id3 = doc.state.openBuffers[2].id
        XCTAssertEqual(doc.state.activeBufferID, id3)

        doc.state.moveBuffer(id: id3, toID: id1)
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [id3, id1, id2])
        XCTAssertEqual(doc.state.activeBufferID, id3)

        // No-op when source == target or unknown ID
        doc.state.moveBuffer(id: id1, toID: id1)
        doc.state.moveBuffer(id: UUID(), toID: id2)
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [id3, id1, id2])
    }

    func testActivateBufferByOneBasedIndexSupportsCmd1Through9() throws {
        let urls = try (1...4).map { i in try writeFile("f\(i).ctex", content: "\(i)") }
        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        for url in urls {
            try doc.switchToProjectFile(at: url)
        }

        let ids = doc.state.openBuffers.map(\.id)
        doc.activateBuffer(atOneBasedIndex: 1)
        XCTAssertEqual(doc.state.activeBufferID, ids[0])

        doc.activateBuffer(atOneBasedIndex: 3)
        XCTAssertEqual(doc.state.activeBufferID, ids[2])

        // Out-of-range (e.g., Cmd+7 with 4 tabs) leaves selection unchanged
        doc.activateBuffer(atOneBasedIndex: 7)
        XCTAssertEqual(doc.state.activeBufferID, ids[2])

        // Cmd+9 jumps to the last tab
        doc.activateBuffer(atOneBasedIndex: 9)
        XCTAssertEqual(doc.state.activeBufferID, ids[3])
    }

    func testPreviewToolbarAccessoryLayoutInUnifiedMode() throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        AppSettings.shared.windowToolbarStyle = .unified
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.layoutIfNeeded()

        XCTAssertEqual(window.toolbarStyle, .unified)
        if #available(macOS 26.0, *) {
            let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
            let previewAccessory = try XCTUnwrap(splitVC.previewItem.topAlignedAccessoryViewControllers.first)
            XCTAssertEqual(previewAccessory.view.frame.height, PreviewToolbarView.height, accuracy: 0.5)
            XCTAssertGreaterThan(previewAccessory.view.frame.width, 100)
            let barView = try XCTUnwrap(previewAccessory.view.subviews.first)
            XCTAssertEqual(barView.frame.height, PreviewToolbarView.height, accuracy: 0.5)
            XCTAssertEqual(barView.frame.origin.y, 0, accuracy: 0.5)
            XCTAssertGreaterThan(doc.state.previewTopSafeAreaInset, PreviewToolbarView.height)
        }
    }

    func testCompactUnifiedModeMergesTabsIntoToolbar() async throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        let f1 = try writeFile("main.ctex", content: "one")
        let f2 = try writeFile("ch1.ctex", content: "two")

        AppSettings.shared.windowToolbarStyle = .unifiedCompact
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let textVC = splitVC.textEditorViewController

        // Without open buffers, compact mode still shows the window title.
        XCTAssertEqual(window.toolbarStyle, .unifiedCompact)
        XCTAssertEqual(window.titleVisibility, .visible)
        XCTAssertFalse(textVC.showsTabBarInHeader)
        let compactToolbar = try XCTUnwrap(window.toolbar)
        XCTAssertTrue(compactToolbar.items.contains { $0.itemIdentifier.rawValue == "editorTabs" })
        XCTAssertFalse(compactToolbar.items.contains { $0.itemIdentifier.rawValue == "tabActions" })
        let immovable = wc.toolbarImmovableItemIdentifiers(compactToolbar)
        XCTAssertTrue(immovable.contains(.sidebarTrackingSeparator))
        XCTAssertTrue(immovable.contains(NSToolbarItem.Identifier("editorTabs")))
        XCTAssertTrue(immovable.contains(NSToolbarItem.Identifier("previewTrackingSeparator")))
        if let sidebarIdx = compactToolbar.items.firstIndex(where: { $0.itemIdentifier == .sidebarTrackingSeparator }),
           let previewIdx = compactToolbar.items.firstIndex(where: { $0.itemIdentifier == NSToolbarItem.Identifier("previewTrackingSeparator") }) {
            XCTAssertFalse(
                wc.toolbar(compactToolbar, itemIdentifier: NSToolbarItem.Identifier("saveDocument"), canBeInsertedAt: sidebarIdx + 1)
            )
            XCTAssertTrue(
                wc.toolbar(compactToolbar, itemIdentifier: NSToolbarItem.Identifier("saveDocument"), canBeInsertedAt: previewIdx + 1)
            )
        }

        // Opening project buffers hides the window title in compact mode while keeping the lower tab bar hidden.
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)
        await Task.yield()
        try? await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertEqual(window.titleVisibility, .hidden)
        XCTAssertFalse(textVC.showsTabBarInHeader)
        XCTAssertEqual(textVC.toolsBarView?.showsTabActionsButton, true)
        let tabsItem = try XCTUnwrap(compactToolbar.items.first { $0.itemIdentifier.rawValue == "editorTabs" })
        let tabsView = try XCTUnwrap(tabsItem.view as? EditorTabBarView)
        window.layoutIfNeeded()
        XCTAssertFalse(tabsView.isHidden)
        XCTAssertGreaterThanOrEqual(tabsView.fittingSize.width, 80)
        XCTAssertLessThan(tabsView.fittingSize.width, max(splitVC.textItem.minimumThickness, textVC.view.bounds.width))

        // Switching back to standard .unified restores window title and lower tab bar, and omits editorTabs from toolbar.
        AppSettings.shared.windowToolbarStyle = .unified
        await Task.yield()
        try? await Task.sleep(nanoseconds: 50_000_000)

        XCTAssertEqual(window.toolbarStyle, .unified)
        XCTAssertEqual(window.titleVisibility, .visible)
        XCTAssertTrue(textVC.showsTabBarInHeader)
        XCTAssertEqual(textVC.toolsBarView?.showsTabActionsButton, false)
        let unifiedToolbar = try XCTUnwrap(window.toolbar)
        XCTAssertFalse(unifiedToolbar.items.contains { $0.itemIdentifier.rawValue == "editorTabs" })
    }

    func testToolbarStyleRoundTripKeepsEditorScrollInsetsInSync() async throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        let longText = (1...120).map { "Line \($0) of The Way of Archery." }.joined(separator: "\n")
        let f1 = try writeFile("the_way_of_archery.ctex", content: longText)
        let f2 = try writeFile("notes.ctex", content: "Notes")

        AppSettings.shared.windowToolbarStyle = .unified
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.setFrame(NSRect(x: 100, y: 100, width: 1200, height: 760), display: true)
        wc.showWindow(nil)

        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)
        try doc.switchToProjectFile(at: f1)

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let editorVC = splitVC.textEditorViewController.editorTextViewController
        let scrollView = try XCTUnwrap(editorVC.scrollView)

        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(scrollView.contentInsets.top, editorVC.view.safeAreaInsets.top, accuracy: 0.5)

        AppSettings.shared.windowToolbarStyle = .unifiedCompact
        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(window.toolbarStyle, .unifiedCompact)
        XCTAssertEqual(scrollView.contentInsets.top, editorVC.view.safeAreaInsets.top, accuracy: 0.5)

        AppSettings.shared.windowToolbarStyle = .unified
        try? await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(window.toolbarStyle, .unified)
        XCTAssertEqual(scrollView.contentInsets.top, editorVC.view.safeAreaInsets.top, accuracy: 0.5)
    }

    func testPreviewToggleKeepsUnifiedScrollPocket() async throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        let f1 = try writeFile("main.ctex", content: "\\section{序}\n射之道，必先正其身，然後發矢。\n\\newpage\n\\section{二}\n次頁正文。\n\\newpage\n\\section{三}\n三頁正文。")
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.setFrame(NSRect(x: 100, y: 100, width: 1200, height: 760), display: true)
        wc.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        XCTAssertEqual(splitVC.previewItem.behavior, .default)
        XCTAssertTrue(
            splitVC.previewViewController.view.subviews.contains { $0 === splitVC.previewViewController.pdfView },
            "PreviewViewController should host WoodblockPDFView directly as a subview without an NSHostingView wrapper"
        )
        for _ in 0..<20 {
            if doc.state.hasPreviewPages { break }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        try? await Task.sleep(nanoseconds: 250_000_000)

        func assertPreviewHasVisibleScrollPocket(_ context: String) {
            func findViews(named className: String, in view: NSView) -> [NSView] {
                var results: [NSView] = []
                if NSStringFromClass(type(of: view)) == className {
                    results.append(view)
                }
                for sub in view.subviews {
                    results.append(contentsOf: findViews(named: className, in: sub))
                }
                return results
            }
            let pockets = findViews(named: "NSScrollPocket", in: splitVC.previewViewController.pdfView)
            XCTAssertFalse(
                pockets.isEmpty,
                "Preview PDFView should host a native NSScrollPocket (\(context))"
            )
            XCTAssertTrue(
                pockets.contains { !$0.isHidden && $0.frame.height > 0 },
                "Preview PDFView NSScrollPocket should be visible with non-zero height (\(context))"
            )
        }

        func assertNoVisibleFallbackScrollPockets(_ context: String) {
            guard let themeFrame = window.contentView?.superview else { return }
            func findTitlebarBackgrounds(in view: NSView) -> [NSView] {
                var results: [NSView] = []
                if NSStringFromClass(type(of: view)) == "NSTitlebarBackgroundView" {
                    results.append(view)
                }
                for sub in view.subviews {
                    results.append(contentsOf: findTitlebarBackgrounds(in: sub))
                }
                return results
            }
            for bg in findTitlebarBackgrounds(in: themeFrame) {
                let hasVisibleFallbackPocket = bg.subviews.contains {
                    NSStringFromClass(type(of: $0)) == "NSScrollPocket" && !$0.isHidden && $0.alphaValue > 0.01
                }
                XCTAssertFalse(
                    hasVisibleFallbackPocket,
                    "Titlebar background should not show a detached fallback NSScrollPocket (\(context))"
                )
            }
        }

        for style in [WindowToolbarStyle.unified, .unifiedCompact] {
            AppSettings.shared.windowToolbarStyle = style
            try? await Task.sleep(nanoseconds: 200_000_000)
            assertPreviewHasVisibleScrollPocket("\(style.rawValue) - all visible")
            assertNoVisibleFallbackScrollPockets("\(style.rawValue) - all visible")

            splitVC.togglePreview(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertTrue(splitVC.previewItem.isCollapsed)
            assertNoVisibleFallbackScrollPockets("\(style.rawValue) - preview collapsed")

            splitVC.togglePreview(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertFalse(splitVC.previewItem.isCollapsed)
            assertPreviewHasVisibleScrollPocket("\(style.rawValue) - preview restored")
            assertNoVisibleFallbackScrollPockets("\(style.rawValue) - preview restored")

            let previewInset = splitVC.previewViewController.view.safeAreaInsets.top
            XCTAssertEqual(doc.state.previewTopSafeAreaInset, previewInset, accuracy: 0.5)

            splitVC.toggleSidebar(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertTrue(splitVC.sidebarItem.isCollapsed)
            assertPreviewHasVisibleScrollPocket("\(style.rawValue) - sidebar collapsed")
            assertNoVisibleFallbackScrollPockets("\(style.rawValue) - sidebar collapsed")

            splitVC.toggleSidebar(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertFalse(splitVC.sidebarItem.isCollapsed)
            assertPreviewHasVisibleScrollPocket("\(style.rawValue) - sidebar restored")
            assertNoVisibleFallbackScrollPockets("\(style.rawValue) - sidebar restored")
        }
    }

    func testCompactToolbarDoesNotOverflowWhenPreviewCollapsed() async throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        let f1 = try writeFile("main.ctex", content: "\\section{一}\n正文")
        let f2 = try writeFile("ch1.ctex", content: "\\section{二}\n續文")

        AppSettings.shared.windowToolbarStyle = .unifiedCompact
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.setFrame(NSRect(x: 100, y: 100, width: 1200, height: 760), display: true)
        wc.showWindow(nil)
        window.makeKeyAndOrderFront(nil)

        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try doc.switchToProjectFile(at: f2)

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let toolbar = try XCTUnwrap(window.toolbar)
        try? await Task.sleep(nanoseconds: 200_000_000)

        let tabsItem = try XCTUnwrap(toolbar.items.first { $0.itemIdentifier.rawValue == "editorTabs" })
        let tabsView = try XCTUnwrap(tabsItem.view as? EditorTabBarView)
        XCTAssertEqual(splitVC.textEditorViewController.toolsBarView?.showsTabActionsButton, true)

        // Collapse Preview — trailing toolbar items must stay visible (not pushed into >>).
        splitVC.togglePreview(nil)
        try? await Task.sleep(nanoseconds: 450_000_000)
        XCTAssertTrue(splitVC.previewItem.isCollapsed)

        let editorWidthCollapsed = splitVC.textEditorViewController.view.bounds.width
        let targetWidthCollapsed = try XCTUnwrap(tabsView.targetWidth)
        XCTAssertLessThan(
            targetWidthCollapsed,
            editorWidthCollapsed - 120,
            "editorTabs should reserve space for trailing Preview toolbar items when Preview is collapsed"
        )
        let visibleIDs = Set((toolbar.visibleItems ?? []).map(\.itemIdentifier.rawValue))
        XCTAssertTrue(visibleIDs.contains("renderPreview"))
        XCTAssertTrue(visibleIDs.contains("exportPDF"))
        XCTAssertTrue(visibleIDs.contains("togglePreview"))
    }

    func testPreviewInspectorUsesCSSInsetAndZeroObscuredInsets() async throws {
        let previousStyle = AppSettings.shared.windowToolbarStyle
        defer { AppSettings.shared.windowToolbarStyle = previousStyle }

        AppSettings.shared.windowToolbarStyle = .unified
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.layoutIfNeeded()

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let previewVC = splitVC.previewViewController
        XCTAssertEqual(splitVC.previewItem.behavior, .default)
        XCTAssertTrue(splitVC.previewItem.allowsFullHeightLayout)
        XCTAssertEqual(previewVC.pdfView.frame.height, previewVC.view.bounds.height, accuracy: 0.5)
        XCTAssertEqual(previewVC.pdfView.displayMode, .singlePageContinuous)
    }

    func testPDFPreviewCoordinateConversionAndSyncHitTesting() {
        let scale = PreviewPDFCoordinator.pdfPointsPerScenePixel // 0.75 (72/96)
        let pageBounds = CGRect(x: 0, y: 0, width: 646 * scale, height: 460 * scale)
        let item = PreviewSyncGeometryItem(
            pageIndex: 0,
            text: "射",
            x: 100,
            y: 60,
            size: 20,
            scaleX: 1.0,
            file: "main.ctex",
            line: 5,
            charIndex: 3
        )
        let pdfRect = PreviewPDFCoordinator.sceneRectToPDFRect(item: item, pageBounds: pageBounds)
        XCTAssertEqual(pdfRect.midX, 100 * scale, accuracy: 0.5)
        XCTAssertEqual(pdfRect.midY, pageBounds.height - 60 * scale, accuracy: 0.5)

        let rectsByPage = PreviewPDFCoordinator.highlightRects(
            for: [PreviewSyncTarget(file: "main.ctex", line: 5, charIndex: 3)],
            activeFile: "main.ctex",
            geometry: [item],
            pageBoundsByIndex: [0: pageBounds]
        )
        XCTAssertEqual(rectsByPage[0]?.count, 1)

        let hits = PreviewPDFCoordinator.nearestSyncTargets(
            atPDFPoint: NSPoint(x: 100 * scale + 1, y: pageBounds.height - 60 * scale - 1),
            onPageIndex: 0,
            pageBounds: pageBounds,
            geometry: [item]
        )
        XCTAssertEqual(hits.first?.line, 5)
        XCTAssertEqual(hits.first?.charIndex, 3)
        XCTAssertEqual(hits.first?.file, "main.ctex")
    }

    func testPDFPreviewDualColumnSubcolumnSelection() throws {
        let scale = PreviewPDFCoordinator.pdfPointsPerScenePixel
        let pageBounds = CGRect(x: 0, y: 0, width: 646 * scale, height: 460 * scale)
        // Simulated 雙行夾注 in vertical-rl reading order:
        // right subcolumn (x = 206) top-to-bottom, followed by left subcolumn (x = 194) top-to-bottom.
        let geometry: [PreviewSyncGeometryItem] = [
            PreviewSyncGeometryItem(pageIndex: 0, text: "右", x: 206, y: 100, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 1),
            PreviewSyncGeometryItem(pageIndex: 0, text: "行", x: 206, y: 112, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 2),
            PreviewSyncGeometryItem(pageIndex: 0, text: "注", x: 206, y: 124, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 3),
            PreviewSyncGeometryItem(pageIndex: 0, text: "左", x: 194, y: 100, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 4),
            PreviewSyncGeometryItem(pageIndex: 0, text: "行", x: 194, y: 112, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 5),
            PreviewSyncGeometryItem(pageIndex: 0, text: "文", x: 194, y: 124, size: 12, scaleX: 0.9, file: "main.ctex", line: 10, charIndex: 6),
        ]

        // Drag strictly inside right subcolumn -> selects only "右行注"
        let rightStart = try XCTUnwrap(PreviewPDFCoordinator.nearestGeometryIndex(
            atPDFPoint: NSPoint(x: 206 * scale, y: pageBounds.height - 100 * scale),
            onPageIndex: 0,
            pageBounds: pageBounds,
            geometry: geometry
        ))
        let rightEnd = try XCTUnwrap(PreviewPDFCoordinator.nearestGeometryIndex(
            atPDFPoint: NSPoint(x: 206 * scale, y: pageBounds.height - 124 * scale),
            onPageIndex: 0,
            pageBounds: pageBounds,
            geometry: geometry
        ))
        XCTAssertEqual(rightStart, 0)
        XCTAssertEqual(rightEnd, 2)
        XCTAssertEqual(PreviewPDFCoordinator.selectedText(for: rightStart...rightEnd, in: geometry), "右行注")

        // Drag strictly inside left subcolumn -> selects only "左行文"
        let leftStart = try XCTUnwrap(PreviewPDFCoordinator.nearestGeometryIndex(
            atPDFPoint: NSPoint(x: 194 * scale, y: pageBounds.height - 100 * scale),
            onPageIndex: 0,
            pageBounds: pageBounds,
            geometry: geometry
        ))
        let leftEnd = try XCTUnwrap(PreviewPDFCoordinator.nearestGeometryIndex(
            atPDFPoint: NSPoint(x: 194 * scale, y: pageBounds.height - 124 * scale),
            onPageIndex: 0,
            pageBounds: pageBounds,
            geometry: geometry
        ))
        XCTAssertEqual(leftStart, 3)
        XCTAssertEqual(leftEnd, 5)
        XCTAssertEqual(PreviewPDFCoordinator.selectedText(for: leftStart...leftEnd, in: geometry), "左行文")

        // Grouped rects across both subcolumns stay as 2 separate vertical column pills (not merged horizontally).
        let grouped = PreviewPDFCoordinator.groupedPDFRects(
            for: geometry,
            pageBoundsByIndex: [0: pageBounds]
        )
        XCTAssertEqual(grouped[0]?.count, 2)
    }

    func testPreviewTogglePreservesEditorTopLineScrollAnchor() async throws {
        let previousWrap = AppSettings.shared.editorLineWrap
        defer { AppSettings.shared.editorLineWrap = previousWrap }
        AppSettings.shared.editorLineWrap = true

        // Build a long wrapped document so widening/narrowing the editor reflows many lines.
        let paragraph = "射之道，必先正其身，然後發矢。正身之道，在乎心平氣和，目注於的，手無偏倚，足踏實地，是以百發而百中。"
        let longText = (1...80).map { "第\($0)段：\(paragraph)\(paragraph)" }.joined(separator: "\n")
        let f1 = try writeFile("wrapped.ctex", content: longText)

        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.setFrame(NSRect(x: 100, y: 100, width: 1200, height: 760), display: true)
        wc.showWindow(nil)
        window.makeKeyAndOrderFront(nil)

        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)
        try? await Task.sleep(nanoseconds: 150_000_000)

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        let editorVC = splitVC.textEditorViewController.editorTextViewController
        let scrollView = try XCTUnwrap(editorVC.scrollView)
        let textView = try XCTUnwrap(editorVC.textView)
        let layoutManager = try XCTUnwrap(textView.layoutManager)
        layoutManager.ensureLayout(for: textView.textContainer!)

        // Scroll to a mid-document line cut in half (offsetInLine ~= 50% of line height).
        let midChar = (longText as NSString).length / 3
        let midGlyph = layoutManager.glyphIndexForCharacter(at: midChar)
        let lineRect = layoutManager.lineFragmentRect(forGlyphAt: midGlyph, effectiveRange: nil, withoutAdditionalLayout: false)
        let halfCutY = textView.textContainerOrigin.y + lineRect.minY + lineRect.height * 0.5 - scrollView.contentInsets.top
        scrollView.contentView.setBoundsOrigin(NSPoint(x: 0, y: halfCutY))
        scrollView.reflectScrolledClipView(scrollView.contentView)

        let beforeAnchor = try XCTUnwrap(editorVC.captureTopScrollAnchor())
        XCTAssertFalse(beforeAnchor.isAtTop)
        XCTAssertEqual(beforeAnchor.offsetInLine, lineRect.height * 0.5, accuracy: 1.5)

        func logicalLineNumber(forUTF16Index index: Int) -> Int {
            let ns = longText as NSString
            let clamped = max(0, min(index, ns.length))
            return ns.substring(to: clamped).components(separatedBy: "\n").count
        }

        let beforeLine = logicalLineNumber(forUTF16Index: beforeAnchor.characterIndex)

        // Hide Preview -> editor widens significantly, same logical line & half-line cut must stay locked.
        splitVC.togglePreview(nil)
        XCTAssertTrue(splitVC.previewItem.isCollapsed)
        let afterHideAnchor = try XCTUnwrap(editorVC.captureTopScrollAnchor())
        XCTAssertEqual(logicalLineNumber(forUTF16Index: afterHideAnchor.characterIndex), beforeLine)
        XCTAssertEqual(afterHideAnchor.offsetInLine, beforeAnchor.offsetInLine, accuracy: 1.5)

        // Unhide Preview -> editor narrows back, same logical line & half-line cut must stay locked.
        splitVC.togglePreview(nil)
        XCTAssertFalse(splitVC.previewItem.isCollapsed)
        let afterRestoreAnchor = try XCTUnwrap(editorVC.captureTopScrollAnchor())
        XCTAssertEqual(logicalLineNumber(forUTF16Index: afterRestoreAnchor.characterIndex), beforeLine)
        XCTAssertEqual(afterRestoreAnchor.offsetInLine, beforeAnchor.offsetInLine, accuracy: 1.5)
    }

    func testWoodblockPDFViewDisablesTwoPageDisplayModes() throws {
        let pdfView = WoodblockPDFView(frame: NSRect(x: 0, y: 0, width: 400, height: 600))
        let img = NSImage(size: NSSize(width: 400, height: 500), flipped: false) { rect in
            NSColor.white.setFill()
            rect.fill()
            return true
        }
        let pdfDoc = PDFDocument()
        pdfDoc.insert(try XCTUnwrap(PDFPage(image: img)), at: 0)
        pdfDoc.insert(try XCTUnwrap(PDFPage(image: img)), at: 1)
        pdfView.document = pdfDoc

        pdfView.displayMode = .twoUp
        XCTAssertEqual(pdfView.displayMode, .singlePage)
        pdfView.displayMode = .twoUpContinuous
        XCTAssertEqual(pdfView.displayMode, .singlePageContinuous)

        let event = try XCTUnwrap(NSEvent.mouseEvent(
            with: .rightMouseDown,
            location: NSPoint(x: 100, y: 100),
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        ))
        let menu = try XCTUnwrap(pdfView.menu(for: event))
        let actions = Set(menu.items.compactMap(\.action))
        XCTAssertFalse(actions.contains(Selector(("_setDoublePage:"))))
        XCTAssertFalse(actions.contains(Selector(("_setDoublePageScrolling:"))))
        XCTAssertTrue(menu.items.contains { $0.title == "Go to Source" })
        XCTAssertTrue(actions.contains(Selector(("_setSinglePage:"))))
        XCTAssertTrue(actions.contains(Selector(("_setSinglePageScrolling:"))))
    }

    func testPDFPreviewHighestHighlightRectPicksTopmostColumnOnEarliestPage() throws {
        // Column 1 near bottom (maxY = 120), Column 2 near top (maxY = 310) on page 0; plus a rect on page 1.
        let lowerCol = CGRect(x: 300, y: 60, width: 18, height: 60)   // maxY = 120
        let higherCol = CGRect(x: 270, y: 230, width: 18, height: 80) // maxY = 310
        let nextPageRect = CGRect(x: 400, y: 300, width: 18, height: 90)

        let highest = try XCTUnwrap(PreviewPDFCoordinator.highestHighlightRect(in: [
            1: [nextPageRect],
            0: [lowerCol, higherCol]
        ]))
        XCTAssertEqual(highest.pageIndex, 0)
        XCTAssertEqual(highest.rect, higherCol)
    }

    func testTabAndToolsBarDividersUseNativeSeparatorBoxes() {
        let root = URL(fileURLWithPath: "/tmp/tab-dividers-test", isDirectory: true)
        let state = CtexDocumentState()
        state.projectRootURL = root
        let b1 = EditorBuffer(url: root.appendingPathComponent("a.ctex"), content: "A")
        let b2 = EditorBuffer(url: root.appendingPathComponent("b.ctex"), content: "B")
        let b3 = EditorBuffer(url: root.appendingPathComponent("c.ctex"), content: "C")
        state.openBuffers = [b1, b2, b3]
        state.activeBufferID = b1.id

        func separatorBoxes(in view: NSView) -> [NSBox] {
            var boxes: [NSBox] = []
            if let box = view as? NSBox, box.boxType == .separator {
                boxes.append(box)
            }
            for sub in view.subviews {
                boxes.append(contentsOf: separatorBoxes(in: sub))
            }
            return boxes
        }

        let compactBar = EditorTabBarView(state: state, style: .compactToolbar)
        // Compact pill track uses crisp 1pt hairline views between inactive tabs (no NSBox chrome).
        XCTAssertEqual(separatorBoxes(in: compactBar).count, 0)
        XCTAssertEqual(compactBar.tabScrollView.horizontalScrollElasticity, .allowed)

        let standardBar = EditorTabBarView(state: state, style: .standard)
        // Standard pill track keeps the native NSBox(.separator) before the trailing Tab Actions button (1).
        XCTAssertEqual(separatorBoxes(in: standardBar).count, 1)
        XCTAssertEqual(standardBar.tabScrollView.horizontalScrollElasticity, .allowed)

        let toolsBar = EditorToolsBarView(
            onInsertSnippet: { _, _ in },
            onWrapSelection: { _, _ in },
            onToggleComment: {},
            svgFilesProvider: { [] },
            configuredFontsProvider: { [:] },
            onSelectFont: { _ in }
        )
        // 2 group dividers + 1 trailing tab-actions divider = 3 (plus 1 bottom divider on < macOS 26).
        XCTAssertGreaterThanOrEqual(separatorBoxes(in: toolsBar).count, 3)
    }
}
