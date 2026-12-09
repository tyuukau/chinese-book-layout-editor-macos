import AppKit
import SwiftUI

@MainActor
final class SidebarViewController: NSViewController {
    private let document: CtexDocument
    var onJumpToLineHandler: ((Int) -> Void)?

    init(document: CtexDocument, onJumpToLine: ((Int) -> Void)? = nil) {
        self.document = document
        self.onJumpToLineHandler = onJumpToLine
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let rootView = SidebarView(
            state: document.state,
            onOpenFile: { [weak self] url in
                self?.openProjectFile(url, line: nil)
            },
            onOpenFileAtLine: { [weak self] url, line in
                self?.openProjectFile(url, line: line)
            },
            onJumpToLine: { [weak self] line in
                self?.jumpToLine(line)
            }
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        addChild(hostingController)
        hostingController.view.autoresizingMask = [.width, .height]
        self.view = hostingController.view
    }

    private func openProjectFile(_ url: URL, line: Int?) {
        let ext = url.pathExtension.lowercased()
        if CtexDocumentState.rasterImageExtensions.contains(ext) {
            document.state.previewAssetURL = url
            return
        }
        let externalBinaryExtensions: Set<String> = ["pdf", "ttf", "otf"]
        if externalBinaryExtensions.contains(ext) {
            NSWorkspace.shared.open(url)
            return
        }
        do {
            try document.switchToProjectFile(at: url)
            if let line {
                jumpToLine(line)
            }
        } catch {
            NSApp.presentError(error)
        }
    }

    private func jumpToLine(_ line: Int) {
        if let onJumpToLineHandler {
            onJumpToLineHandler(line)
        } else {
            document.state.cursorLine = line
            document.state.cursorColumn = 1
        }
    }
}
