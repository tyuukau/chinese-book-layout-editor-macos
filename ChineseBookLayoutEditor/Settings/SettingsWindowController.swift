import AppKit
import SwiftUI

@MainActor
private final class SettingsTabViewController: NSTabViewController {
    private let lastPaneKey = "lastSettingsPaneLabel"

    override var selectedTabViewItemIndex: Int {
        didSet {
            if isViewLoaded, tabViewItems.indices.contains(selectedTabViewItemIndex) {
                UserDefaults.standard.set(tabViewItems[selectedTabViewItemIndex].label, forKey: lastPaneKey)
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if let savedLabel = UserDefaults.standard.string(forKey: lastPaneKey),
           let index = tabViewItems.firstIndex(where: { $0.label == savedLabel }) {
            selectedTabViewItemIndex = index
        }
        if tabViewItems.indices.contains(selectedTabViewItemIndex) {
            title = tabViewItems[selectedTabViewItemIndex].label
        }
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        guard let tabViewItem else { return }
        switchPane(to: tabViewItem, animated: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        if tabViewItems.indices.contains(selectedTabViewItemIndex) {
            switchPane(to: tabViewItems[selectedTabViewItemIndex], animated: false)
        }
    }

    private func switchPane(to tabViewItem: NSTabViewItem, animated: Bool) {
        guard let window = view.window,
              let contentController = tabViewItem.viewController else { return }

        contentController.view.layoutSubtreeIfNeeded()
        var contentSize = contentController.view.fittingSize
        contentSize.width = max(contentSize.width, AppearanceSettingsView.minimumWidth)
        guard contentSize.width > 0, contentSize.height > 0 else { return }

        let label = tabViewItem.label
        let currentFrame = window.frame
        let newWindowSize = window.frameRect(forContentRect: NSRect(origin: .zero, size: contentSize)).size
        let frame = NSRect(
            origin: NSPoint(x: currentFrame.origin.x, y: currentFrame.maxY - newWindowSize.height),
            size: newWindowSize
        )

        if animated {
            let paneView = tabViewItem.view
            paneView?.isHidden = true
            NSAnimationContext.runAnimationGroup { context in
                context.allowsImplicitAnimation = true
                context.duration = window.animationResizeTime(frame)
                window.setFrame(frame, display: true)
            } completionHandler: { [weak self, weak paneView] in
                Task { @MainActor in
                    paneView?.isHidden = false
                    self?.view.window?.title = label
                }
            }
        } else {
            window.setFrame(frame, display: true)
            window.title = label
        }
    }
}

@MainActor
final class SettingsWindowController: NSWindowController {
    static let shared = SettingsWindowController()

    private init() {
        let tabViewController = SettingsTabViewController()
        tabViewController.tabStyle = .toolbar

        let settings = AppSettings.shared

        tabViewController.addTabViewItem(
            Self.makeTabItem(
                label: "General",
                symbolName: "gearshape",
                rootView: GeneralSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                label: "Editor",
                symbolName: "doc.text",
                rootView: EditorSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                label: "Appearance",
                symbolName: "paintbrush",
                rootView: AppearanceSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                label: "Preview",
                symbolName: "book.pages",
                rootView: PreviewSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                label: "Engine",
                symbolName: "cpu",
                rootView: EngineSettingsView(settings: settings)
            )
        )

        let window = NSWindow(contentViewController: tabViewController)
        window.title = "General"
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.minSize = NSSize(width: AppearanceSettingsView.minimumWidth, height: 220)
        window.contentMinSize = NSSize(width: AppearanceSettingsView.minimumWidth, height: 180)
        window.setFrameAutosaveName("ChineseBookLayoutEditorSettingsWindow")
        window.center()

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        window?.center()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private static func makeTabItem<Content: View>(
        label: String,
        symbolName: String,
        rootView: Content
    ) -> NSTabViewItem {
        let wrapped = rootView.frame(minWidth: AppearanceSettingsView.minimumWidth)
        let hostingController = NSHostingController(rootView: wrapped)
        hostingController.sizingOptions = .preferredContentSize
        let item = NSTabViewItem(viewController: hostingController)
        item.label = label
        item.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: label)
        return item
    }
}
