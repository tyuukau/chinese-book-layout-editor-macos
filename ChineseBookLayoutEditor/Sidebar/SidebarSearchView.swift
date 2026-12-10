import SwiftUI

struct SidebarSearchResult: Identifiable, Hashable {
    let id: String
    let fileURL: URL?
    let fileName: String
    let lineNumber: Int
    let lineText: String
    let isCurrentBuffer: Bool
}

struct SidebarSearchView: View {
    let state: CtexDocumentState
    let onOpenFileAtLine: (URL, Int) -> Void
    let onJumpToLine: (Int) -> Void

    @State private var query = ""
    @State private var matchCase = false
    @State private var results: [SidebarSearchResult] = []
    @State private var isSearching = false

    private struct SearchTaskID: Equatable {
        let query: String
        let matchCase: Bool
        let activeFileURL: URL?
        let activeTextLength: Int
        let activeTextHash: Int
        let projectFileCount: Int
    }

    private var searchTaskID: SearchTaskID {
        SearchTaskID(
            query: query,
            matchCase: matchCase,
            activeFileURL: state.fileURL,
            activeTextLength: state.text.utf16.count,
            activeTextHash: state.text.hashValue,
            projectFileCount: state.projectFiles.count
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                TextField("Search…", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12))

                Toggle("Aa", isOn: $matchCase)
                    .toggleStyle(.button)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .help("Match Case")
            }
            .padding(8)

            Divider()

            if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ContentUnavailableView(
                    "Search",
                    systemImage: "magnifyingglass",
                    description: Text("Search across the open document and project .ctex files.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if results.isEmpty && !isSearching {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No matches for \"\(query)\".")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(results) { result in
                    Button {
                        if result.isCurrentBuffer {
                            onJumpToLine(result.lineNumber)
                        } else if let url = result.fileURL {
                            onOpenFileAtLine(url, result.lineNumber)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(result.fileName)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("L\(result.lineNumber)")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text(result.lineText)
                                .font(.system(size: 12))
                                .lineLimit(1)
                                .foregroundStyle(.primary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.sidebar)
            }
        }
        .task(id: searchTaskID) {
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                results = []
                isSearching = false
                return
            }

            isSearching = true
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }

            let activeText = state.text
            let activeURL = state.fileURL
            let activeCanonical = activeURL.map(ProjectFileService.canonicalURL)
            let activeName = activeURL?.lastPathComponent ?? "Untitled.ctex"
            let projectCtexURLs = Self.collectCtexFiles(from: state.projectFiles)
            let openOverrides = state.openBufferContentsByCanonicalURL()
            let caseSensitive = matchCase

            let computed = await Task.detached(priority: .userInitiated) {
                Self.performSearch(
                    query: trimmed,
                    matchCase: caseSensitive,
                    activeText: activeText,
                    activeURL: activeURL,
                    activeCanonical: activeCanonical,
                    activeName: activeName,
                    projectCtexURLs: projectCtexURLs,
                    openOverrides: openOverrides
                )
            }.value

            guard !Task.isCancelled else { return }
            results = computed
            isSearching = false
        }
    }

    private nonisolated static func performSearch(
        query: String,
        matchCase: Bool,
        activeText: String,
        activeURL: URL?,
        activeCanonical: URL?,
        activeName: String,
        projectCtexURLs: [URL],
        openOverrides: [URL: String]
    ) -> [SidebarSearchResult] {
        let options: String.CompareOptions = matchCase ? [] : [.caseInsensitive]
        var items: [SidebarSearchResult] = []

        // Search active buffer first
        let activeLines = activeText.components(separatedBy: .newlines)
        for (idx, line) in activeLines.enumerated() where line.range(of: query, options: options) != nil {
            if Task.isCancelled { return [] }
            items.append(
                SidebarSearchResult(
                    id: "active-\(idx + 1)-\(items.count)",
                    fileURL: activeURL,
                    fileName: activeName,
                    lineNumber: idx + 1,
                    lineText: line.trimmingCharacters(in: .whitespaces),
                    isCurrentBuffer: true
                )
            )
            if items.count >= 200 { return items }
        }

        // Search other .ctex files in project (canonicalized, respecting unsaved open buffers)
        var seenCanonical: Set<URL> = activeCanonical.map { [$0] } ?? []
        for url in projectCtexURLs {
            if Task.isCancelled { return [] }
            let canonical = ProjectFileService.canonicalURL(url)
            guard seenCanonical.insert(canonical).inserted else { continue }
            let content: String
            if let override = openOverrides[canonical] {
                content = override
            } else if let disk = try? String(contentsOf: url, encoding: .utf8) {
                content = disk
            } else {
                continue
            }
            let lines = content.components(separatedBy: .newlines)
            for (idx, line) in lines.enumerated() where line.range(of: query, options: options) != nil {
                items.append(
                    SidebarSearchResult(
                        id: "\(canonical.path)-\(idx + 1)-\(items.count)",
                        fileURL: url,
                        fileName: url.lastPathComponent,
                        lineNumber: idx + 1,
                        lineText: line.trimmingCharacters(in: .whitespaces),
                        isCurrentBuffer: false
                    )
                )
                if items.count >= 200 { return items }
            }
        }

        return items
    }

    private static func collectCtexFiles(from nodes: [ProjectFileNode]) -> [URL] {
        var urls: [URL] = []
        for node in nodes {
            if node.isDirectory, let children = node.children {
                urls.append(contentsOf: collectCtexFiles(from: children))
            } else if !node.isDirectory, node.url.pathExtension.lowercased() == "ctex" {
                urls.append(node.url)
            }
        }
        return urls
    }
}
