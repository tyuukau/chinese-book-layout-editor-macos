import AppKit
import os
import PDFKit

/// Transparent, non-interactive Retina vector overlay hosted inside `PDFView.documentView`.
/// Renders sync highlights and vertical-rl text selection via `CAShapeLayer` so edges stay
/// crisp at every zoom level (avoiding `PDFAnnotation`'s low-DPI `.stamp` bitmap cache).
@MainActor
private final class PDFHighlightOverlayView: NSView {
    let selectionLayer = CAShapeLayer()
    let syncHighlightLayer = CAShapeLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        autoresizingMask = [.width, .height]
        selectionLayer.lineWidth = 0
        syncHighlightLayer.lineWidth = 1.5
        syncHighlightLayer.lineJoin = .round
        layer?.addSublayer(selectionLayer)
        layer?.addSublayer(syncHighlightLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateContentsScale()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        updateContentsScale()
    }

    func updateContentsScale() {
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        layer?.contentsScale = scale
        selectionLayer.contentsScale = scale
        syncHighlightLayer.contentsScale = scale
    }
}

/// Native `PDFView` subclass for live woodblock layout preview.
/// Backed by a real AppKit `NSScrollView`, so macOS 26 `NSScrollPocket` works natively
/// on `preview-titlebar` and `preview-accessory`, while vertical-rl subcolumn selection,
/// sync highlights, and `Go to Source` hit-testing run directly in Swift + CoreGraphics.
@MainActor
final class WoodblockPDFView: PDFView, NSMenuItemValidation {
    var onZoomDelta: ((Double) -> Void)?
    var onGoToSourceAtPoint: ((NSPoint) -> Void)?
    var onGoToSourceFromSelection: (() -> Bool)?
    var onClearHighlights: (() -> Void)?
    var onSelectionMouseDown: ((NSPoint) -> Bool)?
    var onSelectionMouseDragged: ((NSPoint) -> Void)?
    var onSelectionMouseUp: ((NSPoint) -> Void)?
    var onCopySelection: (() -> String?)?
    var onSelectAll: (() -> Void)?
    var hasSelectableContent: (() -> Bool)?

    private let highlightOverlayView = PDFHighlightOverlayView(frame: .zero)
    private var isDraggingCustomSelection = false

    var highlightRectsByPageIndex: [Int: [CGRect]] = [:] {
        didSet { rebuildOverlayPaths() }
    }

    var selectionRectsByPageIndex: [Int: [CGRect]] = [:] {
        didSet { rebuildOverlayPaths() }
    }

    var highlightFillColor: NSColor = NSColor(srgbRed: 1.0, green: 0.78, blue: 0.0, alpha: 0.30) {
        didSet {
            if !highlightRectsByPageIndex.isEmpty {
                rebuildOverlayPaths()
            }
        }
    }

    var highlightOutlineColor: NSColor = NSColor(srgbRed: 1.0, green: 0.63, blue: 0.0, alpha: 0.80) {
        didSet {
            if !highlightRectsByPageIndex.isEmpty {
                rebuildOverlayPaths()
            }
        }
    }

