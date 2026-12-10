import AppKit
import Observation
import SwiftUI

enum CtexHoverBodySegment: Equatable {
    case prose(String)
    case codeBlock(String)
}

enum CtexHoverMarkupParser {
    private static let fenceRegex = try! NSRegularExpression(
        pattern: "```(?:ctex)?\\n([\\s\\S]*?)```",
        options: []
    )
    private static let inlineCodeRegex = try! NSRegularExpression(
        pattern: "`([^`]+)`",
        options: []
    )
    private static let ctexTokenRegex = try! NSRegularExpression(
        pattern: "(\\\\[A-Za-z]+|\\.[A-Za-z0-9_.-]+|\\b(?:true|false)\\b|[+-]?(?:\\d+(?:\\.\\d+)?|\\.\\d+)|[A-Za-z][A-Za-z0-9-]*(?=\\s*[:\\[])|[\\[\\]{}();:|])",
        options: []
    )

    static func parseBodySegments(_ text: String) -> [CtexHoverBodySegment] {
        guard !text.isEmpty else { return [] }
        let nsText = text as NSString
        let matches = fenceRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var segments: [CtexHoverBodySegment] = []
        var lastLocation = 0

        for match in matches {
            if match.range.location > lastLocation {
                let rawProse = nsText.substring(with: NSRange(location: lastLocation, length: match.range.location - lastLocation))
                let trimmed = rawProse.trimmingCharacters(in: .newlines)
                if !trimmed.isEmpty {
                    segments.append(.prose(trimmed))
                }
            }
            let codeRange = match.range(at: 1)
            if codeRange.location != NSNotFound {
                var code = nsText.substring(with: codeRange)
                while code.hasSuffix("\n") { code.removeLast() }
                segments.append(.codeBlock(code))
            }
            lastLocation = NSMaxRange(match.range)
        }

        if lastLocation < nsText.length {
            let tail = nsText.substring(from: lastLocation).trimmingCharacters(in: .newlines)
            if !tail.isEmpty {
                segments.append(.prose(tail))
            }
        }
        return segments
    }

    private static let structuralKeywords: Set<String> = [
        "\\begin", "\\end", "\\setup", "\\include", "\\input",
        "\\juan", "\\section", "\\subsection", "\\titlepage",
        "\\topbox", "\\col", "\\useprofile", "\\parlayout",
    ]

    static func highlightedCtex(_ text: String, theme: Theme = Theme(), fontSize: CGFloat = 11.5) -> AttributedString {
        var result = AttributedString()
        let nsText = text as NSString
        let matches = ctexTokenRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var lastLocation = 0

        let baseFont = Font.system(size: fontSize, design: .monospaced)
        let primaryColor = Color(nsColor: theme.text.color)
        let punctColor = Color(nsColor: theme.text.color.withAlphaComponent(0.55))

        for match in matches {
            if match.range.location > lastLocation {
                var plain = AttributedString(nsText.substring(with: NSRange(location: lastLocation, length: match.range.location - lastLocation)))
                plain.font = baseFont
                plain.foregroundColor = primaryColor
                result.append(plain)
            }
            let token = nsText.substring(with: match.range)
            var styled = AttributedString(token)
            styled.font = baseFont
            if token.hasPrefix("\\") {
                let nsColor = structuralKeywords.contains(token) ? theme.keywords.color : theme.commands.color
                styled.foregroundColor = Color(nsColor: nsColor)
                styled.font = Font.system(size: fontSize, weight: .semibold, design: .monospaced)
            } else if token == "true" || token == "false" {
                styled.foregroundColor = Color(nsColor: theme.values.color)
            } else if token.hasPrefix(".") {
                styled.foregroundColor = Color(nsColor: theme.types.color)
            } else if token.first?.isNumber == true || token.hasPrefix("-") || token.hasPrefix("+") {
                styled.foregroundColor = Color(nsColor: theme.numbers.color)
            } else if token.count == 1 && "[]{}();:|".contains(token) {
                styled.foregroundColor = punctColor
            } else {
                styled.foregroundColor = Color(nsColor: theme.attributes.color)
            }
            result.append(styled)
            lastLocation = NSMaxRange(match.range)
        }

        if lastLocation < nsText.length {
            var tail = AttributedString(nsText.substring(from: lastLocation))
            tail.font = baseFont
            tail.foregroundColor = primaryColor
            result.append(tail)
        }
        return result
    }

