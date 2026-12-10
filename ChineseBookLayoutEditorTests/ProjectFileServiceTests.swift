import XCTest
@testable import ChineseBookLayoutEditor

@MainActor
final class ProjectFileServiceTests: XCTestCase {
    private func makeTempProject() throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("woodblock-file-crud-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return ProjectFileService.canonicalURL(root)
    }

    func testCreateFileAndFolderWithValidation() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        // Bare name defaults to .ctex
        let createdCtex = try ProjectFileService.createFile(named: "chapter1", in: root, projectRoot: root)
        XCTAssertEqual(createdCtex.lastPathComponent, "chapter1.ctex")
        XCTAssertTrue(FileManager.default.fileExists(atPath: createdCtex.path))

        // Allowed explicit extension
        let createdMd = try ProjectFileService.createFile(named: "notes.md", in: root, projectRoot: root)
        XCTAssertEqual(createdMd.lastPathComponent, "notes.md")

        // Duplicate collision rejected
        XCTAssertThrowsError(
            try ProjectFileService.createFile(named: "chapter1.ctex", in: root, projectRoot: root)
        ) { error in
            XCTAssertEqual(error as? ProjectFileError, .alreadyExists("chapter1.ctex"))
        }

        // Invalid names & extensions rejected
        XCTAssertThrowsError(try ProjectFileService.createFile(named: "   ", in: root, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .emptyName)
        }
        XCTAssertThrowsError(try ProjectFileService.createFile(named: "../escape.ctex", in: root, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .invalidName("../escape.ctex"))
        }
        XCTAssertThrowsError(try ProjectFileService.createFile(named: "script.sh", in: root, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .unsupportedFileExtension("sh"))
        }