    private var lastContextMenuPointInWindow: NSPoint?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        configureDefaults()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureDefaults()
    }

    private func configureDefaults() {
        displayMode = .singlePageContinuous
        displayDirection = .vertical
        displaysPageBreaks = true
        pageBreakMargins = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        autoScales = false
        minScaleFactor = 0.05
        maxScaleFactor = 4.0
        scaleFactor = 1.0
        applyThemeBackground()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyThemeBackground()
        rebuildOverlayPaths()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyThemeBackground()
        rebuildOverlayPaths()
    }

    override func layout() {
        super.layout()
        if !highlightRectsByPageIndex.isEmpty || !selectionRectsByPageIndex.isEmpty {
            rebuildOverlayPaths()
        }
    }

    func applyThemeBackground() {
        let appearance = effectiveAppearance
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let themeName = ThemeManager.shared.resolvedThemeName(inDarkMode: isDark)
        let bgColor = ThemeManager.shared.theme(named: themeName).background.color
        appearance.performAsCurrentDrawingAppearance {
            self.backgroundColor = bgColor
        }
    }

    private func ensureOverlayAttached() -> PDFHighlightOverlayView? {
        guard let docView = documentView ?? (subviews.first { $0 is NSScrollView } as? NSScrollView)?.documentView else {
            return nil
        }
        if highlightOverlayView.superview !== docView {
            highlightOverlayView.removeFromSuperview()
            highlightOverlayView.frame = docView.bounds
            docView.addSubview(highlightOverlayView, positioned: .above, relativeTo: nil)
        } else if highlightOverlayView.frame != docView.bounds {
            highlightOverlayView.frame = docView.bounds
        }
        highlightOverlayView.updateContentsScale()
        return highlightOverlayView
    }

    func rebuildOverlayPaths() {
        guard let overlay = ensureOverlayAttached() else { return }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        guard let document else {
            overlay.syncHighlightLayer.path = nil
            overlay.selectionLayer.path = nil
            return
        }

        // Sync highlights (Go to Preview)
        if highlightRectsByPageIndex.isEmpty {
            overlay.syncHighlightLayer.path = nil
        } else {
            let syncPath = CGMutablePath()
            for (pageIndex, rects) in highlightRectsByPageIndex {
                guard pageIndex >= 0, pageIndex < document.pageCount,
                      let page = document.page(at: pageIndex) else {
                    continue
                }
                for rect in rects {
                    let viewRect = convert(rect, from: page)
                    let overlayRect = overlay.convert(viewRect, from: self).insetBy(dx: 0.75, dy: 0.75)
                    guard overlayRect.width > 0.5, overlayRect.height > 0.5 else { continue }
                    let radius = min(4.0, min(overlayRect.width, overlayRect.height) * 0.5)
                    syncPath.addRoundedRect(in: overlayRect, cornerWidth: radius, cornerHeight: radius)
                }
            }
            effectiveAppearance.performAsCurrentDrawingAppearance {
                overlay.syncHighlightLayer.fillColor = highlightFillColor.cgColor
                overlay.syncHighlightLayer.strokeColor = highlightOutlineColor.cgColor
            }
            overlay.syncHighlightLayer.lineWidth = 1.5
            overlay.syncHighlightLayer.path = syncPath
        }

        // Custom vertical-rl text selection
        if selectionRectsByPageIndex.isEmpty {
            overlay.selectionLayer.path = nil
        } else {
            let selectionPath = CGMutablePath()
            for (pageIndex, rects) in selectionRectsByPageIndex {
                guard pageIndex >= 0, pageIndex < document.pageCount,
                      let page = document.page(at: pageIndex) else {
                    continue
                }
                for rect in rects {
                    let viewRect = convert(rect, from: page)
                    let overlayRect = overlay.convert(viewRect, from: self)
                    guard overlayRect.width > 0.5, overlayRect.height > 0.5 else { continue }
                    let radius = min(2.0, min(overlayRect.width, overlayRect.height) * 0.5)
                    selectionPath.addRoundedRect(in: overlayRect, cornerWidth: radius, cornerHeight: radius)
                }
            }
            effectiveAppearance.performAsCurrentDrawingAppearance {
                overlay.selectionLayer.fillColor = NSColor.selectedTextBackgroundColor.withAlphaComponent(0.45).cgColor
            }
            overlay.selectionLayer.path = selectionPath
        }
    }

    override func scrollWheel(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags.contains(.command) || flags.contains(.control) {
            let delta = Double(event.scrollingDeltaY)
            if delta != 0 {
                let scaleStep = event.hasPreciseScrollingDeltas ? 0.004 : 0.04
                let factor = max(0.5, min(2.0, exp(delta * scaleStep)))
                onZoomDelta?(factor)
            }
            return
        }
        super.scrollWheel(with: event)
    }

    override func mouseDown(with event: NSEvent) {
        if event.buttonNumber == 0 {
            window?.makeFirstResponder(self)
            onClearHighlights?()
            let localPoint = convert(event.locationInWindow, from: nil)
            if event.clickCount == 2 {
                isDraggingCustomSelection = false
                onGoToSourceAtPoint?(localPoint)
                return
            }
            if onSelectionMouseDown?(localPoint) == true {
                isDraggingCustomSelection = true
                return
            }
        }
        isDraggingCustomSelection = false
        super.mouseDown(with: event)
    }

    override func mouseDragged(with event: NSEvent) {
        if isDraggingCustomSelection {
            let localPoint = convert(event.locationInWindow, from: nil)
            onSelectionMouseDragged?(localPoint)
            return
        }
        super.mouseDragged(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        if isDraggingCustomSelection {
            isDraggingCustomSelection = false
            let localPoint = convert(event.locationInWindow, from: nil)
            onSelectionMouseUp?(localPoint)
            return
        }
        super.mouseUp(with: event)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            onClearHighlights?()
            selectionRectsByPageIndex = [:]
        }
        super.keyDown(with: event)
    }

    override func copy(_ sender: Any?) {
        if let text = onCopySelection?(), !text.isEmpty {
            let pb = NSPasteboard.general
            pb.clearContents()
            pb.setString(text, forType: .string)
            return
        }
        super.copy(sender)
    }

    override func selectAll(_ sender: Any?) {
        if hasSelectableContent?() == true {
            onSelectAll?()
            return
        }
        super.selectAll(sender)
    }

    private static let disallowedDisplayModeActions: Set<Selector> = [
        Selector(("_setDoublePage:")),
        Selector(("_setDoublePageScrolling:"))
    ]

    override var displayMode: PDFDisplayMode {
        get { super.displayMode }
        set {
            switch newValue {
            case .twoUp:
                super.displayMode = .singlePage
            case .twoUpContinuous:
                super.displayMode = .singlePageContinuous
            default:
                super.displayMode = newValue
            }
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if let action = menuItem.action, Self.disallowedDisplayModeActions.contains(action) {
            return false
        }
        if menuItem.action == #selector(copy(_:)) {
            if let text = onCopySelection?(), !text.isEmpty {
                return true
            }
            return currentSelection?.string?.isEmpty == false
        } else if menuItem.action == #selector(selectAll(_:)) {
            return (hasSelectableContent?() == true) || (document != nil)
        }
        return true
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        lastContextMenuPointInWindow = event.locationInWindow
        let menu = super.menu(for: event) ?? NSMenu()
        for item in menu.items.reversed() {
            if let action = item.action, Self.disallowedDisplayModeActions.contains(action) {
                menu.removeItem(item)
            }
        }
        let goToSourceItem = NSMenuItem(
            title: "Go to Source",
            action: #selector(handleContextMenuGoToSource(_:)),
            keyEquivalent: ""
        )
        goToSourceItem.target = self
        menu.insertItem(NSMenuItem.separator(), at: 0)
        menu.insertItem(goToSourceItem, at: 0)
        return menu
    }

    @objc private func handleContextMenuGoToSource(_ sender: Any?) {
        if onGoToSourceFromSelection?() == true {
            return
        }
        guard let pointInWindow = lastContextMenuPointInWindow else { return }
        let localPoint = convert(pointInWindow, from: nil)
        onGoToSourceAtPoint?(localPoint)
    }
}

/// Bounded in-memory LRU cache mapping content-addressed `pageKey` fingerprints to
/// `PDFPage` slices backed by immutable `PDFDocument(data:)` buffers.
@MainActor
final class PreviewPDFPageCache {
    private struct BackingDoc {
        let id: UUID
        let doc: PDFDocument
        let byteCount: Int
        var lastUsed: UInt64
        var referencedKeys: Set<String>
    }

