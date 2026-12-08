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

    private var results: [SidebarSearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let options: String.CompareOptions = matchCase ? [] : [.caseInsensitive]
        var items: [SidebarSearchResult] = []

        // Search active buffer first
        let activeName = state.fileURL?.lastPathComponent ?? "Untitled.ctex"
        let activeLines = state.text.components(separatedBy: .newlines)
        for (idx, line) in activeLines.enumerated() where line.range(of: trimmed, options: options) != nil {
            items.append(
                SidebarSearchResult(
                    id: "active-\(idx + 1)-\(items.count)",
                    fileURL: state.fileURL,
                    fileName: activeName,
                    lineNumber: idx + 1,
                    lineText: line.trimmingCharacters(in: .whitespaces),
                    isCurrentBuffer: true
                )
            )
            if items.count >= 200 { return items }
        }

        // Search other .ctex files in project
        let otherFiles = Self.collectCtexFiles(from: state.projectFiles)
            .filter { $0 != state.fileURL }

        for url in otherFiles {
            guard let content = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let lines = content.components(separatedBy: .newlines)
            for (idx, line) in lines.enumerated() where line.range(of: trimmed, options: options) != nil {
                items.append(
                    SidebarSearchResult(
                        id: "\(url.path)-\(idx + 1)-\(items.count)",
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
            } else if results.isEmpty {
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
