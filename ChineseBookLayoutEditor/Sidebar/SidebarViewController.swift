import AppKit
import SwiftUI

@MainActor
final class SidebarViewController: NSViewController {
    private let document: CtexDocument
    private let navigationState = SidebarNavigationState()
    var onJumpToLineHandler: ((Int) -> Void)?
    var onSelectRangeInActiveBuffer: ((NSRange) -> Void)?
    var onReplaceInActiveBuffer: (([String], [NSRange], String) -> Bool)?

    init(document: CtexDocument, onJumpToLine: ((Int) -> Void)? = nil) {
        self.document = document
        self.onJumpToLineHandler = onJumpToLine
        super.init(nibName: nil, bundle: nil)
    }

    func showProjectSearch() {
        navigationState.selectedTab = .search
        navigationState.focusSearchTrigger &+= 1
    }

    func targetDirectoryForNewFile() -> URL? {
        guard let root = document.state.projectRootURL else { return nil }
        if let selected = navigationState.selectedNodeURL,
           ProjectFileService.isInsideProject(selected, projectRoot: root) {
            let isDir = (try? selected.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            return isDir ? selected : selected.deletingLastPathComponent()
        }
        if let active = document.state.fileURL,
           ProjectFileService.isInsideProject(active, projectRoot: root) {
            return active.deletingLastPathComponent()
        }
        return root
    }

    func createNewFileInProject() {
        guard let targetDir = targetDirectoryForNewFile() else { return }
        createUntitledFile(in: targetDir)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let actions = ProjectFileActions(
            onNewFile: { [weak self] dir in
                self?.createUntitledFile(in: dir)
            },
            onNewFolder: { [weak self] dir in
                self?.createUntitledFolder(in: dir)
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
            navigationState: navigationState,
            onOpenFile: { [weak self] url in
                self?.openProjectFile(url, line: nil)
            },
            onOpenFileAtLine: { [weak self] url, line in
                self?.openProjectFile(url, line: line)
            },
            onJumpToLine: { [weak self] line in
                self?.jumpToLine(line)
            },
            onSelectSearchMatch: { [weak self] url, range, isCurrentBuffer in
                self?.selectSearchMatch(url: url, range: range, isCurrentBuffer: isCurrentBuffer)
            },
            onReplaceInProject: { [weak self] request in
                self?.performProjectReplace(request)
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

    private func selectSearchMatch(url: URL?, range: NSRange, isCurrentBuffer: Bool) {
        if isCurrentBuffer {
            onSelectRangeInActiveBuffer?(range)
            return
        }
        guard let url else { return }
        do {
            try document.switchToProjectFile(at: url)
            DispatchQueue.main.async { [weak self] in
                self?.onSelectRangeInActiveBuffer?(range)
            }
        } catch {
            NSApp.presentError(error)
        }
    }

    private func performProjectReplace(_ request: ProjectReplaceRequest) -> ProjectReplaceSummary? {
        guard let pattern = try? TextFind.Pattern(findString: request.findString, mode: request.mode) else {
            return nil
        }

        switch request.scope {
        case .singleMatch(let match):
            return replaceSingleMatch(match, pattern: pattern, replacement: request.replacementString)
        case .singleFile(let group):
            return replaceFiles([group], pattern: pattern, replacement: request.replacementString)
        case .allFiles(let groups):
            return replaceFiles(groups, pattern: pattern, replacement: request.replacementString)
        }
    }

    private func replaceSingleMatch(
        _ match: SidebarSearchMatch,
        pattern: TextFind.Pattern,
        replacement: String
    ) -> ProjectReplaceSummary? {
        if match.isCurrentBuffer {
            let text = document.state.text
            guard let textFind = try? TextFind(
                for: text,
                pattern: pattern,
                lineEnding: FindLineEnding.detect(in: text),
                inSelection: true,
                selectedRanges: [match.range]
            ),
            let item = textFind.replace(with: replacement) else {
                return nil
            }
            if onReplaceInActiveBuffer?([item.value], [item.range], "Replace") == true {
                return ProjectReplaceSummary(matchCount: 1, fileCount: 1)
            }
            return nil
        }

        guard let url = match.fileURL else { return nil }
        let isOpenTab = document.state.buffer(for: url) != nil
        if !isOpenTab && !confirmDiskReplace(matchCount: 1, fileCount: 1) {
            return nil
        }

        let currentText: String
        if let openBuffer = document.state.buffer(for: url) {
            currentText = openBuffer.content
        } else if let diskText = try? String(contentsOf: url, encoding: .utf8) {
            currentText = diskText
        } else {
            return nil
        }

        guard let textFind = try? TextFind(
            for: currentText,
            pattern: pattern,
            lineEnding: FindLineEnding.detect(in: currentText),
            inSelection: true,
            selectedRanges: [match.range]
        ),
        let item = textFind.replace(with: replacement) else {
            return nil
        }

        let mutable = NSMutableString(string: currentText)
        guard NSMaxRange(item.range) <= mutable.length else { return nil }
        mutable.replaceCharacters(in: item.range, with: item.value)
        let updated = mutable as String

        if isOpenTab {
            document.state.updateOpenBufferContent(for: url, newContent: updated)
            return ProjectReplaceSummary(matchCount: 1, fileCount: 1)
        } else {
            do {
                try updated.write(to: url, atomically: true, encoding: .utf8)
                document.state.recomputeMetrics(refreshDiskCache: true)
                return ProjectReplaceSummary(matchCount: 1, fileCount: 1)
            } catch {
                NSApp.presentError(error)
                return nil
            }
        }
    }

    private func replaceFiles(
        _ groups: [SidebarSearchFileGroup],
        pattern: TextFind.Pattern,
        replacement: String
    ) -> ProjectReplaceSummary? {
        let closedGroups = groups.filter { group in
            guard !group.isCurrentBuffer, let url = group.fileURL else { return false }
            return document.state.buffer(for: url) == nil
        }
        if !closedGroups.isEmpty {
            let closedMatches = closedGroups.reduce(0) { $0 + $1.matches.count }
            guard confirmDiskReplace(matchCount: closedMatches, fileCount: closedGroups.count) else {
                return nil
            }
        }

        var totalReplacedMatches = 0
        var totalReplacedFiles = 0

        for group in groups {
            if group.isCurrentBuffer {
                let text = document.state.text
                let textFind = TextFind(for: text, pattern: pattern, lineEnding: FindLineEnding.detect(in: text))
                var count = 0
                if let result = try? textFind.replaceAll(with: replacement, using: { _, _ in count += 1 }),
                   !result.replacementItems.isEmpty,
                   onReplaceInActiveBuffer?(
                       result.replacementItems.map(\.value),
                       result.replacementItems.map(\.range),
                       "Replace All in Project"
                   ) == true
                {
                    totalReplacedMatches += count
                    totalReplacedFiles += 1
                }
                continue
            }

            guard let url = group.fileURL else { continue }
            let isOpenTab = document.state.buffer(for: url) != nil
            let currentText: String
            if let openBuffer = document.state.buffer(for: url) {
                currentText = openBuffer.content
            } else if let diskText = try? String(contentsOf: url, encoding: .utf8) {
                currentText = diskText
            } else {
                continue
            }

            let textFind = TextFind(for: currentText, pattern: pattern, lineEnding: FindLineEnding.detect(in: currentText))
            var count = 0
            guard let result = try? textFind.replaceAll(with: replacement, using: { _, _ in count += 1 }),
                  let fullReplacement = result.replacementItems.first,
                  count > 0
            else { continue }

            if isOpenTab {
                document.state.updateOpenBufferContent(for: url, newContent: fullReplacement.value)
                totalReplacedMatches += count
                totalReplacedFiles += 1
            } else {
                do {
                    try fullReplacement.value.write(to: url, atomically: true, encoding: .utf8)
                    totalReplacedMatches += count
                    totalReplacedFiles += 1
                } catch {
                    NSApp.presentError(error)
                }
            }
        }

        if totalReplacedFiles > 0 {
            document.state.recomputeMetrics(refreshDiskCache: true)
        }
        return ProjectReplaceSummary(matchCount: totalReplacedMatches, fileCount: totalReplacedFiles)
    }

    private func confirmDiskReplace(matchCount: Int, fileCount: Int) -> Bool {
        let alert = NSAlert()
        let mWord = matchCount == 1 ? "match" : "matches"
        let fWord = fileCount == 1 ? "file" : "files"
        alert.messageText = "Replace \(matchCount) \(mWord) in \(fileCount) closed \(fWord) on disk?"
        alert.informativeText = "Changes written to closed files cannot be undone with ⌘Z."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    // MARK: - Project File CRUD

    private func createUntitledFile(in directoryURL: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        do {
            let createdURL = try ProjectFileService.createUntitledFile(
                in: directoryURL,
                projectRoot: projectRoot
            )
            document.state.reloadProjectFiles()
            try document.switchToProjectFile(at: createdURL)
        } catch {
            NSApp.presentError(error)
        }
    }

    private func createUntitledFolder(in directoryURL: URL) {
        guard let projectRoot = document.state.projectRootURL else { return }
        do {
            _ = try ProjectFileService.createUntitledFolder(
                in: directoryURL,
                projectRoot: projectRoot
            )
            document.state.reloadProjectFiles()
        } catch {
            NSApp.presentError(error)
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
        try document.flushDirtyBuffersIfAffected(by: url)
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

        let focusSelection: @MainActor @Sendable () -> Void = {
            textField.selectText(nil)
            if selectStem,
               let dotIndex = defaultValue.lastIndex(of: "."),
               dotIndex > defaultValue.startIndex,
               let editor = textField.currentEditor() {
                editor.selectedRange = NSRange(defaultValue.startIndex..<dotIndex, in: defaultValue)
            }
        }

        if let window = view.window {
            alert.beginSheetModal(for: window) { response in
                guard response == .alertFirstButtonReturn else { return }
                onConfirm(textField.stringValue)
            }
            alert.window.makeFirstResponder(textField)
            focusSelection()
        } else {
            alert.layout()
            alert.window.makeFirstResponder(textField)
            focusSelection()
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
