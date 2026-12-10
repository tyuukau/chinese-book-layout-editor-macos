//
//  FindPanelController.swift
//  Adapted from CotEditor (Apache License 2.0, © 2014-2026 1024jp)
//

import AppKit

@MainActor
final class FindPanelController: NSWindowController, NSWindowDelegate {
    static let shared = FindPanelController()

    private init() {
        let contentVC = FindPanelContentViewController()
        let panel = NSPanel(contentViewController: contentVC)
        panel.styleMask = [.titled, .closable, .resizable, .utilityWindow]
        panel.level = .floating
        panel.titlebarAppearsTransparent = true
        panel.autorecalculatesKeyViewLoop = true
        panel.isReleasedWhenClosed = false
        panel.standardWindowButton(.zoomButton)?.isEnabled = false
        panel.title = "Find & Replace"
        panel.minSize = NSSize(width: 480, height: 148)
        panel.setContentSize(NSSize(width: 520, height: 152))

        super.init(window: panel)

        panel.delegate = self
        self.windowFrameAutosaveName = "WoodblockFindPanel"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        if sender.isVisible {
            return frameSize
        } else {
            return NSSize(width: frameSize.width, height: sender.frame.height)
        }
    }

    @objc override func showWindow(_ sender: Any?) {
        super.showWindow(sender)

        guard let window else { return }

        if let target = window.initialFirstResponder {
            if window.firstResponder === target {
                window.makeFirstResponder(nil)
            }
            window.makeFirstResponder(target)
        }
    }
}
