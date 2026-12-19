import AppKit
import QuartzCore
import SwiftUI

private enum EditorPopoverKind: Int, Hashable {
    case structure = 1
    case columns = 2
    case scopes = 3
    case annotation = 4
    case flow = 5
    case image = 6
    case font = 7
    case fishtail = 8
}

@MainActor
final class EditorToolsBarView: NSView, NSPopoverDelegate {
    static let height: CGFloat = 28

    private let onInsertSnippet: (String, Int) -> Void
    private let onWrapSelection: (String, String) -> Void
    private let onToggleComment: () -> Void
    private let svgFilesProvider: () -> [ProjectSVGFile]
    private let configuredFontsProvider: @MainActor @Sendable () async -> [String: String]
    private let onSelectFont: (InstalledCJKFont) -> Void
    private let fishtailTargetFileProvider: @MainActor @Sendable () async -> String?
    private let onAddFishtail: (FishtailSetupEntryRequest) -> Void
    private let onShowTabActions: ((NSView) -> Void)?

    private let popover: NSPopover
    private var activePopoverKind: EditorPopoverKind?
    private weak var activePopoverAnchor: NSView?
    private var contentTrailingConstraint: NSLayoutConstraint?
    private var tabActionsContainer: NSView?
    private(set) var tabActionsButton: NSButton?

    private static let tabActionsWidth: CGFloat = 32

    var showsTabActionsButton: Bool = false {
        didSet {
            guard showsTabActionsButton != oldValue else { return }
            updateTabActionsVisibility()
        }
    }

