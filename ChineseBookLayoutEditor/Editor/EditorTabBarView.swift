import AppKit

struct EditorTabBarActions {
    var onActivate: (UUID) -> Void = { _ in }
    var onClose: (UUID) -> Void = { _ in }
    var onCloseOthers: (UUID) -> Void = { _ in }
    var onCloseSaved: () -> Void = {}
    var onCloseAll: () -> Void = {}
    var onSave: (UUID) -> Void = { _ in }
    var onSaveAll: () -> Void = {}
    var onRevealInFinder: (URL) -> Void = { _ in }
    var onReorder: (UUID, UUID) -> Void = { _, _ in }
}

enum EditorTabBarStyle: Equatable {
    case standard
    case compactToolbar
}

@MainActor
final class EditorTabBarView: NSView {
    static let height: CGFloat = 28
    static let compactHeight: CGFloat = 26
    private static let leadingFadeWidth: CGFloat = 16
    private static let trailingFadeWidth: CGFloat = 28

    fileprivate static let dragPasteboardType = NSPasteboard.PasteboardType("com.tyuukau.cble.editorTabID")
    fileprivate static var dividerColor: NSColor {
        NSColor.separatorColor.withAlphaComponent(0.35)
    }

    let state: CtexDocumentState
    let actions: EditorTabBarActions
    let style: EditorTabBarStyle

    /// Explicit width used when hosted inside an `NSToolbarItem` (`.compactToolbar`).
    var targetWidth: CGFloat?

