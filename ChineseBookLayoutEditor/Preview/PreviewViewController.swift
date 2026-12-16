import AppKit
import SwiftUI
import WebKit

@MainActor
final class PreviewViewController: NSViewController {
    private let document: CtexDocument
    private let renderService: any PreviewRenderService
    private var renderTask: Task<Void, Never>?
    private var webViewObservationTask: Task<Void, Never>?
    private var documentObservationTask: Task<Void, Never>?
    private var renderGeneration: Int = 0
    private var lastObservedFileURL: URL?
    private var lastObservedPreviewAssetURL: URL?
    private var lastObservedDebugOptions: PreviewDebugOptions
    private var webCoordinator: PreviewWebViewCoordinator?
    private(set) var webView: ZoomablePreviewWebView!
    private var placeholderView: NSView?
    private var errorBannerView: NSView?
    var onGoToSource: (([PreviewSyncTarget]) -> Void)?

    init(
        document: CtexDocument,
        renderService: any PreviewRenderService = NodePreviewRenderService()
    ) {
        self.document = document
        self.renderService = renderService
        self.lastObservedFileURL = document.state.fileURL
        self.lastObservedPreviewAssetURL = document.state.previewAssetURL
        self.lastObservedDebugOptions = document.state.previewDebugOptions
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    isolated deinit {
        renderTask?.cancel()
        webViewObservationTask?.cancel()
        documentObservationTask?.cancel()
        webCoordinator?.teardown()
    }

    private var effectiveTopInset: CGFloat {
        if #available(macOS 26.0, *) {
            return view.safeAreaInsets.top
        } else {
            return view.safeAreaInsets.top + PreviewToolbarView.height
        }
    }

    override func loadView() {
        let container = makeContainerView()
        installWebView(in: container)
        let placeholderView = installPlaceholderView(in: container)
        let errorBannerView = installErrorBannerView(in: container)
        installToolbarLayout(in: container, placeholderView: placeholderView, errorBannerView: errorBannerView)
        self.view = container
    }

