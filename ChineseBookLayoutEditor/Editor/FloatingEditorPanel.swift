import AppKit
import SwiftUI

/// Shared non-activating floating `NSPanel` presenter used by editor completion and hover popovers.
@MainActor
final class FloatingEditorPanel {
    enum Placement {
        case preferAbove(gap: CGFloat = 6)
        case preferBelow(gap: CGFloat = 4)
    }

    private(set) var panel: NSPanel?
    private var containerView: NSView?
    private weak var parentWindow: NSWindow?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    var isMouseInsidePanel: Bool {
        guard let panel, panel.isVisible else { return false }
        return panel.frame.insetBy(dx: -8, dy: -8).contains(NSEvent.mouseLocation)
    }

    @discardableResult
    func ensurePanel<Content: View>(
        initialSize: NSSize,
        theme: Theme,
        makeContent: () -> Content
    ) -> NSPanel {
        if let panel {
            return panel
        }

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.hidesOnDeactivate = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.becomesKeyOnlyIfNeeded = true

        let container = NSView()
        container.wantsLayer = true
        container.layer?.cornerRadius = 8
        container.layer?.masksToBounds = true
        container.layer?.borderWidth = 1

        let hostingView = NSHostingView(rootView: makeContent())
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.topAnchor.constraint(equalTo: container.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            hostingView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        ])

        panel.contentView = container
        self.containerView = container
        self.panel = panel
        applyTheme(theme)
        return panel
    }

    func applyTheme(_ theme: Theme) {
        panel?.appearance = NSAppearance(named: theme.isDarkTheme ? .darkAqua : .aqua)
        containerView?.layer?.backgroundColor = theme.background.color.cgColor
        containerView?.layer?.borderColor = theme.text.color
            .withAlphaComponent(theme.isDarkTheme ? 0.18 : 0.16)
            .cgColor
    }

    func present(
        size: NSSize,
        anchorRectInScreen: NSRect,
        placement: Placement,
        in parentWindow: NSWindow
    ) {
        guard let panel else { return }
        let screenFrame = parentWindow.screen?.visibleFrame
            ?? NSScreen.main?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var x = anchorRectInScreen.minX
        var y: CGFloat
        switch placement {
        case .preferAbove(let gap):
            y = anchorRectInScreen.maxY + gap
            if y + size.height > screenFrame.maxY - 8 {
                y = anchorRectInScreen.minY - size.height - gap
            }
        case .preferBelow(let gap):
            y = anchorRectInScreen.minY - size.height - gap
            if y < screenFrame.minY + 8 {
                y = anchorRectInScreen.maxY + gap
            }
        }

        if x + size.width > screenFrame.maxX - 8 {
            x = screenFrame.maxX - size.width - 8
        }
        if x < screenFrame.minX + 8 {
            x = screenFrame.minX + 8
        }

        panel.setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true)

        if self.parentWindow !== parentWindow {
            if let oldParent = self.parentWindow {
                oldParent.removeChildWindow(panel)
            }
            parentWindow.addChildWindow(panel, ordered: .above)
            self.parentWindow = parentWindow
        } else if panel.parent == nil {
            parentWindow.addChildWindow(panel, ordered: .above)
        }

        panel.orderFront(nil)
    }

    func dismiss() {
        if let panel {
            parentWindow?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
        parentWindow = nil
    }
}
