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
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                        row(for: item, index: index, theme: theme)
                            .id(item.id)
                    }
                }
                .padding(4)
            }
            .background(Color(nsColor: theme.background.color))
            .onChange(of: model.items) { _, newItems in
                hoveredIndex = nil
                if let first = newItems.first {
                    proxy.scrollTo(first.id, anchor: .top)
                }
            }
            .onChange(of: model.selectedIndex) { _, newIndex in
                guard newIndex >= 0, newIndex < model.items.count else { return }
                let targetID = model.items[newIndex].id
                withAnimation(.easeOut(duration: 0.08)) {
                    proxy.scrollTo(targetID, anchor: .center)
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

    private enum CompletionKind: String {
        case keyword
        case property
        case `enum`
        case variable
        case function
        case file

        var badgeLetter: String {
            switch self {
            case .keyword: "K"
            case .property: "P"
            case .enum: "E"
            case .variable: "V"
            case .function: "F"
            case .file: "D"
            }
        }

        func tintColor(in theme: Theme) -> NSColor {
            switch self {
            case .keyword: theme.keywords.color
            case .property: theme.attributes.color
            case .enum: theme.types.color
            case .variable: theme.variables.color
            case .function: theme.commands.color
            case .file: theme.strings.color
            }
        }
    }

    private func kindBadge(for kind: String, theme: Theme) -> some View {
        let parsed = CompletionKind(rawValue: kind)
        let letter = parsed?.badgeLetter ?? "C"
        let nsTint = parsed?.tintColor(in: theme) ?? theme.text.color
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
    private let floatingPanel = FloatingEditorPanel()
    private(set) var currentResult: CtexCompletionResult?

    var isVisible: Bool {
        floatingPanel.isVisible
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
        floatingPanel.applyTheme(theme)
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

        _ = floatingPanel.ensurePanel(
            initialSize: NSSize(width: 340, height: 180),
            theme: theme
        ) {
            CtexCompletionListView(model: model) { [weak self] item in
                guard let self, let result = self.currentResult else { return }
                self.dismiss()
                self.onCommit?(item, result)
            }
        }
        applyTheme(theme)

        let rowHeight: CGFloat = 25
        let verticalPadding: CGFloat = 10
        let panelSize = NSSize(
            width: 340,
            height: min(240, max(34, CGFloat(result.items.count) * rowHeight + verticalPadding))
        )
        floatingPanel.present(
            size: panelSize,
            anchorRectInScreen: anchorRectInScreen,
            placement: .preferBelow(gap: 4),
            in: parentWindow
        )
    }

    func dismiss() {
        currentResult = nil
        model.items = []
        model.selectedIndex = 0
        floatingPanel.dismiss()
    }

    func moveSelection(by delta: Int) {
        guard !model.items.isEmpty else { return }
        let count = model.items.count
        model.selectedIndex = ((model.selectedIndex + delta) % count + count) % count
    }

    func commitSelected() -> Bool {
        guard let result = currentResult, let item = selectedItem else { return false }
        dismiss()
        onCommit?(item, result)
        return true
    }
}
