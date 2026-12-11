import AppKit
import SwiftUI

enum SidebarTab: Int, CaseIterable {
    case files = 0
    case search = 1
    case problems = 2
    case character = 3

    var title: String {
        switch self {
        case .files: return "Files & Outline"
        case .search: return "Search & Replace in Project (⇧⌘F)"
        case .problems: return "Problems"
        case .character: return "Inspector"
        }
    }

    var symbolName: String {
        switch self {
        case .files: return "folder"
        case .search: return "magnifyingglass"
        case .problems: return "exclamationmark.triangle"
        case .character: return "info.circle"
        }
    }
}

@MainActor
final class SidebarViewController: NSViewController, NSSplitViewDelegate {
    private let document: CtexDocument
    private var selectedTab: SidebarTab = .files
    private var focusSearchTrigger: Int = 0
    private var selectedNodeURL: URL?

    private var segmentedControl: NSSegmentedControl?
    private var contentContainer: NSView?
    private var filesOutlineSplitView: NSSplitView?
    private var filesOutlineController: ProjectFilesOutlineViewController?
    private var documentOutlineController: DocumentOutlineViewController?
    private var filesNewFileButton: NSButton?
    private var filesNewFolderButton: NSButton?
    private var filesEmptyStateView: SidebarEmptyStateView?
    private var outlineEmptyStateView: SidebarEmptyStateView?
    private var searchHostingController: NSHostingController<SidebarSearchView>?
    private var problemsHostingController: NSHostingController<SidebarProblemsView>?
    private var inspectorHostingController: NSHostingController<CharacterInspectorView>?
    private weak var activeContentView: NSView?

    var onJumpToLineHandler: ((Int) -> Void)?
    var onSelectRangeInActiveBuffer: ((NSRange) -> Void)?
    var onReplaceInActiveBuffer: (([String], [NSRange], String) -> Bool)?

    init(document: CtexDocument, onJumpToLine: ((Int) -> Void)? = nil) {
        self.document = document
        self.onJumpToLineHandler = onJumpToLine
        super.init(nibName: nil, bundle: nil)
    }

    func showProjectSearch() {
        focusSearchTrigger &+= 1
        selectTab(.search)
        searchHostingController?.rootView = makeSearchView()
    }

    func targetDirectoryForNewFile() -> URL? {
        guard let root = document.state.projectRootURL else { return nil }
        if let selected = selectedNodeURL,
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
        let rootView = NSView()
        rootView.translatesAutoresizingMaskIntoConstraints = false

        let topBar = NSView()
        topBar.translatesAutoresizingMaskIntoConstraints = false

        let images = SidebarTab.allCases.map { tab in
            NSImage(systemSymbolName: tab.symbolName, accessibilityDescription: tab.title) ?? NSImage()
        }
        let segmented = NSSegmentedControl(
            images: images,
            trackingMode: .selectOne,
            target: self,
            action: #selector(handleTabSegmentChanged(_:))
        )
        segmented.translatesAutoresizingMaskIntoConstraints = false
        segmented.selectedSegment = selectedTab.rawValue
        for tab in SidebarTab.allCases {
            segmented.setToolTip(tab.title, forSegment: tab.rawValue)
        }
        self.segmentedControl = segmented

        topBar.addSubview(segmented)
        NSLayoutConstraint.activate([
            segmented.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
            segmented.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 28)
        ])

        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        self.contentContainer = container

