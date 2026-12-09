import AppKit
import SwiftUI

@MainActor
final class SidebarViewController: NSViewController {
    private let document: CtexDocument
    var onJumpToLineHandler: ((Int) -> Void)?

    init(document: CtexDocument, onJumpToLine: ((Int) -> Void)? = nil) {
        self.document = document
        self.onJumpToLineHandler = onJumpToLine
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let actions = ProjectFileActions(
            onNewFile: { [weak self] dir in
                self?.promptNewFile(in: dir)
            },
            onNewFolder: { [weak self] dir in
                self?.promptNewFolder(in: dir)
            },
            onRename: { [weak self] url in
                self?.promptRename(itemAt: url)
            },
            onMove: { [weak self] url in
                self?.promptMove(itemAt: url)
            },
            onMoveToDirectory: { [weak self] url, targetDir in
                self?.performMove(itemAt: url, toDirectory: targetDir)
            },
            onDuplicate: { [weak self] url in
                self?.performDuplicate(itemAt: url)
            },
            onTrash: { [weak self] url in
                self?.promptTrash(itemAt: url)
            },
            onRevealInFinder: { [weak self] url in
                self?.revealInFinder(url: url)
            }
        )

        let rootView = SidebarView(
            state: document.state,
            onOpenFile: { [weak self] url in
                self?.openProjectFile(url, line: nil)
            },
            onOpenFileAtLine: { [weak self] url, line in
                self?.openProjectFile(url, line: line)
            },
            onJumpToLine: { [weak self] line in
                self?.jumpToLine(line)
            },
            fileActions: actions
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        addChild(hostingController)
        hostingController.view.autoresizingMask = [.width, .height]
        self.view = hostingController.view
    }

    private func openProjectFile(_ url: URL, line: Int?) {
        let ext = url.pathExtension.lowercased()
        if CtexDocumentState.rasterImageExtensions.contains(ext) {
            document.state.previewAssetURL = url
            return
        }
        let externalBinaryExtensions: Set<String> = ["pdf", "ttf", "otf"]
        if externalBinaryExtensions.contains(ext) {
            NSWorkspace.shared.open(url)
            return
        }
        do {
            try document.switchToProjectFile(at: url)
            if let line {
                jumpToLine(line)
            }
        } catch {
            NSApp.presentError(error)
        }
    }

    private func jumpToLine(_ line: Int) {
        if let onJumpToLineHandler {
            onJumpToLineHandler(line)
        } else {
            document.state.cursorLine = line
            document.state.cursorColumn = 1
        }
    }

    // MARK: - Project File CRUD

    private func promptNewFile(in directoryURL: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        let relDir = ProjectFileService.relativePath(of: directoryURL, from: projectRoot)
        let locationLabel = relDir.isEmpty ? projectRoot.lastPathComponent : relDir

        presentNamePrompt(
            title: "New File",
            message: "Create a new file in “\(locationLabel)” (.ctex, .md, .txt, or .json).",
            defaultValue: "untitled.ctex",
            confirmTitle: "Create",
            selectStem: true
        ) { [weak self] name in
            guard let self else { return }
            do {
                let createdURL = try ProjectFileService.createFile(
                    named: name,
                    in: directoryURL,
                    projectRoot: projectRoot
                )
                self.document.state.reloadProjectFiles()
                try self.document.switchToProjectFile(at: createdURL)
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    private func promptNewFolder(in directoryURL: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        let relDir = ProjectFileService.relativePath(of: directoryURL, from: projectRoot)
        let locationLabel = relDir.isEmpty ? projectRoot.lastPathComponent : relDir

        presentNamePrompt(
            title: "New Folder",
            message: "Create a new folder in “\(locationLabel)”.",
            defaultValue: "untitled",
            confirmTitle: "Create",
            selectStem: false
        ) { [weak self] name in
            guard let self else { return }
            do {
                _ = try ProjectFileService.createFolder(
                    named: name,
                    in: directoryURL,
                    projectRoot: projectRoot
                )
                self.document.state.reloadProjectFiles()
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    private func promptRename(itemAt url: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
        let currentName = url.lastPathComponent

        presentNamePrompt(
            title: "Rename “\(currentName)”",
            message: "Enter a new name:",
            defaultValue: currentName,
            confirmTitle: "Rename",
            selectStem: !isDir
        ) { [weak self] newName in
            guard let self else { return }
            do {
                try self.flushActiveDocumentIfAffected(by: url)
                let newURL = try ProjectFileService.rename(
                    itemAt: url,
                    to: newName,
                    projectRoot: projectRoot
                )
                self.document.handleMovedProjectItem(from: url, to: newURL)
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    private func promptMove(itemAt url: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        let destinations = ProjectFileService.destinationDirectories(for: url, in: projectRoot)
        let currentParent = ProjectFileService.canonicalURL(url).deletingLastPathComponent()

        let alert = NSAlert()
        alert.messageText = "Move “\(url.lastPathComponent)”"
        alert.informativeText = "Choose a destination folder:"
        alert.addButton(withTitle: "Move")
        alert.addButton(withTitle: "Cancel")

        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 280, height: 26), pullsDown: false)
        for dir in destinations {
            let rel = ProjectFileService.relativePath(of: dir, from: projectRoot)
            let label = rel.isEmpty ? "\(projectRoot.lastPathComponent) (Project Root)" : rel
            popup.addItem(withTitle: label)
            popup.lastItem?.representedObject = dir
        }
        if let currentIndex = destinations.firstIndex(where: { $0.path == currentParent.path }) {
            popup.selectItem(at: currentIndex)
        }
        alert.accessoryView = popup

        presentAlert(alert) { [weak self] response in
            guard response == .alertFirstButtonReturn,
                  let targetDir = popup.selectedItem?.representedObject as? URL else {
                return
            }
            self?.performMove(itemAt: url, toDirectory: targetDir)
        }
    }

    private func performMove(itemAt url: URL, toDirectory targetDir: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        do {
            try flushActiveDocumentIfAffected(by: url)
            let newURL = try ProjectFileService.move(
                itemAt: url,
                toDirectory: targetDir,
                projectRoot: projectRoot
            )
            document.handleMovedProjectItem(from: url, to: newURL)
        } catch {
            NSApp.presentError(error)
        }
    }

    private func performDuplicate(itemAt url: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        do {
            try flushActiveDocumentIfAffected(by: url)
            _ = try ProjectFileService.duplicate(itemAt: url, projectRoot: projectRoot)
            document.state.reloadProjectFiles()
        } catch {
            NSApp.presentError(error)
        }
    }

    private func promptTrash(itemAt url: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Move “\(url.lastPathComponent)” to the Trash?"
        alert.informativeText = isDir
            ? "This folder and its contents will be moved to the Trash."
            : "This file will be moved to the Trash."
        let trashButton = alert.addButton(withTitle: "Move to Trash")
        trashButton.hasDestructiveAction = true
        alert.addButton(withTitle: "Cancel")

        presentAlert(alert) { [weak self] response in
            guard response == .alertFirstButtonReturn, let self else { return }
            do {
                try ProjectFileService.trash(itemAt: url, projectRoot: projectRoot)
                self.document.handleTrashedProjectItem(at: url)
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    private func revealInFinder(url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func flushActiveDocumentIfAffected(by url: URL) throws {
        guard document.isDocumentEdited,
              let activeURL = document.fileURL,
              ProjectFileService.isSameOrDescendant(activeURL, of: url) else {
            return
        }
        let encoded = try document.data(ofType: document.fileType ?? "com.tyuukau.ctex")
        try encoded.write(to: activeURL, options: .atomic)
        document.updateChangeCount(.changeCleared)
    }

    private func presentNamePrompt(
        title: String,
        message: String,
        defaultValue: String,
        confirmTitle: String,
        selectStem: Bool,
        onConfirm: @escaping (String) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: confirmTitle)
        alert.addButton(withTitle: "Cancel")

        let textField = NSTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        textField.stringValue = defaultValue
        alert.accessoryView = textField
        alert.window.initialFirstResponder = textField

        let focusSelection: () -> Void = {
            textField.selectText(nil)
            if selectStem,
               let dotIndex = defaultValue.lastIndex(of: "."),
               dotIndex > defaultValue.startIndex,
               let editor = textField.currentEditor() {
                let stemLength = defaultValue.distance(from: defaultValue.startIndex, to: dotIndex)
                editor.selectedRange = NSRange(location: 0, length: stemLength)
            }
        }

        if let window = view.window {
            alert.beginSheetModal(for: window) { response in
                guard response == .alertFirstButtonReturn else { return }
                onConfirm(textField.stringValue)
            }
            DispatchQueue.main.async(execute: focusSelection)
        } else {
            DispatchQueue.main.async(execute: focusSelection)
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                onConfirm(textField.stringValue)
            }
        }
    }

    private func presentAlert(_ alert: NSAlert, completion: @escaping (NSApplication.ModalResponse) -> Void) {
        if let window = view.window {
            alert.beginSheetModal(for: window, completionHandler: completion)
        } else {
            completion(alert.runModal())
        }
    }
}
