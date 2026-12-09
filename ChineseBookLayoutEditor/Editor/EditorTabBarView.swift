import SwiftUI

struct EditorTabBarActions {
    var onActivate: (UUID) -> Void = { _ in }
    var onClose: (UUID) -> Void = { _ in }
    var onCloseOthers: (UUID) -> Void = { _ in }
    var onCloseSaved: () -> Void = {}
    var onCloseAll: () -> Void = {}
    var onSave: (UUID) -> Void = { _ in }
    var onSaveAll: () -> Void = {}
    var onRevealInFinder: (URL) -> Void = { _ in }
}

struct EditorTabBarView: View {
    static let height: CGFloat = 28

    let state: CtexDocumentState
    var actions: EditorTabBarActions = EditorTabBarActions()

    var body: some View {
        let buffers = state.openBuffers
        let titles = EditorBuffer.displayTitles(for: buffers, projectRoot: state.projectRootURL)
        let hasCleanBuffers = buffers.contains { !$0.isDirty }

        HStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        ForEach(buffers) { buffer in
                            EditorTabItemView(
                                buffer: buffer,
                                title: titles[buffer.id] ?? buffer.fileName,
                                tooltip: EditorBuffer.relativePath(for: buffer.url, projectRoot: state.projectRootURL),
                                isActive: buffer.id == state.activeBufferID,
                                canCloseOthers: buffers.count > 1,
                                hasCleanBuffers: hasCleanBuffers,
                                hasAnyDirtyBuffers: state.hasDirtyBuffers,
                                actions: actions
                            )
                            .id(buffer.id)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                }
                .onChange(of: state.activeBufferID) { _, newID in
                    guard let newID else { return }
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo(newID)
                    }
                }
            }

            Divider()
                .frame(height: 14)
                .padding(.horizontal, 2)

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
                    .frame(width: 24, height: 22)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .padding(.trailing, 4)
            .help("Tab Actions")
        }
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(.clear)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}

private struct EditorTabItemView: View {
    let buffer: EditorBuffer
    let title: String
    let tooltip: String
    let isActive: Bool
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
                    .frame(width: 14, height: 14)
                    .background(
                        Circle()
                            .fill(isCloseHovered ? Color.primary.opacity(0.12) : .clear)
                    )
            }
            .buttonStyle(.plain)
            .opacity(isActive || isHovered ? 1 : 0)
            .onHover { isCloseHovered = $0 }
            .help("Close Tab")
        }
        .padding(.leading, 9)
        .padding(.trailing, 5)
        .frame(height: 22)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(isActive ? Color.primary.opacity(0.12) : .clear, lineWidth: 0.5)
        )
        .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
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

    private var backgroundColor: Color {
        if isActive {
            return Color.primary.opacity(0.10)
        }
        if isHovered {
            return Color.primary.opacity(0.05)
        }
        return .clear
    }
}
