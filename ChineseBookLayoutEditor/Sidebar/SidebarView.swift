import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case files = "Files & Outline"
    case search = "Search & Replace in Project (⇧⌘F)"
    case problems = "Problems"
    case character = "Inspector"

    var id: String { rawValue }
    var symbolName: String {
        switch self {
        case .files: return "folder"
        case .search: return "magnifyingglass"
        case .problems: return "exclamationmark.triangle"
        case .character: return "info.circle"
        }
    }
}

@MainActor
@Observable
final class SidebarNavigationState {
    var selectedTab: SidebarTab = .files
    var focusSearchTrigger: Int = 0
    var selectedNodeURL: URL?
}

struct SidebarView: View {
    let state: CtexDocumentState
    @Bindable var navigationState: SidebarNavigationState
    let onOpenFile: (URL) -> Void
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void
    let onSelectSearchMatch: (URL?, NSRange, Bool) -> Void
    let onReplaceInProject: (ProjectReplaceRequest) -> ProjectReplaceSummary?
    var fileActions: ProjectFileActions = ProjectFileActions()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer(minLength: 0)
                Picker("Sidebar Mode", selection: $navigationState.selectedTab) {
                    ForEach(SidebarTab.allCases) { tab in
                        Image(systemName: tab.symbolName)
                            .help(tab.rawValue)
                            .tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(height: 28)

            switch navigationState.selectedTab {
            case .files:
                filesAndOutlineSplit
            case .search:
                SidebarSearchView(
                    state: state,
                    focusTrigger: navigationState.focusSearchTrigger,
                    onSelectMatch: onSelectSearchMatch,
                    onReplace: onReplaceInProject
                )
            case .problems:
                SidebarProblemsView(
                    state: state,
                    onOpenFileAtLine: onOpenFileAtLine,
                    onJumpToLine: onJumpToLine
                )
            case .character:
                CharacterInspectorView(
                    state: state,
                    onOpenFileAtLine: onOpenFileAtLine,
                    onJumpToLine: onJumpToLine
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var filesAndOutlineSplit: some View {
        VSplitView {
            VStack(spacing: 0) {
                filesSectionHeader
                filesList
            }
            .frame(minHeight: 120)

            VStack(spacing: 0) {
                sectionHeader("OUTLINE")
                outlineList
            }
            .frame(minHeight: 100)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var targetDirectoryForHeaderCreate: URL? {
        guard let root = state.projectRootURL else { return nil }
        if let selected = navigationState.selectedNodeURL,
           ProjectFileService.isInsideProject(selected, projectRoot: root) {
            let isDir = (try? selected.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            return isDir ? selected : selected.deletingLastPathComponent()
        }
        if let active = state.fileURL,
           ProjectFileService.isInsideProject(active, projectRoot: root) {
            return active.deletingLastPathComponent()
        }
        return root
    }

    private var filesSectionHeader: some View {
        HStack(alignment: .center, spacing: 2) {
            Text("FILES")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Spacer()
            if let targetDir = targetDirectoryForHeaderCreate {
                SidebarHeaderIconButton(
                    systemName: "doc.badge.plus",
                    helpText: "New File"
                ) {
                    fileActions.onNewFile(targetDir)
                }

                SidebarHeaderIconButton(
                    systemName: "folder.badge.plus",
                    helpText: "New Folder"
                ) {
                    fileActions.onNewFolder(targetDir)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 0)
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 0)
    }

    @ViewBuilder
    private var filesList: some View {
        if state.projectRootURL == nil {
            ContentUnavailableView(
                "No Project Folder",
                systemImage: "folder.badge.questionmark",
                description: Text("Open a .ctex project folder (⇧⌘O) or a file inside a project.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if state.projectFiles.isEmpty {
            ContentUnavailableView(
                "Empty Project Folder",
                systemImage: "folder",
                description: Text("Use the New File or New Folder buttons above to add files.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ProjectFilesOutlineView(
                nodes: state.projectFiles,
                projectRootURL: state.projectRootURL,
                activeFileURL: state.previewAssetURL ?? state.fileURL,
                dirtyFileURLs: state.dirtyCanonicalURLs,
                onOpenFile: onOpenFile,
                onSelectNode: { navigationState.selectedNodeURL = $0 },
                actions: fileActions
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var outlineList: some View {
        if state.outlineItems.isEmpty {
            ContentUnavailableView(
                "No Outline Items",
                systemImage: "list.bullet.rectangle",
                description: Text("Add \\title, \\juan, \\chapter, or \\section commands to see structure.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            DocumentOutlineNSView(
                items: state.outlineItems,
                onJumpToLine: onJumpToLine
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct SidebarHeaderIconButton: View {
    let systemName: String
    let helpText: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .frame(width: 20, height: 18, alignment: .center)
                .foregroundStyle(isHovered ? Color.primary : Color.primary.opacity(0.85))
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(isHovered ? Color.primary.opacity(0.10) : .clear)
                )
                .contentShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }
        .buttonStyle(.borderless)
        .controlSize(.small)
        .onHover { isHovered = $0 }
        .help(helpText)
    }
}