    init(
        onInsertSnippet: @escaping (String, Int) -> Void,
        onWrapSelection: @escaping (String, String) -> Void,
        onToggleComment: @escaping () -> Void,
        svgFilesProvider: @escaping () -> [ProjectSVGFile],
        configuredFontsProvider: @escaping @MainActor @Sendable () async -> [String: String],
        onSelectFont: @escaping (InstalledCJKFont) -> Void,
        fishtailTargetFileProvider: @escaping @MainActor @Sendable () async -> String? = { nil },
        onAddFishtail: @escaping (FishtailSetupEntryRequest) -> Void = { _ in },
        onShowTabActions: ((NSView) -> Void)? = nil,
        scrollable: Bool = true
    ) {
        self.onInsertSnippet = onInsertSnippet
        self.onWrapSelection = onWrapSelection
        self.onToggleComment = onToggleComment
        self.svgFilesProvider = svgFilesProvider
        self.configuredFontsProvider = configuredFontsProvider
        self.onSelectFont = onSelectFont
        self.fishtailTargetFileProvider = fishtailTargetFileProvider
        self.onAddFishtail = onAddFishtail
        self.onShowTabActions = onShowTabActions

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false
        self.popover = popover

        super.init(frame: NSRect(x: 0, y: 0, width: 480, height: Self.height))
        popover.delegate = self

        setupView(scrollable: scrollable)
        FishtailPreviewCache.shared.preloadIfNeeded()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: Self.height)
    }

    // MARK: - View Construction

    private func setupView(scrollable: Bool) {
        translatesAutoresizingMaskIntoConstraints = false

        let contentStack = makeToolbarStack()

        if scrollable {
            let scrollView = NSScrollView()
            scrollView.translatesAutoresizingMaskIntoConstraints = false
            scrollView.drawsBackground = false
            scrollView.borderType = .noBorder
            scrollView.hasHorizontalScroller = false
            scrollView.hasVerticalScroller = false
            scrollView.autohidesScrollers = true
            scrollView.verticalScrollElasticity = .none
            scrollView.horizontalScrollElasticity = .automatic

            let documentContainer = NSView()
            documentContainer.translatesAutoresizingMaskIntoConstraints = false
            documentContainer.addSubview(contentStack)
            NSLayoutConstraint.activate([
                contentStack.leadingAnchor.constraint(equalTo: documentContainer.leadingAnchor, constant: 10),
                contentStack.trailingAnchor.constraint(equalTo: documentContainer.trailingAnchor, constant: -10),
                contentStack.centerYAnchor.constraint(equalTo: documentContainer.centerYAnchor),
                documentContainer.heightAnchor.constraint(equalToConstant: Self.height)
            ])

            scrollView.documentView = documentContainer
            addSubview(scrollView)
            let trailingConstraint = scrollView.trailingAnchor.constraint(equalTo: trailingAnchor)
            self.contentTrailingConstraint = trailingConstraint
            NSLayoutConstraint.activate([
                scrollView.topAnchor.constraint(equalTo: topAnchor),
                scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
                scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
                trailingConstraint
            ])
        } else {
            addSubview(contentStack)
            let trailingConstraint = contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10)
            self.contentTrailingConstraint = trailingConstraint
            NSLayoutConstraint.activate([
                contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
                trailingConstraint,
                contentStack.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
        }

        setupTrailingTabActions()
        updateTabActionsVisibility()

        if #unavailable(macOS 26.0) {
            let bottomDivider = NSBox()
            bottomDivider.boxType = .separator
            bottomDivider.translatesAutoresizingMaskIntoConstraints = false
            addSubview(bottomDivider)
            NSLayoutConstraint.activate([
                bottomDivider.leadingAnchor.constraint(equalTo: leadingAnchor),
                bottomDivider.trailingAnchor.constraint(equalTo: trailingAnchor),
                bottomDivider.bottomAnchor.constraint(equalTo: bottomAnchor),
                bottomDivider.heightAnchor.constraint(equalToConstant: 1)
            ])
        }

        heightAnchor.constraint(equalToConstant: Self.height).isActive = true
    }

    private func setupTrailingTabActions() {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.isHidden = true
        addSubview(container)

        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(separator)

        let image = NSImage(systemSymbolName: "ellipsis", accessibilityDescription: "Tab Actions")
        let button = NSButton(
            image: image ?? NSImage(),
            target: self,
            action: #selector(handleTabActionsButton(_:))
        )
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .accessoryBar
        button.isBordered = true
        button.showsBorderOnlyWhileMouseInside = true
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        button.controlSize = .small
        button.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        button.toolTip = "Tab Actions"
        button.setAccessibilityLabel("Tab Actions")
        container.addSubview(button)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: topAnchor),
            container.bottomAnchor.constraint(equalTo: bottomAnchor),
            container.trailingAnchor.constraint(equalTo: trailingAnchor),
            container.widthAnchor.constraint(equalToConstant: Self.tabActionsWidth),

            separator.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            separator.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            separator.widthAnchor.constraint(equalToConstant: 1),
            separator.heightAnchor.constraint(equalToConstant: 14),

            button.centerXAnchor.constraint(equalTo: container.centerXAnchor, constant: 1),
            button.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            button.widthAnchor.constraint(equalToConstant: 24),
            button.heightAnchor.constraint(equalToConstant: 20)
        ])

        self.tabActionsContainer = container
        self.tabActionsButton = button
    }

    private func updateTabActionsVisibility() {
        tabActionsContainer?.isHidden = !showsTabActionsButton
        let isScrollable = contentTrailingConstraint?.firstItem is NSScrollView
        if isScrollable {
            contentTrailingConstraint?.constant = showsTabActionsButton ? -Self.tabActionsWidth : 0
        } else {
            contentTrailingConstraint?.constant = showsTabActionsButton ? -(Self.tabActionsWidth + 10) : -10
        }
    }

    @objc private func handleTabActionsButton(_ sender: NSButton) {
        onShowTabActions?(sender)
    }

    private func makeToolbarStack() -> NSStackView {
        // Group 1: Structure, Columns, Scopes, Flow (4)
        let group1 = makeGroupStack([
            makePopoverButton(kind: .structure, systemImage: "number", toolTip: "Insert structure command"),
            makePopoverButton(kind: .columns, systemImage: "rectangle.split.2x1", toolTip: "Column commands (\\dcol / \\lcol / \\rcol)"),
            makePopoverButton(kind: .scopes, systemImage: "curlybraces", toolTip: "Insert scope or layout command"),
            makePopoverButton(kind: .flow, systemImage: "arrow.up.to.line", toolTip: "Honorific elevation & flow breaks")
        ])

        // Group 2: Small & Annotation Marks (2)
        let group2 = makeGroupStack([
            makeActionButton(
                systemImage: "textformat.size.smaller",
                toolTip: "Wrap in \\small{...}",
                action: #selector(handleSmallButton(_:))
            ),
            makePopoverButton(kind: .annotation, systemImage: "circle.inset.filled", toolTip: "Insert annotation mark (\\m[...])")
        ])

        // Group 3: Comment, Image, Font, Fishtail (4)
        let group3 = makeGroupStack([
            makeActionButton(
                systemImage: "percent",
                toolTip: "Toggle comment (⌘/)",
                action: #selector(handleToggleCommentButton(_:))
            ),
            makePopoverButton(kind: .image, systemImage: "photo", toolTip: "Insert column image (\\image)"),
            makePopoverButton(kind: .font, systemImage: "textformat", toolTip: "Insert font into \\setup[font]"),
            makeBarButton(
                image: Self.makeFishtailMenuIconImage(accessibilityDescription: "Add fishtail to \\setup[fishtail]"),
                toolTip: "Add fishtail to \\setup[fishtail]",
                action: #selector(handlePopoverButton(_:)),
                tag: EditorPopoverKind.fishtail.rawValue
            )
        ])

        let outer = NSStackView(views: [
            group1,
            makeGroupDivider(),
            group2,
            makeGroupDivider(),
            group3
        ])
        outer.orientation = .horizontal
        outer.alignment = .centerY
        outer.spacing = 6
        outer.translatesAutoresizingMaskIntoConstraints = false
        return outer
    }

    private func makeGroupStack(_ views: [NSView]) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 2
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }

    private func makeGroupDivider() -> NSBox {
        let box = NSBox()
        box.boxType = .separator
        box.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            box.widthAnchor.constraint(equalToConstant: 1),
            box.heightAnchor.constraint(equalToConstant: 12)
        ])
        return box
    }

    private func makeActionButton(systemImage: String, toolTip: String, action: Selector) -> NSButton {
        let config = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        let image = NSImage(systemSymbolName: systemImage, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(config)
        return makeBarButton(image: image ?? NSImage(), toolTip: toolTip, action: action)
    }

    private func makePopoverButton(kind: EditorPopoverKind, systemImage: String, toolTip: String) -> NSButton {
        makeBarButton(
            image: Self.makeMenuIconImage(systemImage: systemImage, accessibilityDescription: toolTip),
            toolTip: toolTip,
            action: #selector(handlePopoverButton(_:)),
            tag: kind.rawValue
        )
    }

    private func makeBarButton(
        image: NSImage,
        toolTip: String,
        action: Selector,
        tag: Int = 0
    ) -> NSButton {
        let button = NSButton(image: image, target: self, action: action)
        button.tag = tag
        button.bezelStyle = .accessoryBarAction
        button.controlSize = .small
        button.isBordered = true
        button.showsBorderOnlyWhileMouseInside = true
        button.contentTintColor = .labelColor
        button.imagePosition = .imageOnly
        button.toolTip = toolTip
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return button
    }

    private static func makeMenuIconImage(systemImage: String, accessibilityDescription: String) -> NSImage {
        let mainConfig = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        let chevronConfig = NSImage.SymbolConfiguration(pointSize: 8, weight: .semibold)
        let mainIcon = NSImage(systemSymbolName: systemImage, accessibilityDescription: accessibilityDescription)?
            .withSymbolConfiguration(mainConfig)
        let chevronIcon = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)?
            .withSymbolConfiguration(chevronConfig)

        let totalSize = NSSize(width: 24, height: 14)
        let composite = NSImage(size: totalSize, flipped: false) { _ in
            if let mainIcon {
                let s = mainIcon.size
                let rect = NSRect(
                    x: (14 - s.width) / 2,
                    y: (14 - s.height) / 2,
                    width: s.width,
                    height: s.height
                )
                mainIcon.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)
            }
            if let chevronIcon {
                let s = chevronIcon.size
                let rect = NSRect(
                    x: 16 + (8 - s.width) / 2,
                    y: (14 - s.height) / 2,
                    width: s.width,
                    height: s.height
                )
                chevronIcon.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 0.65)
            }
            return true
        }
        composite.isTemplate = true
        composite.accessibilityDescription = accessibilityDescription
        return composite
    }

    private static func makeFishtailMenuIconImage(accessibilityDescription: String) -> NSImage {
        let chevronConfig = NSImage.SymbolConfiguration(pointSize: 8, weight: .semibold)
        let chevronIcon = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)?
            .withSymbolConfiguration(chevronConfig)

        let totalSize = NSSize(width: 24, height: 14)
        let composite = NSImage(size: totalSize, flipped: false) { _ in
            // Classic woodblock fishtail silhouette (y = 2.5...11.5, vertically centered at y = 7.0)
            let path = NSBezierPath()
            path.move(to: NSPoint(x: 2.0, y: 9.5))
            path.line(to: NSPoint(x: 12.0, y: 9.5))
            path.line(to: NSPoint(x: 12.0, y: 2.5))
            path.line(to: NSPoint(x: 7.0, y: 5.8))
            path.line(to: NSPoint(x: 2.0, y: 2.5))
            path.close()
            NSColor.black.setFill()
            path.fill()

            let rule = NSBezierPath()
            rule.move(to: NSPoint(x: 2.0, y: 11.0))
            rule.line(to: NSPoint(x: 12.0, y: 11.0))
            rule.lineWidth = 1.0
            NSColor.black.setStroke()
            rule.stroke()

            if let chevronIcon {
                let s = chevronIcon.size
                let rect = NSRect(
                    x: 16 + (8 - s.width) / 2,
                    y: (14 - s.height) / 2,
                    width: s.width,
                    height: s.height
                )
                chevronIcon.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 0.65)
            }
            return true
        }
        composite.isTemplate = true
        composite.accessibilityDescription = accessibilityDescription
        return composite
    }

    // MARK: - Actions & Popovers

    @objc private func handleSmallButton(_ sender: NSButton) {
        closePopover()
        onWrapSelection("\\small{", "}")
    }

    @objc private func handleToggleCommentButton(_ sender: NSButton) {
        closePopover()
        onToggleComment()
    }

    @objc private func handlePopoverButton(_ sender: NSButton) {
        guard let kind = EditorPopoverKind(rawValue: sender.tag) else { return }
        if popover.isShown && activePopoverKind == kind {
            closePopover()
            return
        }
        if popover.isShown {
            popover.close()
        }
        guard sender.window != nil else { return }

        let contentController = makePopoverContentController(for: kind)
        activePopoverAnchor = sender
        switch kind {
        case .font:
            popover.contentSize = FontSetupPickerPopoverView.popoverSize
        case .fishtail:
            let fishtailVC = contentController as? FishtailSetupPopoverController
            let naturalH = fishtailVC?.computeNaturalHeight() ?? 480
            let maxH = maxFishtailPopoverHeight(below: sender)
            let initialH = min(maxH, max(320, naturalH))
            popover.contentSize = NSSize(width: FishtailSetupPopoverController.popoverWidth, height: initialH)
        default:
            popover.contentSize = .zero
        }
        popover.contentViewController = contentController
        activePopoverKind = kind
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .maxY)
    }

    private func maxFishtailPopoverHeight(below anchor: NSView?) -> CGFloat {
        if let anchor, let win = anchor.window, let screen = win.screen {
            let rectInWindow = anchor.convert(anchor.bounds, to: nil)
            let rectOnScreen = win.convertToScreen(rectInWindow)
            // Keep popover strictly below the toolbar button so NSPopover never shifts upward
            let spaceBelow = rectOnScreen.minY - screen.visibleFrame.minY - 24
            return max(320, floor(spaceBelow))
        }
        return 760
    }

    private func updateFishtailPopoverHeight(_ newHeight: CGFloat, animated: Bool) {
        guard popover.isShown, activePopoverKind == .fishtail else { return }
        let maxH = maxFishtailPopoverHeight(below: activePopoverAnchor)
        let clampedH = min(maxH, max(320, ceil(newHeight)))
        let targetSize = NSSize(width: FishtailSetupPopoverController.popoverWidth, height: clampedH)
        let currentH = popover.contentSize.height
        let deltaH = targetSize.height - currentH
        guard abs(deltaH) > 1.0 else { return }

        if animated,
           !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
           let popoverWindow = popover.contentViewController?.view.window {
            // Animate the popover window frame directly (top-pinned: maxY stays fixed,
            // bottom edge glides strictly downward/upward like classic macOS Preferences).
            let currentFrame = popoverWindow.frame
            let targetFrame = NSRect(
                x: currentFrame.origin.x,
                y: currentFrame.origin.y - deltaH,
                width: currentFrame.width,
                height: currentFrame.height + deltaH
            )
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.22
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                ctx.allowsImplicitAnimation = true
                popoverWindow.animator().setFrame(targetFrame, display: true)
            } completionHandler: { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, self.popover.isShown, self.activePopoverKind == .fishtail else { return }
                    self.popover.contentSize = targetSize
                }
            }
        } else {
            popover.contentSize = targetSize
        }
    }

    private func closePopover() {
        if popover.isShown {
            popover.close()
        }
        activePopoverKind = nil
        activePopoverAnchor = nil
    }

    func popoverDidClose(_ notification: Notification) {
        activePopoverKind = nil
        activePopoverAnchor = nil
        popover.contentViewController = nil
        popover.contentSize = .zero
    }

    private func makePopoverContentController(for kind: EditorPopoverKind) -> NSViewController {
        switch kind {
        case .structure:
            return makeCommandPopover(title: "Structure", items: structureItems())
        case .columns:
            return makeCommandPopover(title: "Columns", items: columnItems())
        case .scopes:
            return makeCommandPopover(title: "Scopes & Layout", items: scopeItems())
        case .annotation:
            return makeHostingController(
                AnnotationPickerPopoverView(
                    onSelectSpec: { [weak self] spec in
                        self?.onWrapSelection("\\m[\(spec)]{", "}")
                    },
                    onDismiss: { [weak self] in self?.closePopover() }
                )
            )
        case .flow:
            return makeCommandPopover(title: "Elevation & Flow", items: flowItems())
        case .image:
            return makeHostingController(
                ImagePickerPopoverView(
                    svgFiles: svgFilesProvider(),
                    onSelectPath: { [weak self] relativePath in
                        self?.onInsertSnippet("\\image{\(relativePath)}", 0)
                    },
                    onInsertEmpty: { [weak self] in
                        self?.onInsertSnippet("\\image{}", 1)
                    },
                    onDismiss: { [weak self] in self?.closePopover() }
                )
            )
        case .font:
            return makeHostingController(
                FontSetupPickerPopoverView(
                    configuredFontsProvider: configuredFontsProvider,
                    onSelectFont: { [weak self] font in
                        self?.onSelectFont(font)
                    },
                    onDismiss: { [weak self] in self?.closePopover() }
                ),
                fixedSize: FontSetupPickerPopoverView.popoverSize
            )
        case .fishtail:
            return FishtailSetupPopoverController(
                targetFileNameProvider: fishtailTargetFileProvider,
                onAddFishtail: { [weak self] request in
                    self?.onAddFishtail(request)
                },
                onPreferredHeightChange: { [weak self] newHeight, animated in
                    self?.updateFishtailPopoverHeight(newHeight, animated: animated)
                },
                onDismiss: { [weak self] in self?.closePopover() }
            )
        }
    }

    private func makeCommandPopover(title: String, items: [CommandPopoverItem]) -> NSViewController {
        makeHostingController(
            CommandPopoverView(
                title: title,
                items: items,
                onDismiss: { [weak self] in self?.closePopover() }
            )
        )
    }

    private func structureItems() -> [CommandPopoverItem] {
        [
            CommandPopoverItem(title: "Juan", code: "\\juan{}") { [weak self] in self?.onInsertSnippet("\\juan{}", 1) },
            CommandPopoverItem(title: "Section", code: "\\section{}") { [weak self] in self?.onInsertSnippet("\\section{}", 1) },
            CommandPopoverItem(title: "Subsection", code: "\\subsection{}") { [weak self] in self?.onInsertSnippet("\\subsection{}", 1) },
            CommandPopoverItem(title: "Juan opening", code: "juanopening") { [weak self] in self?.onInsertSnippet("\\begin{juanopening}\n\n\\end{juanopening}", 19) },
            CommandPopoverItem(title: "Include file", code: "\\include{}") { [weak self] in self?.onInsertSnippet("\\include{}", 1) }
        ]
    }

    private func columnItems() -> [CommandPopoverItem] {
        [
            CommandPopoverItem(title: "Dual col", code: "\\dcol{}") { [weak self] in self?.onWrapSelection("\\dcol{", "}") },
            CommandPopoverItem(title: "Dual col (flow)", code: "\\dcol[.flow]{}") { [weak self] in self?.onWrapSelection("\\dcol[.flow]{", "}") },
            CommandPopoverItem(title: "Half col (right)", code: "\\rcol{}") { [weak self] in self?.onWrapSelection("\\rcol{", "}") },
            CommandPopoverItem(title: "Half col (left)", code: "\\lcol{}") { [weak self] in self?.onWrapSelection("\\lcol{", "}") }
        ]
    }

    private func scopeItems() -> [CommandPopoverItem] {
        [
            CommandPopoverItem(title: "Brace scope", code: "{ ... }") { [weak self] in self?.onWrapSelection("{", "}") },
            CommandPopoverItem(title: "Paragraph layout", code: "\\parlayout[...]") { [weak self] in self?.onInsertSnippet("\\parlayout[indent:1;]", 1) },
            CommandPopoverItem(title: "Text style", code: "\\text[...]") { [weak self] in self?.onInsertSnippet("\\text[full[normal[size:25];];]", 1) }
        ]
    }

    private func flowItems() -> [CommandPopoverItem] {
        [
            CommandPopoverItem(title: "平抬", code: "\\tai") { [weak self] in self?.onInsertSnippet("\\tai", 0) },
            CommandPopoverItem(title: "單抬", code: "\\tai[1]") { [weak self] in self?.onInsertSnippet("\\tai[1]", 0) },
            CommandPopoverItem(title: "雙抬", code: "\\tai[2]") { [weak self] in self?.onInsertSnippet("\\tai[2]", 0) },
            CommandPopoverItem(title: "三抬", code: "\\tai[3]") { [weak self] in self?.onInsertSnippet("\\tai[3]", 0) },
            CommandPopoverItem(title: "挪抬", code: "\\nuotai") { [weak self] in self?.onInsertSnippet("\\nuotai", 0) },
            .divider,
            CommandPopoverItem(title: "Pushup", code: "\\pushup[1]") { [weak self] in self?.onInsertSnippet("\\pushup[1]", 0) },
            CommandPopoverItem(title: "New column", code: "\\newline") { [weak self] in self?.onInsertSnippet("\\newline", 0) },
            CommandPopoverItem(title: "Last column", code: "\\lastcol") { [weak self] in self?.onInsertSnippet("\\lastcol", 0) },
            CommandPopoverItem(title: "New page", code: "\\newpage") { [weak self] in self?.onInsertSnippet("\\newpage", 0) },
            CommandPopoverItem(title: "New folio", code: "\\newfolio") { [weak self] in self?.onInsertSnippet("\\newfolio", 0) }
        ]
    }

    private func makeHostingController<Content: View>(
        _ rootView: Content,
        fixedSize: NSSize? = nil
    ) -> NSHostingController<Content> {
        let controller = NSHostingController(rootView: rootView)
        if let fixedSize {
            controller.sizingOptions = []
            controller.preferredContentSize = fixedSize
        } else {
            controller.sizingOptions = .preferredContentSize
        }
        return controller
    }
}
