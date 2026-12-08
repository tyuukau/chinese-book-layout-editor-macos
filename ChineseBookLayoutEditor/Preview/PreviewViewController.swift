import AppKit
import SwiftUI

@MainActor
final class PreviewViewController: NSViewController {
    private let document: CtexDocument
    private let renderService: any PreviewRenderService
    private var renderTask: Task<Void, Never>?
    private var lastObservedFileURL: URL?

    init(
        document: CtexDocument,
        renderService: any PreviewRenderService = NodePreviewRenderService()
    ) {
        self.document = document
        self.renderService = renderService
        self.lastObservedFileURL = document.state.fileURL
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let rootView = PreviewView(
            state: document.state,
            onRefresh: { [weak self] in
                self?.refreshPreview(debounceMs: 0)
            }
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        addChild(hostingController)
        hostingController.view.autoresizingMask = [.width, .height]
        self.view = hostingController.view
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

    private func observeDocumentChanges() {
        withObservationTracking {
            _ = document.state.text
            _ = document.state.fileURL
            _ = document.state.projectRootURL
            _ = document.state.isAutoPreviewEnabled
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let switchedFile = self.document.state.fileURL != self.lastObservedFileURL
                if switchedFile {
                    self.lastObservedFileURL = self.document.state.fileURL
                    self.document.state.currentPage = 1
                    if self.document.state.isAutoPreviewEnabled {
                        self.refreshPreview(debounceMs: 0)
                    }
                } else if self.document.state.isAutoPreviewEnabled {
                    let delay = UInt64(max(100, AppSettings.shared.renderDebounceMs))
                    self.refreshPreview(debounceMs: delay)
                }
                self.observeDocumentChanges()
            }
        }
    }

    func refreshPreview(debounceMs: UInt64 = 0) {
        renderTask?.cancel()
        let source = document.state.text
        let fileURL = document.state.fileURL
        let root = document.state.projectRootURL
        let service = renderService

        renderTask = Task { @MainActor [weak self] in
            if debounceMs > 0 {
                try? await Task.sleep(nanoseconds: debounceMs * 1_000_000)
            }
            guard !Task.isCancelled, let self else { return }

            self.document.state.isRenderingPreview = true
            do {
                let output = try await service.render(
                    ctexSource: source,
                    activeFileURL: fileURL,
                    projectRoot: root
                )
                guard !Task.isCancelled else { return }

                self.document.state.previewPages = output.pages
                self.document.state.previewFontFaceCSS = output.fontFaceCSS
                self.document.state.totalPages = max(1, output.pages.count)
                self.document.state.currentPage = min(
                    max(1, self.document.state.currentPage),
                    self.document.state.totalPages
                )
                self.document.state.previewErrorMessage = nil
                self.document.state.previewRevision += 1
                self.document.state.lastRenderTimestamp = Date()
                if !output.inspectorItems.isEmpty {
                    self.document.state.applySceneInspectorItems(output.inspectorItems)
                }
            } catch {
                guard !Task.isCancelled else { return }
                self.document.state.previewErrorMessage = error.localizedDescription
            }
            self.document.state.isRenderingPreview = false
        }
    }
}
