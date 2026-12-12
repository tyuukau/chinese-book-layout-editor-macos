import AppKit
import SwiftUI

@MainActor
private final class WelcomeWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        close()
    }
}

@MainActor
final class WelcomeWindowController: NSWindowController {
    private static var _shared: WelcomeWindowController?

    static var shared: WelcomeWindowController {
        if let existing = _shared {
            return existing
        }
        let created = WelcomeWindowController()
        _shared = created
        return created
    }

    static func dismissIfLoaded() {
        _shared?.dismiss()
    }

    private static let windowSize = NSSize(width: 740, height: 460)

    private init() {
        let rootView = WelcomeView(
            store: RecentItemsStore.shared,
            onOpenFileOrProject: {
                (NSDocumentController.shared as? DocumentController)?.openFileOrProject(nil)
            },
            onNewProject: {
                (NSDocumentController.shared as? DocumentController)?.createNewProject(nil)
            },
            onNewFile: {
                NSDocumentController.shared.newDocument(nil)
            },
            onOpenRecentFolder: { url in
                (NSDocumentController.shared as? DocumentController)?.openProjectFolder(at: url)
            },
            onOpenRecentFile: { url in
                (NSDocumentController.shared as? DocumentController)?.openRecentFile(at: url)
            }
        )

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.safeAreaRegions = []
        hostingController.preferredContentSize = Self.windowSize

        let window = WelcomeWindow(
            contentRect: NSRect(origin: .zero, size: Self.windowSize),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Welcome to Woodblock"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.contentMinSize = Self.windowSize
        window.contentMaxSize = Self.windowSize
        window.contentViewController = hostingController
        window.setContentSize(Self.windowSize)
        window.center()

        super.init(window: window)
        shouldCascadeWindows = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        RecentItemsStore.shared.pruneMissing()
        if let window, !window.isVisible {
            window.setContentSize(Self.windowSize)
            window.center()
        }
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func dismiss() {
        window?.close()
    }
}
