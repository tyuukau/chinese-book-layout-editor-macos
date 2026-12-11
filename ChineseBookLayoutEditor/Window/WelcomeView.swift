import AppKit
import SwiftUI

private struct WelcomeVisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .followsWindowActiveState
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

private enum WelcomeRecentSelection: Hashable {
    case folder(URL)
    case file(URL)
}

private struct WelcomeActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.accentColor)
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.09) : Color.primary.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.primary.opacity(isHovered ? 0.16 : 0.10), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .fixedSize()
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

private struct WelcomeRecentRow: View {
    let url: URL
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let onRemove: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 9) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(url.lastPathComponent)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(isSelected ? Color.white : Color.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(RecentItemsStore.abbreviatedPath(for: url))
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.82) : Color.secondary)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if isHovered {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.9) : Color.secondary)
                        .frame(width: 18, height: 18)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Remove from Recents")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    isSelected
                        ? Color.accentColor
                        : (isHovered ? Color.primary.opacity(0.06) : Color.clear)
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture(count: 2) {
            onOpen()
        }
        .onTapGesture(count: 1) {
            onSelect()
        }
        .contextMenu {
            Button("Open") {
                onOpen()
            }
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
            Divider()
            Button("Remove from Recents") {
                onRemove()
            }
        }
    }
}

struct WelcomeView: View {
    @Bindable var store: RecentItemsStore
    let onOpenFileOrProject: () -> Void
    let onNewProject: () -> Void
    let onNewFile: () -> Void
    let onOpenRecentFolder: (URL) -> Void
    let onOpenRecentFile: (URL) -> Void

    @State private var selection: WelcomeRecentSelection?

    private var appVersionLabel: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
        return "Version \(short)"
    }

    var body: some View {
        HStack(spacing: 0) {
            leftPane
                .frame(width: 440)
                .frame(maxHeight: .infinity)
                .background(
                    WelcomeVisualEffectView(material: .windowBackground, blendingMode: .behindWindow)
                )

            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1)

            rightPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    WelcomeVisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                )
        }
        .frame(width: 740, height: 460)
        .ignoresSafeArea()
        .focusable(false)
        .onKeyPress(.return) {
            openSelectedItem()
            return .handled
        }
        .onAppear {
            syncDefaultSelection()
        }
    }

    private var leftPane: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 108, height: 108)
                .padding(.bottom, 12)

            Text("Woodblock")
                .font(.system(size: 28, weight: .bold))
                .tracking(-0.3)

            Text(appVersionLabel)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .padding(.top, 2)
                .padding(.bottom, 28)

            HStack(spacing: 8) {
                WelcomeActionButton(
                    title: "Open…",
                    systemImage: "folder",
                    action: onOpenFileOrProject
                )
                WelcomeActionButton(
                    title: "New Project…",
                    systemImage: "folder.badge.plus",
                    action: onNewProject
                )
                WelcomeActionButton(
                    title: "New File",
                    systemImage: "doc.badge.plus",
                    action: onNewFile
                )
            }
            .padding(.horizontal, 20)

            Spacer()
        }
        .padding(.top, 16)
    }

    private var rightPane: some View {
        let folders = store.existingRecentFolders
        let files = store.existingRecentFiles

        return Group {
            if folders.isEmpty && files.isEmpty {
                VStack {
                    Spacer()
                    Text("No Recent Projects")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if !folders.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Recent Projects")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.bottom, 2)

                                ForEach(folders, id: \.self) { url in
                                    WelcomeRecentRow(
                                        url: url,
                                        isSelected: selection == .folder(url),
                                        onSelect: { selection = .folder(url) },
                                        onOpen: { onOpenRecentFolder(url) },
                                        onRemove: {
                                            if selection == .folder(url) { selection = nil }
                                            store.removeFolder(url)
                                        }
                                    )
                                }
                            }
                        }

                        if !files.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Recent Files")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.bottom, 2)

                                ForEach(files, id: \.self) { url in
                                    WelcomeRecentRow(
                                        url: url,
                                        isSelected: selection == .file(url),
                                        onSelect: { selection = .file(url) },
                                        onOpen: { onOpenRecentFile(url) },
                                        onRemove: {
                                            if selection == .file(url) { selection = nil }
                                            store.removeFile(url)
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 14)
                }
            }
        }
    }

    private func syncDefaultSelection() {
        if selection != nil { return }
        if let firstFolder = store.existingRecentFolders.first {
            selection = .folder(firstFolder)
        } else if let firstFile = store.existingRecentFiles.first {
            selection = .file(firstFile)
        }
    }

    private func openSelectedItem() {
        switch selection {
        case .folder(let url):
            onOpenRecentFolder(url)
        case .file(let url):
            onOpenRecentFile(url)
        case nil:
            break
        }
    }
}
