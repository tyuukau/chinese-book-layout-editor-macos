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
}
