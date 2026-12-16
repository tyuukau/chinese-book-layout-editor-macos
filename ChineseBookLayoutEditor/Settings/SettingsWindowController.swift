import AppKit
import QuartzCore
import SwiftUI

@MainActor
private final class SettingsTabViewController: NSTabViewController {
    private let lastPaneIDKey = "lastSettingsPaneID"
    private let legacyLastPaneLabelKey = "lastSettingsPaneLabel"

    override var selectedTabViewItemIndex: Int {
        didSet {
            if isViewLoaded, tabViewItems.indices.contains(selectedTabViewItemIndex) {
                let item = tabViewItems[selectedTabViewItemIndex]
                if let id = item.identifier as? String {
                    UserDefaults.standard.set(id, forKey: lastPaneIDKey)
                }
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if let savedID = UserDefaults.standard.string(forKey: lastPaneIDKey),
           let index = tabViewItems.firstIndex(where: { ($0.identifier as? String) == savedID }) {
            selectedTabViewItemIndex = index
        } else if let savedLabel = UserDefaults.standard.string(forKey: legacyLastPaneLabelKey),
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

        window.title = label

        if animated {
            let paneView = tabViewItem.view
            paneView?.alphaValue = 0
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.18
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().setFrame(frame, display: false)
                paneView?.animator().alphaValue = 1
            }
        } else {
            tabViewItem.view?.alphaValue = 1
            window.setFrame(frame, display: true)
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
                identifier: "general",
                label: "General",
                symbolName: "gearshape",
                rootView: GeneralSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                identifier: "appearance",
                label: "Appearance",
                symbolName: "paintbrush",
                rootView: AppearanceSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                identifier: "editor",
                label: "Editor",
                symbolName: "doc.text",
                rootView: EditorSettingsView(settings: settings)
            )
        )
        tabViewController.addTabViewItem(
            Self.makeTabItem(
                identifier: "preview",
                label: "Preview",
                symbolName: "book.pages",
                rootView: PreviewSettingsView(settings: settings)
            )
        )

        let window = NSWindow(contentViewController: tabViewController)
        window.title = "General"
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.minSize = NSSize(width: AppearanceSettingsView.minimumWidth, height: 220)
        window.contentMinSize = NSSize(width: AppearanceSettingsView.minimumWidth, height: 180)
        let autosaveName = "ChineseBookLayoutEditorSettingsWindow"
        window.setFrameAutosaveName(autosaveName)
        if !window.setFrameUsingName(autosaveName) {
            window.center()
        }

        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private static func makeTabItem<Content: View>(
        identifier: String,
        label: String,
        symbolName: String,
        rootView: Content
    ) -> NSTabViewItem {
        let wrapped = rootView.frame(minWidth: AppearanceSettingsView.minimumWidth)
        let hostingController = NSHostingController(rootView: wrapped)
        hostingController.sizingOptions = .intrinsicContentSize
        let item = NSTabViewItem(viewController: hostingController)
        item.identifier = identifier
        item.label = label
        item.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: label)
        return item
    }
}
