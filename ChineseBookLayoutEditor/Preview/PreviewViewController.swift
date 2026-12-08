import AppKit
import SwiftUI

@MainActor
final class PreviewViewController: NSViewController {
    private let document: CtexDocument
    private let renderService: any PreviewRenderService

    init(
        document: CtexDocument,
        renderService: any PreviewRenderService = StubPreviewRenderService()
    ) {
        self.document = document
        self.renderService = renderService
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
                self?.refreshPreview()
            }
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        addChild(hostingController)
        hostingController.view.autoresizingMask = [.width, .height]
        self.view = hostingController.view
    }

    func refreshPreview() {
        let source = document.state.text
        let root = document.state.projectRootURL
        Task { [weak self] in
            guard let self else { return }
            _ = try? await self.renderService.render(ctexSource: source, projectRoot: root)
            self.document.state.lastRenderTimestamp = Date()
        }
    }
}
