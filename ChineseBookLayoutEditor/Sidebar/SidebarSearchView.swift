import AppKit
import SwiftUI

struct SidebarSearchMatch: Identifiable, Hashable, Sendable {
    let id: String
    let fileURL: URL?
    let fileName: String
    let isCurrentBuffer: Bool
    let range: NSRange
    let lineNumber: Int
    let inlineLocation: Int
    let lineString: String
    let highlights: [ValueRange<NSColor>]

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.range == rhs.range && lhs.lineString == rhs.lineString
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(range.location)
        hasher.combine(range.length)
    }

    func attributedLineString(offset: Int = 16) -> AttributedString {
        var attributed = AttributedString(lineString)
        for highlight in highlights {
            guard let r = Range(highlight.range, in: attributed) else { continue }
            attributed[r].backgroundColor = Color(nsColor: highlight.value)
        }
        if let r = Range(NSRange(location: inlineLocation, length: 0), in: attributed) {
            attributed.truncateHead(until: r.lowerBound, offset: offset)
        }
        return attributed
    }
}

struct SidebarSearchFileGroup: Identifiable, Sendable {
    let id: String
    let fileURL: URL?
    let fileName: String
    let isCurrentBuffer: Bool
    let matches: [SidebarSearchMatch]
}

struct ProjectReplaceRequest {
    enum Scope {
        case allFiles([SidebarSearchFileGroup])
        case singleFile(SidebarSearchFileGroup)
        case singleMatch(SidebarSearchMatch)
    }

    let scope: Scope
    let findString: String
    let replacementString: String
    let mode: TextFind.Mode
}

struct ProjectReplaceSummary {
    let matchCount: Int
    let fileCount: Int
}

struct SidebarSearchView: View {
    let state: CtexDocumentState
    let focusTrigger: Int
    let onSelectMatch: (URL?, NSRange, Bool) -> Void
    let onReplace: (ProjectReplaceRequest) -> ProjectReplaceSummary?

    @AppStorage(FindDefaultsKey.usesRegularExpression) private var usesRegularExpression = false
    @AppStorage(FindDefaultsKey.ignoresCase) private var ignoresCase = false
    @AppStorage(FindDefaultsKey.matchesFullWord) private var matchesFullWord = false
    @AppStorage(FindDefaultsKey.textIsLiteralSearch) private var textIsLiteralSearch = false
    @AppStorage(FindDefaultsKey.textIgnoresDiacriticMarks) private var textIgnoresDiacriticMarks = false
    @AppStorage(FindDefaultsKey.textIgnoresWidth) private var textIgnoresWidth = false
    @AppStorage(FindDefaultsKey.regexIsSingleline) private var regexIsSingleline = false
    @AppStorage(FindDefaultsKey.regexIsMultiline) private var regexIsMultiline = true
    @AppStorage(FindDefaultsKey.regexUsesUnicodeBoundaries) private var regexUsesUnicodeBoundaries = false
    @AppStorage(FindDefaultsKey.regexUnescapesReplacementString) private var unescapesReplacementString = true

    @State private var query = ""
    @State private var replacement = ""
    @State private var groups: [SidebarSearchFileGroup] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var statusMessage: String?
    @State private var refreshToken = 0
    @State private var isRegexReferencePresented = false
    @State private var isSettingsPresented = false
    @State private var hoveredMatchID: String?
    @State private var hoveredGroupID: String?
    @State private var collapsedGroupIDs: Set<String> = []
    @State private var findTrailingWidth: CGFloat = 74
    @State private var replaceTrailingWidth: CGFloat = 22

    private var matchCaseBinding: Binding<Bool> {
        Binding(
            get: { !ignoresCase },
            set: { ignoresCase = !$0 }
        )
    }

    private var currentMode: TextFind.Mode {
        TextFinderSettings.shared.makeMode(
            usesRegularExpression: usesRegularExpression,
            ignoresCase: ignoresCase,
            matchesFullWord: matchesFullWord
        )
    }

