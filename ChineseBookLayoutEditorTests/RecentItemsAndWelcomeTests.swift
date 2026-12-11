import AppKit
import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class RecentItemsAndWelcomeTests: XCTestCase {
    private var tempDir: URL!
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUpWithError() throws {
        try super.setUpWithError()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("WoodblockRecentTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)

        suiteName = "com.tyuukau.woodblock.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDownWithError() throws {
        if let suiteName {
            UserDefaults.standard.removePersistentDomain(forName: suiteName)
        }
        if let tempDir {
            try? FileManager.default.removeItem(at: tempDir)
        }
        try super.tearDownWithError()
    }

    func testRecentItemsStoreDeduplicationOrderingCapAndPersistence() throws {
        let folderA = tempDir.appendingPathComponent("BookA", isDirectory: true)
        let folderB = tempDir.appendingPathComponent("BookB", isDirectory: true)
        let folderC = tempDir.appendingPathComponent("BookC", isDirectory: true)
        let file1 = tempDir.appendingPathComponent("a.ctex")
        let file2 = tempDir.appendingPathComponent("b.ctex")

        for folder in [folderA, folderB, folderC] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        try "".write(to: file1, atomically: true, encoding: .utf8)
        try "".write(to: file2, atomically: true, encoding: .utf8)

        let store = RecentItemsStore(userDefaults: defaults, maxItems: 2)
        store.recordFolder(folderA)
        store.recordFolder(folderB)
        store.recordFolder(folderA) // Moves A back to top
        XCTAssertEqual(
            store.recentFolders,
            [ProjectFileService.canonicalURL(folderA), ProjectFileService.canonicalURL(folderB)]
        )

        store.recordFolder(folderC) // Caps at 2 -> [C, A]
        XCTAssertEqual(
            store.recentFolders,
            [ProjectFileService.canonicalURL(folderC), ProjectFileService.canonicalURL(folderA)]
        )

        store.recordFile(file1)
        store.recordFile(file2)
        XCTAssertEqual(
            store.recentFiles,
            [ProjectFileService.canonicalURL(file2), ProjectFileService.canonicalURL(file1)]
        )

        // Reload from same UserDefaults suite
        let reloaded = RecentItemsStore(userDefaults: defaults, maxItems: 2)
        XCTAssertEqual(reloaded.recentFolders, store.recentFolders)
        XCTAssertEqual(reloaded.recentFiles, store.recentFiles)

        reloaded.removeFolder(folderC)
        XCTAssertEqual(reloaded.recentFolders, [ProjectFileService.canonicalURL(folderA)])

        reloaded.clearAll()
        XCTAssertTrue(reloaded.recentFolders.isEmpty)
        XCTAssertTrue(reloaded.recentFiles.isEmpty)
    }

    func testRecentItemsStoreFiltersAndPrunesMissingPaths() throws {
        let folder = tempDir.appendingPathComponent("TempBook", isDirectory: true)
        let file = tempDir.appendingPathComponent("temp.ctex")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try "".write(to: file, atomically: true, encoding: .utf8)

        let store = RecentItemsStore(userDefaults: defaults)
        store.recordFolder(folder)
        store.recordFile(file)
        XCTAssertEqual(store.existingRecentFolders.count, 1)
        XCTAssertEqual(store.existingRecentFiles.count, 1)

        try FileManager.default.removeItem(at: folder)
        XCTAssertTrue(store.existingRecentFolders.isEmpty)
        XCTAssertEqual(store.existingRecentFiles.count, 1)

        store.pruneMissing()
        XCTAssertTrue(store.recentFolders.isEmpty)
        XCTAssertEqual(store.recentFiles.count, 1)
    }

    func testDisambiguatedMenuTitlesForDuplicateNames() {
        let a = URL(fileURLWithPath: "/tmp/BookOne/main.ctex")
        let b = URL(fileURLWithPath: "/tmp/BookTwo/main.ctex")
        let c = URL(fileURLWithPath: "/tmp/BookOne/preface.ctex")

        let titles = RecentItemsStore.disambiguatedMenuTitles(for: [a, b, c])
        XCTAssertEqual(titles, ["main.ctex — BookOne", "main.ctex — BookTwo", "preface.ctex"])
    }

    func testOpenRecentMenuSplitLayoutAndEmptyState() throws {
        let folder = tempDir.appendingPathComponent("Analects", isDirectory: true)
        let file = tempDir.appendingPathComponent("notes.ctex")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try "".write(to: file, atomically: true, encoding: .utf8)

        let store = RecentItemsStore(userDefaults: defaults)
        let menu = NSMenu(title: "Open Recent")
        var openedFolder: URL?
        var openedFile: URL?
        var cleared = false

        let delegate = RecentMenuDelegate(
            store: store,
            onOpenFolder: { openedFolder = $0 },
            onOpenFile: { openedFile = $0 },
            onClear: {
                cleared = true
                store.clearAll()
            }
        )

        // Empty state
        delegate.menuNeedsUpdate(menu)
        XCTAssertEqual(menu.items.count, 3)
        XCTAssertEqual(menu.items[0].title, "No Recent Items")
        XCTAssertFalse(menu.items[0].isEnabled)
        XCTAssertTrue(menu.items[1].isSeparatorItem)
        XCTAssertEqual(menu.items[2].title, "Clear Menu")
        XCTAssertFalse(menu.items[2].isEnabled)

        // Populated split state: upper folders, lower files
        store.recordFolder(folder)
        store.recordFile(file)
        delegate.menuNeedsUpdate(menu)

        // Expected items:
        // [0] Section header: Recent Folders
        // [1] Folder: Analects
        // [2] Separator
        // [3] Section header: Recent Files
        // [4] File: notes.ctex
        // [5] Separator
        // [6] Clear Menu (enabled)
        XCTAssertEqual(menu.items.count, 7)
        XCTAssertEqual(menu.items[0].title, "Recent Folders")
        XCTAssertEqual(menu.items[1].title, "Analects")
        XCTAssertEqual(menu.items[1].representedObject as? URL, ProjectFileService.canonicalURL(folder))
        XCTAssertTrue(menu.items[2].isSeparatorItem)
        XCTAssertEqual(menu.items[3].title, "Recent Files")
        XCTAssertEqual(menu.items[4].title, "notes.ctex")
        XCTAssertEqual(menu.items[4].representedObject as? URL, ProjectFileService.canonicalURL(file))
        XCTAssertTrue(menu.items[5].isSeparatorItem)
        XCTAssertEqual(menu.items[6].title, "Clear Menu")
        XCTAssertTrue(menu.items[6].isEnabled)

        // Trigger actions
        menu.performActionForItem(at: 1)
        XCTAssertEqual(openedFolder, ProjectFileService.canonicalURL(folder))

        menu.performActionForItem(at: 4)
        XCTAssertEqual(openedFile, ProjectFileService.canonicalURL(file))

        menu.performActionForItem(at: 6)
        XCTAssertTrue(cleared)
        XCTAssertTrue(store.recentFolders.isEmpty)
        XCTAssertTrue(store.recentFiles.isEmpty)
    }

    func testCreateNewProjectCreatesFolderAndMainCtex() throws {
        let controller = DocumentController()
        let projectDir = tempDir.appendingPathComponent("NewBookProject", isDirectory: true)

        let mainURL = try controller.createNewProject(at: projectDir)
        XCTAssertEqual(mainURL.lastPathComponent, "main.ctex")
        XCTAssertTrue(FileManager.default.fileExists(atPath: mainURL.path))

        let contents = try String(contentsOf: mainURL, encoding: .utf8)
        XCTAssertEqual(contents, CtexDocumentState.defaultTemplate)
    }

    func testWelcomeWindowHasExpectedSizeAndCenteredFrame() throws {
        let controller = WelcomeWindowController.shared
        let window = try XCTUnwrap(controller.window)

        XCTAssertFalse(controller.shouldCascadeWindows)
        XCTAssertEqual(window.frame.size.width, 740, accuracy: 1.0)
        XCTAssertEqual(window.frame.size.height, 460, accuracy: 1.0)

        if let screen = window.screen ?? NSScreen.main ?? NSScreen.screens.first {
            let expectedMidX = screen.visibleFrame.midX
            XCTAssertEqual(window.frame.midX, expectedMidX, accuracy: 2.0)
        }
    }
}
