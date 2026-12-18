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
    static let compactHeight: CGFloat = 40
    fileprivate static let stripHeight: CGFloat = 28
    fileprivate static let dividerTopCornerRadius: CGFloat = 8
    fileprivate static let dividerFootCornerRadius: CGFloat = 6
    fileprivate static let innerPillCornerRadius: CGFloat = 6
    fileprivate static let pillHorizontalInset: CGFloat = 3
    fileprivate static let pillVerticalInset: CGFloat = 3
    private static let stripHorizontalPadding: CGFloat = 8
    private static let leadingFadeWidth: CGFloat = 16
    private static let trailingFadeWidth: CGFloat = 28

    let state: CtexDocumentState
    let actions: EditorTabBarActions
    let style: EditorTabBarStyle

    /// Explicit width used when hosted inside an `NSToolbarItem` (`.compactToolbar`).
    var targetWidth: CGFloat?

    private let scrollView = TabStripScrollView()
    private let documentView = FlippedTabDocumentView()
    private let tabContainer = FlippedTabDocumentView()
    private let dividerOverlay = TabBarContinuousDividerOverlayView()
    private let scrollFadeMaskLayer: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.startPoint = CGPoint(x: 0, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 0.5)
        return layer
    }()

    private var tabViews: [EditorTabItemView] = []
    private var activeTabView: EditorTabItemView?
    private weak var hoveredTabView: EditorTabItemView?
    private var lastActiveBufferID: UUID?
    private var hoverTrackingArea: NSTrackingArea?
    private var boundsObserver: (any NSObjectProtocol)?
    private var endLiveScrollObserver: (any NSObjectProtocol)?
    private var windowResignKeyObserver: (any NSObjectProtocol)?
    private var menuHandlers: [Int: () -> Void] = [:]

    private struct TabDragSession {
        let originalIndex: Int
        let initialBufferIDs: [UUID]
        let initialFrames: [NSRect]
        let grabOffsetX: CGFloat
        var order: [Int]
        var currentSlotIndex: Int
        var draggedOriginX: CGFloat
        var targetXByOriginalIndex: [CGFloat]
    }
    private var dragSession: TabDragSession?
    private var isSettlingDrag = false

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
    var activeTabDividerTopCornerRadius: CGFloat {
        Self.dividerTopCornerRadius
    }
    var activeTabDividerFootCornerRadius: CGFloat {
        Self.dividerFootCornerRadius
    }
    var activeTabCornerRadius: CGFloat {
        activeTabView?.pillCornerRadius ?? 0
    }
    var activeTabDividerRangeInBar: ClosedRange<CGFloat>? {
        dividerOverlay.activeTabRange
    }
    var isDraggingTab: Bool {
        dragSession != nil
    }
    var tabViewObjectIdentifiers: [ObjectIdentifier] {
        tabViews.map { ObjectIdentifier($0) }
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
        updateStripVisuals()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        dividerOverlay.needsDisplay = true
    }

    // MARK: - Setup

    private func setupViews() {
        wantsLayer = true
        clipsToBounds = true
        layer?.masksToBounds = true

        configureScrollStrip()

        let scrollTrailingAnchor: NSLayoutXAxisAnchor = style == .standard
            ? setupStandardTrailingChrome().leadingAnchor
            : trailingAnchor

        dividerOverlay.translatesAutoresizingMaskIntoConstraints = false
        addSubview(dividerOverlay)
        NSLayoutConstraint.activate([
            scrollView.centerYAnchor.constraint(equalTo: centerYAnchor),
            scrollView.heightAnchor.constraint(equalToConstant: Self.stripHeight),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: scrollTrailingAnchor),

            dividerOverlay.leadingAnchor.constraint(equalTo: leadingAnchor),
            dividerOverlay.trailingAnchor.constraint(equalTo: trailingAnchor),
            dividerOverlay.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            dividerOverlay.heightAnchor.constraint(equalToConstant: Self.stripHeight)
        ])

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
        scrollView.horizontalScrollElasticity = .allowed
        scrollView.automaticallyAdjustsContentInsets = false
        scrollView.contentView.postsBoundsChangedNotifications = true
        scrollView.allowsMouseDownToMoveWindow = (style == .compactToolbar)

        documentView.translatesAutoresizingMaskIntoConstraints = true
        documentView.frame = NSRect(x: 0, y: 0, width: 0, height: Self.stripHeight)
        documentView.allowsMouseDownToMoveWindow = (style == .compactToolbar)

        tabContainer.translatesAutoresizingMaskIntoConstraints = true
        tabContainer.frame = NSRect(x: Self.stripHorizontalPadding, y: 0, width: 0, height: Self.stripHeight)
        tabContainer.allowsMouseDownToMoveWindow = (style == .compactToolbar)
        documentView.addSubview(tabContainer)

        scrollView.documentView = documentView
        addSubview(scrollView)
    }

    private func setupStandardTrailingChrome() -> NSView {
        let trailingContainer = NSView()
        trailingContainer.translatesAutoresizingMaskIntoConstraints = false

        let sep = NSBox()
        sep.boxType = .separator
        sep.translatesAutoresizingMaskIntoConstraints = false
        trailingContainer.addSubview(sep)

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
        NSLayoutConstraint.activate([
            trailingContainer.centerYAnchor.constraint(equalTo: centerYAnchor),
            trailingContainer.heightAnchor.constraint(equalToConstant: Self.stripHeight),
            trailingContainer.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
        return trailingContainer
    }

    private func observeScrollNotifications() {
        boundsObserver = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification,
            object: scrollView.contentView,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateStripVisuals()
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

    private func clearTabViews() {
        for view in tabViews {
            view.removeFromSuperview()
        }
        tabViews.removeAll()
        activeTabView = nil
        hoveredTabView = nil
    }

    private func rebuildTabs() {
        guard dragSession == nil, !isSettlingDrag else { return }
        let buffers = state.openBuffers
        clearTabViews()

        if style == .compactToolbar && buffers.isEmpty {
            scrollView.isHidden = true
            dividerOverlay.isHidden = true
            lastActiveBufferID = nil
            return
        }

        scrollView.isHidden = false
        dividerOverlay.isHidden = false
        let titles = EditorBuffer.displayTitles(for: buffers, projectRoot: state.projectRootURL)
        let hasCleanBuffers = buffers.contains { !$0.isDirty }
        let hasAnyDirtyBuffers = state.hasDirtyBuffers

        var cursorX: CGFloat = 0
        for (index, buffer) in buffers.enumerated() {
            let isActive = buffer.id == state.activeBufferID
            let isNextTabActive = index + 1 < buffers.count && buffers[index + 1].id == state.activeBufferID
            let itemView = EditorTabItemView(
                buffer: buffer,
                title: titles[buffer.id] ?? buffer.fileName,
                tooltip: EditorBuffer.relativePath(for: buffer.url, projectRoot: state.projectRootURL),
                isActive: isActive,
                isNextTabActive: isNextTabActive,
                isLastTab: index == buffers.count - 1,
                canCloseOthers: buffers.count > 1,
                hasCleanBuffers: hasCleanBuffers,
                hasAnyDirtyBuffers: hasAnyDirtyBuffers,
                actions: actions,
                dragHandler: self
            )
            itemView.translatesAutoresizingMaskIntoConstraints = true
            let tabWidth = ceil(itemView.fittingSize.width)
            itemView.frame = NSRect(x: cursorX, y: 0, width: tabWidth, height: Self.stripHeight)
            itemView.layoutSubtreeIfNeeded()
            tabContainer.addSubview(itemView)
            tabViews.append(itemView)
            cursorX += tabWidth
            if isActive {
                activeTabView = itemView
            }
        }

        tabContainer.frame = NSRect(x: Self.stripHorizontalPadding, y: 0, width: cursorX, height: Self.stripHeight)
        if abs(documentView.frame.height - Self.stripHeight) > 0.5 {
            documentView.frame.size.height = Self.stripHeight
        }
        updateDocumentWidth()

        let activeChanged = state.activeBufferID != lastActiveBufferID
        lastActiveBufferID = state.activeBufferID
        if activeChanged, let activeTabView {
            scrollTabIntoView(activeTabView)
        }
        updateStripVisuals()
        updateHoverForCurrentPointerLocation()
    }

    private func updateStripVisuals() {
        updateActiveTabOverlay()
        updateScrollFadeMask()
    }

    private func updateActiveTabOverlay() {
        let scrollRectInBar = scrollView.convert(scrollView.bounds, to: self)
        dividerOverlay.scrollBoundsX = scrollRectInBar.minX...scrollRectInBar.maxX
        guard let activeTabView, !scrollView.isHidden else {
            dividerOverlay.activeTabRange = nil
            return
        }
        let rectInBar = activeTabView.convert(activeTabView.bounds, to: self)
        let visibleInBar = rectInBar.intersection(scrollRectInBar)
        dividerOverlay.activeTabRange = (!visibleInBar.isNull && visibleInBar.width >= 8)
            ? visibleInBar.minX...visibleInBar.maxX
            : nil
        if visibleInBar.isNull || visibleInBar.width < 4 {
            activeTabView.setGlassVisibleBounds(nil)
        } else {
            activeTabView.setGlassVisibleBounds(convert(visibleInBar, to: activeTabView))
        }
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

    // MARK: - Centralized Hover Tracking

    private func updateHoverForCurrentPointerLocation() {
        guard dragSession == nil, !isSettlingDrag, let window, window.isKeyWindow, !scrollView.isHidden else {
            clearHoverState()
            return
        }
        let pointInWindow = window.mouseLocationOutsideOfEventStream
        let pointInBar = convert(pointInWindow, from: nil)
        reconcileHover(forPointInBar: pointInBar)
    }

    // MARK: - Direct Horizontal Tab Drag Reorder

    fileprivate func beginTabDrag(_ item: EditorTabItemView, startPointInWindow: NSPoint, currentPointInWindow: NSPoint) {
        let startInStack = tabContainer.convert(startPointInWindow, from: nil)
        let currentInStack = tabContainer.convert(currentPointInWindow, from: nil)
        beginTabDrag(item, grabOffsetX: startInStack.x - item.frame.minX, currentXInStack: currentInStack.x)
    }

    fileprivate func updateTabDrag(currentPointInWindow: NSPoint) {
        let currentInStack = tabContainer.convert(currentPointInWindow, from: nil)
        updateTabDrag(toXInStack: currentInStack.x, animated: true)
    }

    fileprivate func endTabDrag() {
        finishTabDrag(animated: true)
    }

    func beginDragForTesting(bufferID: UUID, grabOffsetX: CGFloat = 10) {
        guard let item = tabViews.first(where: { $0.bufferID == bufferID }) else { return }
        beginTabDrag(item, grabOffsetX: grabOffsetX, currentXInStack: item.frame.minX + grabOffsetX)
    }

    func updateDragForTesting(toXInStack x: CGFloat) {
        updateTabDrag(toXInStack: x, animated: false)
    }

    func endDragForTesting() {
        finishTabDrag(animated: false)
    }

    func tabFrameInContainer(for bufferID: UUID) -> NSRect? {
        tabViews.first(where: { $0.bufferID == bufferID })?.frame
    }

    private func beginTabDrag(_ item: EditorTabItemView, grabOffsetX: CGFloat, currentXInStack: CGFloat) {
        guard dragSession == nil, !isSettlingDrag, tabViews.count > 1,
              let originalIndex = tabViews.firstIndex(where: { $0 === item }) else {
            return
        }
        clearHoverState()

        let initialFrames = tabViews.map(\.frame)
        let initialBufferIDs = tabViews.map(\.bufferID)
        let order = Array(0..<tabViews.count)
        let targetX = initialFrames.map(\.minX)

        for tab in tabViews {
            tab.setTrailingSeparatorHiddenForHover(true)
        }
        // Elevate dragged tab above sibling views so its pill & text render on top.
        tabContainer.addSubview(item, positioned: .above, relativeTo: nil)

        dragSession = TabDragSession(
            originalIndex: originalIndex,
            initialBufferIDs: initialBufferIDs,
            initialFrames: initialFrames,
            grabOffsetX: grabOffsetX,
            order: order,
            currentSlotIndex: originalIndex,
            draggedOriginX: initialFrames[originalIndex].minX,
            targetXByOriginalIndex: targetX
        )

        updateTabDrag(toXInStack: currentXInStack, animated: false)
    }

    private func updateTabDrag(toXInStack pointerXInStack: CGFloat, animated: Bool) {
        guard var session = dragSession else { return }
        let draggedIdx = session.originalIndex
        let draggedWidth = session.initialFrames[draggedIdx].width
        let totalWidth = session.initialFrames.reduce(CGFloat(0)) { $0 + $1.width }
        let clampedOriginX = min(max(0, pointerXInStack - session.grabOffsetX), max(0, totalWidth - draggedWidth))
        session.draggedOriginX = clampedOriginX

        let draggedMinX = clampedOriginX
        let draggedMaxX = clampedOriginX + draggedWidth
        var didSwap = false

        // Move right when dragged trailing edge crosses right neighbor's midpoint.
        // Because left swaps check dragged leading edge against left neighbor's midpoint,
        // the forward/reverse threshold is the exact same x (zero ping-pong) and works
        // even when a wide tab is dragged past a narrower first or last tab.
        while session.currentSlotIndex + 1 < session.order.count {
            let rightOrigIdx = session.order[session.currentSlotIndex + 1]
            let rightMinX = session.targetXByOriginalIndex[rightOrigIdx]
            let rightMidX = rightMinX + session.initialFrames[rightOrigIdx].width / 2
            if draggedMaxX > rightMidX {
                session.order.swapAt(session.currentSlotIndex, session.currentSlotIndex + 1)
                session.currentSlotIndex += 1
                recomputeTargetOrigins(&session)
                didSwap = true
            } else {
                break
            }
        }

        // Move left when dragged leading edge crosses left neighbor's midpoint.
        while session.currentSlotIndex > 0 {
            let leftOrigIdx = session.order[session.currentSlotIndex - 1]
            let leftMinX = session.targetXByOriginalIndex[leftOrigIdx]
            let leftMidX = leftMinX + session.initialFrames[leftOrigIdx].width / 2
            if draggedMinX < leftMidX {
                session.order.swapAt(session.currentSlotIndex, session.currentSlotIndex - 1)
                session.currentSlotIndex -= 1
                recomputeTargetOrigins(&session)
                didSwap = true
            } else {
                break
            }
        }

        dragSession = session

        // Move the actual NSView frame so live NSGlassEffectView pill + text track the cursor at 120 Hz.
        let draggedView = tabViews[draggedIdx]
        draggedView.setFrameOrigin(NSPoint(x: clampedOriginX, y: 0))

        // Smoothly slide displaced neighbor NSViews into their new slots.
        if didSwap {
            if animated {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.18
                    context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.2, 1.0)
                    context.allowsImplicitAnimation = true
                    for origIdx in session.order where origIdx != draggedIdx {
                        let targetX = session.targetXByOriginalIndex[origIdx]
                        tabViews[origIdx].animator().setFrameOrigin(NSPoint(x: targetX, y: 0))
                    }
                } completionHandler: { [weak self] in
                    MainActor.assumeIsolated {
                        self?.updateStripVisuals()
                    }
                }
            } else {
                for origIdx in session.order where origIdx != draggedIdx {
                    let targetX = session.targetXByOriginalIndex[origIdx]
                    tabViews[origIdx].setFrameOrigin(NSPoint(x: targetX, y: 0))
                }
            }
        }

        // Gently auto-scroll if dragging near leading/trailing edges of an overflowing strip.
        autoScrollDuringDrag(draggedMinX: clampedOriginX, draggedMaxX: clampedOriginX + draggedWidth)
        updateStripVisuals()
    }

    private func recomputeTargetOrigins(_ session: inout TabDragSession) {
        var cursorX: CGFloat = 0
        for origIdx in session.order {
            session.targetXByOriginalIndex[origIdx] = cursorX
            cursorX += session.initialFrames[origIdx].width
        }
    }

    private func autoScrollDuringDrag(draggedMinX: CGFloat, draggedMaxX: CGFloat) {
        let visible = scrollView.documentVisibleRect
        let maxScrollX = max(0, documentView.frame.width - visible.width)
        guard maxScrollX > 0 else { return }
        let docMinX = draggedMinX + Self.stripHorizontalPadding
        let docMaxX = draggedMaxX + Self.stripHorizontalPadding
        let edgeMargin: CGFloat = 20
        var newOriginX = visible.minX
        if docMaxX > visible.maxX - edgeMargin {
            newOriginX = min(maxScrollX, visible.minX + 10)
        } else if docMinX < visible.minX + edgeMargin {
            newOriginX = max(0, visible.minX - 10)
        }
        if abs(newOriginX - visible.minX) > 0.5 {
            scrollView.contentView.setBoundsOrigin(NSPoint(x: newOriginX, y: 0))
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }
    }

    private func finishTabDrag(animated: Bool) {
        guard let session = dragSession else { return }
        let draggedIdx = session.originalIndex
        let draggedView = tabViews[draggedIdx]
        let finalX = session.targetXByOriginalIndex[draggedIdx]
        let moved = session.currentSlotIndex != session.originalIndex
        let sourceID = session.initialBufferIDs[session.originalIndex]
        let targetID = session.initialBufferIDs[session.currentSlotIndex]

        if !animated {
            draggedView.setFrameOrigin(NSPoint(x: finalX, y: 0))
            finalizeTabDrag(moved: moved, sourceID: sourceID, targetID: targetID)
            return
        }

        isSettlingDrag = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.2, 1.0)
            context.allowsImplicitAnimation = true
            draggedView.animator().setFrameOrigin(NSPoint(x: finalX, y: 0))
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                self?.finalizeTabDrag(moved: moved, sourceID: sourceID, targetID: targetID)
            }
        }
        updateStripVisuals()
    }

    private func finalizeTabDrag(moved: Bool, sourceID: UUID, targetID: UUID) {
        for tab in tabViews {
            tab.setTrailingSeparatorHiddenForHover(false)
        }
        dragSession = nil
        isSettlingDrag = false
        if moved {
            actions.onReorder(sourceID, targetID)
            rebuildTabs()
        } else {
            updateStripVisuals()
            updateHoverForCurrentPointerLocation()
        }
    }

    func reconcileHover(forPointInBar pointInBar: NSPoint?) {
        let scrollRectInBar = scrollView.convert(scrollView.bounds, to: self)
        let activeScrollBounds = window != nil
            ? scrollRectInBar.intersection(visibleRect)
            : scrollRectInBar
        guard !scrollView.isHidden,
              let pointInBar,
              activeScrollBounds.contains(pointInBar) else {
            clearHoverState()
            return
        }

        let pointInStack = tabContainer.convert(pointInBar, from: self)
        let matchedTab = tabViews.first { $0.frame.contains(pointInStack) }

        if hoveredTabView !== matchedTab {
            hoveredTabView?.setHovered(false)
            hoveredTabView = matchedTab
            matchedTab?.setHovered(true)
            updateHoverSeparators()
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
        let hadHover = hoveredTabView != nil || tabViews.contains(where: \.isHovered)
        hoveredTabView?.setHovered(false)
        hoveredTabView = nil
        for tab in tabViews where tab.isHovered {
            tab.setHovered(false)
        }
        if hadHover {
            updateHoverSeparators()
        }
    }

    private func updateHoverSeparators() {
        let hoveredIndex = tabViews.firstIndex { $0 === hoveredTabView }
        for (index, tab) in tabViews.enumerated() {
            let hideForHover = hoveredIndex == index || hoveredIndex == index + 1
            tab.setTrailingSeparatorHiddenForHover(hideForHover)
        }
    }

    private func updateDocumentWidth() {
        let contentWidth = tabContainer.frame.width + Self.stripHorizontalPadding * 2
        let minWidth = scrollView.bounds.width
        let width = max(minWidth, contentWidth)
        let height = max(Self.stripHeight, scrollView.contentView.bounds.height)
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
        guard visible.width > 0 else { return }
        let tabFrame = tabView.convert(tabView.bounds, to: documentView)
        let maxScrollX = max(0, documentView.frame.width - visible.width)
        let pad = Self.stripHorizontalPadding

        let targetX: CGFloat?
        if tabView === tabViews.last && maxScrollX > 0 {
            // New or last tab causing overflow: scroll all the way to the right dead end.
            targetX = maxScrollX
        } else if tabFrame.minX - pad < visible.minX {
            targetX = max(0, tabFrame.minX - pad)
        } else if tabFrame.maxX + pad > visible.maxX {
            targetX = min(maxScrollX, max(0, tabFrame.maxX + pad - visible.width))
        } else {
            targetX = nil
        }
        guard let targetX, abs(targetX - visible.minX) > 0.5 else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            scrollView.contentView.animator().setBoundsOrigin(NSPoint(x: targetX, y: 0))
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.scrollView.reflectScrolledClipView(self.scrollView.contentView)
                self.updateStripVisuals()
            }
        }
        scrollView.reflectScrolledClipView(scrollView.contentView)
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
private final class TabBarContinuousDividerOverlayView: NSView {
    var activeTabRange: ClosedRange<CGFloat>? {
        didSet {
            if oldValue != activeTabRange {
                needsDisplay = true
            }
        }
    }
    var scrollBoundsX: ClosedRange<CGFloat>? {
        didSet {
            if oldValue != scrollBoundsX {
                needsDisplay = true
            }
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let w = bounds.width
        let h = bounds.height
        guard w > 0, h > 2 else { return }

        let yB: CGFloat = 0.5
        let yT: CGFloat = h - 0.5
        let rTop = EditorTabBarView.dividerTopCornerRadius
        let rFoot = EditorTabBarView.dividerFootCornerRadius

        let path = CGMutablePath()
        if let active = activeTabRange, active.upperBound - active.lowerBound >= 8 {
            let x0 = active.lowerBound + 0.5
            let x1 = active.upperBound - 0.5
            let minX = scrollBoundsX?.lowerBound ?? 0
            let maxX = scrollBoundsX?.upperBound ?? w
            let lf = min(rFoot, max(0, x0 - minX))
            let rf = min(rFoot, max(0, maxX - x1))
            let rt = min(rTop, max(0, (x1 - x0) / 2))

            path.move(to: CGPoint(x: 0, y: yB))
            path.addLine(to: CGPoint(x: x0 - lf, y: yB))
            if lf > 0.5 {
                path.addQuadCurve(to: CGPoint(x: x0, y: yB + lf), control: CGPoint(x: x0, y: yB))
            }
            path.addLine(to: CGPoint(x: x0, y: yT - rt))
            if rt > 0.5 {
                path.addQuadCurve(to: CGPoint(x: x0 + rt, y: yT), control: CGPoint(x: x0, y: yT))
            }
            path.addLine(to: CGPoint(x: x1 - rt, y: yT))
            if rt > 0.5 {
                path.addQuadCurve(to: CGPoint(x: x1, y: yT - rt), control: CGPoint(x: x1, y: yT))
            }
            path.addLine(to: CGPoint(x: x1, y: yB + rf))
            if rf > 0.5 {
                path.addQuadCurve(to: CGPoint(x: x1 + rf, y: yB), control: CGPoint(x: x1, y: yB))
            }
            path.addLine(to: CGPoint(x: w, y: yB))
        } else {
            path.move(to: CGPoint(x: 0, y: yB))
            path.addLine(to: CGPoint(x: w, y: yB))
        }

        effectiveAppearance.performAsCurrentDrawingAppearance {
            context.setStrokeColor(NSColor.separatorColor.cgColor)
            context.setLineWidth(1)
            context.setLineCap(.butt)
            context.setLineJoin(.round)
            context.addPath(path)
            context.strokePath()
        }
    }
}

// MARK: - EditorTabItemView

@MainActor
private final class EditorTabItemView: NSView {
    private static let separatorHeight: CGFloat = 16
    private static let innerPillHeight: CGFloat = EditorTabBarView.stripHeight - EditorTabBarView.pillVerticalInset * 2

