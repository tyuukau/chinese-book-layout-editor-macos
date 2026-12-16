import AppKit

@MainActor
final class DocumentOutlineViewController: NSViewController, NSOutlineViewDataSource, NSOutlineViewDelegate {
    var onJumpToLine: (Int) -> Void
    private var outlineView: NSOutlineView?
    private let sectionHeaderItem = OutlineSectionHeaderItem()
    private var items: [OutlineItem] = []
    private var rootNodes: [OutlineItemNode] = []

    init(onJumpToLine: @escaping (Int) -> Void) {
        self.onJumpToLine = onJumpToLine
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let (scrollView, outlineView) = NSOutlineView.makeSidebarSourceList(
            columnIdentifier: "OutlineColumn",
            delegate: self,
            dataSource: self,
            target: self,
            action: #selector(rowClicked(_:))
        )
        self.outlineView = outlineView
        self.view = scrollView
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        outlineView?.sizeLastColumnToFit()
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
                return 1 + rootNodes.count
            }
            return node.children.count
        }

        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            guard let node = item as? OutlineItemNode else {
                return index == 0 ? sectionHeaderItem : rootNodes[index - 1]
            }
            return node.children[index]
        }

        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
            guard let node = item as? OutlineItemNode else { return false }
            return !node.children.isEmpty
        }

        func outlineView(_ outlineView: NSOutlineView, isGroupItem item: Any) -> Bool {
            item is OutlineSectionHeaderItem
        }

        func outlineView(_ outlineView: NSOutlineView, shouldSelectItem item: Any) -> Bool {
            !(item is OutlineSectionHeaderItem)
        }

        func outlineView(_ outlineView: NSOutlineView, heightOfRowByItem item: Any) -> CGFloat {
            item is OutlineSectionHeaderItem ? 22 : 20
        }

        // MARK: - NSOutlineViewDelegate

        func outlineViewItemDidExpand(_ notification: Notification) {
            outlineView?.sizeLastColumnToFit()
        }

        func outlineViewItemDidCollapse(_ notification: Notification) {
            outlineView?.sizeLastColumnToFit()
        }

        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            if item is OutlineSectionHeaderItem {
                let identifier = NSUserInterfaceItemIdentifier("OutlineSectionHeaderCell")
                let cell: OutlineSectionHeaderCellView
                if let reused = outlineView.makeView(withIdentifier: identifier, owner: nil) as? OutlineSectionHeaderCellView {
                    cell = reused
                } else {
                    cell = OutlineSectionHeaderCellView()
                    cell.identifier = identifier
                }
                return cell
            }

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

private final class OutlineSectionHeaderItem: NSObject {}

@MainActor
private final class OutlineSectionHeaderCellView: NSTableCellView {
    private let titleLabel = NSTextField(labelWithString: "OUTLINE")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 10, weight: .semibold)
        titleLabel.textColor = .secondaryLabelColor
        addSubview(titleLabel)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            titleLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
        self.textField = titleLabel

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

extension NSOutlineView {
    /// Builds a standard `.sourceList` `NSOutlineView` wrapped in a borderless `NSScrollView`
    /// shared by Sidebar Files and Outline panes.
    static func makeSidebarSourceList(
        columnIdentifier: String,
        delegate: any NSOutlineViewDelegate,
        dataSource: any NSOutlineViewDataSource,
        target: AnyObject,
        action: Selector
    ) -> (scrollView: NSScrollView, outlineView: NSOutlineView) {
        let outlineView = NSOutlineView()
        outlineView.headerView = nil
        outlineView.style = .sourceList
        outlineView.rowHeight = 20
        outlineView.intercellSpacing = NSSize(width: 0, height: 1)
        outlineView.backgroundColor = .clear
        outlineView.floatsGroupRows = false
        outlineView.indentationPerLevel = 12
        outlineView.autoresizesOutlineColumn = false
        outlineView.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(columnIdentifier))
        column.minWidth = 80
        column.maxWidth = 10_000
        column.resizingMask = .autoresizingMask
        outlineView.addTableColumn(column)
        outlineView.outlineTableColumn = column

        outlineView.delegate = delegate
        outlineView.dataSource = dataSource
        outlineView.target = target
        outlineView.action = action

        let scrollView = NSScrollView()
        scrollView.documentView = outlineView
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentInsets = NSEdgeInsetsZero

        return (scrollView, outlineView)
    }
}
