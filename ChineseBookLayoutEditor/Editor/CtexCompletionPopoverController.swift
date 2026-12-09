import AppKit
import Observation
import SwiftUI

@Observable
@MainActor
private final class CtexCompletionViewModel {
    var items: [CtexCompletionItem] = []
    var selectedIndex: Int = 0
    var theme: Theme = Theme()
}

private struct CtexCompletionListView: View {
    let model: CtexCompletionViewModel
    let onCommit: (CtexCompletionItem) -> Void
    @State private var hoveredIndex: Int?

    var body: some View {
        let theme = model.theme
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                        row(for: item, index: index, theme: theme)
                            .id(index)
                    }
                }
                .padding(4)
            }
            .background(Color(nsColor: theme.background.color))
            .onChange(of: model.selectedIndex) { _, newIndex in
                withAnimation(.easeOut(duration: 0.08)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
        }
    }

    private func row(for item: CtexCompletionItem, index: Int, theme: Theme) -> some View {
        let isSelected = index == model.selectedIndex
        let isHovered = hoveredIndex == index
        let primaryText = Color(nsColor: theme.text.color)
        let secondaryText = Color(nsColor: theme.text.color.withAlphaComponent(0.62))
        let rowFill: Color = if isSelected {
            Color(nsColor: theme.selectionColor)
        } else if isHovered {
            Color(nsColor: theme.lineHighlight.color)
        } else {
            .clear
        }

        return HStack(spacing: 8) {
            kindBadge(for: item.kind, theme: theme)

            Text(item.label)
                .font(.system(size: 12, weight: isSelected ? .semibold : .regular, design: .monospaced))
                .foregroundStyle(primaryText)
                .lineLimit(1)

            Spacer(minLength: 8)

            if !item.detail.isEmpty {
                Text(item.detail)
                    .font(.system(size: 11))
                    .foregroundStyle(secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(height: 24)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(rowFill)
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            hoveredIndex = hovering ? index : (hoveredIndex == index ? nil : hoveredIndex)
        }
        .onTapGesture {
            model.selectedIndex = index
            onCommit(item)
        }
    }

    private func kindBadge(for kind: String, theme: Theme) -> some View {
        let (letter, nsTint): (String, NSColor) = switch kind {
        case "keyword": ("K", theme.keywords.color)
        case "property": ("P", theme.attributes.color)
        case "enum": ("E", theme.types.color)
        case "variable": ("V", theme.variables.color)
        case "function": ("F", theme.commands.color)
        case "file": ("D", theme.strings.color)
        default: ("C", theme.text.color)
        }
        let tint = Color(nsColor: nsTint)

        return Text(letter)
            .font(.system(size: 9.5, weight: .bold, design: .rounded))
            .foregroundStyle(tint)
            .frame(width: 16, height: 16)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(tint.opacity(theme.isDarkTheme ? 0.22 : 0.14))
            )
    }
}

/// Non-activating floating completion panel anchored to the editor caret.
@MainActor
final class CtexCompletionPopoverController {
    var onCommit: ((CtexCompletionItem, CtexCompletionResult) -> Void)?

    private let model = CtexCompletionViewModel()
    private var panel: NSPanel?
    private var containerView: NSView?
    private weak var parentWindow: NSWindow?
    private(set) var currentResult: CtexCompletionResult?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    var selectedItem: CtexCompletionItem? {
        guard !model.items.isEmpty,
              model.selectedIndex >= 0,
              model.selectedIndex < model.items.count else {
            return nil
        }
        return model.items[model.selectedIndex]
    }

    func applyTheme(_ theme: Theme) {
        model.theme = theme
        panel?.appearance = NSAppearance(named: theme.isDarkTheme ? .darkAqua : .aqua)
        containerView?.layer?.backgroundColor = theme.background.color.cgColor
        containerView?.layer?.borderColor = theme.text.color
            .withAlphaComponent(theme.isDarkTheme ? 0.18 : 0.16)
            .cgColor
    }

    func show(
        result: CtexCompletionResult,
        anchorRectInScreen: NSRect,
        in parentWindow: NSWindow,
        theme: Theme
    ) {
        guard !result.items.isEmpty else {
            dismiss()
            return
        }

        currentResult = result
        model.items = result.items
        model.selectedIndex = 0

        let panel = ensurePanel()
        applyTheme(theme)

        let rowHeight: CGFloat = 25
        let verticalPadding: CGFloat = 10
        let panelWidth: CGFloat = 340
        let panelHeight = min(240, max(34, CGFloat(result.items.count) * rowHeight + verticalPadding))

        let screenFrame = parentWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        var x = anchorRectInScreen.minX
        var y = anchorRectInScreen.minY - panelHeight - 4
        if y < screenFrame.minY + 8 {
            y = anchorRectInScreen.maxY + 4
        }
        if x + panelWidth > screenFrame.maxX - 8 {
            x = screenFrame.maxX - panelWidth - 8
        }
        if x < screenFrame.minX + 8 {
            x = screenFrame.minX + 8
        }

        panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: panelHeight), display: true)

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
        currentResult = nil
        model.items = []
        model.selectedIndex = 0
        if let panel {
            parentWindow?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
        parentWindow = nil
    }

    func moveSelection(by delta: Int) {
        guard !model.items.isEmpty else { return }
        let count = model.items.count
        model.selectedIndex = (model.selectedIndex + delta + count) % count
    }

    func commitSelected() -> Bool {
        guard let result = currentResult, let item = selectedItem else { return false }
        dismiss()
        onCommit?(item, result)
        return true
    }

    private func ensurePanel() -> NSPanel {
        if let panel {
            return panel
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 180),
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
        container.layer?.backgroundColor = model.theme.background.color.cgColor
        container.layer?.borderColor = model.theme.text.color.withAlphaComponent(0.16).cgColor

        let listView = CtexCompletionListView(model: model) { [weak self] item in
            guard let self, let result = self.currentResult else { return }
            self.dismiss()
            self.onCommit?(item, result)
        }
        let hostingView = NSHostingView(rootView: listView)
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
        return panel
    }
}