    private struct PageEntry {
        let docID: UUID
        let pageIndex: Int
        var lastUsed: UInt64
    }

    let maxPages: Int
    let maxBackingBytes: Int

    private var clock: UInt64 = 0
    private var entries: [String: PageEntry] = [:]
    private var backingDocs: [UUID: BackingDoc] = [:]
    private(set) var totalBackingBytes: Int = 0

    init(maxPages: Int = 250, maxBackingBytes: Int = 16 * 1024 * 1024) {
        self.maxPages = max(1, maxPages)
        self.maxBackingBytes = max(1, maxBackingBytes)
    }

    var knownPageKeys: Set<String> {
        Set(entries.keys)
    }

    var cachedPageCount: Int {
        entries.count
    }

    @discardableResult
    func ingest(deltaPDFData: Data, pageKeys: [String], dirtyPageIndices: [Int]) -> Bool {
        guard !dirtyPageIndices.isEmpty,
              let doc = PDFDocument(data: deltaPDFData),
              doc.pageCount == dirtyPageIndices.count else {
            return false
        }
        clock += 1
        let now = clock
        let docID = UUID()
        var referenced = Set<String>()
        referenced.reserveCapacity(dirtyPageIndices.count)

        for (localIdx, origIdx) in dirtyPageIndices.enumerated() {
            guard origIdx >= 0, origIdx < pageKeys.count else { continue }
            let key = pageKeys[origIdx]
            if let old = entries[key] {
                detachKey(key, from: old.docID)
            }
            entries[key] = PageEntry(docID: docID, pageIndex: localIdx, lastUsed: now)
            referenced.insert(key)
        }

        guard !referenced.isEmpty else { return false }
        let backing = BackingDoc(
            id: docID,
            doc: doc,
            byteCount: deltaPDFData.count,
            lastUsed: now,
            referencedKeys: referenced
        )
        backingDocs[docID] = backing
        totalBackingBytes += deltaPDFData.count

        evictIfNeeded(protectingKeys: Set(pageKeys))
        return true
    }

    func assembleDocument(pageKeys: [String]) -> PDFDocument? {
        guard !pageKeys.isEmpty else { return nil }
        clock += 1
        let now = clock
        let assembled = PDFDocument()
        for (idx, key) in pageKeys.enumerated() {
            guard var entry = entries[key],
                  var backing = backingDocs[entry.docID],
                  let sourcePage = backing.doc.page(at: entry.pageIndex),
                  let copiedPage = sourcePage.copy() as? PDFPage else {
                return nil
            }
            entry.lastUsed = now
            entries[key] = entry
            backing.lastUsed = now
            backingDocs[entry.docID] = backing
            assembled.insert(copiedPage, at: idx)
        }
        return assembled
    }

    func clear() {
        entries.removeAll()
        backingDocs.removeAll()
        totalBackingBytes = 0
    }

    private func detachKey(_ key: String, from docID: UUID) {
        guard var backing = backingDocs[docID] else { return }
        backing.referencedKeys.remove(key)
        if backing.referencedKeys.isEmpty {
            totalBackingBytes = max(0, totalBackingBytes - backing.byteCount)
            backingDocs.removeValue(forKey: docID)
        } else {
            backingDocs[docID] = backing
        }
    }

    private func evictIfNeeded(protectingKeys: Set<String>) {
        let protectedDocIDs: Set<UUID> = Set(protectingKeys.compactMap { entries[$0]?.docID })
        while entries.count > maxPages || totalBackingBytes > maxBackingBytes {
            let candidate = backingDocs.values
                .filter { !protectedDocIDs.contains($0.id) }
                .min { $0.lastUsed < $1.lastUsed }
            guard let victim = candidate else { break }
            for key in victim.referencedKeys {
                entries.removeValue(forKey: key)
            }
            totalBackingBytes = max(0, totalBackingBytes - victim.byteCount)
            backingDocs.removeValue(forKey: victim.id)
        }
    }
}

/// Coordinates PDF document loading, temp file lifecycle, zoom/page sync,
/// vertical-rl subcolumn selection, CoreGraphics highlight rects, and bidirectional `Go to Source`.
@MainActor
final class PreviewPDFCoordinator {
    /// Cairo's `render-worker` scales scene CSS pixels (`96 dpi`) into PDF points (`72 dpi`)
    /// via `cairo_scale(cr, 0.75, 0.75)`.
    static let pdfPointsPerScenePixel: CGFloat = 0.75

    var onVisiblePageChanged: (Int) -> Void
    var onZoomChanged: (Double) -> Void
    var onAutoScalesChanged: ((Bool) -> Void)?
    var onGoToSource: ([PreviewSyncTarget]) -> Void

    weak var pdfView: WoodblockPDFView?

    private var lastLoadedRevision: Int = -1
    private var lastSourceKey: String = ""
    private var lastZoom: Double = 1.0
    private var isApplyingProgrammaticState = false
    private var syncGeometry: [PreviewSyncGeometryItem] = []
    private var lastHandledHighlightID: UUID?
    private var lastHandledZoomCommandID: UUID?

    // Custom vertical-rl reading-order selection state (indices into `syncGeometry`)
    private var selectionAnchorIndex: Int?
    private var selectionAnchorPoint: NSPoint?
    private var didDragSelection = false
    private var selectionRange: ClosedRange<Int>?

    private let tempSessionID = UUID().uuidString
    private var activePDFURL: URL?
    private var previousPDFURL: URL?
    private let pageCache = PreviewPDFPageCache()

    var knownPageKeys: Set<String> {
        pageCache.knownPageKeys
    }

    private var pageChangedObserver: NSObjectProtocol?
    private var scaleChangedObserver: NSObjectProtocol?

