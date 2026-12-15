import AppKit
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
        XCTAssertTrue(compactToolbar.items.contains { $0.itemIdentifier.rawValue == "tabActions" })
        let immovable = wc.toolbarImmovableItemIdentifiers(compactToolbar)
        XCTAssertTrue(immovable.contains(.sidebarTrackingSeparator))
        XCTAssertTrue(immovable.contains(NSToolbarItem.Identifier("editorTabs")))
        XCTAssertTrue(immovable.contains(NSToolbarItem.Identifier("tabActions")))
        XCTAssertTrue(immovable.contains(.inspectorTrackingSeparator))
        if let sidebarIdx = compactToolbar.items.firstIndex(where: { $0.itemIdentifier == .sidebarTrackingSeparator }),
           let previewIdx = compactToolbar.items.firstIndex(where: { $0.itemIdentifier == .inspectorTrackingSeparator }) {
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

        let f1 = try writeFile("main.ctex", content: "\\section{序}\n射之道，必先正其身，然後發矢。")
        let doc = CtexDocument()
        let wc = DocumentWindowController(document: doc)
        let window = try XCTUnwrap(wc.window)
        window.setFrame(NSRect(x: 100, y: 100, width: 1200, height: 760), display: true)
        wc.showWindow(nil)
        window.makeKeyAndOrderFront(nil)
        doc.state.setProjectRoot(tempDir)
        try doc.switchToProjectFile(at: f1)

        let splitVC = try XCTUnwrap(window.contentViewController as? MainSplitViewController)
        XCTAssertEqual(splitVC.previewItem.behavior, .inspector)
        XCTAssertTrue(
            splitVC.previewViewController.view.subviews.contains { $0 === splitVC.previewViewController.webView },
            "PreviewViewController should host ZoomablePreviewWebView directly as a subview without an NSHostingView wrapper"
        )
        for _ in 0..<20 {
            if doc.state.hasPreviewPages { break }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        try? await Task.sleep(nanoseconds: 250_000_000)

        func assertNoFallbackScrollPockets(_ context: String) {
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
                let hasFallbackPocket = bg.subviews.contains { NSStringFromClass(type(of: $0)) == "NSScrollPocket" }
                XCTAssertFalse(
                    hasFallbackPocket,
                    "Titlebar background should not carry a detached fallback NSScrollPocket (\(context))"
                )
            }
        }

        for style in [WindowToolbarStyle.unified, .unifiedCompact] {
            AppSettings.shared.windowToolbarStyle = style
            try? await Task.sleep(nanoseconds: 200_000_000)
            assertNoFallbackScrollPockets("\(style.rawValue) - all visible")

            splitVC.togglePreview(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertTrue(splitVC.previewItem.isCollapsed)
            assertNoFallbackScrollPockets("\(style.rawValue) - preview collapsed")

            splitVC.togglePreview(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertFalse(splitVC.previewItem.isCollapsed)
            assertNoFallbackScrollPockets("\(style.rawValue) - preview restored")

            let previewInset = splitVC.previewViewController.view.safeAreaInsets.top
            XCTAssertEqual(doc.state.previewTopSafeAreaInset, previewInset, accuracy: 0.5)

            splitVC.toggleSidebar(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertTrue(splitVC.sidebarItem.isCollapsed)
            assertNoFallbackScrollPockets("\(style.rawValue) - sidebar collapsed")

            splitVC.toggleSidebar(nil)
            try? await Task.sleep(nanoseconds: 400_000_000)
            XCTAssertFalse(splitVC.sidebarItem.isCollapsed)
            assertNoFallbackScrollPockets("\(style.rawValue) - sidebar restored")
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
        let tabActionsItem = try XCTUnwrap(toolbar.items.first { $0.itemIdentifier.rawValue == "tabActions" })
        XCTAssertEqual(tabActionsItem.visibilityPriority, .high)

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
        XCTAssertTrue(visibleIDs.contains("tabActions"))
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
        XCTAssertEqual(splitVC.previewItem.behavior, .inspector)
        XCTAssertTrue(splitVC.previewItem.allowsFullHeightLayout)
        XCTAssertEqual(previewVC.webView.frame.height, previewVC.view.bounds.height, accuracy: 0.5)

        if #available(macOS 26.0, *) {
            XCTAssertEqual(previewVC.webView.obscuredContentInsets.top, 0, accuracy: 0.5)
        }

        let html = PreviewWebViewCoordinator.buildHTML(
            pages: [],
            syncGeometry: [],
            fontFaceCSS: "",
            highlightFillCSS: "rgba(255, 200, 0, 0.3)",
            highlightOutlineCSS: "rgba(255, 160, 0, 0.8)",
            zoom: 1.0,
            topInset: 94.0
        )
        XCTAssertTrue(
            html.contains("--preview-top-inset: 94.0px;"),
            "Preview HTML should drive top resting clearance via CSS --preview-top-inset"
        )
        XCTAssertTrue(
            html.contains("class=\"preview-scroll-glass\"") && html.contains("-webkit-backdrop-filter: blur("),
            "Preview HTML should include the in-WebView frosted backdrop-filter scroll-glass overlay"
        )
    }
}
