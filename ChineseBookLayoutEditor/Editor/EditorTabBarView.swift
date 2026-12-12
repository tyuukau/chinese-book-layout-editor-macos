import AppKit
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

enum EditorTabBarStyle: Equatable {
    case standard
    case compactToolbar
}

struct EditorTabBarView: View {
    static let height: CGFloat = 28
    static let compactHeight: CGFloat = 26
    fileprivate static let inactiveHoverFill = Color.primary.opacity(0.05)
    fileprivate static let tabSeparatorColor = Color(nsColor: .separatorColor).opacity(0.6)
    private nonisolated static let scrollSpaceName = "editorTabScroll"

    let state: CtexDocumentState
    var actions: EditorTabBarActions = EditorTabBarActions()
    var style: EditorTabBarStyle = .standard

    @State private var draggingBufferID: UUID?
    @State private var tabRanges: [UUID: ClosedRange<CGFloat>] = [:]
    @State private var compactTabsContentWidth: CGFloat = 0

    private var barHeight: CGFloat {
        style == .compactToolbar ? Self.compactHeight : Self.height
    }

    var body: some View {
        let buffers = state.openBuffers
        if style == .compactToolbar && buffers.isEmpty {
            Color.clear
                .frame(height: barHeight)
                .frame(maxWidth: .infinity)
        } else {
            tabBarContent(buffers: buffers)
        }
    }