    private struct SearchTaskID: Equatable {
        let query: String
        let mode: TextFind.Mode
        let activeFileURL: URL?
        let activeTextLength: Int
        let activeTextHash: Int
        let projectFileCount: Int
        let openBufferCount: Int
        let refreshToken: Int
    }

    private var searchTaskID: SearchTaskID {
        SearchTaskID(
            query: query,
            mode: currentMode,
            activeFileURL: state.fileURL,
            activeTextLength: state.text.utf16.count,
            activeTextHash: state.text.hashValue,
            projectFileCount: state.projectFiles.count,
            openBufferCount: state.openBuffers.count,
            refreshToken: refreshToken
        )
    }

    private var totalMatchCount: Int {
        groups.reduce(0) { $0 + $1.matches.count }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 5) {
                // Find field with history menu + inline web-style toggles (Aa, Whole Word, .*)
                FindTextField(
                    prompt: "Search in project…",
                    text: $query,
                    mode: .search,
                    isRegularExpression: usesRegularExpression,
                    leadingInset: 22,
                    trailingInset: max(72, findTrailingWidth + 4),
                    fontSize: 12,
                    focusTrigger: focusTrigger,
                    action: {
                        TextFinderSettings.shared.noteFindHistory(query)
                        refreshToken &+= 1
                    }
                )
                .clipShape(.rect(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
                .overlay(alignment: .leading) {
                    FindHistoryMenu(
                        title: "Recent Searches",
                        defaultKey: FindDefaultsKey.findHistory,
                        systemImage: "magnifyingglass",
                        clearLabel: "Clear Recent Searches",
                        value: $query
                    )
                }
                .overlay(alignment: .trailing) {
                    HStack(spacing: 2) {
                        InlineSearchToggleButton(
                            label: "Aa",
                            help: "Match Case",
                            isOn: matchCaseBinding
                        )
                        InlineSearchToggleButton(
                            label: "ab",
                            underlined: true,
                            help: "Match Whole Words",
                            isOn: $matchesFullWord,
                            isDisabled: usesRegularExpression
                        )
                        InlineSearchToggleButton(
                            label: ".*",
                            help: "Regular Expression",
                            isOn: $usesRegularExpression
                        )
                    }
                    .padding(.trailing, 3)
                    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                        findTrailingWidth = width
                    }
                }
                .frame(height: 26)

                // Replace field with history menu + Clear button + inline All button to the right
                HStack(spacing: 5) {
                    FindTextField(
                        prompt: "Replace with…",
                        text: $replacement,
                        mode: .replacement(unescapes: unescapesReplacementString),
                        isRegularExpression: usesRegularExpression,
                        leadingInset: 22,
                        trailingInset: max(20, replaceTrailingWidth + 2),
                        fontSize: 12
                    )
                    .clipShape(.rect(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
                    .overlay(alignment: .leading) {
                        FindHistoryMenu(
                            title: "Recent Replacements",
                            defaultKey: FindDefaultsKey.replaceHistory,
                            systemImage: "pencil",
                            clearLabel: "Clear Recent Replacements",
                            value: $replacement
                        )
                    }
                    .overlay(alignment: .trailing) {
                        FindPanelFieldAccessoryView(result: nil, text: $replacement)
                            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                                replaceTrailingWidth = width
                            }
                    }
                    .frame(height: 26)

                    Button("All") {
                        performReplace(scope: .allFiles(groups))
                    }
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(query.isEmpty || groups.isEmpty || errorMessage != nil)
                    .help("Replace all matches across project .ctex files.")
                }

                // Status row: match/replace summary on the left, ? and ⋯ on the right
                HStack(spacing: 6) {
                    if let errorMessage {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                        Text(errorMessage)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    } else if let statusMessage {
                        Text(statusMessage)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    } else if !query.isEmpty && !isSearching {
                        let matchWord = totalMatchCount == 1 ? "match" : "matches"
                        let fileWord = groups.count == 1 ? "file" : "files"
                        Text("\(totalMatchCount) \(matchWord) in \(groups.count) \(fileWord)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Button {
                        isRegexReferencePresented.toggle()
                    } label: {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Show a quick reference for regular expression syntax.")
                    .popover(isPresented: $isRegexReferencePresented, arrowEdge: .bottom) {
                        RegularExpressionReferenceView()
                    }

                    Button {
                        isSettingsPresented.toggle()
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Show advanced options")
                    .popover(isPresented: $isSettingsPresented, arrowEdge: .trailing) {
                        FindSettingsView(includesInFileOptions: false)
                    }
                }
                .frame(minHeight: 16)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)

            Divider()

            if query.isEmpty {
                ContentUnavailableView(
                    "Search & Replace",
                    systemImage: "magnifyingglass",
                    description: Text("Search and replace across the open document and project .ctex files.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if errorMessage != nil {
                ContentUnavailableView(
                    "Invalid Regular Expression",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage ?? "")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if groups.isEmpty && !isSearching {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("No matches for “\(query)”.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 1) {
                        ForEach(groups) { group in
                            fileGroupHeader(group)
                            if !collapsedGroupIDs.contains(group.id) {
                                ForEach(group.matches) { match in
                                    matchRow(match)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                }
            }
        }
        .onChange(of: query) { _, _ in
            statusMessage = nil
        }
        .task(id: searchTaskID) {
            guard !query.isEmpty else {
                groups = []
                errorMessage = nil
                isSearching = false
                return
            }

            let compiledPattern: TextFind.Pattern
            do {
                compiledPattern = try TextFind.Pattern(findString: query, mode: currentMode)
                errorMessage = nil
            } catch let error as TextFind.Error {
                groups = []
                errorMessage = error.recoverySuggestion ?? error.localizedDescription
                isSearching = false
                return
            } catch {
                groups = []
                errorMessage = error.localizedDescription
                isSearching = false
                return
            }

            isSearching = true
            try? await Task.sleep(for: .milliseconds(140))
            guard !Task.isCancelled else { return }

            let activeText = state.text
            let activeURL = state.fileURL
            let activeCanonical = activeURL.map(ProjectFileService.canonicalURL)
            let activeName = activeURL?.lastPathComponent ?? "Untitled.ctex"
            let projectCtexURLs = Self.collectCtexFiles(from: state.projectFiles)
            let openOverrides = state.openBufferContentsByCanonicalURL()
            let captureCount = TextFind(for: "", pattern: compiledPattern).numberOfCaptureGroups + 1
            let highlightColors = NSColor.findHighlighterColor.decompose(into: captureCount)

            let computed = await Self.performSearchOffMain(
                pattern: compiledPattern,
                activeText: activeText,
                activeURL: activeURL,
                activeCanonical: activeCanonical,
                activeName: activeName,
                projectCtexURLs: projectCtexURLs,
                openOverrides: openOverrides,
                highlightColors: highlightColors
            )

            guard !Task.isCancelled else { return }
            groups = computed
            isSearching = false
        }
    }

    @ViewBuilder
    private func fileGroupHeader(_ group: SidebarSearchFileGroup) -> some View {
        let isCollapsed = collapsedGroupIDs.contains(group.id)

        HStack(spacing: 4) {
            Button {
                if isCollapsed {
                    collapsedGroupIDs.remove(group.id)
                } else {
                    collapsedGroupIDs.insert(group.id)
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 10)
                    Image(systemName: "doc.text")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text(group.fileName)
                        .font(.system(size: 11.5, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text("\(group.matches.count)")
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .background(Color.secondary.opacity(0.14), in: Capsule())
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                performReplace(scope: .singleFile(group))
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .opacity(hoveredGroupID == group.id ? 1 : 0.45)
            .help("Replace all \(group.matches.count) matches in \(group.fileName)")
        }
        .padding(.horizontal, 4)
        .frame(height: 20)
        .background(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(hoveredGroupID == group.id ? Color.primary.opacity(0.06) : Color.clear)
        )
        .onHover { hovering in
            if hovering {
                hoveredGroupID = group.id
            } else if hoveredGroupID == group.id {
                hoveredGroupID = nil
            }
        }
    }

    @ViewBuilder
    private func matchRow(_ match: SidebarSearchMatch) -> some View {
        HStack(spacing: 4) {
            Button {
                TextFinderSettings.shared.noteFindHistory(query)
                onSelectMatch(match.fileURL, match.range, match.isCurrentBuffer)
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(match.lineNumber)")
                        .font(.system(size: 10.5).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 22, alignment: .trailing)
                    Text(match.attributedLineString(offset: 12))
                        .font(.system(size: 11.5))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if hoveredMatchID == match.id {
                Button {
                    performReplace(scope: .singleMatch(match))
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help("Replace this match")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 4)
        .frame(height: 20)
        .background(
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(hoveredMatchID == match.id ? Color.primary.opacity(0.06) : Color.clear)
        )
        .onHover { hovering in
            if hovering {
                hoveredMatchID = match.id
            } else if hoveredMatchID == match.id {
                hoveredMatchID = nil
            }
        }
        .contextMenu {
            Button("Replace Match") {
                performReplace(scope: .singleMatch(match))
            }
        }
    }

    private func performReplace(scope: ProjectReplaceRequest.Scope) {
        guard !query.isEmpty, errorMessage == nil else { return }
        TextFinderSettings.shared.noteReplaceHistory(find: query, replacement: replacement)
        let request = ProjectReplaceRequest(
            scope: scope,
            findString: query,
            replacementString: replacement,
            mode: currentMode
        )
        if let summary = onReplace(request), summary.matchCount > 0 {
            let mWord = summary.matchCount == 1 ? "match" : "matches"
            let fWord = summary.fileCount == 1 ? "file" : "files"
            statusMessage = "Replaced \(summary.matchCount) \(mWord) in \(summary.fileCount) \(fWord)"
            refreshToken &+= 1
        }
    }

    private nonisolated static func performSearchOffMain(
        pattern: TextFind.Pattern,
        activeText: String,
        activeURL: URL?,
        activeCanonical: URL?,
        activeName: String,
        projectCtexURLs: [URL],
        openOverrides: [URL: String],
        highlightColors: [NSColor]
    ) async -> [SidebarSearchFileGroup] {
        performSearch(
            pattern: pattern,
            activeText: activeText,
            activeURL: activeURL,
            activeCanonical: activeCanonical,
            activeName: activeName,
            projectCtexURLs: projectCtexURLs,
            openOverrides: openOverrides,
            highlightColors: highlightColors
        )
    }

    nonisolated static func performSearch(
        pattern: TextFind.Pattern,
        activeText: String,
        activeURL: URL?,
        activeCanonical: URL?,
        activeName: String,
        projectCtexURLs: [URL],
        openOverrides: [URL: String],
        highlightColors: [NSColor]? = nil
    ) -> [SidebarSearchFileGroup] {
        var fileGroups: [SidebarSearchFileGroup] = []
        var totalCount = 0
        let maxTotalMatches = 500

        // 1. Scan project .ctex files in stable project tree order
        var seenCanonical: Set<URL> = []
        var scannedActive = false
        for url in projectCtexURLs {
            if Task.isCancelled || totalCount >= maxTotalMatches { break }
            let canonical = ProjectFileService.canonicalURL(url)
            guard seenCanonical.insert(canonical).inserted else { continue }

            let isActive = (canonical == activeCanonical)
            let content: String
            if isActive {
                scannedActive = true
                content = activeText
            } else if let override = openOverrides[canonical] {
                content = override
            } else if let disk = try? String(contentsOf: url, encoding: .utf8) {
                content = disk
            } else {
                continue
            }

            if let group = scanFile(
                text: content,
                url: url,
                fileName: url.lastPathComponent,
                isCurrentBuffer: isActive,
                idPrefix: canonical.path,
                pattern: pattern,
                highlightColors: highlightColors,
                remainingBudget: maxTotalMatches - totalCount
            ) {
                totalCount += group.matches.count
                fileGroups.append(group)
            }
        }

        // 2. Include active buffer only if it is untitled or outside the project tree
        if !scannedActive, totalCount < maxTotalMatches, !Task.isCancelled {
            if let group = scanFile(
                text: activeText,
                url: activeURL,
                fileName: activeName,
                isCurrentBuffer: true,
                idPrefix: activeCanonical?.path ?? "active-untitled",
                pattern: pattern,
                highlightColors: highlightColors,
                remainingBudget: maxTotalMatches - totalCount
            ) {
                fileGroups.append(group)
            }
        }

        return fileGroups
    }

    private nonisolated static func scanFile(
        text: String,
        url: URL?,
        fileName: String,
        isCurrentBuffer: Bool,
        idPrefix: String,
        pattern: TextFind.Pattern,
        highlightColors: [NSColor]?,
        remainingBudget: Int
    ) -> SidebarSearchFileGroup? {
        guard remainingBudget > 0, !Task.isCancelled else { return nil }
        let textFind = TextFind(for: text, pattern: pattern)
        let resolvedHighlightColors = highlightColors
            ?? NSColor.findHighlighterColor.decompose(into: textFind.numberOfCaptureGroups + 1)
        let lineCounter = LineCounter(string: text)
        let nsText = text as NSString
        var matches: [SidebarSearchMatch] = []

        do {
            try textFind.findAll { ranges, stop in
                guard !Task.isCancelled else {
                    stop = true
                    return
                }
                guard let fullRange = ranges.first else { return }
                let lineFragmentRange = lineCounter.lineContentsRange(for: fullRange)
                    .clamped(around: fullRange, maxLength: 512)
                let lineString = nsText.substring(with: lineFragmentRange)
                let lineStringRange = NSRange(location: 0, length: (lineString as NSString).length)

                var lineHighlights: [ValueRange<NSColor>] = []
                for (color, r) in zip(resolvedHighlightColors, ranges) where !r.isEmpty {
                    let shifted = r.shifted(by: -lineFragmentRange.location)
                    if let inlineRange = shifted.intersection(lineStringRange), !inlineRange.isEmpty {
                        lineHighlights.append(ValueRange(value: color, range: inlineRange))
                    }
                }

                let lineNumber = lineCounter.lineNumber(at: fullRange.location)
                let inlineLocation = max(0, fullRange.location - lineFragmentRange.location)

                matches.append(
                    SidebarSearchMatch(
                        id: "\(idPrefix)-\(fullRange.location)-\(fullRange.length)-\(matches.count)",
                        fileURL: url,
                        fileName: fileName,
                        isCurrentBuffer: isCurrentBuffer,
                        range: fullRange,
                        lineNumber: lineNumber,
                        inlineLocation: inlineLocation,
                        lineString: lineString,
                        highlights: lineHighlights
                    )
                )

                if matches.count >= remainingBudget {
                    stop = true
                }
            }
        } catch {
            return nil
        }

        guard !matches.isEmpty else { return nil }
        return SidebarSearchFileGroup(
            id: idPrefix,
            fileURL: url,
            fileName: fileName,
            isCurrentBuffer: isCurrentBuffer,
            matches: matches
        )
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

private struct InlineSearchToggleButton: View {
    let label: String
    var underlined: Bool = false
    let help: String
    @Binding var isOn: Bool
    var isDisabled: Bool = false

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Text(label)
                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                .underline(underlined)
                .frame(width: 21, height: 19)
                .foregroundStyle(isOn && !isDisabled ? Color.accentColor : Color.secondary)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(isOn && !isDisabled ? Color.accentColor.opacity(0.16) : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(isOn && !isDisabled ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 0.75)
                )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.35 : 1)
        .help(help)
    }
}