    static func styledProse(_ text: String, theme: Theme = Theme()) -> AttributedString {
        var result = AttributedString()
        let nsText = text as NSString
        let matches = inlineCodeRegex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var lastLocation = 0
        let proseColor = Color(nsColor: theme.text.color.withAlphaComponent(0.82))
        let inlineCodeBg = Color(nsColor: theme.lineHighlight.color)

        for match in matches {
            if match.range.location > lastLocation {
                var plain = AttributedString(nsText.substring(with: NSRange(location: lastLocation, length: match.range.location - lastLocation)))
                plain.font = .system(size: 11.5)
                plain.foregroundColor = proseColor
                result.append(plain)
            }
            let codeRange = match.range(at: 1)
            if codeRange.location != NSNotFound {
                let codeText = nsText.substring(with: codeRange)
                var codeAttr = highlightedCtex(codeText, theme: theme, fontSize: 11)
                codeAttr.backgroundColor = inlineCodeBg
                result.append(codeAttr)
            }
            lastLocation = NSMaxRange(match.range)
        }

        if lastLocation < nsText.length {
            var tail = AttributedString(nsText.substring(from: lastLocation))
            tail.font = .system(size: 11.5)
            tail.foregroundColor = proseColor
            result.append(tail)
        }
        return result
    }
}

@Observable
@MainActor
private final class CtexHoverViewModel {
    var info: CtexHoverInfo?
    var theme: Theme = Theme()
}

private struct CtexHoverContentView: View {
    let model: CtexHoverViewModel

    var body: some View {
        let theme = model.theme
        if let info = model.info {
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(CtexHoverMarkupParser.highlightedCtex(info.syntax, theme: theme, fontSize: 12))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)

                    let segments = CtexHoverMarkupParser.parseBodySegments(info.body)
                    if !segments.isEmpty {
                        Rectangle()
                            .fill(Color(nsColor: theme.text.color.withAlphaComponent(0.14)))
                            .frame(height: 1)

                        ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                            switch segment {
                            case .prose(let text):
                                Text(CtexHoverMarkupParser.styledProse(text, theme: theme))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .textSelection(.enabled)
                            case .codeBlock(let code):
                                ScrollView(.horizontal, showsIndicators: false) {
                                    Text(CtexHoverMarkupParser.highlightedCtex(code, theme: theme, fontSize: 11))
                                        .fixedSize(horizontal: true, vertical: true)
                                        .textSelection(.enabled)
                                }
                                .padding(7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(Color(nsColor: theme.lineHighlight.color))
                                )
                            }
                        }
                    }
                }
                .padding(10)
            }
            .background(Color(nsColor: theme.background.color))
            .frame(maxWidth: 440, maxHeight: 280)
        }
    }
}

/// Non-activating floating hover documentation panel anchored to a hovered token.
@MainActor
final class CtexHoverPopoverController {
    private let model = CtexHoverViewModel()
    private var panel: NSPanel?
    private var containerView: NSView?
    private weak var parentWindow: NSWindow?
    private(set) var currentInfo: CtexHoverInfo?

    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    var isMouseInsidePanel: Bool {
        guard let panel, panel.isVisible else { return false }
        return panel.frame.insetBy(dx: -8, dy: -8).contains(NSEvent.mouseLocation)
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
        info: CtexHoverInfo,
        anchorRectInScreen: NSRect,
        in parentWindow: NSWindow,
        theme: Theme
    ) {
        currentInfo = info
        model.info = info

        let panel = ensurePanel()
        applyTheme(theme)

        let fittingSize: NSSize
        if let hosting = panel.contentView?.subviews.first as? NSHostingView<CtexHoverContentView> {
            hosting.rootView = CtexHoverContentView(model: model)
            hosting.invalidateIntrinsicContentSize()
            hosting.layoutSubtreeIfNeeded()
            let intrinsic = hosting.fittingSize
            fittingSize = NSSize(
                width: min(440, max(220, ceil(intrinsic.width))),
                height: min(280, max(38, ceil(intrinsic.height)))
            )
        } else {
            fittingSize = NSSize(width: 340, height: 120)
        }

        let screenFrame = parentWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        var x = anchorRectInScreen.minX
        var y = anchorRectInScreen.maxY + 6
        if y + fittingSize.height > screenFrame.maxY - 8 {
            y = anchorRectInScreen.minY - fittingSize.height - 6
        }
        if x + fittingSize.width > screenFrame.maxX - 8 {
            x = screenFrame.maxX - fittingSize.width - 8
        }
        if x < screenFrame.minX + 8 {
            x = screenFrame.minX + 8
        }

        panel.setFrame(NSRect(x: x, y: y, width: fittingSize.width, height: fittingSize.height), display: true)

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
        currentInfo = nil
        model.info = nil
        if let panel {
            parentWindow?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
        parentWindow = nil
    }

    private func ensurePanel() -> NSPanel {
        if let panel {
            return panel
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 120),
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

        let hostingView = NSHostingView(rootView: CtexHoverContentView(model: model))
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
