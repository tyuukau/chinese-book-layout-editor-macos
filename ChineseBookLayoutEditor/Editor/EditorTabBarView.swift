import SwiftUI
import UniformTypeIdentifiers

struct EditorTabBarActions {
    var onActivate: (UUID) -> Void = { _ in }
    var onClose: (UUID) -> Void = { _ in }
    var onCloseOthers: (UUID) -> Void = { _ in }
    var onCloseSaved: () -> Void = {}
    var onCloseAll: () -> Void = {}
    var onSave: (UUID) -> Void = { _ in }
    var onSaveAll: () -> Void = {}
    var onRevealInFinder: (URL) -> Void = { _ in }
    var onReorder: (UUID, UUID) -> Void = { _, _ in }
}

struct EditorTabBarView: View {
    static let height: CGFloat = 28
    fileprivate static let inactiveHoverFill = Color.primary.opacity(0.05)
    fileprivate static let tabSeparatorColor = Color(nsColor: .separatorColor).opacity(0.6)

    let state: CtexDocumentState
    var actions: EditorTabBarActions = EditorTabBarActions()

    @State private var draggingBufferID: UUID?

    var body: some View {
        let buffers = state.openBuffers
        let titles = EditorBuffer.displayTitles(for: buffers, projectRoot: state.projectRootURL)
        let hasCleanBuffers = buffers.contains { !$0.isDirty }

        HStack(spacing: 0) {
            GeometryReader { geo in
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 0) {
                            ForEach(Array(buffers.enumerated()), id: \.element.id) { index, buffer in
                                let isActive = buffer.id == state.activeBufferID
                                let isNextTabActive = index + 1 < buffers.count
                                    && buffers[index + 1].id == state.activeBufferID
                                EditorTabItemView(
                                    buffer: buffer,
                                    title: titles[buffer.id] ?? buffer.fileName,
                                    tooltip: EditorBuffer.relativePath(for: buffer.url, projectRoot: state.projectRootURL),
                                    isActive: isActive,
                                    hasLeadingSeparator: isActive && index > 0,
                                    isNextTabActive: isNextTabActive,
                                    canCloseOthers: buffers.count > 1,
                                    hasCleanBuffers: hasCleanBuffers,
                                    hasAnyDirtyBuffers: state.hasDirtyBuffers,
                                    actions: actions
                                )
                                .id(buffer.id)
                                .onDrag {
                                    draggingBufferID = buffer.id
                                    return NSItemProvider(object: buffer.id.uuidString as NSString)
                                }
                                .onDrop(
                                    of: [UTType.text],
                                    delegate: EditorTabDropDelegate(
                                        targetID: buffer.id,
                                        draggingBufferID: $draggingBufferID,
                                        onReorder: actions.onReorder
                                    )
                                )
                            }

                            Color.clear
                                .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height)
                                .overlay(alignment: .bottom) {
                                    VStack(spacing: 0) { Divider() }
                                }
                        }
                        .frame(minWidth: geo.size.width, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height)
                    .onChange(of: state.activeBufferID) { _, newID in
                        guard let newID else { return }
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo(newID)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height)

            HStack(spacing: 0) {
                Rectangle()
                    .fill(Self.tabSeparatorColor)
                    .frame(width: 1, height: 14)

                Menu {
                    Button("Save All") {
                        actions.onSaveAll()
                    }
                    .disabled(!state.hasDirtyBuffers)

                    Divider()

                    if let activeID = state.activeBufferID {
                        Button("Close Others") {
                            actions.onCloseOthers(activeID)
                        }
                        .disabled(buffers.count <= 1)
                    }

                    Button("Close Saved") {
                        actions.onCloseSaved()
                    }
                    .disabled(!hasCleanBuffers)

                    Button("Close All") {
                        actions.onCloseAll()
                    }
                    .disabled(buffers.isEmpty)
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: Self.height)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Tab Actions")
            }
            .frame(height: Self.height)
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) { Divider() }
            }
        }
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(.clear)
    }
}

private struct EditorTabDropDelegate: DropDelegate {
    let targetID: UUID
    @Binding var draggingBufferID: UUID?
    let onReorder: (UUID, UUID) -> Void

    func dropEntered(info: DropInfo) {
        guard let draggingID = draggingBufferID, draggingID != targetID else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            onReorder(draggingID, targetID)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingBufferID = nil
        return true
    }
}

private struct EditorTabItemView: View {
    let buffer: EditorBuffer
    let title: String
    let tooltip: String
    let isActive: Bool
    let hasLeadingSeparator: Bool
    let isNextTabActive: Bool
    let canCloseOthers: Bool
    let hasCleanBuffers: Bool
    let hasAnyDirtyBuffers: Bool
    let actions: EditorTabBarActions

    @State private var isHovered = false
    @State private var isCloseHovered = false

    var body: some View {
        HStack(spacing: 5) {
            Text(title)
                .font(.system(size: 11.5, weight: isActive ? .medium : .regular))
                .foregroundStyle(isActive ? .primary : .secondary)
                .lineLimit(1)

            if buffer.isDirty {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 6, height: 6)
                    .help("Unsaved changes")
            }

            Button {
                actions.onClose(buffer.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(isCloseHovered ? .primary : .secondary)
                    .frame(width: 15, height: 15)
                    .background(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(isCloseHovered ? Color.primary.opacity(0.12) : .clear)
                    )
            }
            .buttonStyle(.plain)
            .opacity(isActive || isHovered ? 1 : 0)
            .onHover { isCloseHovered = $0 }
            .help("Close Tab")
        }
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .frame(height: EditorTabBarView.height)
        .background {
            if isActive {
                ToolbarBlurBackground()
            } else if isHovered {
                EditorTabBarView.inactiveHoverFill
            }
        }
        .overlay(alignment: .top) {
            if isActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(height: 1)
            }
        }
        .overlay(alignment: .leading) {
            if hasLeadingSeparator {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1)
            }
        }
        .overlay(alignment: .trailing) {
            if isActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1)
            } else if !isNextTabActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1, height: 20)
            }
        }
        .overlay(alignment: .bottom) {
            if !isActive {
                VStack(spacing: 0) { Divider() }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            actions.onActivate(buffer.id)
        }
        .onHover { isHovered = $0 }
        .help(tooltip)
        .contextMenu {
            Button("Close") {
                actions.onClose(buffer.id)
            }
            Button("Close Others") {
                actions.onCloseOthers(buffer.id)
            }
            .disabled(!canCloseOthers)

            Button("Close Saved") {
                actions.onCloseSaved()
            }
            .disabled(!hasCleanBuffers)

            Button("Close All") {
                actions.onCloseAll()
            }

            Divider()

            Button("Save") {
                actions.onSave(buffer.id)
            }
            .disabled(!buffer.isDirty)

            Button("Save All") {
                actions.onSaveAll()
            }
            .disabled(!hasAnyDirtyBuffers)

            Divider()

            Button("Reveal in Finder") {
                actions.onRevealInFinder(buffer.url)
            }
        }
    }
}