    private let scrollView = TabStripScrollView()
    private let documentView = FlippedTabDocumentView()
    private let tabStack = NSStackView()
    private let scrollFadeMaskLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        return layer
    }()
    private var trailingActionsContainer: NSView?
    private var trailingSeparator: NSView?
    private var tabActionsButton: NSButton?
    private var bottomDividerOverlay: TabBarBottomDividerView?

    private var tabViews: [EditorTabItemView] = []
    private var activeTabView: EditorTabItemView?
    private weak var hoveredTabView: EditorTabItemView?
    private var lastActiveBufferID: UUID?
    private var hoverTrackingArea: NSTrackingArea?
    private var boundsObserver: (any NSObjectProtocol)?
    private var endLiveScrollObserver: (any NSObjectProtocol)?
    private var windowResignKeyObserver: (any NSObjectProtocol)?
    private var menuHandlers: [Int: () -> Void] = [:]

    var tabScrollView: NSScrollView { scrollView }
    private(set) var hasLeadingOverflowFade = false
    private(set) var hasTrailingOverflowFade = false
    var hoveredTabBufferIDs: [UUID] { tabViews.filter(\.isHovered).map(\.bufferID) }
    var activeTabUsesGlassEffect: Bool { activeTabView?.usesGlassEffect ?? false }
    var activeTabGlassFrameInBar: NSRect? {
        guard let activeTabView, let glassView = activeTabView.activeGlassView, !glassView.isHidden else {
            return nil
        }
        return glassView.convert(glassView.bounds, to: self)
    }
    var inactiveTabUsesGlassEffectCount: Int {
        tabViews.filter { !$0.isActiveTab && $0.usesGlassEffect }.count
    }

    private var barHeight: CGFloat {
        style == .compactToolbar ? Self.compactHeight : Self.height
    }

    init(
        state: CtexDocumentState,
        actions: EditorTabBarActions = EditorTabBarActions(),
        style: EditorTabBarStyle = .standard
    ) {
        self.state = state
        self.actions = actions
        self.style = style
        super.init(frame: NSRect(x: 0, y: 0, width: 320, height: style == .compactToolbar ? Self.compactHeight : Self.height))
        setupViews()
        rebuildTabs()
        observeState()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    isolated deinit {
        if let boundsObserver {
            NotificationCenter.default.removeObserver(boundsObserver)
        }
        if let endLiveScrollObserver {
            NotificationCenter.default.removeObserver(endLiveScrollObserver)
        }
        if let windowResignKeyObserver {
            NotificationCenter.default.removeObserver(windowResignKeyObserver)
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let windowResignKeyObserver {
            NotificationCenter.default.removeObserver(windowResignKeyObserver)
            self.windowResignKeyObserver = nil
        }
        guard let window else {
            clearHoverState()
            return
        }
        windowResignKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.clearHoverState()
            }
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea {
            removeTrackingArea(hoverTrackingArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .mouseMoved, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        updateHoverForCurrentPointerLocation()
    }

    override func mouseMoved(with event: NSEvent) {
        updateHoverForCurrentPointerLocation()
    }

    override func mouseExited(with event: NSEvent) {
        clearHoverState()
    }

    override var mouseDownCanMoveWindow: Bool {
        style == .compactToolbar
    }

    override var intrinsicContentSize: NSSize {
        if let targetWidth {
            return NSSize(width: targetWidth, height: barHeight)
        }
        return NSSize(width: NSView.noIntrinsicMetric, height: barHeight)
    }

    override func layout() {
        super.layout()
        updateDocumentWidth()
        updateBottomDividerCutout()
        updateCompactActiveGlassClipping()
        updateScrollFadeMask()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        effectiveAppearance.performAsCurrentDrawingAppearance {
            trailingSeparator?.layer?.backgroundColor = Self.dividerColor.cgColor
        }
        bottomDividerOverlay?.needsDisplay = true
    }

    // MARK: - Setup

    private func setupViews() {
        wantsLayer = true
        clipsToBounds = true
        layer?.masksToBounds = true

        configureScrollStrip()

        if style == .standard {
            setupStandardTrailingChrome()
        } else {
            NSLayoutConstraint.activate([
                scrollView.topAnchor.constraint(equalTo: topAnchor),
                scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
                scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
                scrollView.trailingAnchor.constraint(equalTo: trailingAnchor)
            ])
        }

        observeScrollNotifications()
    }

    private func configureScrollStrip() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.wantsLayer = true
        scrollView.clipsToBounds = true
        scrollView.layer?.masksToBounds = true
        scrollView.contentView.wantsLayer = true
        scrollView.contentView.clipsToBounds = true
        scrollView.contentView.layer?.masksToBounds = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasHorizontalScroller = false
        scrollView.hasVerticalScroller = false
        scrollView.verticalScrollElasticity = .none
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentView.postsBoundsChangedNotifications = true
        scrollView.allowsMouseDownToMoveWindow = (style == .compactToolbar)

        documentView.translatesAutoresizingMaskIntoConstraints = true
        documentView.frame = NSRect(x: 0, y: 0, width: 0, height: barHeight)
        documentView.allowsMouseDownToMoveWindow = (style == .compactToolbar)

        tabStack.orientation = .horizontal
        tabStack.alignment = .centerY
        tabStack.spacing = style == .compactToolbar ? 2 : 0
        tabStack.translatesAutoresizingMaskIntoConstraints = false
        documentView.addSubview(tabStack)
        NSLayoutConstraint.activate([
            tabStack.leadingAnchor.constraint(equalTo: documentView.leadingAnchor),
            tabStack.topAnchor.constraint(equalTo: documentView.topAnchor),
            tabStack.bottomAnchor.constraint(equalTo: documentView.bottomAnchor)
        ])

        scrollView.documentView = documentView
        addSubview(scrollView)
    }

    private func setupStandardTrailingChrome() {
        let trailingContainer = NSView()
        trailingContainer.translatesAutoresizingMaskIntoConstraints = false

        let sep = NSView()
        sep.wantsLayer = true
        sep.layer?.backgroundColor = Self.dividerColor.cgColor
        sep.translatesAutoresizingMaskIntoConstraints = false
        trailingContainer.addSubview(sep)
        self.trailingSeparator = sep

        let image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: "Tab Actions")
        let button = NSButton(image: image ?? NSImage(), target: self, action: #selector(showTabActionsMenu(_:)))
        button.bezelStyle = .accessoryBar
        button.isBordered = true
        button.showsBorderOnlyWhileMouseInside = true
        button.imagePosition = .imageOnly
        button.controlSize = .small
        button.toolTip = "Tab Actions"
        button.translatesAutoresizingMaskIntoConstraints = false
        trailingContainer.addSubview(button)
        self.tabActionsButton = button

        NSLayoutConstraint.activate([
            sep.leadingAnchor.constraint(equalTo: trailingContainer.leadingAnchor),
            sep.centerYAnchor.constraint(equalTo: trailingContainer.centerYAnchor),
            sep.widthAnchor.constraint(equalToConstant: 1),
            sep.heightAnchor.constraint(equalToConstant: 14),

            button.leadingAnchor.constraint(equalTo: sep.trailingAnchor, constant: 4),
            button.trailingAnchor.constraint(equalTo: trailingContainer.trailingAnchor, constant: -4),
            button.centerYAnchor.constraint(equalTo: trailingContainer.centerYAnchor)
        ])

        addSubview(trailingContainer)
        self.trailingActionsContainer = trailingContainer

        let dividerOverlay = TabBarBottomDividerView()
        dividerOverlay.translatesAutoresizingMaskIntoConstraints = false
        addSubview(dividerOverlay)
        self.bottomDividerOverlay = dividerOverlay

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingContainer.leadingAnchor),

            trailingContainer.topAnchor.constraint(equalTo: topAnchor),
            trailingContainer.bottomAnchor.constraint(equalTo: bottomAnchor),
            trailingContainer.trailingAnchor.constraint(equalTo: trailingAnchor),

            dividerOverlay.leadingAnchor.constraint(equalTo: leadingAnchor),
            dividerOverlay.trailingAnchor.constraint(equalTo: trailingAnchor),
            dividerOverlay.bottomAnchor.constraint(equalTo: bottomAnchor),
            dividerOverlay.heightAnchor.constraint(equalToConstant: 1)
        ])
    }

    private func observeScrollNotifications() {
        boundsObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: scrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateBottomDividerCutout()
                self?.updateCompactActiveGlassClipping()
                self?.updateScrollFadeMask()
                self?.updateHoverForCurrentPointerLocation()
            }
        }

        endLiveScrollObserver = NotificationCenter.default.addObserver(
            forName: NSScrollView.didEndLiveScrollNotification,
            object: scrollView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateScrollFadeMask()
                self?.updateHoverForCurrentPointerLocation()
            }
        }
    }

    // MARK: - State Observation & Rebuild

    private func observeState() {
        withObservationTracking {
            _ = state.openBuffers
            _ = state.activeBufferID
            _ = state.projectRootURL
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.rebuildTabs()
                self.observeState()
            }
        }
    }

    private func rebuildTabs() {
        let buffers = state.openBuffers
        if style == .compactToolbar && buffers.isEmpty {
            scrollView.isHidden = true
            for view in tabViews {
                tabStack.removeArrangedSubview(view)
                view.removeFromSuperview()
            }
            tabViews.removeAll()
            activeTabView = nil
            lastActiveBufferID = nil
            return
        }

        scrollView.isHidden = false
        let titles = EditorBuffer.displayTitles(for: buffers, projectRoot: state.projectRootURL)
        let hasCleanBuffers = buffers.contains { !$0.isDirty }
        let hasAnyDirtyBuffers = state.hasDirtyBuffers

        for view in tabViews {
            tabStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        tabViews.removeAll()
        activeTabView = nil
        hoveredTabView = nil

        for (index, buffer) in buffers.enumerated() {
            let isActive = buffer.id == state.activeBufferID
            let isNextTabActive = index + 1 < buffers.count && buffers[index + 1].id == state.activeBufferID
            let itemView = EditorTabItemView(
                buffer: buffer,
                title: titles[buffer.id] ?? buffer.fileName,
                tooltip: EditorBuffer.relativePath(for: buffer.url, projectRoot: state.projectRootURL),
                isActive: isActive,
                hasLeadingSeparator: isActive && index > 0,
                isNextTabActive: isNextTabActive,
                isLastTab: index == buffers.count - 1,
                canCloseOthers: buffers.count > 1,
                hasCleanBuffers: hasCleanBuffers,
                hasAnyDirtyBuffers: hasAnyDirtyBuffers,
                style: style,
                actions: actions
            )
            tabStack.addArrangedSubview(itemView)
            tabViews.append(itemView)
            if isActive {
                activeTabView = itemView
            }
        }

        if abs(documentView.frame.height - barHeight) > 0.5 {
            documentView.frame.size.height = barHeight
        }
        tabStack.layoutSubtreeIfNeeded()
        updateDocumentWidth()

        let activeChanged = state.activeBufferID != lastActiveBufferID
        lastActiveBufferID = state.activeBufferID
        if activeChanged, let activeTabView {
            scrollTabIntoView(activeTabView)
        }
        updateBottomDividerCutout()
        updateCompactActiveGlassClipping()
        updateScrollFadeMask()
        updateHoverForCurrentPointerLocation()
    }

    private func updateScrollFadeMask() {
        let width = scrollView.bounds.width
        guard !scrollView.isHidden, width > 1 else {
            hasLeadingOverflowFade = false
            hasTrailingOverflowFade = false
            if scrollView.layer?.mask != nil {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                scrollView.layer?.mask = nil
                CATransaction.commit()
            }
            return
        }

        let docWidth = documentView.frame.width
        let visible = scrollView.documentVisibleRect
        let leadingOverflow = max(0, visible.minX)
        let trailingOverflow = max(0, docWidth - visible.maxX)

        let leadingFade: CGFloat = leadingOverflow > 1
            ? min(Self.leadingFadeWidth, leadingOverflow, width * 0.25)
            : 0
        let trailingFade: CGFloat = trailingOverflow > 1
            ? min(Self.trailingFadeWidth, trailingOverflow, width * 0.25)
            : 0

        hasLeadingOverflowFade = leadingFade > 0
        hasTrailingOverflowFade = trailingFade > 0

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        guard leadingFade > 0 || trailingFade > 0 else {
            scrollView.layer?.mask = nil
            return
        }

        let opaque = NSColor.black.cgColor
        let clear = NSColor.clear.cgColor
        let leftStop = NSNumber(value: Double(leadingFade / width))
        let rightStop = NSNumber(value: Double(1.0 - (trailingFade / width)))

        scrollFadeMaskLayer.frame = scrollView.bounds
        scrollFadeMaskLayer.colors = [
            leadingFade > 0 ? clear : opaque,
            opaque,
            opaque,
            trailingFade > 0 ? clear : opaque
        ]
        scrollFadeMaskLayer.locations = [0.0, leftStop, rightStop, 1.0]
        if scrollView.layer?.mask !== scrollFadeMaskLayer {
            scrollView.layer?.mask = scrollFadeMaskLayer
        }
    }

    private func updateCompactActiveGlassClipping() {
        guard style == .compactToolbar, let activeTabView else { return }
        let tabRectInBar = activeTabView.convert(activeTabView.bounds, to: self)
        let visibleInBar = tabRectInBar.intersection(scrollView.frame)
        if visibleInBar.isNull || visibleInBar.width < 4 {
            activeTabView.setGlassVisibleBounds(nil)
        } else {
            let visibleInTab = convert(visibleInBar, to: activeTabView)
            activeTabView.setGlassVisibleBounds(visibleInTab)
        }
    }

    // MARK: - Centralized Hover Tracking

    private func updateHoverForCurrentPointerLocation() {
        guard let window, window.isKeyWindow, !scrollView.isHidden else {
            clearHoverState()
            return
        }
        let pointInWindow = window.mouseLocationOutsideOfEventStream
        let pointInBar = convert(pointInWindow, from: nil)
        reconcileHover(forPointInBar: pointInBar)
    }

    func reconcileHover(forPointInBar pointInBar: NSPoint?) {
        let activeScrollBounds = window != nil
            ? scrollView.frame.intersection(visibleRect)
            : scrollView.frame
        guard !scrollView.isHidden,
              let pointInBar,
              activeScrollBounds.contains(pointInBar) else {
            clearHoverState()
            return
        }

        let pointInStack = tabStack.convert(pointInBar, from: self)
        let matchedTab = tabViews.first { $0.frame.contains(pointInStack) }

        if hoveredTabView !== matchedTab {
            hoveredTabView?.setHovered(false)
            hoveredTabView = matchedTab
            matchedTab?.setHovered(true)
        }

        for tab in tabViews where tab !== matchedTab && tab.isHovered {
            tab.setHovered(false)
        }

        if let matchedTab {
            let pointInTab = matchedTab.convert(pointInBar, from: self)
            matchedTab.updateCloseButtonHover(forPointInTab: pointInTab)
        }
    }

    private func clearHoverState() {
        hoveredTabView?.setHovered(false)
        hoveredTabView = nil
        for tab in tabViews where tab.isHovered {
            tab.setHovered(false)
        }
    }

    private func updateDocumentWidth() {
        let contentWidth = tabStack.fittingSize.width
        let minWidth = scrollView.bounds.width
        let width = style == .compactToolbar ? contentWidth : max(minWidth, contentWidth)
        let height = max(barHeight, scrollView.contentView.bounds.height)
        let targetFrame = NSRect(x: 0, y: 0, width: width, height: height)
        if abs(documentView.frame.width - targetFrame.width) > 0.5 || abs(documentView.frame.height - targetFrame.height) > 0.5 {
            documentView.frame = targetFrame
        }
        if abs(scrollView.contentView.bounds.origin.y) > 0.5 {
            scrollView.contentView.setBoundsOrigin(NSPoint(x: scrollView.contentView.bounds.origin.x, y: 0))
        }
    }

    private func scrollTabIntoView(_ tabView: NSView) {
        let visible = scrollView.documentVisibleRect
        let tabFrame = tabView.frame
        let targetX: CGFloat?
        if tabFrame.minX < visible.minX {
            targetX = tabFrame.minX
        } else if tabFrame.maxX > visible.maxX {
            targetX = max(0, tabFrame.maxX - visible.width)
        } else {
            targetX = nil
        }
        guard let targetX else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            scrollView.contentView.animator().setBoundsOrigin(NSPoint(x: targetX, y: 0))
        }
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    private func updateBottomDividerCutout() {
        guard style == .standard, let bottomDividerOverlay else { return }
        guard let activeTabView else {
            bottomDividerOverlay.cutoutRange = nil
            return
        }
        let rectInBar = activeTabView.convert(activeTabView.bounds, to: self)
        let scrollRectInBar = scrollView.frame
        let clampedMin = max(scrollRectInBar.minX, min(rectInBar.minX, scrollRectInBar.maxX))
        let clampedMax = max(scrollRectInBar.minX, min(rectInBar.maxX, scrollRectInBar.maxX))
        if clampedMax > clampedMin {
            bottomDividerOverlay.cutoutRange = clampedMin...clampedMax
        } else {
            bottomDividerOverlay.cutoutRange = nil
        }
    }

    // MARK: - Tab Actions Menu (.standard)

    @objc private func showTabActionsMenu(_ sender: NSButton) {
        let builder = TabClosureMenuBuilder(
            target: self,
            action: #selector(handleTabActionsMenuItem(_:))
        )

        let buffers = state.openBuffers
        let hasCleanBuffers = buffers.contains { !$0.isDirty }

        builder.addItem(title: "Save All", isEnabled: state.hasDirtyBuffers) { [actions] in
            actions.onSaveAll()
        }
        builder.addSeparator()
        if let activeID = state.activeBufferID {
            builder.addItem(title: "Close Others", isEnabled: buffers.count > 1) { [actions] in
                actions.onCloseOthers(activeID)
            }
        }
        builder.addItem(title: "Close Saved", isEnabled: hasCleanBuffers) { [actions] in
            actions.onCloseSaved()
        }
        builder.addItem(title: "Close All", isEnabled: !buffers.isEmpty) { [actions] in
            actions.onCloseAll()
        }

        menuHandlers = builder.handlers
        let origin = NSPoint(x: 0, y: sender.isFlipped ? sender.bounds.maxY + 2 : -2)
        builder.menu.popUp(positioning: nil, at: origin, in: sender)
    }

    @objc private func handleTabActionsMenuItem(_ sender: NSMenuItem) {
        menuHandlers[sender.tag]?()
    }
}

