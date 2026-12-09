import AppKit
import SwiftUI

struct DocumentOutlineNSView: NSViewRepresentable {
    let items: [OutlineItem]
    let onJumpToLine: (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onJumpToLine: onJumpToLine)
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

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("OutlineColumn"))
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
        context.coordinator.updateItems(items)
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        context.coordinator.onJumpToLine = onJumpToLine
        context.coordinator.updateItems(items)
        context.coordinator.outlineView?.sizeLastColumnToFit()
    }

    @MainActor
    final class Coordinator: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
        var onJumpToLine: (Int) -> Void
        weak var outlineView: NSOutlineView?
        private var items: [OutlineItem] = []
        private var rootNodes: [OutlineItemNode] = []

        init(onJumpToLine: @escaping (Int) -> Void) {
            self.onJumpToLine = onJumpToLine
        }

        func updateItems(_ newItems: [OutlineItem]) {
            guard items != newItems else { return }
            items = newItems
            rootNodes = Self.buildTree(from: newItems)
            outlineView?.reloadData()
            outlineView?.expandItem(nil, expandChildren: true)
            outlineView?.sizeLastColumnToFit()
        }

        private static func buildTree(from items: [OutlineItem]) -> [OutlineItemNode] {
            var roots: [OutlineItemNode] = []
            var stack: [OutlineItemNode] = []

            for item in items {
                let node = OutlineItemNode(item: item)
                while let last = stack.last, last.item.level >= item.level {
                    stack.removeLast()
                }
                if let parent = stack.last {
                    parent.children.append(node)
                } else {
                    roots.append(node)
                }
                stack.append(node)
            }
            return roots
        }

        @objc func rowClicked(_ sender: NSOutlineView) {
            let row = sender.clickedRow
            guard row >= 0, let node = sender.item(atRow: row) as? OutlineItemNode else { return }
            onJumpToLine(node.item.lineNumber)
        }

        // MARK: - NSOutlineViewDataSource

        func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
            guard let node = item as? OutlineItemNode else {
                return rootNodes.count
            }
            return node.children.count
        }

        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            guard let node = item as? OutlineItemNode else {
                return rootNodes[index]
            }
            return node.children[index]
        }

        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
            guard let node = item as? OutlineItemNode else { return false }
            return !node.children.isEmpty
        }

        // MARK: - NSOutlineViewDelegate

        func outlineViewItemDidExpand(_ notification: Notification) {
            outlineView?.sizeLastColumnToFit()
        }

        func outlineViewItemDidCollapse(_ notification: Notification) {
            outlineView?.sizeLastColumnToFit()
        }

        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            guard let node = item as? OutlineItemNode else { return nil }
            let identifier = NSUserInterfaceItemIdentifier("OutlineCell")
            let cell: OutlineRowCellView
            if let reused = outlineView.makeView(withIdentifier: identifier, owner: nil) as? OutlineRowCellView {
                cell = reused
            } else {
                cell = OutlineRowCellView()
                cell.identifier = identifier
            }

            cell.configure(title: node.item.title, lineNumber: node.item.lineNumber)
            return cell
        }
    }
}

private final class OutlineItemNode: NSObject {
    let item: OutlineItem
    var children: [OutlineItemNode] = []

    init(item: OutlineItem) {
        self.item = item
    }
}

private final class OutlineRowCellView: NSTableCellView {
    private let titleLabel = NSTextField(labelWithString: "")
    private let lineLabel = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize + 1)
        titleLabel.lineBreakMode = .byTruncatingTail

        lineLabel.translatesAutoresizingMaskIntoConstraints = false
        lineLabel.font = .monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize - 1, weight: .regular)
        lineLabel.textColor = .secondaryLabelColor
        lineLabel.setContentHuggingPriority(.required, for: .horizontal)
        lineLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        addSubview(titleLabel)
        addSubview(lineLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: lineLabel.leadingAnchor, constant: -6),

            lineLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            lineLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, lineNumber: Int) {
        titleLabel.stringValue = title
        lineLabel.stringValue = "L\(lineNumber)"
    }
}