    private func tabBarContent(buffers: [EditorBuffer]) -> some View {
        let titles = EditorBuffer.displayTitles(for: buffers, projectRoot: state.projectRootURL)
        let hasCleanBuffers = buffers.contains { !$0.isDirty }
        let activeRange = state.activeBufferID.flatMap { tabRanges[$0] }

        if style == .compactToolbar {
            return AnyView(compactTabBarContent(buffers: buffers, titles: titles, hasCleanBuffers: hasCleanBuffers))
        }

        return AnyView(HStack(spacing: 0) {
            GeometryReader { geo in
                let totalW = geo.size.width
                let leftW: CGFloat = activeRange.map { min(max(0, $0.lowerBound), totalW) } ?? totalW
                let rightStart: CGFloat = activeRange.map { min(max(0, $0.upperBound), totalW) } ?? totalW
                let rightW: CGFloat = max(0, totalW - rightStart)

                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: style == .compactToolbar ? 2 : 0) {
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
                                    isLastTab: index == buffers.count - 1,
                                    canCloseOthers: buffers.count > 1,
                                    hasCleanBuffers: hasCleanBuffers,
                                    hasAnyDirtyBuffers: state.hasDirtyBuffers,
                                    style: style,
                                    actions: actions
                                )
                                .id(buffer.id)
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .named(Self.scrollSpaceName))
                                } action: { frame in
                                    guard style == .standard else { return }
                                    let range = frame.minX...frame.maxX
                                    if tabRanges[buffer.id] != range {
                                        tabRanges[buffer.id] = range
                                    }
                                }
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
                                .frame(maxWidth: .infinity, minHeight: barHeight, maxHeight: barHeight)
                        }
                        .frame(minWidth: totalW, alignment: .leading)
                    }
                    .coordinateSpace(name: Self.scrollSpaceName)
                    .frame(maxWidth: .infinity, minHeight: barHeight, maxHeight: barHeight)
                    .overlay(alignment: .bottom) {
                        if style == .standard {
                            HStack(spacing: 0) {
                                if leftW > 0 {
                                    VStack(spacing: 0) { Divider() }
                                        .frame(width: leftW)
                                }
                                Spacer(minLength: 0)
                                if rightW > 0 {
                                    VStack(spacing: 0) { Divider() }
                                        .frame(width: rightW)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .onChange(of: state.activeBufferID) { _, newID in
                        guard let newID else { return }
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo(newID)
                        }
                    }
                    .onChange(of: buffers.map(\.id)) { _, ids in
                        let valid = Set(ids)
                        tabRanges = tabRanges.filter { valid.contains($0.key) }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: barHeight, maxHeight: barHeight)

            HStack(spacing: 0) {
                Rectangle()
                    .fill(Self.tabSeparatorColor)
                    .frame(width: 1, height: 14)

                TabActionsMenuButton(
                    hasDirtyBuffers: state.hasDirtyBuffers,
                    activeBufferID: state.activeBufferID,
                    bufferCount: buffers.count,
                    hasCleanBuffers: hasCleanBuffers,
                    actions: actions
                )
            }
            .frame(height: barHeight)
            .overlay(alignment: .bottom) {
                if style == .standard {
                    VStack(spacing: 0) { Divider() }
                }
            }
        }
        .frame(height: barHeight)
        .frame(maxWidth: .infinity)
        .background(.clear))
    }

    private func compactTabBarContent(
        buffers: [EditorBuffer],
        titles: [UUID: String],
        hasCleanBuffers: Bool
    ) -> some View {
        GeometryReader { geo in
            let maxScrollWidth = max(0, geo.size.width)
            let scrollWidth = compactTabsContentWidth > 0
                ? min(compactTabsContentWidth, maxScrollWidth)
                : maxScrollWidth

            HStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 2) {
                            ForEach(Array(buffers.enumerated()), id: \.element.id) { index, buffer in
                                let isActive = buffer.id == state.activeBufferID
                                let isNextTabActive = index + 1 < buffers.count
                                    && buffers[index + 1].id == state.activeBufferID
                                EditorTabItemView(
                                    buffer: buffer,
                                    title: titles[buffer.id] ?? buffer.fileName,
                                    tooltip: EditorBuffer.relativePath(for: buffer.url, projectRoot: state.projectRootURL),
                                    isActive: isActive,
                                    hasLeadingSeparator: false,
                                    isNextTabActive: isNextTabActive,
                                    isLastTab: index == buffers.count - 1,
                                    canCloseOthers: buffers.count > 1,
                                    hasCleanBuffers: hasCleanBuffers,
                                    hasAnyDirtyBuffers: state.hasDirtyBuffers,
                                    style: .compactToolbar,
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
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { newWidth in
                            if abs(compactTabsContentWidth - newWidth) > 0.5 {
                                compactTabsContentWidth = newWidth
                            }
                        }
                    }
                    .frame(width: scrollWidth, height: barHeight, alignment: .leading)
                    .onChange(of: state.activeBufferID) { _, newID in
                        guard let newID else { return }
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo(newID)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .frame(width: geo.size.width, height: barHeight, alignment: .leading)
        }
        .frame(height: barHeight)
        .frame(maxWidth: .infinity)
        .background(.clear)
    }
}

private struct TabActionsMenuButton: View {
    let hasDirtyBuffers: Bool
    let activeBufferID: UUID?
    let bufferCount: Int
    let hasCleanBuffers: Bool
    let actions: EditorTabBarActions

    @State private var presenter = TabActionsMenuPresenter()

    var body: some View {
        Button {
            presenter.showMenu(
                hasDirtyBuffers: hasDirtyBuffers,
                activeBufferID: activeBufferID,
                bufferCount: bufferCount,
                hasCleanBuffers: hasCleanBuffers,
                actions: actions
            )
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .buttonStyle(.accessoryBar)
        .controlSize(.small)
        .padding(.horizontal, 4)
        .help("Tab Actions")
        .background(
            TabMenuAnchorView { view in
                presenter.anchorView = view
            }
        )
    }
}

@MainActor
private final class TabActionsMenuPresenter: NSObject {
    weak var anchorView: NSView?
    private var handlers: [Int: () -> Void] = [:]

    func showMenu(
        hasDirtyBuffers: Bool,
        activeBufferID: UUID?,
        bufferCount: Int,
        hasCleanBuffers: Bool,
        actions: EditorTabBarActions
    ) {
        guard let anchor = anchorView else { return }

        handlers.removeAll()
        let menu = NSMenu()
        menu.autoenablesItems = false
        var nextTag = 1

        func addItem(title: String, isEnabled: Bool, handler: @escaping () -> Void) {
            let item = NSMenuItem(title: title, action: #selector(handleMenuItem(_:)), keyEquivalent: "")
            item.target = self
            item.tag = nextTag
            item.isEnabled = isEnabled
            handlers[nextTag] = handler
            nextTag += 1
            menu.addItem(item)
        }

        addItem(title: "Save All", isEnabled: hasDirtyBuffers) {
            actions.onSaveAll()
        }
        menu.addItem(.separator())
        if let activeID = activeBufferID {
            addItem(title: "Close Others", isEnabled: bufferCount > 1) {
                actions.onCloseOthers(activeID)
            }
        }
        addItem(title: "Close Saved", isEnabled: hasCleanBuffers) {
            actions.onCloseSaved()
        }
        addItem(title: "Close All", isEnabled: bufferCount > 0) {
            actions.onCloseAll()
        }

        let origin = NSPoint(x: 0, y: anchor.isFlipped ? anchor.bounds.maxY + 2 : -2)
        menu.popUp(positioning: nil, at: origin, in: anchor)
    }

    @objc private func handleMenuItem(_ sender: NSMenuItem) {
        handlers[sender.tag]?()
    }
}

private struct TabMenuAnchorView: NSViewRepresentable {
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
    let isLastTab: Bool
    let canCloseOthers: Bool
    let hasCleanBuffers: Bool
    let hasAnyDirtyBuffers: Bool
    let style: EditorTabBarStyle
    let actions: EditorTabBarActions

    @State private var isHovered = false
    @State private var isCloseHovered = false

    private var itemHeight: CGFloat {
        style == .compactToolbar ? EditorTabBarView.compactHeight : EditorTabBarView.height
    }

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
        .padding(.leading, style == .compactToolbar ? 8 : 10)
        .padding(.trailing, style == .compactToolbar ? 5 : 6)
        .frame(height: itemHeight)
        .background {
            if style == .compactToolbar {
                if isActive {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.09))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
                        )
                } else if isHovered {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(EditorTabBarView.inactiveHoverFill)
                }
            } else {
                if isActive {
                    if #unavailable(macOS 26.0) {
                        ToolbarBlurBackground()
                    }
                } else if isHovered {
                    EditorTabBarView.inactiveHoverFill
                }
            }
        }
        .overlay(alignment: .top) {
            if style == .standard && isActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(height: 1)
            }
        }
        .overlay(alignment: .leading) {
            if style == .standard && hasLeadingSeparator {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1)
            }
        }
        .overlay(alignment: .trailing) {
            if style == .compactToolbar {
                if !isActive && !isNextTabActive && !isLastTab {
                    Rectangle()
                        .fill(EditorTabBarView.tabSeparatorColor)
                        .frame(width: 1, height: 14)
                }
            } else if isActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1)
            } else if !isNextTabActive {
                Rectangle()
                    .fill(EditorTabBarView.tabSeparatorColor)
                    .frame(width: 1, height: 20)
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