@MainActor
private final class TabClosureMenuBuilder {
    let menu: NSMenu
    private(set) var handlers: [Int: () -> Void] = [:]
    private weak var target: AnyObject?
    private let action: Selector
    private var nextTag = 1

    init(target: AnyObject, action: Selector) {
        let menu = NSMenu()
        menu.autoenablesItems = false
        self.menu = menu
        self.target = target
        self.action = action
    }

    func addItem(title: String, isEnabled: Bool = true, handler: @escaping () -> Void) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = target
        item.tag = nextTag
        item.isEnabled = isEnabled
        handlers[nextTag] = handler
        nextTag += 1
        menu.addItem(item)
    }

    func addSeparator() {
        menu.addItem(.separator())
    }
}

// MARK: - Supporting Views

@MainActor
private final class TabStripScrollView: NSScrollView {
    var allowsMouseDownToMoveWindow = false

    override var mouseDownCanMoveWindow: Bool {
        allowsMouseDownToMoveWindow
    }

    override func scrollWheel(with event: NSEvent) {
        // Horizontal-only tab strip: ignore vertical scroll gestures so the bar never shifts vertically.
        if abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) {
            return
        }
        super.scrollWheel(with: event)
    }
}

@MainActor
private final class FlippedTabDocumentView: NSView {
    var allowsMouseDownToMoveWindow = false

