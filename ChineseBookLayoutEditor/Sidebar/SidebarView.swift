import SwiftUI

enum SidebarTab: String, CaseIterable, Identifiable {
    case files = "Files & Outline"
    case search = "Search"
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

struct SidebarView: View {
    let state: CtexDocumentState
    let onOpenFile: (URL) -> Void
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void

    @State private var selectedTab: SidebarTab = .files

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer(minLength: 0)
                Picker("Sidebar Mode", selection: $selectedTab) {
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
            .frame(height: 32)

            switch selectedTab {
            case .files:
                filesAndOutlineSplit
            case .search:
                SidebarSearchView(
                    state: state,
                    onOpenFileAtLine: onOpenFileAtLine,
                    onJumpToLine: onJumpToLine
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
                sectionHeader("FILES")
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
        if state.projectFiles.isEmpty {
            ContentUnavailableView(
                "No Project Folder",
                systemImage: "folder.badge.questionmark",
                description: Text("Open a .ctex project folder (⇧⌘O) or a file inside a project.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ProjectFilesOutlineView(
                nodes: state.projectFiles,
                activeFileURL: state.previewAssetURL ?? state.fileURL,
                onOpenFile: onOpenFile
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
