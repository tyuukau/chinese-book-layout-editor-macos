import AppKit
import SwiftUI

struct ProjectFileActions {
    var onNewFile: (URL) -> Void = { _ in }
    var onNewFolder: (URL) -> Void = { _ in }
    var onRename: (URL) -> Void = { _ in }
    var onMove: (URL) -> Void = { _ in }
    var onMoveToDirectory: (URL, URL) -> Void = { _, _ in }
    var onDuplicate: (URL) -> Void = { _ in }
    var onTrash: (URL) -> Void = { _ in }
    var onRevealInFinder: (URL) -> Void = { _ in }
}

struct ProjectFilesOutlineView: NSViewRepresentable {
    let nodes: [ProjectFileNode]
    let projectRootURL: URL?
    let activeFileURL: URL?
    var dirtyFileURLs: Set<URL> = []
    let onOpenFile: (URL) -> Void
    var onSelectNode: (URL?) -> Void = { _ in }
    var actions: ProjectFileActions = ProjectFileActions()

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onOpenFile: onOpenFile,
            onSelectNode: onSelectNode,
            actions: actions
        )
    }

    func makeNSView(context: Context) -> NSScrollView {
        let outlineView = NSOutlineView()
        outlineView.headerView = nil
        outlineView.style = .inset
        outlineView.rowHeight = 20
        outlineView.intercellSpacing = NSSize(width: 0, height: 1)
        outlineView.backgroundColor = .clear
        outlineView.floatsGroupRows = false
        outlineView.indentationPerLevel = 12
        outlineView.autoresizesOutlineColumn = false
        outlineView.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("FileColumn"))
        column.minWidth = 80
        column.maxWidth = 10_000
        column.resizingMask = .autoresizingMask
        outlineView.addTableColumn(column)
        outlineView.outlineTableColumn = column

        outlineView.delegate = context.coordinator
        outlineView.dataSource = context.coordinator
        outlineView.target = context.coordinator
        outlineView.action = #selector(Coordinator.rowClicked(_:))
        outlineView.registerForDraggedTypes([.fileURL])
        outlineView.setDraggingSourceOperationMask(.move, forLocal: true)

        let contextMenu = NSMenu()
        contextMenu.autoenablesItems = false
        contextMenu.delegate = context.coordinator
        outlineView.menu = contextMenu

        let scrollView = NSScrollView()
        scrollView.documentView = outlineView
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentInsets = NSEdgeInsets(top: -8, left: -4, bottom: 0, right: -4)

        context.coordinator.outlineView = outlineView
        context.coordinator.updateNodes(
            nodes,
            projectRootURL: projectRootURL,
            activeFileURL: activeFileURL,
            dirtyFileURLs: dirtyFileURLs
        )
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        context.coordinator.onOpenFile = onOpenFile
        context.coordinator.onSelectNode = onSelectNode
        context.coordinator.actions = actions
        context.coordinator.updateNodes(
            nodes,
            projectRootURL: projectRootURL,
            activeFileURL: activeFileURL,
            dirtyFileURLs: dirtyFileURLs
        )
    }

    @MainActor
    final class Coordinator: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate, NSMenuDelegate {
        var onOpenFile: (URL) -> Void
        var onSelectNode: (URL?) -> Void
        var actions: ProjectFileActions
        weak var outlineView: NSOutlineView?

        private var projectRootURL: URL?
        private var nodes: [ProjectFileNode] = []
        private var dirtyFileURLs: Set<URL> = []
        private var itemWrappers: [URL: OutlineNodeWrapper] = [:]
        private var rootWrappers: [OutlineNodeWrapper] = []
        private var expandedDirectories: Set<URL> = []
        private var isApplyingProgrammaticSelection = false
        private var hasInitializedExpansion = false
        private var contextMenuTarget: ProjectFileNode?

        init(
            onOpenFile: @escaping (URL) -> Void,
            onSelectNode: @escaping (URL?) -> Void,
            actions: ProjectFileActions
        ) {
            self.onOpenFile = onOpenFile
            self.onSelectNode = onSelectNode
            self.actions = actions
        }

        func updateNodes(
            _ newNodes: [ProjectFileNode],
            projectRootURL: URL?,
            activeFileURL: URL?,
            dirtyFileURLs: Set<URL>
        ) {
            let canonicalRoot = projectRootURL.map(ProjectFileService.canonicalURL)
            if self.projectRootURL != canonicalRoot {
                self.projectRootURL = canonicalRoot
                expandedDirectories.removeAll()
                hasInitializedExpansion = false
            }

            let dirtyChanged = self.dirtyFileURLs != dirtyFileURLs
            self.dirtyFileURLs = dirtyFileURLs

            if nodes != newNodes {
                nodes = newNodes
                itemWrappers.removeAll()
                rootWrappers = newNodes.map { buildWrapper(from: $0) }
                outlineView?.reloadData()

                if !hasInitializedExpansion {
                    hasInitializedExpansion = true
                    for wrapper in rootWrappers where wrapper.node.isDirectory {
                        outlineView?.expandItem(wrapper)
                        expandedDirectories.insert(ProjectFileService.canonicalURL(wrapper.node.url))
                    }
                } else {
                    restoreExpansion(for: rootWrappers)
                }
            } else if dirtyChanged, let outlineView, outlineView.numberOfRows > 0 {
                let rows = IndexSet(integersIn: 0..<outlineView.numberOfRows)
                outlineView.reloadData(forRowIndexes: rows, columnIndexes: IndexSet(integer: 0))
            }

            if let outlineView {
                isApplyingProgrammaticSelection = true
                defer { isApplyingProgrammaticSelection = false }
                if let activeFileURL,
                   let target = itemWrappers[ProjectFileService.canonicalURL(activeFileURL)] {
                    expandAncestors(of: target.node.url)
                    let row = outlineView.row(forItem: target)
                    if row >= 0, outlineView.selectedRow != row {
                        outlineView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
                    }
                } else if activeFileURL == nil {
                    outlineView.deselectAll(nil)
                }
            }
        }

        private func buildWrapper(from node: ProjectFileNode) -> OutlineNodeWrapper {
            let children = (node.children ?? []).map { buildWrapper(from: $0) }
            let wrapper = OutlineNodeWrapper(node: node, children: children)
            itemWrappers[wrapper.canonicalURL] = wrapper
            return wrapper
        }

        private func restoreExpansion(for wrappers: [OutlineNodeWrapper]) {
            for wrapper in wrappers where wrapper.node.isDirectory {
                if expandedDirectories.contains(wrapper.canonicalURL) {
                    outlineView?.expandItem(wrapper)
                    restoreExpansion(for: wrapper.children)
                }
            }
        }

        private func expandAncestors(of url: URL) {
            guard let projectRootURL else { return }
            var current = ProjectFileService.canonicalURL(url).deletingLastPathComponent()
            var ancestors: [URL] = []
            while ProjectFileService.isInsideProject(current, projectRoot: projectRootURL),
                  current.path != projectRootURL.path {
                ancestors.append(current)
                let parent = current.deletingLastPathComponent()
                if parent.path == current.path { break }
                current = parent
            }
            for ancestor in ancestors.reversed() {
                if let wrapper = itemWrappers[ancestor] {
                    outlineView?.expandItem(wrapper)
                    expandedDirectories.insert(ancestor)
                }
            }
        }

        @objc func rowClicked(_ sender: NSOutlineView) {
            let row = sender.clickedRow
            guard row >= 0, let wrapper = sender.item(atRow: row) as? OutlineNodeWrapper else { return }
            if wrapper.node.isDirectory {
                if sender.isItemExpanded(wrapper) {
                    sender.collapseItem(wrapper)
                } else {
                    sender.expandItem(wrapper)
                }
            } else {
                onOpenFile(wrapper.node.url)
            }
        }

        // MARK: - NSMenuDelegate & Context Menu Actions

        func menuNeedsUpdate(_ menu: NSMenu) {
            menu.removeAllItems()
            guard let outlineView else { return }

            let clickedRow = outlineView.clickedRow
            if clickedRow >= 0, let wrapper = outlineView.item(atRow: clickedRow) as? OutlineNodeWrapper {
                contextMenuTarget = wrapper.node
                populateMenu(menu, for: wrapper.node)
            } else {
                contextMenuTarget = nil
                populateRootMenu(menu)
            }
        }

        private func populateMenu(_ menu: NSMenu, for node: ProjectFileNode) {
            let isProtected = projectRootURL.map {
                ProjectFileService.isProtected(node.url, projectRoot: $0)
            } ?? false

            if node.isDirectory {
                menu.addItem(makeMenuItem("New File", action: #selector(contextNewFile(_:))))
                menu.addItem(makeMenuItem("New Folder", action: #selector(contextNewFolder(_:))))
                menu.addItem(.separator())
            }

            menu.addItem(makeMenuItem("Rename…", action: #selector(contextRename(_:)), isEnabled: !isProtected))
            menu.addItem(makeMenuItem("Move…", action: #selector(contextMove(_:)), isEnabled: !isProtected))
            menu.addItem(makeMenuItem("Duplicate", action: #selector(contextDuplicate(_:))))
            menu.addItem(makeMenuItem("Move to Trash", action: #selector(contextTrash(_:)), isEnabled: !isProtected))
            menu.addItem(.separator())
            menu.addItem(makeMenuItem("Reveal in Finder", action: #selector(contextRevealInFinder(_:))))
        }

        private func populateRootMenu(_ menu: NSMenu) {
            guard projectRootURL != nil else { return }
            menu.addItem(makeMenuItem("New File", action: #selector(contextNewFile(_:))))
            menu.addItem(makeMenuItem("New Folder", action: #selector(contextNewFolder(_:))))
            menu.addItem(.separator())
            menu.addItem(makeMenuItem("Reveal in Finder", action: #selector(contextRevealInFinder(_:))))
        }

        private func makeMenuItem(_ title: String, action: Selector, isEnabled: Bool = true) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = isEnabled
            return item
        }

        private func targetDirectoryForContextCreate() -> URL? {
            if let target = contextMenuTarget {
                return target.isDirectory ? target.url : target.url.deletingLastPathComponent()
            }
            return projectRootURL
        }

        @objc private func contextNewFile(_ sender: Any?) {
            guard let dir = targetDirectoryForContextCreate() else { return }
            actions.onNewFile(dir)
        }

        @objc private func contextNewFolder(_ sender: Any?) {
            guard let dir = targetDirectoryForContextCreate() else { return }
            actions.onNewFolder(dir)
        }

        @objc private func contextRename(_ sender: Any?) {
            guard let target = contextMenuTarget else { return }
            actions.onRename(target.url)
        }

        @objc private func contextMove(_ sender: Any?) {
            guard let target = contextMenuTarget else { return }
            actions.onMove(target.url)
        }

        @objc private func contextDuplicate(_ sender: Any?) {
            guard let target = contextMenuTarget else { return }
            actions.onDuplicate(target.url)
        }

        @objc private func contextTrash(_ sender: Any?) {
            guard let target = contextMenuTarget else { return }
            actions.onTrash(target.url)
        }

        @objc private func contextRevealInFinder(_ sender: Any?) {
            if let target = contextMenuTarget {
                actions.onRevealInFinder(target.url)
            } else if let projectRootURL {
                actions.onRevealInFinder(projectRootURL)
            }
        }

        // MARK: - NSOutlineViewDataSource

        func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
            guard let wrapper = item as? OutlineNodeWrapper else {
                return rootWrappers.count
            }
            return wrapper.children.count
        }

        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            guard let wrapper = item as? OutlineNodeWrapper else {
                return rootWrappers[index]
            }
            return wrapper.children[index]
        }

        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
            guard let wrapper = item as? OutlineNodeWrapper else { return false }
            return wrapper.node.isDirectory
        }

        // MARK: - Drag and Drop

        func outlineView(_ outlineView: NSOutlineView, pasteboardWriterForItem item: Any) -> (any NSPasteboardWriting)? {
            guard let wrapper = item as? OutlineNodeWrapper,
                  let projectRootURL,
                  !ProjectFileService.isProtected(wrapper.node.url, projectRoot: projectRootURL) else {
                return nil
            }
            return wrapper.node.url as NSURL
        }

        func outlineView(
            _ outlineView: NSOutlineView,
            validateDrop info: any NSDraggingInfo,
            proposedItem item: Any?,
            proposedChildIndex index: Int
        ) -> NSDragOperation {
            guard let projectRootURL,
                  let draggedURL = draggedProjectURL(from: info.draggingPasteboard, projectRoot: projectRootURL) else {
                return []
            }

            let targetDir: URL
            if let wrapper = item as? OutlineNodeWrapper {
                guard wrapper.node.isDirectory else { return [] }
                targetDir = ProjectFileService.canonicalURL(wrapper.node.url)
            } else {
                targetDir = projectRootURL
            }

            if ProjectFileService.isSameOrDescendant(targetDir, of: draggedURL) {
                return []
            }
            if ProjectFileService.canonicalURL(draggedURL).deletingLastPathComponent().path == targetDir.path {
                return []
            }

            outlineView.setDropItem(item, dropChildIndex: NSOutlineViewDropOnItemIndex)
            return .move
        }

        func outlineView(
            _ outlineView: NSOutlineView,
            acceptDrop info: any NSDraggingInfo,
            item: Any?,
            childIndex index: Int
        ) -> Bool {
            guard let projectRootURL,
                  let draggedURL = draggedProjectURL(from: info.draggingPasteboard, projectRoot: projectRootURL) else {
                return false
            }

            let targetDir: URL
            if let wrapper = item as? OutlineNodeWrapper {
                guard wrapper.node.isDirectory else { return false }
                targetDir = ProjectFileService.canonicalURL(wrapper.node.url)
            } else {
                targetDir = projectRootURL
            }

            expandedDirectories.insert(targetDir)
            actions.onMoveToDirectory(draggedURL, targetDir)
            return true
        }

        private func draggedProjectURL(from pasteboard: NSPasteboard, projectRoot: URL) -> URL? {
            guard let urls = pasteboard.readObjects(
                forClasses: [NSURL.self],
                options: [.urlReadingFileURLsOnly: true]
            ) as? [URL],
            let first = urls.first else {
                return nil
            }
            let canonical = ProjectFileService.canonicalURL(first)
            guard ProjectFileService.isInsideProject(canonical, projectRoot: projectRoot),
                  canonical.path != projectRoot.path,
                  !ProjectFileService.isProtected(canonical, projectRoot: projectRoot) else {
                return nil
            }
            return canonical
        }

        // MARK: - NSOutlineViewDelegate

        func outlineViewSelectionDidChange(_ notification: Notification) {
            guard !isApplyingProgrammaticSelection, let outlineView else { return }
            let row = outlineView.selectedRow
            if row >= 0, let wrapper = outlineView.item(atRow: row) as? OutlineNodeWrapper {
                onSelectNode(wrapper.node.url)
            } else {
                onSelectNode(nil)
            }
        }

        func outlineViewItemDidExpand(_ notification: Notification) {
            if let wrapper = notification.userInfo?["NSObject"] as? OutlineNodeWrapper {
                expandedDirectories.insert(ProjectFileService.canonicalURL(wrapper.node.url))
            }
        }

        func outlineViewItemDidCollapse(_ notification: Notification) {
            if let wrapper = notification.userInfo?["NSObject"] as? OutlineNodeWrapper {
                expandedDirectories.remove(ProjectFileService.canonicalURL(wrapper.node.url))
            }
        }

        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            guard let wrapper = item as? OutlineNodeWrapper else { return nil }
            let identifier = NSUserInterfaceItemIdentifier("FileCell")
            let cell: NSTableCellView
            if let reused = outlineView.makeView(withIdentifier: identifier, owner: nil) as? NSTableCellView {
                cell = reused
            } else {
                cell = NSTableCellView()
                cell.identifier = identifier

                let imageView = NSImageView()
                imageView.translatesAutoresizingMaskIntoConstraints = false
                imageView.imageScaling = .scaleProportionallyDown

                let textField = NSTextField(labelWithString: "")
                textField.translatesAutoresizingMaskIntoConstraints = false
                textField.font = .systemFont(ofSize: NSFont.smallSystemFontSize + 1)
                textField.lineBreakMode = .byTruncatingMiddle

                cell.addSubview(imageView)
                cell.addSubview(textField)
                cell.imageView = imageView
                cell.textField = textField

                NSLayoutConstraint.activate([
                    imageView.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 2),
                    imageView.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                    imageView.widthAnchor.constraint(equalToConstant: 15),
                    imageView.heightAnchor.constraint(equalToConstant: 15),

                    textField.leadingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: 5),
                    textField.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
                    textField.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
                ])
            }

            let symbolName: String = {
                if wrapper.node.isDirectory { return "folder" }
                switch wrapper.node.url.pathExtension.lowercased() {
                case "svg", "png", "jpg", "jpeg", "webp":
                    return "photo"
                case "pdf":
                    return "doc.richtext"
                case "ttf", "otf":
                    return "textformat"
                default:
                    return "doc.text"
                }
            }()
            let isDirty = !wrapper.node.isDirectory
                && dirtyFileURLs.contains(wrapper.canonicalURL)
            cell.imageView?.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
            cell.imageView?.contentTintColor = isDirty ? .controlAccentColor : .secondaryLabelColor
            cell.textField?.stringValue = isDirty ? "\(wrapper.node.name) •" : wrapper.node.name
            return cell
        }
    }
}

private final class OutlineNodeWrapper: NSObject {
    let node: ProjectFileNode
    let canonicalURL: URL
    let children: [OutlineNodeWrapper]

    init(node: ProjectFileNode, children: [OutlineNodeWrapper]) {
        self.node = node
        self.canonicalURL = ProjectFileService.canonicalURL(node.url)
        self.children = children
    }
}