        rootView.addSubview(topBar)
        rootView.addSubview(container)

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: rootView.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),

            container.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            container.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
            container.bottomAnchor.constraint(equalTo: rootView.bottomAnchor)
        ])

        setupFilesAndOutlineSplitView()
        self.view = rootView
        selectTab(selectedTab)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        syncFilesAndOutline()
        observeDocumentState()
    }

    private func setupFilesAndOutlineSplitView() {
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

        let filesController = ProjectFilesOutlineViewController(
            onOpenFile: { [weak self] url in
                self?.openProjectFile(url, line: nil)
            },
            onSelectNode: { [weak self] url in
                self?.selectedNodeURL = url
            },
            actions: actions
        )
        addChild(filesController)
        self.filesOutlineController = filesController

        let outlineController = DocumentOutlineViewController(
            onJumpToLine: { [weak self] line in
                self?.jumpToLine(line)
            }
        )
        addChild(outlineController)
        self.documentOutlineController = outlineController

        // Files pane
        let filesPane = NSView()
        filesPane.translatesAutoresizingMaskIntoConstraints = false

        let newFileButton = makeHeaderIconButton(
            systemName: "doc.badge.plus",
            toolTip: "New File",
            action: #selector(handleNewFileButton(_:))
        )
        let newFolderButton = makeHeaderIconButton(
            systemName: "folder.badge.plus",
            toolTip: "New Folder",
            action: #selector(handleNewFolderButton(_:))
        )
        self.filesNewFileButton = newFileButton
        self.filesNewFolderButton = newFolderButton

        let filesHeader = makeSectionHeader(title: "FILES", trailingButtons: [newFileButton, newFolderButton])
        let filesScrollView = filesController.view
        filesScrollView.translatesAutoresizingMaskIntoConstraints = false

        let filesEmpty = SidebarEmptyStateView(
            symbolName: "folder.badge.questionmark",
            title: "No Project Folder",
            description: "Open a .ctex project folder (⇧⌘O) or a file inside a project."
        )
        self.filesEmptyStateView = filesEmpty

        filesPane.addSubview(filesHeader)
        filesPane.addSubview(filesScrollView)
        filesPane.addSubview(filesEmpty)

        NSLayoutConstraint.activate([
            filesHeader.topAnchor.constraint(equalTo: filesPane.topAnchor, constant: 6),
            filesHeader.leadingAnchor.constraint(equalTo: filesPane.leadingAnchor, constant: 10),
            filesHeader.trailingAnchor.constraint(equalTo: filesPane.trailingAnchor, constant: -10),

            filesScrollView.topAnchor.constraint(equalTo: filesHeader.bottomAnchor),
            filesScrollView.leadingAnchor.constraint(equalTo: filesPane.leadingAnchor),
            filesScrollView.trailingAnchor.constraint(equalTo: filesPane.trailingAnchor),
            filesScrollView.bottomAnchor.constraint(equalTo: filesPane.bottomAnchor),

            filesEmpty.topAnchor.constraint(equalTo: filesHeader.bottomAnchor),
            filesEmpty.leadingAnchor.constraint(equalTo: filesPane.leadingAnchor),
            filesEmpty.trailingAnchor.constraint(equalTo: filesPane.trailingAnchor),
            filesEmpty.bottomAnchor.constraint(equalTo: filesPane.bottomAnchor)
        ])

        // Outline pane
        let outlinePane = NSView()
        outlinePane.translatesAutoresizingMaskIntoConstraints = false

        let outlineHeader = makeSectionHeader(title: "OUTLINE", trailingButtons: [])
        let outlineScrollView = outlineController.view
        outlineScrollView.translatesAutoresizingMaskIntoConstraints = false

        let outlineEmpty = SidebarEmptyStateView(
            symbolName: "list.bullet.rectangle",
            title: "No Outline Items",
            description: "Add \\title, \\juan, \\chapter, or \\section commands to see structure."
        )
        self.outlineEmptyStateView = outlineEmpty

        outlinePane.addSubview(outlineHeader)
        outlinePane.addSubview(outlineScrollView)
        outlinePane.addSubview(outlineEmpty)

        NSLayoutConstraint.activate([
            outlineHeader.topAnchor.constraint(equalTo: outlinePane.topAnchor, constant: 6),
            outlineHeader.leadingAnchor.constraint(equalTo: outlinePane.leadingAnchor, constant: 10),
            outlineHeader.trailingAnchor.constraint(equalTo: outlinePane.trailingAnchor, constant: -10),

            outlineScrollView.topAnchor.constraint(equalTo: outlineHeader.bottomAnchor),
            outlineScrollView.leadingAnchor.constraint(equalTo: outlinePane.leadingAnchor),
            outlineScrollView.trailingAnchor.constraint(equalTo: outlinePane.trailingAnchor),
            outlineScrollView.bottomAnchor.constraint(equalTo: outlinePane.bottomAnchor),

            outlineEmpty.topAnchor.constraint(equalTo: outlineHeader.bottomAnchor),
            outlineEmpty.leadingAnchor.constraint(equalTo: outlinePane.leadingAnchor),
            outlineEmpty.trailingAnchor.constraint(equalTo: outlinePane.trailingAnchor),
            outlineEmpty.bottomAnchor.constraint(equalTo: outlinePane.bottomAnchor)
        ])

        let splitView = NSSplitView()
        splitView.translatesAutoresizingMaskIntoConstraints = false
        splitView.isVertical = false
        splitView.dividerStyle = .thin
        splitView.delegate = self
        splitView.addArrangedSubview(filesPane)
        splitView.addArrangedSubview(outlinePane)
        self.filesOutlineSplitView = splitView
    }

    private func makeSectionHeader(title: String, trailingButtons: [NSButton]) -> NSView {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false

        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 2
        row.translatesAutoresizingMaskIntoConstraints = false
        row.addArrangedSubview(label)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spacer)

        for button in trailingButtons {
            row.addArrangedSubview(button)
        }
        return row
    }

    private func makeHeaderIconButton(systemName: String, toolTip: String, action: Selector) -> NSButton {
        let config = NSImage.SymbolConfiguration(pointSize: 11, weight: .regular)
        let image = NSImage(systemSymbolName: systemName, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(config)
        let button = NSButton(image: image ?? NSImage(), target: self, action: action)
        button.bezelStyle = .accessoryBarAction
        button.controlSize = .small
        button.isBordered = true
        button.showsBorderOnlyWhileMouseInside = true
        button.imagePosition = .imageOnly
        button.toolTip = toolTip
        button.setContentHuggingPriority(.required, for: .horizontal)
        return button
    }

    @objc private func handleTabSegmentChanged(_ sender: NSSegmentedControl) {
        guard let tab = SidebarTab(rawValue: sender.selectedSegment) else { return }
        selectTab(tab)
    }

    @objc private func handleNewFileButton(_ sender: Any?) {
        guard let targetDir = targetDirectoryForNewFile() else { return }
        createUntitledFile(in: targetDir)
    }

    @objc private func handleNewFolderButton(_ sender: Any?) {
        guard let targetDir = targetDirectoryForNewFile() else { return }
        createUntitledFolder(in: targetDir)
    }

    private func selectTab(_ tab: SidebarTab) {
        selectedTab = tab
        if segmentedControl?.selectedSegment != tab.rawValue {
            segmentedControl?.selectedSegment = tab.rawValue
        }
        guard let container = contentContainer else { return }

        let nextView: NSView
        switch tab {
        case .files:
            guard let split = filesOutlineSplitView else { return }
            nextView = split
        case .search:
            let controller = searchHostingController ?? {
                let hc = NSHostingController(rootView: makeSearchView())
                hc.sizingOptions = []
                hc.safeAreaRegions = []
                addChild(hc)
                self.searchHostingController = hc
                return hc
            }()
            nextView = controller.view
        case .problems:
            let controller = problemsHostingController ?? {
                let hc = NSHostingController(
                    rootView: SidebarProblemsView(
                        state: document.state,
                        onOpenFileAtLine: { [weak self] url, line in
                            self?.openProjectFile(url, line: line)
                        },
                        onJumpToLine: { [weak self] line in
                            self?.jumpToLine(line)
                        }
                    )
                )
                hc.sizingOptions = []
                hc.safeAreaRegions = []
                addChild(hc)
                self.problemsHostingController = hc
                return hc
            }()
            nextView = controller.view
        case .character:
            let controller = inspectorHostingController ?? {
                let hc = NSHostingController(
                    rootView: CharacterInspectorView(
                        state: document.state,
                        onOpenFileAtLine: { [weak self] url, line in
                            self?.openProjectFile(url, line: line)
                        },
                        onJumpToLine: { [weak self] line in
                            self?.jumpToLine(line)
                        }
                    )
                )
                hc.sizingOptions = []
                hc.safeAreaRegions = []
                addChild(hc)
                self.inspectorHostingController = hc
                return hc
            }()
            nextView = controller.view
        }

        if activeContentView === nextView { return }
        activeContentView?.removeFromSuperview()

        nextView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(nextView)
        NSLayoutConstraint.activate([
            nextView.topAnchor.constraint(equalTo: container.topAnchor),
            nextView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            nextView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            nextView.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        activeContentView = nextView
    }

    private func makeSearchView() -> SidebarSearchView {
        SidebarSearchView(
            state: document.state,
            focusTrigger: focusSearchTrigger,
            onSelectMatch: { [weak self] url, range, isCurrentBuffer in
                self?.selectSearchMatch(url: url, range: range, isCurrentBuffer: isCurrentBuffer)
            },
            onReplace: { [weak self] request in
                self?.performProjectReplace(request)
            }
        )
    }

    private func observeDocumentState() {
        withObservationTracking {
            _ = document.state.projectRootURL
            _ = document.state.projectFiles
            _ = document.state.fileURL
            _ = document.state.previewAssetURL
            _ = document.state.dirtyCanonicalURLs
            _ = document.state.outlineItems
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.syncFilesAndOutline()
                self.observeDocumentState()
            }
        }
    }

    private func syncFilesAndOutline() {
        let state = document.state
        let hasProjectRoot = state.projectRootURL != nil
        let hasProjectFiles = !state.projectFiles.isEmpty

        filesNewFileButton?.isHidden = !hasProjectRoot
        filesNewFolderButton?.isHidden = !hasProjectRoot

        filesOutlineController?.updateNodes(
            state.projectFiles,
            projectRootURL: state.projectRootURL,
            activeFileURL: state.previewAssetURL ?? state.fileURL,
            dirtyFileURLs: state.dirtyCanonicalURLs
        )
        filesOutlineController?.view.isHidden = !hasProjectRoot || !hasProjectFiles

        if !hasProjectRoot {
            filesEmptyStateView?.configure(
                symbolName: "folder.badge.questionmark",
                title: "No Project Folder",
                description: "Open a .ctex project folder (⇧⌘O) or a file inside a project."
            )
            filesEmptyStateView?.isHidden = false
        } else if !hasProjectFiles {
            filesEmptyStateView?.configure(
                symbolName: "folder",
                title: "Empty Project Folder",
                description: "Use the New File or New Folder buttons above to add files."
            )
            filesEmptyStateView?.isHidden = false
        } else {
            filesEmptyStateView?.isHidden = true
        }

        let hasOutlineItems = !state.outlineItems.isEmpty
        documentOutlineController?.updateItems(state.outlineItems)
        documentOutlineController?.view.isHidden = !hasOutlineItems
        outlineEmptyStateView?.isHidden = hasOutlineItems
    }

    // MARK: - NSSplitViewDelegate

    func splitView(_ splitView: NSSplitView, constrainMinCoordinate proposedMinimumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        max(proposedMinimumPosition, 120)
    }

    func splitView(_ splitView: NSSplitView, constrainMaxCoordinate proposedMaximumPosition: CGFloat, ofSubviewAt dividerIndex: Int) -> CGFloat {
        min(proposedMaximumPosition, max(120, splitView.bounds.height - 100 - splitView.dividerThickness))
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

@MainActor
private final class SidebarEmptyStateView: NSView {
    private let iconView = NSImageView()
    private let titleLabel = NSTextField(labelWithString: "")
    private let descriptionLabel = NSTextField(wrappingLabelWithString: "")

    init(symbolName: String, title: String, description: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.contentTintColor = .secondaryLabelColor
        iconView.imageScaling = .scaleProportionallyDown

        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.alignment = .center

        descriptionLabel.font = .systemFont(ofSize: 11)
        descriptionLabel.textColor = .secondaryLabelColor
        descriptionLabel.alignment = .center
        descriptionLabel.maximumNumberOfLines = 4

        let stack = NSStackView(views: [iconView, titleLabel, descriptionLabel])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -16)
        ])

        configure(symbolName: symbolName, title: title, description: description)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(symbolName: String, title: String, description: String) {
        let config = NSImage.SymbolConfiguration(pointSize: 22, weight: .regular)
        iconView.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: title)?
            .withSymbolConfiguration(config)
        titleLabel.stringValue = title
        descriptionLabel.stringValue = description
    }
}
