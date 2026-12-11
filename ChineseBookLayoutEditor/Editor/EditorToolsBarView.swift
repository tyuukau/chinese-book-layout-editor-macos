import AppKit
import SwiftUI

private enum EditorPopoverKind: Hashable {
    case structure
    case columns
    case scopes
    case annotation
    case flow
    case image
    case font
}

@MainActor
private final class InstantPopoverController: NSObject, NSPopoverDelegate {
    private struct WeakAnchor {
        weak var view: NSView?
    }

    private let popover: NSPopover
    private var activeKind: EditorPopoverKind?
    private var anchors: [EditorPopoverKind: WeakAnchor] = [:]

    override init() {
        let p = NSPopover()
        p.behavior = .transient
        p.animates = false
        self.popover = p
        super.init()
        p.delegate = self
    }

    func setAnchor(_ view: NSView, for kind: EditorPopoverKind) {
        if anchors[kind]?.view !== view {
            anchors[kind] = WeakAnchor(view: view)
        }
    }

    func toggle<Content: View>(kind: EditorPopoverKind, @ViewBuilder content: () -> Content) {
        if popover.isShown && activeKind == kind {
            close()
            return
        }
        if popover.isShown {
            popover.close()
        }
        guard let anchor = anchors[kind]?.view, anchor.window != nil else { return }
        let hosting = NSHostingController(rootView: AnyView(content()))
        hosting.sizingOptions = .preferredContentSize
        popover.contentViewController = hosting
        activeKind = kind
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
    }

    func close() {
        if popover.isShown {
            popover.close()
        }
        activeKind = nil
    }

    func popoverDidClose(_ notification: Notification) {
        activeKind = nil
        popover.contentViewController = nil
    }
}

private struct PopoverAnchorCapture: NSViewRepresentable {
    let onResolve: (NSView) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        onResolve(view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        onResolve(nsView)
    }
}

struct EditorToolsBarView: View {
    static let height: CGFloat = 28

    let onInsertSnippet: (String, Int) -> Void
    let onWrapSelection: (String, String) -> Void
    let onToggleComment: () -> Void
    let svgFilesProvider: () -> [ProjectSVGFile]
    let configuredFontsProvider: @MainActor @Sendable () async -> [String: String]
    let onSelectFont: (InstalledCJKFont) -> Void
    var scrollable: Bool = true

    @State private var popoverController = InstantPopoverController()