    private func makeContainerView() -> NSView {
        if #available(macOS 26.0, *) {
            let transparent = NSView()
            transparent.wantsLayer = true
            return transparent
        }
        return PreviewCanvasContainerView()
    }

    private func installWebView(in container: NSView) {
        let coordinator = PreviewWebViewCoordinator(
            onVisiblePageChanged: { [weak self] page in
                guard let self else { return }
                if self.document.state.currentPage != page {
                    self.document.state.currentPage = page
                }
            },
            onZoomChanged: { [weak self] newZoom in
                guard let self else { return }
                if abs(self.document.state.previewZoom - newZoom) > 0.0005 {
                    self.document.state.previewZoom = newZoom
                }
            },
            onGoToSource: { [weak self] sources in
                self?.onGoToSource?(sources)
            }
        )
        let webView = coordinator.makeWebView()
        webView.autoresizingMask = [.width, .height]
        webView.frame = container.bounds
        container.addSubview(webView)
        self.webCoordinator = coordinator
        self.webView = webView
    }

    private func installPlaceholderView(in container: NSView) -> NSView {
        let placeholderController = NSHostingController(
            rootView: PreviewPlaceholderView(state: document.state)
        )
        placeholderController.sizingOptions = []
        placeholderController.safeAreaRegions = []
        addChild(placeholderController)
        let placeholderView = placeholderController.view
        placeholderView.autoresizingMask = [.width, .height]
        placeholderView.frame = container.bounds
        placeholderView.isHidden = document.state.hasPreviewPages
        container.addSubview(placeholderView)
        self.placeholderView = placeholderView
        return placeholderView
    }

    private func installErrorBannerView(in container: NSView) -> NSView {
        let errorBannerController = NSHostingController(
            rootView: PreviewErrorBannerView(state: document.state)
        )
        errorBannerController.sizingOptions = [.intrinsicContentSize]
        errorBannerController.safeAreaRegions = []
        addChild(errorBannerController)
        let errorBannerView = errorBannerController.view
        errorBannerView.translatesAutoresizingMaskIntoConstraints = false
        errorBannerView.isHidden = document.state.previewErrorMessage == nil || !document.state.hasPreviewPages
        container.addSubview(errorBannerView)
        self.errorBannerView = errorBannerView
        return errorBannerView
    }

    private func installToolbarLayout(in container: NSView, placeholderView: NSView, errorBannerView: NSView) {
        if #unavailable(macOS 26.0) {
            let toolbarController = NSHostingController(
                rootView: PreviewToolbarView(state: document.state)
            )
            toolbarController.sizingOptions = []
            addChild(toolbarController)

            let blurBar = NSVisualEffectView()
            blurBar.material = .titlebar
            blurBar.blendingMode = .withinWindow
            blurBar.state = .followsWindowActiveState
            blurBar.translatesAutoresizingMaskIntoConstraints = false

            let barView = toolbarController.view
            barView.translatesAutoresizingMaskIntoConstraints = false
            blurBar.addSubview(barView)
            NSLayoutConstraint.activate([
                barView.bottomAnchor.constraint(equalTo: blurBar.bottomAnchor),
                barView.leadingAnchor.constraint(equalTo: blurBar.leadingAnchor),
                barView.trailingAnchor.constraint(equalTo: blurBar.trailingAnchor),
                barView.heightAnchor.constraint(equalToConstant: PreviewToolbarView.height)
            ])

            container.addSubview(blurBar, positioned: .above, relativeTo: placeholderView)
            NSLayoutConstraint.activate([
                blurBar.topAnchor.constraint(equalTo: container.topAnchor),
                blurBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                blurBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                blurBar.bottomAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor, constant: PreviewToolbarView.height),

                errorBannerView.topAnchor.constraint(equalTo: blurBar.bottomAnchor),
                errorBannerView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                errorBannerView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
        } else {
            NSLayoutConstraint.activate([
                errorBannerView.topAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor),
                errorBannerView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                errorBannerView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
            ])
        }
    }

    @available(macOS 26.0, *)
    func makeTopAccessoryViewController() -> NSSplitViewItemAccessoryViewController {
        let accessory = NSSplitViewItemAccessoryViewController()
        accessory.automaticallyAppliesContentInsets = false
        if #available(macOS 26.1, *) {
            accessory.preferredScrollEdgeEffectStyle = .soft
        }

        let toolbarController = NSHostingController(
            rootView: PreviewToolbarView(state: document.state)
        )
        toolbarController.sizingOptions = []
        toolbarController.safeAreaRegions = []
        accessory.addChild(toolbarController)

        let container = NSView(frame: NSRect(x: 0, y: 0, width: 480, height: PreviewToolbarView.height))
        let barView = toolbarController.view
        barView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(barView)
        NSLayoutConstraint.activate([
            barView.topAnchor.constraint(equalTo: container.topAnchor),
            barView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            barView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            barView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            container.heightAnchor.constraint(equalToConstant: PreviewToolbarView.height)
        ])
        accessory.preferredContentSize = NSSize(width: 0, height: PreviewToolbarView.height)
        accessory.view = container
        return accessory
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        syncWebViewState()
        observeDocumentChanges()
        observeWebViewState()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        if !document.state.hasPreviewPages && !document.state.isRenderingPreview {
            refreshPreview(debounceMs: 0)
        }
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        let width = view.bounds.width
        if abs(document.state.previewViewportWidth - width) > 0.5 {
            document.state.previewViewportWidth = width
        }
        let topInset = view.safeAreaInsets.top
        if abs(document.state.previewTopSafeAreaInset - topInset) > 0.5 {
            document.state.previewTopSafeAreaInset = topInset
        }
        webCoordinator?.applyTopInsetIfNeeded(Double(effectiveTopInset))
    }

    func rebindScrollPocketAfterUncollapse() {
        guard #available(macOS 26.0, *), let webView else { return }
        if webView.superview === view {
            webView.removeFromSuperview()
            webView.frame = view.bounds
            view.addSubview(webView, positioned: .below, relativeTo: nil)
        }
        webView.obscuredContentInsets = NSEdgeInsetsZero
        webCoordinator?.applyTopInsetIfNeeded(Double(effectiveTopInset))
    }

    private func syncWebViewState() {
        let state = document.state
        let hasPages = state.hasPreviewPages
        placeholderView?.isHidden = hasPages
        errorBannerView?.isHidden = state.previewErrorMessage == nil || !hasPages

        guard hasPages, let webCoordinator else { return }
        let settings = AppSettings.shared
        let inset = Double(effectiveTopInset)

        webCoordinator.applyZoomIfNeeded(state.previewZoom)
        webCoordinator.applyTopInsetIfNeeded(inset)
        webCoordinator.applyHighlightColorsIfNeeded(
            fillCSS: settings.resolvedPreviewHighlightFillCSS,
            outlineCSS: settings.resolvedPreviewHighlightOutlineCSS
        )

        if let targetPage = state.requestedScrollPage {
            webCoordinator.scrollToPage(targetPage)
            DispatchQueue.main.async { [weak self] in
                if self?.document.state.requestedScrollPage == targetPage {
                    self?.document.state.requestedScrollPage = nil
                }
            }
        }

        if let request = state.pendingPreviewHighlight {
            webCoordinator.applyHighlight(request)
            DispatchQueue.main.async { [weak self] in
                if self?.document.state.pendingPreviewHighlight?.id == request.id {
                    self?.document.state.pendingPreviewHighlight = nil
                }
            }
        }
    }

    private func observeWebViewState() {
        let state = document.state
        let settings = AppSettings.shared
        withObservationTracking {
            _ = state.previewPageMetrics.count
            _ = state.previewRevision
            _ = state.previewZoom
            _ = state.previewErrorMessage
            _ = state.requestedScrollPage
            _ = state.pendingPreviewHighlight?.id
            _ = settings.resolvedPreviewHighlightFillCSS
            _ = settings.resolvedPreviewHighlightOutlineCSS
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.webViewObservationTask?.cancel()
                self.webViewObservationTask = Task { @MainActor [weak self] in
                    guard let self, !Task.isCancelled else { return }
                    self.syncWebViewState()
                    self.observeWebViewState()
                }
            }
        }
    }

    private func observeDocumentChanges() {
        withObservationTracking {
            _ = document.state.text
            _ = document.state.fileURL
            _ = document.state.previewAssetURL
            _ = document.state.projectRootURL
            _ = document.state.isAutoPreviewEnabled
            _ = document.state.previewDebugOptions
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.documentObservationTask?.cancel()
                self.documentObservationTask = Task { @MainActor [weak self] in
                    guard let self, !Task.isCancelled else { return }
                    let switchedFile = self.document.state.fileURL != self.lastObservedFileURL
                        || self.document.state.previewAssetURL != self.lastObservedPreviewAssetURL
                    let debugChanged = self.document.state.previewDebugOptions != self.lastObservedDebugOptions
                    if switchedFile {
                        self.lastObservedFileURL = self.document.state.fileURL
                        self.lastObservedPreviewAssetURL = self.document.state.previewAssetURL
                        self.lastObservedDebugOptions = self.document.state.previewDebugOptions
                        self.document.state.currentPage = 1
                        if self.document.state.isAutoPreviewEnabled || self.document.state.previewAssetURL != nil {
                            self.refreshPreview(debounceMs: 0)
                        }
                    } else if debugChanged {
                        self.lastObservedDebugOptions = self.document.state.previewDebugOptions
                        self.refreshPreview(debounceMs: 0)
                    } else if self.document.state.isAutoPreviewEnabled {
                        let delay = UInt64(max(100, AppSettings.shared.renderDebounceMs))
                        self.refreshPreview(debounceMs: delay)
                    }
                    self.observeDocumentChanges()
                }
            }
        }
    }

    func highlightTargets(
        _ targets: [PreviewSyncTarget],
        activeFile: String?,
        showOverlay: Bool = true
    ) {
        document.state.pendingPreviewHighlight = PreviewHighlightRequest(
            targets: targets,
            activeFile: activeFile,
            showOverlay: showOverlay
        )
    }

    func refreshPreview(debounceMs: UInt64 = 0) {
        renderTask?.cancel()
        renderGeneration += 1
        let generation = renderGeneration
        let source = document.state.text
        let previewAssetURL = document.state.previewAssetURL
        let fileURL = previewAssetURL ?? document.state.fileURL
        let root = document.state.projectRootURL
        let debugOptions = document.state.previewDebugOptions
        let fileOverrides = document.state.unsavedFileOverrides()
        let service = renderService

        renderTask = Task { @MainActor [weak self] in
            if debounceMs > 0 {
                try? await Task.sleep(nanoseconds: debounceMs * 1_000_000)
            }
            guard !Task.isCancelled, let self, self.renderGeneration == generation else { return }

            self.document.state.isRenderingPreview = true
            defer {
                if self.renderGeneration == generation {
                    self.document.state.isRenderingPreview = false
                }
            }
            let streamDirectory = self.webCoordinator?.makeRenderDirectory()
            do {
                let output = try await service.render(
                    ctexSource: source,
                    activeFileURL: fileURL,
                    projectRoot: root,
                    debugOptions: debugOptions,
                    fileOverrides: fileOverrides,
                    streamDirectory: streamDirectory
                )
                guard !Task.isCancelled, self.renderGeneration == generation else {
                    if let streamDirectory {
                        self.webCoordinator?.discardRenderDirectory(streamDirectory)
                    }
                    return
                }

                // If the render didn't use the stream directory (e.g. SVG/raster asset or mock), clean it up.
                if let streamDirectory, output.streamedDirectory != streamDirectory {
                    self.webCoordinator?.discardRenderDirectory(streamDirectory)
                }

                self.applyRenderedOutput(output, isAssetPreview: previewAssetURL != nil)
            } catch {
                if let streamDirectory {
                    self.webCoordinator?.discardRenderDirectory(streamDirectory)
                }
                guard !Task.isCancelled, self.renderGeneration == generation else { return }
                self.document.state.previewErrorMessage = error.localizedDescription
            }
        }
    }

    private func applyRenderedOutput(_ output: PreviewRenderOutput, isAssetPreview: Bool) {
        let metrics = output.pageMetrics
        document.state.previewPageMetrics = metrics
        document.state.totalPages = max(1, metrics.count)
        document.state.currentPage = min(max(1, document.state.currentPage), document.state.totalPages)
        document.state.previewErrorMessage = nil
        document.state.previewRevision += 1
        document.state.lastRenderTimestamp = Date()
        if !isAssetPreview {
            document.state.applySceneInspectorItems(output.inspectorItems)
        }

        if !metrics.isEmpty, let webCoordinator {
            let settings = AppSettings.shared
            let sourceKey = (document.state.previewAssetURL ?? document.state.fileURL)?.standardizedFileURL.path ?? ""
            webCoordinator.loadIfNeeded(
                output: output,
                highlightFillCSS: settings.resolvedPreviewHighlightFillCSS,
                highlightOutlineCSS: settings.resolvedPreviewHighlightOutlineCSS,
                zoom: document.state.previewZoom,
                revision: document.state.previewRevision,
                sourceKey: sourceKey,
                topInset: Double(effectiveTopInset)
            )
        } else if let streamedDir = output.streamedDirectory {
            webCoordinator?.discardRenderDirectory(streamedDir)
        }
        syncWebViewState()
    }
}

/// AppKit-backed canvas container behind the transparent `WKWebView` so the Preview surround
/// switches Light/Dark synchronously in Frame 0 alongside Sidebar and Editor without waiting
/// on an out-of-process `WebContent` repaint.
@MainActor
private final class PreviewCanvasContainerView: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        applyResolvedBackgroundColor()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        applyResolvedBackgroundColor()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        applyResolvedBackgroundColor()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        applyResolvedBackgroundColor()
    }

    private func applyResolvedBackgroundColor() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor.textBackgroundColor.cgColor
        }
    }
}
