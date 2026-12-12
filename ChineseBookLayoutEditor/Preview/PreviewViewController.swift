import AppKit
import SwiftUI
import WebKit

@MainActor
final class PreviewViewController: NSViewController {
    private let document: CtexDocument
    private let renderService: any PreviewRenderService
    private var renderTask: Task<Void, Never>?
    private var renderGeneration: Int = 0
    private var lastObservedFileURL: URL?
    private var lastObservedPreviewAssetURL: URL?
    private var lastObservedDebugOptions: PreviewDebugOptions
    private weak var canvasView: NSView?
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

    override func loadView() {
        let container = NSView()
        container.wantsLayer = true

        // 1. Full-bleed canvas (fills y = 0..height behind titlebar + floating toolbar)
        let canvasController = NSHostingController(
            rootView: PreviewCanvasView(
                state: document.state,
                onGoToSource: { [weak self] sources in
                    self?.onGoToSource?(sources)
                }
            )
        )
        canvasController.sizingOptions = []
        canvasController.safeAreaRegions = []
        addChild(canvasController)
        canvasController.view.autoresizingMask = [.width, .height]
        canvasController.view.frame = container.bounds
        container.addSubview(canvasController.view)
        self.canvasView = canvasController.view

        // 2. Floating frosted toolbar overlay (macOS 15 fallback; macOS 26+ uses NSSplitViewItemAccessoryViewController)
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

            container.addSubview(blurBar, positioned: .above, relativeTo: canvasController.view)
            NSLayoutConstraint.activate([
                blurBar.topAnchor.constraint(equalTo: container.topAnchor),
                blurBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
                blurBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
                blurBar.bottomAnchor.constraint(equalTo: container.safeAreaLayoutGuide.topAnchor, constant: PreviewToolbarView.height)
            ])
        }

        self.view = container
    }

    @available(macOS 26.0, *)
    func makeTopAccessoryViewController() -> NSSplitViewItemAccessoryViewController {
        let accessory = NSSplitViewItemAccessoryViewController()
        accessory.automaticallyAppliesContentInsets = false
        if #available(macOS 26.1, *) {
            accessory.preferredScrollEdgeEffectStyle = .hard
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
        observeDocumentChanges()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        if document.state.previewPages.isEmpty && !document.state.isRenderingPreview {
            refreshPreview(debounceMs: 0)
        }
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        let topInset = view.safeAreaInsets.top
        if abs(document.state.previewTopSafeAreaInset - topInset) > 0.5 {
            document.state.previewTopSafeAreaInset = topInset
        }
    }

    func rebindScrollPocketAfterUncollapse() {
        guard #available(macOS 26.0, *), let canvasView else { return }
        if canvasView.superview === view {
            canvasView.removeFromSuperview()
            canvasView.frame = view.bounds
            view.addSubview(canvasView, positioned: .below, relativeTo: nil)
        }
        if let webView = findWebView(in: canvasView) {
            let topInset = view.safeAreaInsets.top
            webView.obscuredContentInsets = NSEdgeInsetsZero
            webView.obscuredContentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
        }
    }

    private func findWebView(in root: NSView) -> WKWebView? {
        if let webView = root as? WKWebView {
            return webView
        }
        for subview in root.subviews {
            if let match = findWebView(in: subview) {
                return match
            }
        }
        return nil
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
            do {
                let output = try await service.render(
                    ctexSource: source,
                    activeFileURL: fileURL,
                    projectRoot: root,
                    debugOptions: debugOptions,
                    fileOverrides: fileOverrides
                )
                guard !Task.isCancelled, self.renderGeneration == generation else { return }

                self.document.state.previewPages = output.pages
                self.document.state.previewSyncGeometry = output.syncGeometry
                self.document.state.previewSelectionModel = output.selectionModel
                self.document.state.previewFontFaceCSS = output.fontFaceCSS
                self.document.state.totalPages = max(1, output.pages.count)
                self.document.state.currentPage = min(
                    max(1, self.document.state.currentPage),
                    self.document.state.totalPages
                )
                self.document.state.previewErrorMessage = nil
                self.document.state.previewRevision += 1
                self.document.state.lastRenderTimestamp = Date()
                if previewAssetURL == nil {
                    self.document.state.applySceneInspectorItems(output.inspectorItems)
                }
            } catch {
                guard !Task.isCancelled, self.renderGeneration == generation else { return }
                self.document.state.previewErrorMessage = error.localizedDescription
            }
        }
    }
}