    var body: some View {
        Group {
            if scrollable {
                ScrollView(.horizontal, showsIndicators: false) {
                    toolbarContent
                }
            } else {
                toolbarContent
            }
        }
        .frame(height: Self.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if #unavailable(macOS 26.0) {
                ToolbarBlurBackground()
            }
        }
        .overlay(alignment: .bottom) {
            if #unavailable(macOS 26.0) {
                Divider()
            }
        }
    }

    private var toolbarContent: some View {
        HStack(spacing: 6) {
            // Group 1: Structure, Columns, Scopes (3)
            HStack(spacing: 4) {
                popoverButton(kind: .structure, systemImage: "number", help: "Insert structure command") {
                    CommandPopoverView(
                        title: "Structure",
                        items: [
                            CommandPopoverItem(title: "Juan", code: "\\juan{}") { onInsertSnippet("\\juan{}", 1) },
                            CommandPopoverItem(title: "Section", code: "\\section{}") { onInsertSnippet("\\section{}", 1) },
                            CommandPopoverItem(title: "Subsection", code: "\\subsection{}") { onInsertSnippet("\\subsection{}", 1) },
                            CommandPopoverItem(title: "Juan opening", code: "juanopening") { onInsertSnippet("\\begin{juanopening}\n\n\\end{juanopening}", 19) },
                            CommandPopoverItem(title: "Include file", code: "\\include{}") { onInsertSnippet("\\include{}", 1) }
                        ],
                        onDismiss: { popoverController.close() }
                    )
                }

                popoverButton(kind: .columns, systemImage: "rectangle.split.2x1", help: "Column commands (\\dcol / \\lcol / \\rcol)") {
                    CommandPopoverView(
                        title: "Columns",
                        items: [
                            CommandPopoverItem(title: "Dual col", code: "\\dcol{}") { onWrapSelection("\\dcol{", "}") },
                            CommandPopoverItem(title: "Dual col (flow)", code: "\\dcol[.flow]{}") { onWrapSelection("\\dcol[.flow]{", "}") },
                            CommandPopoverItem(title: "Half col (right)", code: "\\rcol{}") { onWrapSelection("\\rcol{", "}") },
                            CommandPopoverItem(title: "Half col (left)", code: "\\lcol{}") { onWrapSelection("\\lcol{", "}") }
                        ],
                        onDismiss: { popoverController.close() }
                    )
                }

                popoverButton(kind: .scopes, systemImage: "curlybraces", help: "Insert scope or layout command") {
                    CommandPopoverView(
                        title: "Scopes & Layout",
                        items: [
                            CommandPopoverItem(title: "Brace scope", code: "{ ... }") { onWrapSelection("{", "}") },
                            CommandPopoverItem(title: "Paragraph layout", code: "\\parlayout[...]") { onInsertSnippet("\\parlayout[indent:1;]", 1) },
                            CommandPopoverItem(title: "Text style", code: "\\text[...]") { onInsertSnippet("\\text[full[normal[size:25];];]", 1) }
                        ],
                        onDismiss: { popoverController.close() }
                    )
                }
            }

            Divider().frame(height: 12)

            // Group 2: Small & Annotation Marks (2)
            HStack(spacing: 4) {
                Button {
                    onWrapSelection("\\small{", "}")
                } label: {
                    Image(systemName: "textformat.size.smaller")
                }
                .buttonStyle(.accessoryBar)
                .controlSize(.small)
                .help("Wrap in \\small{...}")

                popoverButton(kind: .annotation, systemImage: "circle.inset.filled", help: "Insert annotation mark (\\m[...])") {
                    AnnotationPickerPopoverView(
                        onSelectSpec: { spec in
                            onWrapSelection("\\m[\(spec)]{", "}")
                        },
                        onDismiss: { popoverController.close() }
                    )
                }
            }

            Divider().frame(height: 12)

            // Group 3: Flow, Comment, Image, Font (4)
            HStack(spacing: 4) {
                popoverButton(kind: .flow, systemImage: "arrow.up.to.line", help: "Honorific elevation & flow breaks") {
                    CommandPopoverView(
                        title: "Elevation & Flow",
                        items: [
                            CommandPopoverItem(title: "平抬", code: "\\tai") { onInsertSnippet("\\tai", 0) },
                            CommandPopoverItem(title: "單抬", code: "\\tai[1]") { onInsertSnippet("\\tai[1]", 0) },
                            CommandPopoverItem(title: "雙抬", code: "\\tai[2]") { onInsertSnippet("\\tai[2]", 0) },
                            CommandPopoverItem(title: "三抬", code: "\\tai[3]") { onInsertSnippet("\\tai[3]", 0) },
                            CommandPopoverItem(title: "挪抬", code: "\\nuotai") { onInsertSnippet("\\nuotai", 0) },
                            .divider,
                            CommandPopoverItem(title: "Pushup", code: "\\pushup[1]") { onInsertSnippet("\\pushup[1]", 0) },
                            CommandPopoverItem(title: "New column", code: "\\newline") { onInsertSnippet("\\newline", 0) },
                            CommandPopoverItem(title: "Last column", code: "\\lastcol") { onInsertSnippet("\\lastcol", 0) },
                            CommandPopoverItem(title: "New page", code: "\\newpage") { onInsertSnippet("\\newpage", 0) },
                            CommandPopoverItem(title: "New folio", code: "\\newfolio") { onInsertSnippet("\\newfolio", 0) }
                        ],
                        onDismiss: { popoverController.close() }
                    )
                }

                Button(action: onToggleComment) {
                    Image(systemName: "percent")
                }
                .buttonStyle(.accessoryBar)
                .controlSize(.small)
                .help("Toggle comment (⌘/)")

                popoverButton(kind: .image, systemImage: "photo", help: "Insert column image (\\image)") {
                    ImagePickerPopoverView(
                        svgFiles: svgFilesProvider(),
                        onSelectPath: { relativePath in
                            onInsertSnippet("\\image{\(relativePath)}", 0)
                        },
                        onInsertEmpty: {
                            onInsertSnippet("\\image{}", 1)
                        },
                        onDismiss: { popoverController.close() }
                    )
                }

                popoverButton(kind: .font, systemImage: "textformat", help: "Insert font into \\setup[font]") {
                    FontSetupPickerPopoverView(
                        configuredFontsProvider: configuredFontsProvider,
                        onSelectFont: onSelectFont,
                        onDismiss: { popoverController.close() }
                    )
                }
            }
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 10)
    }

    private func popoverButton<Content: View>(
        kind: EditorPopoverKind,
        systemImage: String,
        help: String,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        Button {
            popoverController.toggle(kind: kind, content: content)
        } label: {
            ToolbarMenuLabel(systemImage: systemImage)
        }
        .buttonStyle(.accessoryBar)
        .controlSize(.small)
        .fixedSize()
        .help(help)
        .background(
            PopoverAnchorCapture { view in
                popoverController.setAnchor(view, for: kind)
            }
        )
    }
}