    override var isFlipped: Bool { true }

    override var mouseDownCanMoveWindow: Bool {
        allowsMouseDownToMoveWindow
    }
}

@MainActor
private final class TabBarBottomDividerView: NSView {
    var cutoutRange: ClosedRange<CGFloat>? {
        didSet {
            if oldValue != cutoutRange {
                needsDisplay = true
            }
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        EditorTabBarView.dividerColor.setFill()
        let full = bounds
        guard let cutout = cutoutRange else {
            full.fill()
            return
        }
        if cutout.lowerBound > full.minX {
            NSRect(x: full.minX, y: full.minY, width: cutout.lowerBound - full.minX, height: full.height).fill()
        }
        if cutout.upperBound < full.maxX {
            NSRect(x: cutout.upperBound, y: full.minY, width: full.maxX - cutout.upperBound, height: full.height).fill()
        }
    }
}

// MARK: - EditorTabItemView

@MainActor
private final class EditorTabItemView: NSView, NSDraggingSource {
    private let buffer: EditorBuffer
    private let isActive: Bool
    private let hasLeadingSeparator: Bool
    private let isNextTabActive: Bool
    private let isLastTab: Bool
    private let canCloseOthers: Bool
    private let hasCleanBuffers: Bool
    private let hasAnyDirtyBuffers: Bool
    private let style: EditorTabBarStyle
    private let actions: EditorTabBarActions