    private let buffer: EditorBuffer
    private let isActive: Bool
    private let isNextTabActive: Bool
    private let isLastTab: Bool
    private let canCloseOthers: Bool
    private let hasCleanBuffers: Bool
    private let hasAnyDirtyBuffers: Bool
    private let actions: EditorTabBarActions
    private weak var dragHandler: EditorTabBarView?

    private let titleLabel = NSTextField(labelWithString: "")
    private let dirtyDot = NSView()
    private let closeButton = TabCloseButton()
    private let pillBackgroundView = NSView()
    private var trailingSeparator: NSView?
    private var glassView: NSView?
    private var glassLeadingConstraint: NSLayoutConstraint?
    private var glassTrailingConstraint: NSLayoutConstraint?
    private var glassContentLeadingConstraint: NSLayoutConstraint?

    var bufferID: UUID { buffer.id }
    var isActiveTab: Bool { isActive }
    var usesGlassEffect: Bool { glassView != nil }
    var activeGlassView: NSView? { glassView }
    var pillCornerRadius: CGFloat {
        if #available(macOS 26.0, *), let glass = glassView as? NSGlassEffectView {
            return glass.cornerRadius
        }
        return pillBackgroundView.layer?.cornerRadius ?? EditorTabBarView.innerPillCornerRadius
    }
    private(set) var isHovered = false
    private var mouseDownPointInWindow: NSPoint?
    private var didStartDrag = false
    private var contextMenuHandlers: [Int: () -> Void] = [:]

