import AppKit
import SwiftUI

struct ProjectFilesOutlineView: NSViewRepresentable {
    let nodes: [ProjectFileNode]
    let activeFileURL: URL?
    let onOpenFile: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onOpenFile: onOpenFile)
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

        let scrollView = NSScrollView()
        scrollView.documentView = outlineView
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentInsets = NSEdgeInsets(top: -8, left: -4, bottom: 0, right: -4)

        context.coordinator.outlineView = outlineView
        context.coordinator.updateNodes(nodes, activeFileURL: activeFileURL)
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        context.coordinator.onOpenFile = onOpenFile
        context.coordinator.updateNodes(nodes, activeFileURL: activeFileURL)
    }

    @MainActor
    final class Coordinator: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
        var onOpenFile: (URL) -> Void
        weak var outlineView: NSOutlineView?
        private var nodes: [ProjectFileNode] = []
        private var itemWrappers: [URL: OutlineNodeWrapper] = [:]
        private var rootWrappers: [OutlineNodeWrapper] = []

        init(onOpenFile: @escaping (URL) -> Void) {
            self.onOpenFile = onOpenFile
        }

        func updateNodes(_ newNodes: [ProjectFileNode], activeFileURL: URL?) {
            if nodes != newNodes {
                nodes = newNodes
                itemWrappers.removeAll()
                rootWrappers = newNodes.map { buildWrapper(from: $0) }
                outlineView?.reloadData()
                // Expand top-level folders by default
                for wrapper in rootWrappers where wrapper.node.isDirectory {
                    outlineView?.expandItem(wrapper)
                }
            }

            if let outlineView {
                if let activeFileURL, let target = itemWrappers[activeFileURL] {
                    let row = outlineView.row(forItem: target)
                    if row >= 0, outlineView.selectedRow != row {
                        outlineView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
                    }
                } else {
                    outlineView.deselectAll(nil)
                }
            }
        }

        private func buildWrapper(from node: ProjectFileNode) -> OutlineNodeWrapper {
            let children = (node.children ?? []).map { buildWrapper(from: $0) }
            let wrapper = OutlineNodeWrapper(node: node, children: children)
            itemWrappers[node.url] = wrapper
            return wrapper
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

        // MARK: - NSOutlineViewDelegate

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
            cell.imageView?.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
            cell.imageView?.contentTintColor = .secondaryLabelColor
            cell.textField?.stringValue = wrapper.node.name
            return cell
        }
    }
}

private final class OutlineNodeWrapper: NSObject {
    let node: ProjectFileNode
    let children: [OutlineNodeWrapper]

    init(node: ProjectFileNode, children: [OutlineNodeWrapper]) {
        self.node = node
        self.children = children
    }
}