    private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "PreviewPDFView")
    private static var activeSessionIDs: Set<String> = []

    static var previewTempDirectory: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("woodblock-pdf-preview", isDirectory: true)
    }

    var sessionDirectory: URL {
        Self.previewTempDirectory.appendingPathComponent(tempSessionID, isDirectory: true)
    }

    static func scheduleStartupTempCleanup() {
        let activeIDs = activeSessionIDs
        let baseDirectory = previewTempDirectory
        let tempRoot = FileManager.default.temporaryDirectory
        Task.detached(priority: .utility) {
            cleanupStaleTempSessions(
                in: baseDirectory,
                fallbackTempDirectory: tempRoot,
                excluding: activeIDs
            )
        }
    }

    nonisolated static func cleanupStaleTempSessions(
        in baseDirectory: URL,
        fallbackTempDirectory: URL? = nil,
        excluding activeIDs: Set<String>
    ) {
        let fm = FileManager.default
        if let entries = try? fm.contentsOfDirectory(at: baseDirectory, includingPropertiesForKeys: nil) {
            for entry in entries where !activeIDs.contains(entry.lastPathComponent) {
                try? fm.removeItem(at: entry)
            }
        }
        if let fallbackTempDirectory,
           let tempEntries = try? fm.contentsOfDirectory(at: fallbackTempDirectory, includingPropertiesForKeys: nil) {
            for entry in tempEntries {
                let name = entry.lastPathComponent
                if name.hasPrefix("woodblock-pdf-preview-") && name.hasSuffix(".pdf") {
                    try? fm.removeItem(at: entry)
                }
            }
        }
    }

    init(
        onVisiblePageChanged: @escaping (Int) -> Void,
        onZoomChanged: @escaping (Double) -> Void,
        onGoToSource: @escaping ([PreviewSyncTarget]) -> Void
    ) {
        self.onVisiblePageChanged = onVisiblePageChanged
        self.onZoomChanged = onZoomChanged
        self.onGoToSource = onGoToSource
        Self.activeSessionIDs.insert(tempSessionID)
    }

    isolated deinit {
        teardown()
    }

    func makePDFView() -> WoodblockPDFView {
        let view = WoodblockPDFView(frame: .zero)
        view.onZoomDelta = { [weak self] factor in
            self?.handleInteractiveZoom(factor: factor)
        }
        view.onGoToSourceAtPoint = { [weak self] point in
            self?.handleGoToSource(atLocalPoint: point)
        }
        view.onGoToSourceFromSelection = { [weak self] in
            self?.handleGoToSourceFromSelection() ?? false
        }
        view.onClearHighlights = { [weak self] in
            self?.clearHighlights()
        }
        view.onSelectionMouseDown = { [weak self] point in
            self?.handleSelectionMouseDown(atLocalPoint: point) ?? false
        }
        view.onSelectionMouseDragged = { [weak self] point in
            self?.handleSelectionMouseDragged(atLocalPoint: point)
        }
        view.onSelectionMouseUp = { [weak self] point in
            self?.handleSelectionMouseUp(atLocalPoint: point)
        }
        view.onCopySelection = { [weak self] in
            self?.selectedText()
        }
        view.onSelectAll = { [weak self] in
            self?.selectAllGlyphs()
        }
        view.hasSelectableContent = { [weak self] in
            !(self?.syncGeometry.isEmpty ?? true)
        }

        pageChangedObserver = NotificationCenter.default.addObserver(
            forName: .PDFViewPageChanged,
            object: view,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handlePDFPageChanged()
            }
        }
        scaleChangedObserver = NotificationCenter.default.addObserver(
            forName: .PDFViewScaleChanged,
            object: view,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handlePDFScaleChanged()
            }
        }

        self.pdfView = view
        return view
    }

    func teardown() {
        Self.activeSessionIDs.remove(tempSessionID)
        if let pageChangedObserver {
            NotificationCenter.default.removeObserver(pageChangedObserver)
            self.pageChangedObserver = nil
        }
        if let scaleChangedObserver {
            NotificationCenter.default.removeObserver(scaleChangedObserver)
            self.scaleChangedObserver = nil
        }
        pdfView = nil
        pageCache.clear()
        cleanupSessionDirectory()
    }

    func makeOutputPDFURL() -> URL {
        do {
            try FileManager.default.createDirectory(at: sessionDirectory, withIntermediateDirectories: true)
        } catch {
            Self.logger.error("Failed to create PDF preview session directory: \(error.localizedDescription, privacy: .public)")
        }
        return sessionDirectory.appendingPathComponent("preview-\(UUID().uuidString).pdf")
    }

    private func cleanupPreviousPDF() {
        guard let url = previousPDFURL else { return }
        previousPDFURL = nil
        try? FileManager.default.removeItem(at: url)
    }

    private func cleanupSessionDirectory() {
        previousPDFURL = nil
        activePDFURL = nil
        try? FileManager.default.removeItem(at: sessionDirectory)
    }

    func loadIfNeeded(
        pdfURL: URL?,
        pageKeys: [String] = [],
        dirtyPageIndices: [Int] = [],
        deltaPDFData: Data? = nil,
        syncGeometryJSON: Data,
        fillColor: NSColor,
        outlineColor: NSColor,
        zoom: Double,
        autoScales: Bool = false,
        revision: Int,
        sourceKey: String
    ) {
        guard revision != lastLoadedRevision, let pdfView else { return }
        let switchedSource = !lastSourceKey.isEmpty && sourceKey != lastSourceKey
        let savedDestination = switchedSource ? nil : captureDestination(in: pdfView)

        lastLoadedRevision = revision
        lastSourceKey = sourceKey
        lastZoom = zoom
        syncGeometry = (try? JSONDecoder().decode([PreviewSyncGeometryItem].self, from: syncGeometryJSON)) ?? []
        clearSelection()

        pdfView.highlightFillColor = fillColor
        pdfView.highlightOutlineColor = outlineColor

        let pdfDoc: PDFDocument?
        if !pageKeys.isEmpty {
            if let deltaPDFData, !dirtyPageIndices.isEmpty {
                pageCache.ingest(deltaPDFData: deltaPDFData, pageKeys: pageKeys, dirtyPageIndices: dirtyPageIndices)
            }
            pdfDoc = pageCache.assembleDocument(pageKeys: pageKeys) ?? pdfURL.flatMap { PDFDocument(url: $0) }
        } else {
            pdfDoc = pdfURL.flatMap { PDFDocument(url: $0) }
        }

        guard let pdfDoc else {
            Self.logger.error("Failed to open or assemble PDFDocument for revision \(revision)")
            return
        }

        cleanupPreviousPDF()
        previousPDFURL = activePDFURL
        activePDFURL = pdfURL

        isApplyingProgrammaticState = true
        pdfView.highlightRectsByPageIndex = [:]
        pdfView.selectionRectsByPageIndex = [:]
        pdfView.document = pdfDoc
        if autoScales {
            pdfView.autoScales = true
            let fittedScale = Double(pdfView.scaleFactor)
            if fittedScale.isFinite, fittedScale > 0 {
                lastZoom = fittedScale
            }
        } else {
            pdfView.autoScales = false
            pdfView.scaleFactor = CGFloat(max(0.05, min(4.0, zoom)))
        }
        pdfView.layoutDocumentView()
        if switchedSource {
            if let firstPage = pdfDoc.page(at: 0) {
                pdfView.go(to: firstPage)
            }
        } else if let savedDestination {
            restoreDestination(savedDestination, in: pdfView)
        }
        isApplyingProgrammaticState = false
        if autoScales {
            let fittedScale = Double(pdfView.scaleFactor)
            if fittedScale.isFinite, fittedScale > 0 {
                lastZoom = fittedScale
                onZoomChanged(fittedScale)
            }
        }
        cleanupPreviousPDF()
    }

    func performZoomCommand(_ command: PreviewZoomCommand) {
        guard command.id != lastHandledZoomCommandID, let pdfView else { return }
        lastHandledZoomCommandID = command.id
        isApplyingProgrammaticState = true
        switch command.action {
        case .zoomIn:
            pdfView.autoScales = false
            if pdfView.canZoomIn {
                pdfView.zoomIn(nil)
            }
        case .zoomOut:
            pdfView.autoScales = false
            if pdfView.canZoomOut {
                pdfView.zoomOut(nil)
            }
        case .reset:
            pdfView.autoScales = false
            pdfView.scaleFactor = 1.0
        case .fitToWidth:
            pdfView.autoScales = true
            let fit = pdfView.scaleFactorForSizeToFit
            if fit.isFinite, fit > 0 {
                pdfView.scaleFactor = fit
                pdfView.autoScales = true
            }
        }
        let updatedScale = Double(pdfView.scaleFactor)
        if updatedScale.isFinite, updatedScale > 0 {
            lastZoom = updatedScale
        }
        pdfView.rebuildOverlayPaths()
        isApplyingProgrammaticState = false
        if updatedScale.isFinite, updatedScale > 0 {
            onZoomChanged(updatedScale)
        }
    }

    func applyZoomIfNeeded(_ zoom: Double, autoScales: Bool = false) {
        guard let pdfView else { return }
        if autoScales {
            if !pdfView.autoScales {
                isApplyingProgrammaticState = true
                pdfView.autoScales = true
                let fitted = Double(pdfView.scaleFactor)
                if fitted.isFinite, fitted > 0 {
                    lastZoom = fitted
                }
                pdfView.rebuildOverlayPaths()
                isApplyingProgrammaticState = false
                if fitted.isFinite, fitted > 0 {
                    onZoomChanged(fitted)
                }
            }
            return
        }
        guard abs(zoom - lastZoom) > 0.001 || pdfView.autoScales else { return }
        lastZoom = zoom
        isApplyingProgrammaticState = true
        pdfView.autoScales = false
        pdfView.scaleFactor = CGFloat(max(0.05, min(4.0, zoom)))
        pdfView.rebuildOverlayPaths()
        isApplyingProgrammaticState = false
    }

    func applyHighlightColors(fill: NSColor, outline: NSColor) {
        pdfView?.highlightFillColor = fill
        pdfView?.highlightOutlineColor = outline
    }

    func scrollToPage(_ oneBasedPage: Int) {
        guard let pdfView, let doc = pdfView.document, doc.pageCount > 0 else { return }
        let index = max(0, min(doc.pageCount - 1, oneBasedPage - 1))
        guard let page = doc.page(at: index) else { return }
        isApplyingProgrammaticState = true
        pdfView.go(to: page)
        isApplyingProgrammaticState = false
    }

    func applyHighlight(_ request: PreviewHighlightRequest) {
        guard request.id != lastHandledHighlightID else { return }
        lastHandledHighlightID = request.id
        guard let pdfView, let doc = pdfView.document else { return }

        let pageBoundsByIndex = collectPageBounds(in: doc)
        let rectsByPage: [Int: [CGRect]]
        if let sourceRange = request.sourceRange {
            rectsByPage = Self.highlightRects(
                forSourceRange: sourceRange,
                activeFile: request.activeFile,
                geometry: syncGeometry,
                pageBoundsByIndex: pageBoundsByIndex
            )
        } else {
            rectsByPage = Self.highlightRects(
                for: request.targets,
                activeFile: request.activeFile,
                geometry: syncGeometry,
                pageBoundsByIndex: pageBoundsByIndex
            )
        }
        pdfView.highlightRectsByPageIndex = request.showOverlay ? rectsByPage : [:]

        if let highest = Self.highestHighlightRect(in: rectsByPage),
           let page = doc.page(at: highest.pageIndex) {
            scrollToRevealTopmost(pdfRect: highest.rect, on: page, in: pdfView)
        }
    }

    private func scrollToRevealTopmost(pdfRect: CGRect, on page: PDFPage, in pdfView: WoodblockPDFView) {
        isApplyingProgrammaticState = true
        defer { isApplyingProgrammaticState = false }

        guard let scrollView = enclosingScrollView(of: pdfView),
              let docView = scrollView.documentView else {
            pdfView.go(to: pdfRect.insetBy(dx: -48, dy: -48), on: page)
            return
        }
        let clipView = scrollView.contentView
        let viewRect = pdfView.convert(pdfRect, from: page)
        let docRect = docView.convert(viewRect, from: pdfView)

        let topMargin = pdfView.safeAreaInsets.top + 28
        let targetY: CGFloat
        if docView.isFlipped {
            targetY = docRect.minY - topMargin
        } else {
            targetY = docRect.maxY - (clipView.bounds.height - topMargin)
        }

        let targetX: CGFloat
        if docView.bounds.width > clipView.bounds.width {
            targetX = docRect.midX - clipView.bounds.width * 0.5
        } else {
            targetX = clipView.bounds.origin.x
        }

        let proposed = NSRect(
            x: targetX,
            y: targetY,
            width: clipView.bounds.width,
            height: clipView.bounds.height
        )
        let clampedOrigin = clipView.constrainBoundsRect(proposed).origin
        clipView.setBoundsOrigin(clampedOrigin)
        scrollView.reflectScrolledClipView(clipView)
    }

    /// Returns the visually highest (topmost) highlight rect on the earliest matched page.
    /// In bottom-up PDF page coordinates, a larger `maxY` is higher on the page.
    static func highestHighlightRect(in rectsByPage: [Int: [CGRect]]) -> (pageIndex: Int, rect: CGRect)? {
        guard let firstPageIndex = rectsByPage.keys.min(),
              let rects = rectsByPage[firstPageIndex],
              let topmost = rects.max(by: { $0.maxY < $1.maxY }) else {
            return nil
        }
        return (firstPageIndex, topmost)
    }

    func clearHighlights() {
        pdfView?.highlightRectsByPageIndex = [:]
    }

    private func clearSelection() {
        selectionAnchorIndex = nil
        selectionAnchorPoint = nil
        didDragSelection = false
        selectionRange = nil
        pdfView?.selectionRectsByPageIndex = [:]
    }

    private func collectPageBounds(in doc: PDFDocument) -> [Int: CGRect] {
        var map: [Int: CGRect] = [:]
        for idx in 0..<doc.pageCount {
            if let page = doc.page(at: idx) {
                map[idx] = page.bounds(for: .mediaBox)
            }
        }
        return map
    }

    // MARK: - Custom Vertical-RL Subcolumn Selection

    private func handleSelectionMouseDown(atLocalPoint localPoint: NSPoint) -> Bool {
        clearSelection()
        guard let pdfView,
              let doc = pdfView.document,
              !syncGeometry.isEmpty,
              let page = pdfView.page(for: localPoint, nearest: true) else {
            return false
        }
        let pageIndex = doc.index(for: page)
        let pagePoint = pdfView.convert(localPoint, to: page)
        let bounds = page.bounds(for: .mediaBox)
        guard let hitIndex = Self.nearestGeometryIndex(
            atPDFPoint: pagePoint,
            onPageIndex: pageIndex,
            pageBounds: bounds,
            geometry: syncGeometry
        ) else {
            return true // Still consume click to clear selection cleanly
        }
        selectionAnchorIndex = hitIndex
        selectionAnchorPoint = localPoint
        didDragSelection = false
        return true
    }

    private func handleSelectionMouseDragged(atLocalPoint localPoint: NSPoint) {
        guard let anchorIndex = selectionAnchorIndex,
              let pdfView,
              let doc = pdfView.document,
              let page = pdfView.page(for: localPoint, nearest: true) else {
            return
        }
        if let anchorPoint = selectionAnchorPoint,
           hypot(localPoint.x - anchorPoint.x, localPoint.y - anchorPoint.y) > 3 {
            didDragSelection = true
        }
        let pageIndex = doc.index(for: page)
        let pagePoint = pdfView.convert(localPoint, to: page)
        let bounds = page.bounds(for: .mediaBox)
        guard let focusIndex = Self.nearestGeometryIndex(
            atPDFPoint: pagePoint,
            onPageIndex: pageIndex,
            pageBounds: bounds,
            geometry: syncGeometry,
            relaxedTolerance: true
        ) else {
            return
        }
        if didDragSelection || focusIndex != anchorIndex {
            let lower = min(anchorIndex, focusIndex)
            let upper = max(anchorIndex, focusIndex)
            updateSelectionRange(lower...upper)
        }
    }

    private func handleSelectionMouseUp(atLocalPoint localPoint: NSPoint) {
        if !didDragSelection {
            clearSelection()
        }
        selectionAnchorIndex = nil
        selectionAnchorPoint = nil
    }

    private func selectAllGlyphs() {
        guard !syncGeometry.isEmpty else { return }
        updateSelectionRange(0...(syncGeometry.count - 1))
    }

    private func updateSelectionRange(_ range: ClosedRange<Int>) {
        selectionRange = range
        guard let pdfView, let doc = pdfView.document else { return }
        let items = Array(syncGeometry[range])
        let boundsByPage = collectPageBounds(in: doc)
        pdfView.selectionRectsByPageIndex = Self.groupedPDFRects(
            for: items,
            pageBoundsByIndex: boundsByPage,
            padding: 1.0
        )
    }

    func selectedText() -> String? {
        guard let range = selectionRange else { return nil }
        return Self.selectedText(for: range, in: syncGeometry)
    }

    private func handleGoToSourceFromSelection() -> Bool {
        guard let range = selectionRange else { return false }
        let targets = syncGeometry[range].compactMap { item -> PreviewSyncTarget? in
            guard let line = item.line else { return nil }
            return PreviewSyncTarget(
                file: item.file,
                line: line,
                charIndex: item.charIndex,
                from: item.from,
                to: item.to
            )
        }
        guard !targets.isEmpty else { return false }
        clearSelection()
        clearHighlights()
        onGoToSource(targets)
        return true
    }

    private func handleInteractiveZoom(factor: Double) {
        let nextZoom = max(0.05, min(4.0, lastZoom * factor))
        guard abs(nextZoom - lastZoom) > 0.0005, let pdfView else { return }
        lastZoom = nextZoom
        isApplyingProgrammaticState = true
        pdfView.autoScales = false
        pdfView.scaleFactor = CGFloat(nextZoom)
        isApplyingProgrammaticState = false
        onAutoScalesChanged?(false)
        onZoomChanged(nextZoom)
    }

    private func handlePDFPageChanged() {
        guard !isApplyingProgrammaticState,
              let pdfView,
              let doc = pdfView.document,
              let currentPage = pdfView.currentPage else {
            return
        }
        let oneBased = doc.index(for: currentPage) + 1
        if oneBased >= 1 {
            onVisiblePageChanged(oneBased)
        }
    }

    private func handlePDFScaleChanged() {
        pdfView?.rebuildOverlayPaths()
        guard !isApplyingProgrammaticState, let pdfView else { return }
        onAutoScalesChanged?(pdfView.autoScales)
        let scale = Double(pdfView.scaleFactor)
        if scale.isFinite, abs(scale - lastZoom) > 0.0005 {
            lastZoom = scale
            onZoomChanged(scale)
        }
    }

    private func handleGoToSource(atLocalPoint localPoint: NSPoint) {
        guard let pdfView,
              let doc = pdfView.document,
              let page = pdfView.page(for: localPoint, nearest: true) else {
            return
        }
        let pageIndex = doc.index(for: page)
        let pagePoint = pdfView.convert(localPoint, to: page)
        let bounds = page.bounds(for: .mediaBox)
        let targets = Self.nearestSyncTargets(
            atPDFPoint: pagePoint,
            onPageIndex: pageIndex,
            pageBounds: bounds,
            geometry: syncGeometry
        )
        guard !targets.isEmpty else { return }
        clearHighlights()
        onGoToSource(targets)
    }

    private func enclosingScrollView(of pdfView: PDFView) -> NSScrollView? {
        pdfView.subviews.first { $0 is NSScrollView } as? NSScrollView
    }

    private struct SavedPDFDestination {
        let pageIndex: Int
        let point: CGPoint
    }

    private func captureDestination(in pdfView: PDFView) -> SavedPDFDestination? {
        guard let doc = pdfView.document,
              let dest = pdfView.currentDestination,
              let page = dest.page else {
            return nil
        }
        let idx = doc.index(for: page)
        guard idx >= 0, idx < doc.pageCount else { return nil }
        return SavedPDFDestination(pageIndex: idx, point: dest.point)
    }

    private func restoreDestination(_ saved: SavedPDFDestination, in pdfView: PDFView) {
        guard let doc = pdfView.document, doc.pageCount > 0 else { return }
        let clampedIndex = max(0, min(doc.pageCount - 1, saved.pageIndex))
        guard let page = doc.page(at: clampedIndex) else { return }
        let destination = PDFDestination(page: page, at: saved.point)
        pdfView.go(to: destination)
    }

    // MARK: - Pure Coordinate, Highlight & Selection Helpers

    /// Converts a top-down scene glyph item `(x, y, size, scaleX)` in CSS px into a bottom-up
    /// `PDFPage` mediaBox rect (scaled by `0.75` to match `render-worker`'s `cairo_scale(cr, 0.75, 0.75)`).
    static func sceneRectToPDFRect(
        item: PreviewSyncGeometryItem,
        pageBounds: CGRect,
        padding: CGFloat = 2.0
    ) -> CGRect {
        let scale = pdfPointsPerScenePixel
        let sizePt = CGFloat(max(6.0, item.size)) * scale
        let widthPt = sizePt * CGFloat(max(0.35, item.scaleX ?? 1.0))
        let heightPt = sizePt
        let centerX = CGFloat(item.x) * scale
        let centerYInScene = CGFloat(item.y) * scale
        let left = centerX - widthPt * 0.5 - padding
        let topInScene = centerYInScene - heightPt * 0.5 - padding
        let totalHeight = heightPt + padding * 2
        let pdfY = pageBounds.height - (topInScene + totalHeight)
        return CGRect(
            x: left,
            y: pdfY,
            width: widthPt + padding * 2,
            height: totalHeight
        )
    }

    /// Groups matched glyphs into contiguous vertical column spans so multi-character highlights
    /// and selections render as clean column pills (without merging separate left/right subcolumns).
    static func groupedPDFRects(
        for items: [PreviewSyncGeometryItem],
        pageBoundsByIndex: [Int: CGRect],
        padding: CGFloat = 2.0
    ) -> [Int: [CGRect]] {
        let itemsByPage = Dictionary(grouping: items, by: \.pageIndex)
        var result: [Int: [CGRect]] = [:]

        for (pageIndex, pageItems) in itemsByPage {
            guard let bounds = pageBoundsByIndex[pageIndex] else { continue }
            var spans: [[PreviewSyncGeometryItem]] = []
            for item in pageItems {
                if var lastSpan = spans.last, let prev = lastSpan.last {
                    let minSize = min(prev.size, item.size)
                    let maxSize = max(prev.size, item.size)
                    let prevScale = prev.scaleX ?? 1.0
                    let itemScale = item.scaleX ?? 1.0
                    let minW = min(prev.size * prevScale, item.size * itemScale)
                    let sameSize = maxSize / max(1, minSize) <= 1.25
                    let sameScale = max(prevScale, itemScale) / max(0.1, min(prevScale, itemScale)) <= 1.35
                    let sameCol = abs(item.x - prev.x) <= max(minW * 0.35, 2.5)
                    let verticalStep = item.y - prev.y
                    if sameSize && sameScale && sameCol && verticalStep >= -minSize * 0.25 && verticalStep <= maxSize * 1.75 {
                        lastSpan.append(item)
                        spans[spans.count - 1] = lastSpan
                        continue
                    }
                }
                spans.append([item])
            }

            var pageRects: [CGRect] = []
            for span in spans {
                guard let first = span.first else { continue }
                var unionRect = sceneRectToPDFRect(item: first, pageBounds: bounds, padding: padding)
                for item in span.dropFirst() {
                    unionRect = unionRect.union(sceneRectToPDFRect(item: item, pageBounds: bounds, padding: padding))
                }
                pageRects.append(unionRect)
            }
            result[pageIndex] = pageRects
        }
        return result
    }

    static func highlightRects(
        for targets: [PreviewSyncTarget],
        activeFile: String?,
        geometry: [PreviewSyncGeometryItem],
        pageBoundsByIndex: [Int: CGRect]
    ) -> [Int: [CGRect]] {
        guard !targets.isEmpty, !geometry.isEmpty else { return [:] }
        var matched: [PreviewSyncGeometryItem] = []

        for target in targets {
            let targetFile = target.file ?? activeFile
            let lineMatches = geometry.filter { item in
                guard item.line == target.line else { return false }
                if let targetFile, let itemFile = item.file {
                    return itemFile == targetFile
                }
                return true
            }
            if let charIndex = target.charIndex {
                let exact = lineMatches.filter { $0.charIndex == charIndex }
                if !exact.isEmpty {
                    matched.append(contentsOf: exact)
                    continue
                }
            }
            matched.append(contentsOf: lineMatches)
        }

        return groupedPDFRects(for: matched, pageBoundsByIndex: pageBoundsByIndex, padding: 2.0)
    }

    static func highlightRects(
        forSourceRange sourceRange: NSRange,
        activeFile: String?,
        geometry: [PreviewSyncGeometryItem],
        pageBoundsByIndex: [Int: CGRect]
    ) -> [Int: [CGRect]] {
        guard sourceRange.location != NSNotFound, !geometry.isEmpty else { return [:] }
        let selFrom = max(0, sourceRange.location)
        let selTo = sourceRange.length == 0 ? selFrom + 1 : selFrom + sourceRange.length

        let matched = geometry.filter { item in
            guard let itemFrom = item.from, let itemTo = item.to else { return false }
            if let activeFile, let itemFile = item.file, itemFile != activeFile {
                return false
            }
            return itemFrom < selTo && itemTo > selFrom
        }
        return groupedPDFRects(for: matched, pageBoundsByIndex: pageBoundsByIndex, padding: 2.0)
    }

    /// Finds the index of the glyph in `geometry` closest to `pdfPoint` on `pageIndex`.
    /// Weights horizontal distance higher than vertical distance so tight left/right subcolumns
    /// (`雙行夾注`) never cross-select each other.
    static func nearestGeometryIndex(
        atPDFPoint pdfPoint: NSPoint,
        onPageIndex pageIndex: Int,
        pageBounds: CGRect,
        geometry: [PreviewSyncGeometryItem],
        relaxedTolerance: Bool = false
    ) -> Int? {
        let invScale = 1.0 / Double(pdfPointsPerScenePixel)
        let sceneX = Double(pdfPoint.x) * invScale
        let sceneY = Double(pageBounds.height - pdfPoint.y) * invScale

        var bestIndex: Int?
        var bestScore = Double.infinity

        for (index, item) in geometry.enumerated() where item.pageIndex == pageIndex {
            let size = max(6.0, item.size)
            let halfW = size * max(0.35, item.scaleX ?? 1.0) * 0.5
            let halfH = size * 0.5
            let dx = abs(item.x - sceneX)
            let dy = abs(item.y - sceneY)

            let maxDX = relaxedTolerance ? max(halfW * 2.2, 18.0) : max(halfW * 1.15, 6.0)
            let maxDY = relaxedTolerance ? max(halfH * 2.5, 24.0) : max(halfH * 1.35, 10.0)
            guard dx <= maxDX, dy <= maxDY else { continue }

            // Prioritize staying inside the exact column/subcolumn horizontally.
            let score = (dx / max(1.0, halfW)) * 2.0 + (dy / max(1.0, halfH))
            if score < bestScore {
                bestScore = score
                bestIndex = index
            }
        }
        return bestIndex
    }

    static func selectedText(for range: ClosedRange<Int>, in geometry: [PreviewSyncGeometryItem]) -> String {
        guard !geometry.isEmpty else { return "" }
        let lower = max(0, range.lowerBound)
        let upper = min(geometry.count - 1, range.upperBound)
        guard lower <= upper else { return "" }
        return geometry[lower...upper].compactMap(\.text).joined()
    }

    static func nearestSyncTargets(
        atPDFPoint pdfPoint: NSPoint,
        onPageIndex pageIndex: Int,
        pageBounds: CGRect,
        geometry: [PreviewSyncGeometryItem]
    ) -> [PreviewSyncTarget] {
        guard let index = nearestGeometryIndex(
            atPDFPoint: pdfPoint,
            onPageIndex: pageIndex,
            pageBounds: pageBounds,
            geometry: geometry,
            relaxedTolerance: true
        ) else {
            return []
        }
        let item = geometry[index]
        guard let line = item.line else { return [] }
        return [PreviewSyncTarget(
            file: item.file,
            line: line,
            charIndex: item.charIndex,
            from: item.from,
            to: item.to
        )]
    }
}