    private let titleLabel = NSTextField(labelWithString: "")
    private let dirtyDot = NSView()
    private let closeButton = TabCloseButton()
    private var topSeparator: NSView?
    private var leadingSeparator: NSView?
    private var trailingSeparator: NSView?
    private var legacyBlurView: NSVisualEffectView?
    private var glassView: NSView?
    private var glassLeadingConstraint: NSLayoutConstraint?
    private var glassTrailingConstraint: NSLayoutConstraint?
    private var glassContentLeadingConstraint: NSLayoutConstraint?

    var bufferID: UUID { buffer.id }
    var isActiveTab: Bool { isActive }
    var usesGlassEffect: Bool { glassView != nil }
    var activeGlassView: NSView? { glassView }
    private(set) var isHovered = false
    private var mouseDownPoint: NSPoint?
    private var didStartDrag = false
    private var contextMenuHandlers: [Int: () -> Void] = [:]

    private var itemHeight: CGFloat {
        style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
    }

    init(
        buffer: EditorBuffer,
        title: String,
        tooltip: String,
        isActive: Bool,
        hasLeadingSeparator: Bool,
        isNextTabActive: Bool,
        isLastTab: Bool,
        canCloseOthers: Bool,
        hasCleanBuffers: Bool,
        hasAnyDirtyBuffers: Bool,
        style: EditorTabBarStyle,
        actions: EditorTabBarActions
    ) {
        self.buffer = buffer
        self.isActive = isActive
        self.hasLeadingSeparator = hasLeadingSeparator
        self.isNextTabActive = isNextTabActive
        self.isLastTab = isLastTab
        self.canCloseOthers = canCloseOthers
        self.hasCleanBuffers = hasCleanBuffers
        self.hasAnyDirtyBuffers = hasAnyDirtyBuffers
        self.style = style
        self.actions = actions
        super.init(frame: .zero)
        self.toolTip = tooltip
        setupViews(title: title)
        registerForDraggedTypes([EditorTabBarView.dragPasteboardType])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var mouseDownCanMoveWindow: Bool { false }

    func setHovered(_ hovered: Bool) {
        guard isHovered != hovered else { return }
        isHovered = hovered
        if !hovered {
            closeButton.setHovered(false)
        }
        updateHoverAppearance()
    }

    func updateCloseButtonHover(forPointInTab pointInTab: NSPoint) {
        let closeRect = closeButton.convert(closeButton.bounds, to: self)
        closeButton.setHovered(closeRect.contains(pointInTab))
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        effectiveAppearance.performAsCurrentDrawingAppearance {
            applyColors()
        }
    }

    // MARK: - Setup & Styling

    private func setupViews(title: String) {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false

        setupLegacyBlurIfNeeded()
        let contentStack = makeContentStack(title: title)
        installContentStack(contentStack)
        setupSeparators()
        applyColors()
    }

    private func setupLegacyBlurIfNeeded() {
        guard style == .standard && isActive else { return }
        if #unavailable(macOS 26.0) {
            let blur = NSVisualEffectView()
            blur.material = .headerView
            blur.blendingMode = .withinWindow
            blur.state = .followsWindowActiveState
            blur.translatesAutoresizingMaskIntoConstraints = false
            addSubview(blur)
            NSLayoutConstraint.activate([
                blur.topAnchor.constraint(equalTo: topAnchor),
                blur.bottomAnchor.constraint(equalTo: bottomAnchor),
                blur.leadingAnchor.constraint(equalTo: leadingAnchor),
                blur.trailingAnchor.constraint(equalTo: trailingAnchor)
            ])
            legacyBlurView = blur
        }
    }

