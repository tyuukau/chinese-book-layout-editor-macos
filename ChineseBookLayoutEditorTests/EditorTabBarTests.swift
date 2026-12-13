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

    func testCompactToolbarUsesLiquidGlassOnActiveTabOnly() throws {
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
        XCTAssertFalse(standardBar.activeTabUsesGlassEffect)
        XCTAssertEqual(standardBar.inactiveTabUsesGlassEffectCount, 0)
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

    func testCompactActiveGlassStaysClampedWithinScrollBoundsAndHidesWhenOffscreen() throws {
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

        let tabBar = EditorTabBarView(state: doc.state, style: .compactToolbar)
        tabBar.frame = NSRect(x: 0, y: 0, width: 200, height: EditorTabBarView.compactHeight)
        tabBar.layoutSubtreeIfNeeded()

        // Scroll to the far left so the active (4th) tab is completely past the right edge of scrollView.
        tabBar.tabScrollView.contentView.setBoundsOrigin(.zero)
        tabBar.tabScrollView.reflectScrolledClipView(tabBar.tabScrollView.contentView)
        tabBar.layoutSubtreeIfNeeded()
        XCTAssertNil(tabBar.activeTabGlassFrameInBar, "Offscreen active glass pill should be hidden")

        // Scroll so the active tab is partially visible on the right edge.
        let docWidth = tabBar.tabScrollView.documentView?.frame.width ?? 0
        let partialScrollX = max(0, docWidth - 200 - 40)
        tabBar.tabScrollView.contentView.setBoundsOrigin(NSPoint(x: partialScrollX, y: 0))
        tabBar.tabScrollView.reflectScrolledClipView(tabBar.tabScrollView.contentView)
        tabBar.layoutSubtreeIfNeeded()

        if let glassFrame = tabBar.activeTabGlassFrameInBar {
            XCTAssertLessThanOrEqual(
                glassFrame.maxX,
                tabBar.tabScrollView.frame.maxX + 0.5,
                "Partially visible glass pill must not overflow past scrollView trailing edge"
            )
            XCTAssertGreaterThanOrEqual(
                glassFrame.minX,
                tabBar.tabScrollView.frame.minX - 0.5,
                "Partially visible glass pill must not overflow past scrollView leading edge"
            )
        } else {
            XCTFail("Expected partially visible active glass pill to be visible")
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
}
