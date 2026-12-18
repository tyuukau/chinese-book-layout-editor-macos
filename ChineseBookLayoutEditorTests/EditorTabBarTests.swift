import AppKit
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class EditorTabBarTests: XCTestCase {
    private var tempDir: URL!

    override func setUp() async throws {
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("EditorTabBarTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        if let tempDir {
            try? FileManager.default.removeItem(at: tempDir)
        }
    }

    private func makeDocumentWithBuffers(names: [String]) throws -> CtexDocument {
        let doc = CtexDocument()
        doc.state.setProjectRoot(tempDir)
        for name in names {
            let url = tempDir.appendingPathComponent(name)
            try Data("\\section{\(name)}\n".utf8).write(to: url)
            try doc.switchToProjectFile(at: url)
        }
        return doc
    }

    func testActiveTabUsesLiquidGlassOnly() throws {
        let doc = try makeDocumentWithBuffers(names: ["first.ctex", "second.ctex", "third.ctex"])

        let compactBar = EditorTabBarView(state: doc.state, style: .compactToolbar)
        compactBar.frame = NSRect(x: 0, y: 0, width: 320, height: EditorTabBarView.compactHeight)
        compactBar.layoutSubtreeIfNeeded()

        if #available(macOS 26.0, *) {
            XCTAssertTrue(compactBar.activeTabUsesGlassEffect)
            XCTAssertEqual(compactBar.inactiveTabUsesGlassEffectCount, 0)
        } else {
            XCTAssertFalse(compactBar.activeTabUsesGlassEffect)
        }

        // Verify the tab strip laid out with non-zero document width (NSGlassEffectView.contentView sizing).
        let docWidth = compactBar.tabScrollView.documentView?.frame.width ?? 0
        XCTAssertGreaterThan(docWidth, 120)

        let standardBar = EditorTabBarView(state: doc.state, style: .standard)
        standardBar.frame = NSRect(x: 0, y: 0, width: 320, height: EditorTabBarView.height)
        standardBar.layoutSubtreeIfNeeded()
        if #available(macOS 26.0, *) {
            XCTAssertTrue(standardBar.activeTabUsesGlassEffect)
            XCTAssertEqual(standardBar.inactiveTabUsesGlassEffectCount, 0)
        } else {
            XCTAssertFalse(standardBar.activeTabUsesGlassEffect)
            XCTAssertEqual(standardBar.inactiveTabUsesGlassEffectCount, 0)
        }
    }

    func testRoundedDividerAndInnerSquarePillGeometry() throws {
        let doc = try makeDocumentWithBuffers(names: ["a.ctex", "b.ctex"])

        for style in [EditorTabBarStyle.standard, .compactToolbar] {
            let height = style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
            let bar = EditorTabBarView(state: doc.state, style: style)
            bar.frame = NSRect(x: 0, y: 0, width: 420, height: height)
            bar.layoutSubtreeIfNeeded()

            XCTAssertEqual(bar.activeTabDividerTopCornerRadius, 8, accuracy: 0.5)
            XCTAssertEqual(bar.activeTabDividerFootCornerRadius, 6, accuracy: 0.5)
            XCTAssertEqual(bar.activeTabCornerRadius, 6, accuracy: 0.5)
            XCTAssertEqual(bar.tabScrollView.frame.height, 28, accuracy: 0.5)
            if style == .compactToolbar {
                XCTAssertEqual(bar.tabScrollView.frame.midY, 20, accuracy: 0.5, "Compact tab strip must center vertically in 40pt titlebar")
            } else {
                XCTAssertEqual(bar.tabScrollView.frame.minY, 0, accuracy: 0.5, "Standard tab strip must sit flush at bottom")
            }

            let dividerRange = try XCTUnwrap(bar.activeTabDividerRangeInBar)
            XCTAssertGreaterThan(dividerRange.upperBound - dividerRange.lowerBound, 40)

            if #available(macOS 26.0, *), let glassFrame = bar.activeTabGlassFrameInBar {
                XCTAssertGreaterThan(glassFrame.minX, dividerRange.lowerBound, "Inner pill must sit inside leading divider (\(style))")
                XCTAssertLessThan(glassFrame.maxX, dividerRange.upperBound, "Inner pill must sit inside trailing divider (\(style))")
                if style == .compactToolbar {
                    XCTAssertEqual(glassFrame.midY, 20, accuracy: 1.0, "Compact active pill should center vertically in 40pt titlebar")
                }
            }
        }
    }

    func testScrollReconcilesHoverSoAtMostOneTabIsHighlighted() throws {
        let names = [
            "chapter_01_intro.ctex",
            "chapter_02_body.ctex",
            "chapter_03_notes.ctex",
            "chapter_04_appendix.ctex",
            "chapter_05_index.ctex",
            "chapter_06_colophon.ctex"
        ]
        let doc = try makeDocumentWithBuffers(names: names)
        // Activate the first buffer so tabs 2..6 are inactive.
        let firstURL = tempDir.appendingPathComponent(names[0])
        try doc.switchToProjectFile(at: firstURL)

        for style in [EditorTabBarStyle.standard, .compactToolbar] {
            let height = style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
            let tabBar = EditorTabBarView(state: doc.state, style: style)
            tabBar.frame = NSRect(x: 0, y: 0, width: 220, height: height)
            tabBar.layoutSubtreeIfNeeded()

            let fixedPointer = NSPoint(x: 150, y: height / 2)
            tabBar.reconcileHover(forPointInBar: fixedPointer)
            let beforeScroll = tabBar.hoveredTabBufferIDs
            XCTAssertEqual(beforeScroll.count, 1, "Expected exactly one hovered tab before scroll (\(style))")

            // Simulate horizontal scrolling while the pointer stays fixed.
            tabBar.tabScrollView.contentView.setBoundsOrigin(NSPoint(x: 220, y: 0))
            tabBar.tabScrollView.reflectScrolledClipView(tabBar.tabScrollView.contentView)
            tabBar.reconcileHover(forPointInBar: fixedPointer)

            let afterScroll = tabBar.hoveredTabBufferIDs
            XCTAssertEqual(afterScroll.count, 1, "Expected at most one hovered tab after scroll (\(style))")
            XCTAssertNotEqual(afterScroll, beforeScroll, "Expected hover to transfer to the newly underlying tab (\(style))")

            // Moving pointer outside clears all hover highlights.
            tabBar.reconcileHover(forPointInBar: NSPoint(x: -10, y: height / 2))
            XCTAssertTrue(tabBar.hoveredTabBufferIDs.isEmpty, "Expected no hovered tabs when pointer exits (\(style))")
        }
    }

    func testActiveGlassStaysClampedWithinScrollBoundsAndHidesWhenOffscreen() throws {
        guard #available(macOS 26.0, *) else { return }

        let names = [
            "chapter_01_intro.ctex",
            "chapter_02_body.ctex",
            "chapter_03_notes.ctex",
            "chapter_04_appendix.ctex"
        ]
        let doc = try makeDocumentWithBuffers(names: names)
        // Activate the last tab, then scroll back to x = 0 so the active tab is past the trailing edge.
        let lastURL = tempDir.appendingPathComponent(names[3])
        try doc.switchToProjectFile(at: lastURL)

        for style in [EditorTabBarStyle.compactToolbar, .standard] {
            let height = style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
            let tabBar = EditorTabBarView(state: doc.state, style: style)
            tabBar.frame = NSRect(x: 0, y: 0, width: 220, height: height)
            tabBar.layoutSubtreeIfNeeded()

            // Scroll to the far left so the active (4th) tab is completely past the right edge of scrollView.
            tabBar.tabScrollView.contentView.setBoundsOrigin(.zero)
            tabBar.tabScrollView.reflectScrolledClipView(tabBar.tabScrollView.contentView)
            tabBar.layoutSubtreeIfNeeded()
            XCTAssertNil(tabBar.activeTabGlassFrameInBar, "Offscreen active glass pill should be hidden (\(style))")

            // Scroll so the active tab is partially visible on the right edge.
            let scrollFrameInBar = tabBar.tabScrollView.convert(tabBar.tabScrollView.bounds, to: tabBar)
            let docWidth = tabBar.tabScrollView.documentView?.frame.width ?? 0
            let partialScrollX = max(0, docWidth - scrollFrameInBar.width - 40)
            tabBar.tabScrollView.contentView.setBoundsOrigin(NSPoint(x: partialScrollX, y: 0))
            tabBar.tabScrollView.reflectScrolledClipView(tabBar.tabScrollView.contentView)
            tabBar.layoutSubtreeIfNeeded()

            if let glassFrame = tabBar.activeTabGlassFrameInBar {
                XCTAssertLessThanOrEqual(
                    glassFrame.maxX,
                    scrollFrameInBar.maxX + 0.5,
                    "Partially visible glass pill must not overflow past scrollView trailing edge (\(style))"
                )
                XCTAssertGreaterThanOrEqual(
                    glassFrame.minX,
                    scrollFrameInBar.minX - 0.5,
                    "Partially visible glass pill must not overflow past scrollView leading edge (\(style))"
                )
            } else {
                XCTFail("Expected partially visible active glass pill to be visible (\(style))")
            }
        }
    }

    func testOverflowFadeMaskTracksLeadingAndTrailingScrollOverflow() throws {
        // Case 1: No overflow -> no mask on either edge.
        let shortDoc = try makeDocumentWithBuffers(names: ["a.ctex", "b.ctex"])
        for style in [EditorTabBarStyle.standard, .compactToolbar] {
            let height = style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
            let bar = EditorTabBarView(state: shortDoc.state, style: style)
            bar.frame = NSRect(x: 0, y: 0, width: 500, height: height)
            bar.layoutSubtreeIfNeeded()
            XCTAssertFalse(bar.hasLeadingOverflowFade)
            XCTAssertFalse(bar.hasTrailingOverflowFade)
            XCTAssertNil(bar.tabScrollView.layer?.mask)
        }

        // Case 2: Overflowing tabs -> fade tracks start, middle, and end scroll positions.
        let names = [
            "chapter_01_intro.ctex",
            "chapter_02_body.ctex",
            "chapter_03_notes.ctex",
            "chapter_04_appendix.ctex",
            "chapter_05_index.ctex"
        ]
        let longDoc = try makeDocumentWithBuffers(names: names)
        let firstURL = tempDir.appendingPathComponent(names[0])
        try longDoc.switchToProjectFile(at: firstURL)

        for style in [EditorTabBarStyle.standard, .compactToolbar] {
            let height = style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
            let bar = EditorTabBarView(state: longDoc.state, style: style)
            bar.frame = NSRect(x: 0, y: 0, width: 220, height: height)
            bar.layoutSubtreeIfNeeded()

            // At leading edge: trailing fade only.
            bar.tabScrollView.contentView.setBoundsOrigin(.zero)
            bar.tabScrollView.reflectScrolledClipView(bar.tabScrollView.contentView)
            bar.layoutSubtreeIfNeeded()
            XCTAssertFalse(bar.hasLeadingOverflowFade, "No leading fade at x=0 (\(style))")
            XCTAssertTrue(bar.hasTrailingOverflowFade, "Expected trailing fade at x=0 (\(style))")
            XCTAssertNotNil(bar.tabScrollView.layer?.mask)

            // In the middle: both leading and trailing fades.
            let docWidth = bar.tabScrollView.documentView?.frame.width ?? 0
            let scrollWidth = bar.tabScrollView.bounds.width
            let maxScrollX = max(0, docWidth - scrollWidth)
            XCTAssertGreaterThan(maxScrollX, 60)

            bar.tabScrollView.contentView.setBoundsOrigin(NSPoint(x: maxScrollX / 2, y: 0))
            bar.tabScrollView.reflectScrolledClipView(bar.tabScrollView.contentView)
            bar.layoutSubtreeIfNeeded()
            XCTAssertTrue(bar.hasLeadingOverflowFade, "Expected leading fade in middle (\(style))")
            XCTAssertTrue(bar.hasTrailingOverflowFade, "Expected trailing fade in middle (\(style))")

            // At trailing end: leading fade only.
            bar.tabScrollView.contentView.setBoundsOrigin(NSPoint(x: maxScrollX, y: 0))
            bar.tabScrollView.reflectScrolledClipView(bar.tabScrollView.contentView)
            bar.layoutSubtreeIfNeeded()
            XCTAssertTrue(bar.hasLeadingOverflowFade, "Expected leading fade at end (\(style))")
            XCTAssertFalse(bar.hasTrailingOverflowFade, "No trailing fade at end (\(style))")
        }
    }

    func testOpeningOverflowingTabScrollsToTrailingDeadEnd() async throws {
        let names = [
            "chapter_01_intro.ctex",
            "chapter_02_body.ctex",
            "chapter_03_notes.ctex",
            "chapter_04_appendix.ctex"
        ]
        let doc = try makeDocumentWithBuffers(names: Array(names.prefix(3)))
        let bar = EditorTabBarView(state: doc.state, style: .compactToolbar)
        bar.frame = NSRect(x: 0, y: 0, width: 220, height: EditorTabBarView.compactHeight)
        bar.layoutSubtreeIfNeeded()

        // Open a 4th tab that overflows the 220pt bar; it should scroll all the way to the right dead end.
        let fourthURL = tempDir.appendingPathComponent(names[3])
        try Data("\\section{4}\n".utf8).write(to: fourthURL)
        try doc.switchToProjectFile(at: fourthURL)

        // Wait for the state observation rebuild and 0.15s scroll animation to complete.
        for _ in 0..<20 {
            try await Task.sleep(nanoseconds: 50_000_000)
            bar.layoutSubtreeIfNeeded()
            let docWidth = bar.tabScrollView.documentView?.frame.width ?? 0
            let visible = bar.tabScrollView.documentVisibleRect
            let maxScrollX = max(0, docWidth - visible.width)
            if maxScrollX > 40, abs(visible.minX - maxScrollX) <= 1.0 {
                break
            }
        }

        let docWidth = bar.tabScrollView.documentView?.frame.width ?? 0
        let visible = bar.tabScrollView.documentVisibleRect
        let maxScrollX = max(0, docWidth - visible.width)
        XCTAssertGreaterThan(maxScrollX, 40)
        XCTAssertEqual(visible.minX, maxScrollX, accuracy: 1.0, "Overflowing new tab should scroll all the way to the right dead end")
        XCTAssertTrue(bar.hasLeadingOverflowFade)
        XCTAssertFalse(bar.hasTrailingOverflowFade)
    }

    func testDirectHorizontalDragReordersUnequalWidthTabsWithoutPingPongOrRebuild() throws {
        let names = [
            "a.ctex",
            "very_long_chapter_title_01.ctex",
            "b.ctex"
        ]
        let doc = try makeDocumentWithBuffers(names: names)
        let idA = doc.state.openBuffers[0].id
        let idLong = doc.state.openBuffers[1].id
        let idB = doc.state.openBuffers[2].id

        var actions = EditorTabBarActions()
        actions.onReorder = { sourceID, targetID in
            doc.state.moveBuffer(id: sourceID, toID: targetID)
        }

        let bar = EditorTabBarView(state: doc.state, actions: actions, style: .compactToolbar)
        bar.frame = NSRect(x: 0, y: 0, width: 500, height: EditorTabBarView.compactHeight)
        bar.layoutSubtreeIfNeeded()

        let initialViewIDs = bar.tabViewObjectIdentifiers
        XCTAssertEqual(initialViewIDs.count, 3)

        // Begin dragging short tab "a.ctex" to the right across the wide middle tab.
        bar.beginDragForTesting(bufferID: idA, grabOffsetX: 10)
        XCTAssertTrue(bar.isDraggingTab)

        // Drag past the midpoint of the wide tab (~220pt in stack), then nudge 2pt back (must not ping-pong).
        bar.updateDragForTesting(toXInStack: 220)
        bar.updateDragForTesting(toXInStack: 218)

        // Verify the actual NSView frame moved along with the pointer (so NSGlassEffectView + text move too).
        let draggedFrame = try XCTUnwrap(bar.tabFrameInContainer(for: idA))
        XCTAssertEqual(draggedFrame.minX, 208, accuracy: 1.0)
        let displacedLongFrame = try XCTUnwrap(bar.tabFrameInContainer(for: idLong))
        XCTAssertEqual(displacedLongFrame.minX, 0, accuracy: 1.0)

        // During drag, views must NOT be destroyed and recreated.
        XCTAssertEqual(bar.tabViewObjectIdentifiers, initialViewIDs)

        // Release drag: commits reorder cleanly.
        bar.endDragForTesting()
        XCTAssertFalse(bar.isDraggingTab)
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [idLong, idA, idB])

        // Wide tab must be able to move all the way past narrower trailing tabs to the last slot.
        bar.beginDragForTesting(bufferID: idLong, grabOffsetX: 20)
        bar.updateDragForTesting(toXInStack: 500)
        bar.endDragForTesting()
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [idA, idB, idLong])

        // Wide tab must also be able to move all the way before narrower leading tabs to the first slot.
        bar.beginDragForTesting(bufferID: idLong, grabOffsetX: 20)
        bar.updateDragForTesting(toXInStack: 0)
        bar.endDragForTesting()
        XCTAssertEqual(doc.state.openBuffers.map(\.id), [idLong, idA, idB])
    }
}
