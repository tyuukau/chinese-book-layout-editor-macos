import AppKit
import SwiftUI

@MainActor
enum ToolbarMetrics {
    /// Native AppKit `.small` bordered control height on the current macOS version.
    static let smallControlHeight: CGFloat = {
        let button = NSButton(title: "Fit", target: nil, action: nil)
        button.bezelStyle = .automatic
        button.controlSize = .small
        return button.fittingSize.height
    }()

    static let compactIconButtonSize = NSSize(width: 24, height: smallControlHeight)
}

struct ToolbarBlurBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .headerView
        view.blendingMode = .withinWindow
        view.state = .followsWindowActiveState
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

private struct ToolbarControlBody<Label: View>: View {
    let label: Label
    let isPressed: Bool
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        label
            .opacity(isEnabled ? 1.0 : 0.35)
            .frame(
                width: ToolbarMetrics.compactIconButtonSize.width,
                height: ToolbarMetrics.compactIconButtonSize.height
            )
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(
                        isEnabled && isPressed
                            ? Color.primary.opacity(0.14)
                            : (isEnabled && isHovered ? Color.primary.opacity(0.09) : Color.clear)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

struct ToolbarButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ToolbarControlBody(label: configuration.label, isPressed: configuration.isPressed)
    }
}

struct ToolbarMenuLabel: View {
    let systemImage: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
                .font(.system(size: 12))
                .frame(width: 14, height: 14)
            Image(systemName: "chevron.down")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .frame(height: 14)
    }
}