    init(
        buffer: EditorBuffer,
        title: String,
        tooltip: String,
        isActive: Bool,
        isNextTabActive: Bool,
        isLastTab: Bool,
        canCloseOthers: Bool,
        hasCleanBuffers: Bool,
        hasAnyDirtyBuffers: Bool,
        actions: EditorTabBarActions,
        dragHandler: EditorTabBarView?
    ) {
        self.buffer = buffer
        self.isActive = isActive
        self.isNextTabActive = isNextTabActive
        self.isLastTab = isLastTab
        self.canCloseOthers = canCloseOthers
        self.hasCleanBuffers = hasCleanBuffers
        self.hasAnyDirtyBuffers = hasAnyDirtyBuffers
        self.actions = actions
        self.dragHandler = dragHandler
        super.init(frame: .zero)
        self.toolTip = tooltip
        setupViews(title: title)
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

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            applyColors()
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyColors()
    }

    func setTrailingSeparatorHiddenForHover(_ hidden: Bool) {
        trailingSeparator?.isHidden = hidden
    }

    // MARK: - Setup & Styling

    private func setupViews(title: String) {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false

        let contentStack = makeContentStack(title: title)
        installContentStack(contentStack)
        setupSeparators()
        applyColors()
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
        let hInset = EditorTabBarView.pillHorizontalInset
        let vInset = EditorTabBarView.pillVerticalInset
        let innerLeadPad: CGFloat = 8
        let innerTrailPad: CGFloat = 5

        if isActive, #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.style = .regular
            glass.cornerRadius = EditorTabBarView.innerPillCornerRadius
            glass.translatesAutoresizingMaskIntoConstraints = false

            let contentContainer = NSView()
            contentContainer.wantsLayer = true
            contentContainer.clipsToBounds = true
            contentContainer.layer?.masksToBounds = true
            contentContainer.translatesAutoresizingMaskIntoConstraints = false
            contentContainer.addSubview(contentStack)

            let contentLeading = contentStack.leadingAnchor.constraint(
                equalTo: contentContainer.leadingAnchor,
                constant: innerLeadPad
            )
            NSLayoutConstraint.activate([
                contentLeading,
                contentStack.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
                contentContainer.heightAnchor.constraint(equalToConstant: Self.innerPillHeight)
            ])
            glass.contentView = contentContainer
            addSubview(glass)

            let glassLeading = glass.leadingAnchor.constraint(equalTo: leadingAnchor, constant: hInset)
            let glassTrailing = glass.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -hInset)
            NSLayoutConstraint.activate([
                heightAnchor.constraint(equalToConstant: EditorTabBarView.stripHeight),
                widthAnchor.constraint(equalTo: contentStack.widthAnchor, constant: innerLeadPad + innerTrailPad + hInset * 2),
                glass.topAnchor.constraint(equalTo: topAnchor, constant: vInset),
                glass.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -vInset),
                glassLeading,
                glassTrailing
            ])
            glassView = glass
            glassLeadingConstraint = glassLeading
            glassTrailingConstraint = glassTrailing
            glassContentLeadingConstraint = contentLeading
        } else {
            pillBackgroundView.wantsLayer = true
            pillBackgroundView.layer?.cornerRadius = EditorTabBarView.innerPillCornerRadius
            pillBackgroundView.layer?.cornerCurve = .continuous
            pillBackgroundView.translatesAutoresizingMaskIntoConstraints = false
            addSubview(pillBackgroundView)
            addSubview(contentStack)

            NSLayoutConstraint.activate([
                heightAnchor.constraint(equalToConstant: EditorTabBarView.stripHeight),
                pillBackgroundView.topAnchor.constraint(equalTo: topAnchor, constant: vInset),
                pillBackgroundView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -vInset),
                pillBackgroundView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: hInset),
                pillBackgroundView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -hInset),

                contentStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: hInset + innerLeadPad),
                contentStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -(hInset + innerTrailPad)),
                contentStack.centerYAnchor.constraint(equalTo: pillBackgroundView.centerYAnchor)
            ])
        }
    }

    private func setupSeparators() {
        guard !isActive && !isNextTabActive && !isLastTab else { return }
        let trailing = NSView()
        trailing.wantsLayer = true
        trailing.layer?.cornerRadius = 0.5
        trailing.translatesAutoresizingMaskIntoConstraints = false
        addSubview(trailing)
        NSLayoutConstraint.activate([
            trailing.trailingAnchor.constraint(equalTo: trailingAnchor),
            trailing.centerYAnchor.constraint(equalTo: pillBackgroundView.centerYAnchor),
            trailing.widthAnchor.constraint(equalToConstant: 1),
            trailing.heightAnchor.constraint(equalToConstant: Self.separatorHeight)
        ])
        trailingSeparator = trailing
    }

    private func updateHoverAppearance() {
        closeButton.alphaValue = (isActive || isHovered) ? 1 : 0
        applyColors()
    }

    func setGlassVisibleBounds(_ visibleInTab: NSRect?) {
        guard let glassView else { return }
        let hInset = EditorTabBarView.pillHorizontalInset
        guard let visibleInTab,
              case let clippedMinX = max(hInset, visibleInTab.minX),
              case let clippedMaxX = min(bounds.width - hInset, visibleInTab.maxX),
              clippedMaxX - clippedMinX >= 4 else {
            glassView.isHidden = true
            glassView.alphaValue = 0
            return
        }
        let visiblePillWidth = clippedMaxX - clippedMinX
        glassView.isHidden = false
        let rightInset = bounds.width - clippedMaxX
        if glassLeadingConstraint?.constant != clippedMinX {
            glassLeadingConstraint?.constant = clippedMinX
        }
        if glassTrailingConstraint?.constant != -rightInset {
            glassTrailingConstraint?.constant = -rightInset
        }
        let extraLeftClip = max(0, clippedMinX - hInset)
        let targetContentLeading: CGFloat = 8 - extraLeftClip
        if glassContentLeadingConstraint?.constant != targetContentLeading {
            glassContentLeadingConstraint?.constant = targetContentLeading
        }
        let fadeZone: CGFloat = 24
        if extraLeftClip > 0 || rightInset > hInset {
            glassView.alphaValue = min(1, max(0, visiblePillWidth / fadeZone))
        } else {
            glassView.alphaValue = 1
        }
        if #available(macOS 26.0, *), let glass = glassView as? NSGlassEffectView {
            let targetRadius = min(EditorTabBarView.innerPillCornerRadius, visiblePillWidth / 2)
            if abs(glass.cornerRadius - targetRadius) > 0.25 {
                glass.cornerRadius = targetRadius
            }
        }
    }

    private func applyColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            dirtyDot.layer?.backgroundColor = NSColor.controlAccentColor.cgColor
            let isDark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            trailingSeparator?.layer?.backgroundColor = NSColor.labelColor
                .withAlphaComponent(isDark ? 0.18 : 0.16)
                .cgColor

            guard let bgLayer = pillBackgroundView.layer else { return }
            bgLayer.cornerRadius = EditorTabBarView.innerPillCornerRadius
            bgLayer.cornerCurve = .continuous
            if isActive && glassView == nil {
                bgLayer.backgroundColor = isDark
                    ? NSColor.white.withAlphaComponent(0.12).cgColor
                    : NSColor.controlBackgroundColor.cgColor
                bgLayer.borderColor = NSColor.labelColor.withAlphaComponent(0.10).cgColor
                bgLayer.borderWidth = 0.5
            } else if !isActive && isHovered {
                bgLayer.backgroundColor = NSColor.labelColor.withAlphaComponent(0.05).cgColor
                bgLayer.borderColor = nil
                bgLayer.borderWidth = 0
            } else {
                bgLayer.backgroundColor = nil
                bgLayer.borderColor = nil
                bgLayer.borderWidth = 0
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
        mouseDownPointInWindow = event.locationInWindow
        didStartDrag = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = mouseDownPointInWindow else { return }
        let current = event.locationInWindow
        if !didStartDrag {
            if hypot(current.x - start.x, current.y - start.y) < 4 {
                return
            }
            didStartDrag = true
            dragHandler?.beginTabDrag(self, startPointInWindow: start, currentPointInWindow: current)
        } else {
            dragHandler?.updateTabDrag(currentPointInWindow: current)
        }
    }

    override func mouseUp(with event: NSEvent) {
        defer {
            mouseDownPointInWindow = nil
            didStartDrag = false
        }
        if didStartDrag {
            dragHandler?.endTabDrag()
            return
        }
        let location = convert(event.locationInWindow, from: nil)
        let closeRect = closeButton.convert(closeButton.bounds, to: self)
        if bounds.contains(location) && !closeRect.contains(location) {
            actions.onActivate(buffer.id)
        }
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
        layer?.cornerRadius = 4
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
