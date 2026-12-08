import SwiftUI

private enum EditorPopoverKind: Hashable {
    case structure
    case columns
    case scopes
    case annotation
    case flow
}

struct EditorToolsBarView: View {
    let onSave: () -> Void
    let onFind: () -> Void
    let onUndo: () -> Void
    let onRedo: () -> Void
    let onInsertSnippet: (String, Int) -> Void
    let onWrapSelection: (String, String) -> Void
    let onToggleComment: () -> Void
    let onOpenFontPicker: () -> Void
    var scrollable: Bool = true

    @State private var activePopover: EditorPopoverKind?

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
        .frame(height: 32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
    }

    private var toolbarContent: some View {
        HStack(spacing: 6) {
                // Group 1: File & Search
                HStack(spacing: 2) {
                    Button(action: onSave) {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .help("Save (⌘S)")

                    Button(action: onFind) {
                        Image(systemName: "magnifyingglass")
                    }
                    .help("Find & Replace (⌘F)")
                }

                Divider().frame(height: 12)

                // Group 2: History
                HStack(spacing: 2) {
                    Button(action: onUndo) {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .help("Undo (⌘Z)")

                    Button(action: onRedo) {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .help("Redo (⇧⌘Z)")
                }

                Divider().frame(height: 12)

                // Group 3: Structure, Columns, Scopes (3)
                HStack(spacing: 2) {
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
                            onDismiss: { activePopover = nil }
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
                            onDismiss: { activePopover = nil }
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
                            onDismiss: { activePopover = nil }
                        )
                    }
                }

                Divider().frame(height: 12)

                // Group 4: Small & Annotation Marks (2)
                HStack(spacing: 2) {
                    Button {
                        onWrapSelection("\\small{", "}")
                    } label: {
                        Image(systemName: "textformat.size.smaller")
                    }
                    .help("Wrap in \\small{...}")

                    popoverButton(kind: .annotation, systemImage: "circle.inset.filled", help: "Insert annotation mark (\\m[...])") {
                        AnnotationPickerPopoverView(
                            onSelectSpec: { spec in
                                onWrapSelection("\\m[\(spec)]{", "}")
                            },
                            onDismiss: { activePopover = nil }
                        )
                    }
                }

                Divider().frame(height: 12)

                // Group 5: Flow, Comment, Image, Font (4)
                HStack(spacing: 2) {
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
                            onDismiss: { activePopover = nil }
                        )
                    }

                    Button(action: onToggleComment) {
                        Image(systemName: "percent")
                    }
                    .help("Toggle comment (%)")

                    Button {
                        onInsertSnippet("\\image{}", 1)
                    } label: {
                        Image(systemName: "photo")
                    }
                    .help("Insert column image (\\image)")

                    Button(action: onOpenFontPicker) {
                        Image(systemName: "textformat")
                    }
                    .help("Choose font (NSFontPanel)")
                }
            }
            .buttonStyle(ToolbarButtonStyle())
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
            activePopover = (activePopover == kind) ? nil : kind
        } label: {
            ToolbarMenuLabel(systemImage: systemImage)
        }
        .help(help)
        .popover(
            isPresented: Binding(
                get: { activePopover == kind },
                set: { isPresented in
                    if !isPresented && activePopover == kind {
                        activePopover = nil
                    }
                }
            ),
            arrowEdge: .bottom
        ) {
            content()
        }
    }
}
