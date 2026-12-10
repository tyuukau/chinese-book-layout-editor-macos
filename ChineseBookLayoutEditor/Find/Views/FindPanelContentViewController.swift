//
//  FindPanelContentViewController.swift
//  Adapted from CotEditor (Apache License 2.0, © 2016-2026 1024jp)
//

import AppKit
import SwiftUI

@MainActor
final class FindPanelContentViewController: NSSplitViewController {
    private static let defaultResultViewHeight: CGFloat = 200

    private let resultModel = FindPanelResultView.Model()

    private var fieldSplitViewItem: NSSplitViewItem!
    private var resultSplitViewItem: NSSplitViewItem!

    private nonisolated(unsafe) var resultObserver: (any NSObjectProtocol)?
    private var resultCollapseObserver: NSKeyValueObservation?

    deinit {
        if let resultObserver {
            NotificationCenter.default.removeObserver(resultObserver)
        }
    }

    override func loadView() {
        let customSplit = FindPanelSplitView()
        customSplit.isVertical = false
        customSplit.dividerStyle = .thin
        self.splitView = customSplit

        let container = NSView()
        customSplit.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(customSplit)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: customSplit.topAnchor),
            container.bottomAnchor.constraint(equalTo: customSplit.bottomAnchor),
            container.leadingAnchor.constraint(equalTo: customSplit.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: customSplit.trailingAnchor),
        ])

        self.view = container
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let fieldVC = NSHostingController(rootView: FindPanelFieldView())
        let fieldItem = NSSplitViewItem(viewController: fieldVC)
        self.fieldSplitViewItem = fieldItem

        let resultVC = NSHostingController(rootView: FindPanelResultView(model: resultModel))
        let resultItem = NSSplitViewItem(viewController: resultVC)
        resultItem.isCollapsed = true
        resultItem.collapseBehavior = .preferResizingSplitViewWithFixedSiblings
        self.resultSplitViewItem = resultItem

        let buttonVC = NSHostingController(rootView: FindPanelButtonView())
        let buttonItem = NSSplitViewItem(viewController: buttonVC)

        self.splitViewItems = [fieldItem, resultItem, buttonItem]

        resultObserver = NotificationCenter.default.addObserver(
            forName: .textFinderDidFindAll,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let payload = notification.object as? TextFinderDidFindAllPayload else { return }
            MainActor.assumeIsolated {
                self?.didFinishFindAll(payload.matches, for: payload.findString, in: payload.client)
            }
        }

        resultCollapseObserver = resultItem.observe(\.isCollapsed, options: .new) { [weak self] _, change in
            guard change.newValue == true else { return }
            MainActor.assumeIsolated {
                guard let textStorage = self?.resultModel.target?.textStorage else { return }
                NotificationCenter.default.post(name: .textFinderClearFindAllHighlights, object: textStorage)
            }
        }
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        fieldSplitViewItem.holdingPriority = .defaultLow + 1
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        fieldSplitViewItem.holdingPriority = .defaultHigh
        resultSplitViewItem.isCollapsed = true
    }

    override func splitViewDidResizeSubviews(_ notification: Notification) {
        super.splitViewDidResizeSubviews(notification)
        if !splitView.inLiveResize {
            collapseResultViewIfNeeded()
        }
    }

    override func splitView(
        _ splitView: NSSplitView,
        effectiveRect proposedEffectiveRect: NSRect,
        forDrawnRect drawnRect: NSRect,
        ofDividerAt dividerIndex: Int
    ) -> NSRect {
        resultSplitViewItem.isCollapsed ? .zero : proposedEffectiveRect
    }

    @objc func closeResultView(_ sender: Any?) {
        setResultShown(false)
    }

    fileprivate func collapseResultViewIfNeeded() {
        guard !splitView.inLiveResize,
              let item = resultSplitViewItem,
              let resultView = item.viewController.viewIfLoaded,
              resultView.frame.height < 1
        else { return }

        item.collapseBehavior = .preferResizingSiblingsWithFixedSplitView
        defer { item.collapseBehavior = .preferResizingSplitViewWithFixedSplitViewFallback }
        item.isCollapsed = true
    }

    private func didFinishFindAll(_ matches: [FindAllMatch], for findString: String, in client: NSTextView?) {
        if let previousStorage = resultModel.target?.textStorage, previousStorage !== client?.textStorage {
            NotificationCenter.default.post(name: .textFinderClearFindAllHighlights, object: previousStorage)
        }

        resultModel.matches = matches
        resultModel.findString = findString
        resultModel.target = client

        guard !matches.isEmpty else { return }
        setResultShown(true)
        splitView.window?.windowController?.showWindow(self)
    }

    private func setResultShown(_ shown: Bool) {
        guard let item = resultSplitViewItem else { return }
        if shown {
            let currentHeight = item.viewController.view.frame.size.height
            if currentHeight < Self.defaultResultViewHeight {
                item.viewController.view.frame.size.height = Self.defaultResultViewHeight
            }
        }
        item.animator().isCollapsed = !shown
    }
}

private extension NSSplitViewItem.CollapseBehavior {
    static let preferResizingSplitViewWithFixedSplitViewFallback: NSSplitViewItem.CollapseBehavior = .preferResizingSplitViewWithFixedSiblings
}

private final class FindPanelSplitView: NSSplitView {
    override func viewDidEndLiveResize() {
        super.viewDidEndLiveResize()
        (delegate as? FindPanelContentViewController)?.collapseResultViewIfNeeded()
    }

    override func drawDivider(in rect: NSRect) {
        guard subviews.indices.contains(1),
              !isSubviewCollapsed(subviews[1]),
              subviews[1].frame.height > 1
        else { return }
        super.drawDivider(in: rect)
    }
}