    private func makeContentStack(title: String) -> NSStackView {
        titleLabel.stringValue = title
        titleLabel.font = .systemFont(ofSize: 11.5, weight: isActive ? .medium : .regular)
        titleLabel.textColor = isActive ? .labelColor : .secondaryLabelColor
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        titleLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        dirtyDot.wantsLayer = true
        dirtyDot.layer?.cornerRadius = 3
        dirtyDot.toolTip = "Unsaved changes"
        dirtyDot.isHidden = !buffer.isDirty
        dirtyDot.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            dirtyDot.widthAnchor.constraint(equalToConstant: 6),
            dirtyDot.heightAnchor.constraint(equalToConstant: 6)
        ])

        closeButton.target = self
        closeButton.action = #selector(handleCloseClicked(_:))
        closeButton.toolTip = "Close Tab"
        closeButton.alphaValue = isActive ? 1 : 0
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            closeButton.widthAnchor.constraint(equalToConstant: 15),
            closeButton.heightAnchor.constraint(equalToConstant: 15)
        ])

        let contentStack = NSStackView(views: [titleLabel, dirtyDot, closeButton])
        contentStack.orientation = .horizontal
        contentStack.alignment = .centerY
        contentStack.spacing = 5
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        return contentStack
    }

    private func installContentStack(_ contentStack: NSStackView) {
        if style == .compactToolbar && isActive, #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = itemHeight / 2
            glass.translatesAutoresizingMaskIntoConstraints = false

            let contentContainer = NSView()
            contentContainer.wantsLayer = true
            contentContainer.clipsToBounds = true
            contentContainer.layer?.masksToBounds = true
            contentContainer.translatesAutoresizingMaskIntoConstraints = false
            contentContainer.addSubview(contentStack)

            let contentLeading = contentStack.leadingAnchor.constraint(
                equalTo: contentContainer.leadingAnchor,
                constant: 10
            )
            NSLayoutConstraint.activate([
                contentLeading,
                contentStack.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
                contentContainer.heightAnchor.constraint(equalToConstant: itemHeight)
            ])
            glass.contentView = contentContainer
            addSubview(glass)

            let glassLeading = glass.leadingAnchor.constraint(equalTo: leadingAnchor)
            let glassTrailing = glass.trailingAnchor.constraint(equalTo: trailingAnchor)
            NSLayoutConstraint.activate([
                heightAnchor.constraint(equalToConstant: itemHeight),
                widthAnchor.constraint(equalTo: contentStack.widthAnchor, constant: 17),
                glass.topAnchor.constraint(equalTo: topAnchor),
                glass.bottomAnchor.constraint(equalTo: bottomAnchor),
                glassLeading,
                glassTrailing
            ])
            glassView = glass
            glassLeadingConstraint = glassLeading
            glassTrailingConstraint = glassTrailing
            glassContentLeadingConstraint = contentLeading
        } else {
            addSubview(contentStack)

            let leadingPad: CGFloat = style == .compactToolbar ? 8 : 10
            let trailingPad: CGFloat = style == .compactToolbar ? 5 : 6
            NSLayoutConstraint.activate([
                heightAnchor.constraint(equalToConstant: itemHeight),
                contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: leadingPad),
                contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -trailingPad),
                contentStack.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
        }
    }

    private func setupSeparators() {
        if style == .standard && isActive {
            let top = makeSeparatorLine()
            addSubview(top)
            NSLayoutConstraint.activate([
                top.topAnchor.constraint(equalTo: topAnchor),
                top.leadingAnchor.constraint(equalTo: leadingAnchor),
                top.trailingAnchor.constraint(equalTo: trailingAnchor),
                top.heightAnchor.constraint(equalToConstant: 1)
            ])
            topSeparator = top
        }

        if style == .standard && hasLeadingSeparator {
            let leading = makeSeparatorLine()
            addSubview(leading)
            NSLayoutConstraint.activate([
                leading.topAnchor.constraint(equalTo: topAnchor),
                leading.bottomAnchor.constraint(equalTo: bottomAnchor),
                leading.leadingAnchor.constraint(equalTo: leadingAnchor),
                leading.widthAnchor.constraint(equalToConstant: 1)
            ])
            leadingSeparator = leading
        }

        if style == .compactToolbar {
            if !isActive && !isNextTabActive && !isLastTab {
                let trailing = makeSeparatorLine()
                addSubview(trailing)
                NSLayoutConstraint.activate([
                    trailing.trailingAnchor.constraint(equalTo: trailingAnchor),
                    trailing.centerYAnchor.constraint(equalTo: centerYAnchor),
                    trailing.widthAnchor.constraint(equalToConstant: 1),
                    trailing.heightAnchor.constraint(equalToConstant: 14)
                ])
                trailingSeparator = trailing
            }
        } else if isActive {
            let trailing = makeSeparatorLine()
            addSubview(trailing)
            NSLayoutConstraint.activate([
                trailing.topAnchor.constraint(equalTo: topAnchor),
                trailing.bottomAnchor.constraint(equalTo: bottomAnchor),
                trailing.trailingAnchor.constraint(equalTo: trailingAnchor),
                trailing.widthAnchor.constraint(equalToConstant: 1)
            ])
            trailingSeparator = trailing
        } else if !isNextTabActive {
            let trailing = makeSeparatorLine()
            addSubview(trailing)
            NSLayoutConstraint.activate([
                trailing.trailingAnchor.constraint(equalTo: trailingAnchor),
                trailing.centerYAnchor.constraint(equalTo: centerYAnchor),
                trailing.widthAnchor.constraint(equalToConstant: 1),
                trailing.heightAnchor.constraint(equalToConstant: 20)
            ])
            trailingSeparator = trailing
        }
    }

    private func makeSeparatorLine() -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    private func updateHoverAppearance() {
        closeButton.alphaValue = (isActive || isHovered) ? 1 : 0
        applyColors()
    }

    func setGlassVisibleBounds(_ visibleInTab: NSRect?) {
        guard let glassView else { return }
        guard let visibleInTab, visibleInTab.width >= 4 else {
            glassView.isHidden = true
            glassView.alphaValue = 0
            return
        }
        glassView.isHidden = false
        let leftClip = max(0, visibleInTab.minX)
        let rightClip = max(0, bounds.width - visibleInTab.maxX)
        if glassLeadingConstraint?.constant != leftClip {
            glassLeadingConstraint?.constant = leftClip
        }
        if glassTrailingConstraint?.constant != -rightClip {
            glassTrailingConstraint?.constant = -rightClip
        }
        let targetContentLeading = 10 - leftClip
        if glassContentLeadingConstraint?.constant != targetContentLeading {
            glassContentLeadingConstraint?.constant = targetContentLeading
        }
        let fadeZone: CGFloat = 24
        if leftClip > 0 || rightClip > 0 {
            glassView.alphaValue = min(1, max(0, visibleInTab.width / fadeZone))
        } else {
            glassView.alphaValue = 1
        }
        if #available(macOS 26.0, *), let glass = glassView as? NSGlassEffectView {
            let targetRadius = min(itemHeight / 2, visibleInTab.width / 2)
            if abs(glass.cornerRadius - targetRadius) > 0.25 {
                glass.cornerRadius = targetRadius
            }
        }
    }

    private func applyColors() {
        dirtyDot.layer?.backgroundColor = NSColor.controlAccentColor.cgColor

        let sepColor = EditorTabBarView.dividerColor.cgColor
        topSeparator?.layer?.backgroundColor = sepColor
        leadingSeparator?.layer?.backgroundColor = sepColor
        trailingSeparator?.layer?.backgroundColor = sepColor

        guard let layer else { return }
        if style == .compactToolbar {
            if #available(macOS 26.0, *) {
                layer.cornerRadius = itemHeight / 2
            } else {
                layer.cornerRadius = 6
            }
            layer.cornerCurve = .continuous
            if isActive {
                if glassView != nil {
                    layer.backgroundColor = nil
                    layer.borderColor = nil
                    layer.borderWidth = 0
                } else {
                    layer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.09).cgColor
                    layer.borderColor = NSColor.labelColor.withAlphaComponent(0.12).cgColor
                    layer.borderWidth = 0.5
                }
            } else if isHovered {
                layer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.05).cgColor
                layer.borderColor = nil
                layer.borderWidth = 0
            } else {
                layer.backgroundColor = nil
                layer.borderColor = nil
                layer.borderWidth = 0
            }
        } else {
            layer.cornerRadius = 0
            layer.borderWidth = 0
            if !isActive && isHovered {
                layer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.05).cgColor
            } else {
                layer.backgroundColor = nil
            }
        }
    }

    // MARK: - Interaction & Drag Reorder

    @objc private func handleCloseClicked(_ sender: Any?) {
        actions.onClose(buffer.id)
    }

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        let closeRect = closeButton.convert(closeButton.bounds, to: self)
        if closeRect.contains(location) {
            super.mouseDown(with: event)
            return
        }
        mouseDownPoint = location
        didStartDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownPoint, !didStartDrag else { return }
        let current = convert(event.locationInWindow, from: nil)
        if hypot(current.x - start.x, current.y - start.y) < 4 {
            return
        }
        didStartDrag = true
        let pasteboardItem = NSPasteboardItem()
        pasteboardItem.setString(buffer.id.uuidString, forType: EditorTabBarView.dragPasteboardType)
        let draggingItem = NSDraggingItem(pasteboardWriter: pasteboardItem)
        draggingItem.setDraggingFrame(bounds, contents: snapshotImage())
        beginDraggingSession(with: [draggingItem], event: event, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            mouseDownPoint = nil
            didStartDrag = false
        }
        guard !didStartDrag else { return }
        let location = convert(event.locationInWindow, from: nil)
        let closeRect = closeButton.convert(closeButton.bounds, to: self)
        if bounds.contains(location) && !closeRect.contains(location) {
            actions.onActivate(buffer.id)
        }
    }

    private func snapshotImage() -> NSImage {
        let image = NSImage(size: bounds.size)
        guard let rep = bitmapImageRepForCachingDisplay(in: bounds) else { return image }
        cacheDisplay(in: bounds, to: rep)
        image.addRepresentation(rep)
        return image
    }

    func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
        guard let rawID = sender.draggingPasteboard.string(forType: EditorTabBarView.dragPasteboardType),
              let draggingID = UUID(uuidString: rawID),
              draggingID != buffer.id else {
            return []
        }
        actions.onReorder(draggingID, buffer.id)
        return .move
    }

    override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
        sender.draggingPasteboard.string(forType: EditorTabBarView.dragPasteboardType) != nil ? .move : []
    }

    override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
        true
    }

    // MARK: - Context Menu

    override func menu(for event: NSEvent) -> NSMenu? {
        let builder = TabClosureMenuBuilder(
            target: self,
            action: #selector(handleContextMenuItem(_:))
        )

        let id = buffer.id
        let url = buffer.url
        builder.addItem(title: "Close") { [actions] in actions.onClose(id) }
        builder.addItem(title: "Close Others", isEnabled: canCloseOthers) { [actions] in actions.onCloseOthers(id) }
        builder.addItem(title: "Close Saved", isEnabled: hasCleanBuffers) { [actions] in actions.onCloseSaved() }
        builder.addItem(title: "Close All") { [actions] in actions.onCloseAll() }
        builder.addSeparator()
        builder.addItem(title: "Save", isEnabled: buffer.isDirty) { [actions] in actions.onSave(id) }
        builder.addItem(title: "Save All", isEnabled: hasAnyDirtyBuffers) { [actions] in actions.onSaveAll() }
        builder.addSeparator()
        builder.addItem(title: "Reveal in Finder") { [actions] in actions.onRevealInFinder(url) }

        contextMenuHandlers = builder.handlers
        return builder.menu
    }

    @objc private func handleContextMenuItem(_ sender: NSMenuItem) {
        contextMenuHandlers[sender.tag]?()
    }
}

// MARK: - TabCloseButton

@MainActor
private final class TabCloseButton: NSButton {
    private var isHovered = false {
        didSet { updateAppearance() }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        isBordered = false
        bezelStyle = .regularSquare
        imagePosition = .imageOnly
        let config = NSImage.SymbolConfiguration(pointSize: 8.5, weight: .semibold)
        image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Close Tab")?.withSymbolConfiguration(config)
        layer?.cornerRadius = 3
        layer?.cornerCurve = .continuous
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setHovered(_ hovered: Bool) {
        guard isHovered != hovered else { return }
        isHovered = hovered
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        effectiveAppearance.performAsCurrentDrawingAppearance {
            updateAppearance()
        }
    }

    private func updateAppearance() {
        contentTintColor = isHovered ? .labelColor : .secondaryLabelColor
        layer?.backgroundColor = isHovered ? NSColor.labelColor.withAlphaComponent(0.12).cgColor : nil
    }
}