        // Create folder
        let folder = try ProjectFileService.createFolder(named: "juans", in: root, projectRoot: root)
        var isDir: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDir))
        XCTAssertTrue(isDir.boolValue)

        XCTAssertThrowsError(try ProjectFileService.createFolder(named: "juans", in: root, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .alreadyExists("juans"))
        }
    }

    func testRenameFileAndFolderUpdatesActiveDocumentURL() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let juansDir = try ProjectFileService.createFolder(named: "juans", in: root, projectRoot: root)
        let ch1 = try ProjectFileService.createFile(
            named: "01.ctex",
            in: juansDir,
            projectRoot: root,
            initialContent: "\\juan{卷一}"
        )

        let document = CtexDocument()
        document.state.setProjectRoot(root)
        try document.switchToProjectFile(at: ch1)
        XCTAssertEqual(document.fileURL, ch1)

        // Rename active file
        let renamedFile = try ProjectFileService.rename(itemAt: ch1, to: "01_intro.ctex", projectRoot: root)
        document.handleMovedProjectItem(from: ch1, to: renamedFile)
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.fileURL)), renamedFile)
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.state.fileURL)), renamedFile)

        // Rename ancestor folder
        let renamedFolder = try ProjectFileService.rename(itemAt: juansDir, to: "chapters", projectRoot: root)
        document.handleMovedProjectItem(from: juansDir, to: renamedFolder)
        let expectedActive = renamedFolder.appendingPathComponent("01_intro.ctex")
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.fileURL)), expectedActive)
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.state.fileURL)), expectedActive)
    }

    func testMoveFileAndFolderAndRejectsSelfMove() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let dirA = try ProjectFileService.createFolder(named: "dirA", in: root, projectRoot: root)
        let nested = try ProjectFileService.createFolder(named: "nested", in: dirA, projectRoot: root)
        let dirB = try ProjectFileService.createFolder(named: "dirB", in: root, projectRoot: root)
        let file = try ProjectFileService.createFile(
            named: "draft.ctex",
            in: dirA,
            projectRoot: root,
            initialContent: "天地玄黃"
        )

        // Moving folder into itself or its descendant must fail
        XCTAssertThrowsError(try ProjectFileService.move(itemAt: dirA, toDirectory: dirA, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .cannotMoveIntoSelf)
        }
        XCTAssertThrowsError(try ProjectFileService.move(itemAt: dirA, toDirectory: nested, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .cannotMoveIntoSelf)
        }

        // Destination directories for dirA must exclude dirA and nested
        let destinations = ProjectFileService.destinationDirectories(for: dirA, in: root)
        XCTAssertTrue(destinations.contains(root))
        XCTAssertTrue(destinations.contains(dirB))
        XCTAssertFalse(destinations.contains(dirA))
        XCTAssertFalse(destinations.contains(nested))

        // Move active file to dirB
        let document = CtexDocument()
        document.state.setProjectRoot(root)
        try document.switchToProjectFile(at: file)

        let moved = try ProjectFileService.move(itemAt: file, toDirectory: dirB, projectRoot: root)
        document.handleMovedProjectItem(from: file, to: moved)
        XCTAssertEqual(moved, dirB.appendingPathComponent("draft.ctex"))
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.fileURL)), moved)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: moved.path))
    }

    func testDuplicateFileAndFolderIncrementingCopySuffix() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let file = try ProjectFileService.createFile(
            named: "chapter.ctex",
            in: root,
            projectRoot: root,
            initialContent: "\\juan{甲}"
        )

        let copy1 = try ProjectFileService.duplicate(itemAt: file, projectRoot: root)
        XCTAssertEqual(copy1.lastPathComponent, "chapter copy.ctex")
        XCTAssertEqual(try String(contentsOf: copy1, encoding: .utf8), "\\juan{甲}")

        let copy2 = try ProjectFileService.duplicate(itemAt: file, projectRoot: root)
        XCTAssertEqual(copy2.lastPathComponent, "chapter copy 2.ctex")

        let folder = try ProjectFileService.createFolder(named: "assets", in: root, projectRoot: root)
        _ = try ProjectFileService.createFile(named: "readme.md", in: folder, projectRoot: root, initialContent: "hi")

        let folderCopy = try ProjectFileService.duplicate(itemAt: folder, projectRoot: root)
        XCTAssertEqual(folderCopy.lastPathComponent, "assets copy")
        XCTAssertTrue(FileManager.default.fileExists(atPath: folderCopy.appendingPathComponent("readme.md").path))
    }

    func testProjectJsonIsProtectedFromRenameMoveAndTrash() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let projectJSON = try ProjectFileService.createFile(
            named: "project.json",
            in: root,
            projectRoot: root,
            initialContent: "{}"
        )
        let sub = try ProjectFileService.createFolder(named: "sub", in: root, projectRoot: root)

        XCTAssertTrue(ProjectFileService.isProtected(projectJSON, projectRoot: root))

        XCTAssertThrowsError(try ProjectFileService.rename(itemAt: projectJSON, to: "other.json", projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .protectedFile("project.json"))
        }
        XCTAssertThrowsError(try ProjectFileService.move(itemAt: projectJSON, toDirectory: sub, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .protectedFile("project.json"))
        }
        XCTAssertThrowsError(try ProjectFileService.trash(itemAt: projectJSON, projectRoot: root)) { error in
            XCTAssertEqual(error as? ProjectFileError, .protectedFile("project.json"))
        }

        // Duplicate is allowed
        let duplicated = try ProjectFileService.duplicate(itemAt: projectJSON, projectRoot: root)
        XCTAssertEqual(duplicated.lastPathComponent, "project copy.json")
    }

    func testTrashActiveFileFallsBackToMainCtex() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let mainURL = try ProjectFileService.createFile(
            named: "main.ctex",
            in: root,
            projectRoot: root,
            initialContent: "\\title{主書}"
        )
        let extraURL = try ProjectFileService.createFile(
            named: "extra.ctex",
            in: root,
            projectRoot: root,
            initialContent: "\\title{附錄}"
        )

        let document = CtexDocument()
        document.state.setProjectRoot(root)
        try document.switchToProjectFile(at: extraURL)
        XCTAssertEqual(document.state.text, "\\title{附錄}")

        let trashedURL = try ProjectFileService.trash(itemAt: extraURL, projectRoot: root)
        defer {
            if let trashedURL {
                try? FileManager.default.removeItem(at: trashedURL)
            }
        }

        document.handleTrashedProjectItem(at: extraURL)
        XCTAssertFalse(FileManager.default.fileExists(atPath: extraURL.path))
        XCTAssertEqual(ProjectFileService.canonicalURL(try XCTUnwrap(document.fileURL)), mainURL)
        XCTAssertEqual(document.state.text, "\\title{主書}")
    }

    func testCreateUntitledFileAndFolderDeduplicatesNames() throws {
        let root = try makeTempProject()
        defer { try? FileManager.default.removeItem(at: root) }

        let file1 = try ProjectFileService.createUntitledFile(in: root, projectRoot: root)
        let file2 = try ProjectFileService.createUntitledFile(in: root, projectRoot: root)
        let file3 = try ProjectFileService.createUntitledFile(in: root, projectRoot: root)

        XCTAssertEqual(file1.lastPathComponent, "untitled.ctex")
        XCTAssertEqual(file2.lastPathComponent, "untitled 2.ctex")
        XCTAssertEqual(file3.lastPathComponent, "untitled 3.ctex")
        XCTAssertTrue(FileManager.default.fileExists(atPath: file1.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file2.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file3.path))

        let folder1 = try ProjectFileService.createUntitledFolder(in: root, projectRoot: root)
        let folder2 = try ProjectFileService.createUntitledFolder(in: root, projectRoot: root)
        let folder3 = try ProjectFileService.createUntitledFolder(in: root, projectRoot: root)

        XCTAssertEqual(folder1.lastPathComponent, "untitled")
        XCTAssertEqual(folder2.lastPathComponent, "untitled 2")
        XCTAssertEqual(folder3.lastPathComponent, "untitled 3")
        XCTAssertTrue((try? folder1.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true)
        XCTAssertTrue((try? folder2.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true)
        XCTAssertTrue((try? folder3.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true)
    }

    func testDestinationDirectoriesSkipsSymlinkCyclesAndExternalTargets() throws {
        let root = try makeTempProject()
        let external = try makeTempProject()
        defer {
            try? FileManager.default.removeItem(at: root)
            try? FileManager.default.removeItem(at: external)
        }

        let subDir = root.appendingPathComponent("chapters", isDirectory: true)
        try FileManager.default.createDirectory(at: subDir, withIntermediateDirectories: true)

        // Create both a parent symlink cycle and a symlink pointing outside the project.
        let cycleLink = subDir.appendingPathComponent("loop_to_root")
        let externalLink = root.appendingPathComponent("external_link")
        try FileManager.default.createSymbolicLink(at: cycleLink, withDestinationURL: root)
        try FileManager.default.createSymbolicLink(at: externalLink, withDestinationURL: external)

        let mainURL = root.appendingPathComponent("main.ctex")
        let destinations = ProjectFileService.destinationDirectories(for: mainURL, in: root)
        let canonicalRoot = ProjectFileService.canonicalURL(root)
        let canonicalSub = ProjectFileService.canonicalURL(subDir)
        let canonicalExternal = ProjectFileService.canonicalURL(external)

        XCTAssertEqual(destinations, [canonicalRoot, canonicalSub])
        XCTAssertFalse(destinations.contains(canonicalExternal))
    }
}
