import AppKit
import Observation

struct ProjectFileNode: Identifiable, Hashable {
    let id: URL
    let name: String
    let url: URL
    let isDirectory: Bool
    var children: [ProjectFileNode]?
}

struct OutlineItem: Identifiable, Hashable {
    let id: Int
    let title: String
    let lineNumber: Int
    let level: Int
}

struct CtexProblem: Identifiable, Hashable, Sendable {
    enum Severity: String, Hashable, Sendable {
        case error
        case warning
    }

    let id: String
    let severity: Severity
    let source: String?
    let file: String?
    let lineNumber: Int?
    let column: Int?
    let message: String

    init(
        id: String,
        severity: Severity,
        source: String? = nil,
        file: String? = nil,
        lineNumber: Int? = nil,
        column: Int? = nil,
        message: String
    ) {
        self.id = id
        self.severity = severity
        self.source = source
        self.file = file
        self.lineNumber = lineNumber
        self.column = column
        self.message = message
    }

    var formattedDiagnostic: String {
        var parts: [String] = ["[\(severity.rawValue)]"]
        if let source, !source.isEmpty {
            parts.append("[\(source)]")
        }
        if let file, !file.isEmpty {
            if let lineNumber, lineNumber > 0 {
                parts.append("\(file):\(lineNumber):")
            } else {
                parts.append("\(file):")
            }
        } else if let lineNumber, lineNumber > 0 {
            parts.append("Ln \(lineNumber):")
        }
        parts.append(message)
        return parts.joined(separator: " ")
    }
}

struct BufferViewState: Equatable, Sendable {
    var selectedRange: NSRange = NSRange(location: 0, length: 0)
    var scrollOriginY: CGFloat = 0
}

@Observable
@MainActor
final class CtexDocumentState {
    var text: String
    var fileURL: URL?
    var projectRootURL: URL?
    var openBuffers: [EditorBuffer] = []
    var activeBufferID: UUID?
    var bufferReloadToken: Int = 0
    @ObservationIgnored var bufferViewStates: [UUID: BufferViewState] = [:]
    var projectFiles: [ProjectFileNode] = []
    var outlineItems: [OutlineItem] = []
    var problems: [CtexProblem] = []
    var glyphInspectorItems: [GlyphInspectorItem] = []

    var cursorLine: Int = 1
    var cursorColumn: Int = 1
    var totalCharacterCount: Int = 0
    var cjkCharacterCount: Int = 0
    var currentCJKVCount: Int? = nil
    var projectCJKVCount: Int = 0

    private struct CachedFileCJKVCount: Sendable {
        let fileSize: Int64
        let modificationDate: Date?
        let count: Int
    }
    @ObservationIgnored private var diskCJKVCountCache: [URL: CachedFileCJKVCount] = [:]
    @ObservationIgnored private var diskMetricsTask: Task<Void, Never>?

    var previewZoom: Double = AppSettings.shared.defaultPreviewZoom
    var currentPage: Int = 1
    var totalPages: Int = 1
    var isAutoPreviewEnabled: Bool = AppSettings.shared.autoRenderPreview
    var lastRenderTimestamp: Date?
    var previewPages: [PreviewPageSVG] = []
    var previewSyncGeometry: [PreviewSyncGeometryItem] = []
    var previewSelectionModel: [PreviewSelectionEntry] = []
    var pendingPreviewHighlight: PreviewHighlightRequest?
    var previewDebugOptions = PreviewDebugOptions()
    var previewFontFaceCSS: String = ""
    var isRenderingPreview: Bool = false
    var previewErrorMessage: String?
    var previewRevision: Int = 0
    var requestedScrollPage: Int?
    var previewAssetURL: URL?
    var previewViewportWidth: CGFloat = 0
    var previewTopSafeAreaInset: CGFloat = 0

    nonisolated static let rasterImageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "webp", "gif", "tiff", "tif", "bmp", "heic"
    ]

    var isActiveFileCtex: Bool {
        guard let ext = fileURL?.pathExtension.lowercased(), !ext.isEmpty else { return true }
        return ext == "ctex"
    }

    var editorFontSize: Double = AppSettings.shared.editorFontSize
    var isLineWrapEnabled: Bool = AppSettings.shared.editorLineWrap
    @ObservationIgnored private var diagnosticsTask: Task<Void, Never>?
    @ObservationIgnored private var glyphInspectorTask: Task<Void, Never>?

    init(text: String = CtexDocumentState.defaultTemplate, fileURL: URL? = nil) {
        self.text = text
        self.fileURL = fileURL
        recomputeMetrics()
        recomputeOutline()
        recomputeProblems()
        recomputeGlyphInspector()
        scheduleDiagnostics()
    }

    var activeBuffer: EditorBuffer? {
        guard let activeBufferID else { return nil }
        return openBuffers.first(where: { $0.id == activeBufferID })
    }

    var dirtyBuffers: [EditorBuffer] {
        openBuffers.filter(\.isDirty)
    }

    var hasDirtyBuffers: Bool {
        openBuffers.contains(where: \.isDirty)
    }

    var dirtyCanonicalURLs: Set<URL> {
        Set(openBuffers.filter(\.isDirty).map(\.canonicalURL))
    }

    func buffer(for url: URL) -> EditorBuffer? {
        let canonical = ProjectFileService.canonicalURL(url)
        return openBuffers.first(where: { $0.canonicalURL == canonical })
    }

    func moveBuffer(id sourceID: UUID, toID targetID: UUID) {
        guard sourceID != targetID,
              let fromIndex = openBuffers.firstIndex(where: { $0.id == sourceID }),
              let toIndex = openBuffers.firstIndex(where: { $0.id == targetID }) else {
            return
        }
        let item = openBuffers.remove(at: fromIndex)
        openBuffers.insert(item, at: toIndex)
    }

    func unsavedFileOverrides() -> [URL: String] {
        var overrides: [URL: String] = [:]
        for buffer in openBuffers where buffer.isDirty {
            overrides[buffer.canonicalURL] = buffer.content
        }
        return overrides
    }

    func openBufferContentsByCanonicalURL() -> [URL: String] {
        var map: [URL: String] = [:]
        for buffer in openBuffers {
            map[buffer.canonicalURL] = buffer.content
        }
        return map
    }

    @discardableResult
    func ensureOpenBuffer(url: URL, content: String, savedContent: String? = nil) -> EditorBuffer {
        let canonical = ProjectFileService.canonicalURL(url)
        if let idx = openBuffers.firstIndex(where: { $0.canonicalURL == canonical }) {
            activeBufferID = openBuffers[idx].id
            return openBuffers[idx]
        }
        let buffer = EditorBuffer(url: url, content: content, savedContent: savedContent ?? content)
        openBuffers.append(buffer)
        activeBufferID = buffer.id
        return buffer
    }

    func setViewState(_ viewState: BufferViewState, for bufferID: UUID) {
        bufferViewStates[bufferID] = viewState
    }

    func viewState(for bufferID: UUID) -> BufferViewState {
        bufferViewStates[bufferID] ?? BufferViewState()
    }

    func updateText(_ newValue: String) {
        if let activeBufferID,
           let idx = openBuffers.firstIndex(where: { $0.id == activeBufferID }),
           openBuffers[idx].content != newValue {
            openBuffers[idx].content = newValue
        }
        guard text != newValue else { return }
        text = newValue
        recomputeMetrics()
        recomputeOutline()
        recomputeProblems()
        recomputeGlyphInspector()
        scheduleDiagnostics()
    }

    func setProjectRoot(_ url: URL) {
        projectRootURL = url
        reloadProjectFiles()
        recomputeGlyphInspector()
        scheduleDiagnostics()
    }

    func scheduleDiagnostics(debounceMs: UInt64 = 250) {
        diagnosticsTask?.cancel()
        guard isActiveFileCtex else {
            problems = []
            return
        }
        let snapshotText = text
        let snapshotFile = fileURL
        let snapshotRoot = projectRootURL
        let snapshotOverrides = unsavedFileOverrides()
        diagnosticsTask = Task { @MainActor [weak self] in
            if debounceMs > 0 {
                try? await Task.sleep(nanoseconds: debounceMs * 1_000_000)
            }
            guard !Task.isCancelled, let self else { return }
            let found = await CtexDiagnosticsService.diagnose(
                text: snapshotText,
                fileURL: snapshotFile,
                projectRootURL: snapshotRoot,
                fileOverrides: snapshotOverrides
            )
            guard !Task.isCancelled, self.text == snapshotText, self.fileURL == snapshotFile else { return }
            self.problems = found
        }
    }

    func recomputeGlyphInspector() {
        scheduleGlyphInspector(debounceMs: 150)
    }

    func scheduleGlyphInspector(debounceMs: UInt64 = 150) {
        glyphInspectorTask?.cancel()
        guard isActiveFileCtex else {
            glyphInspectorItems = []
            return
        }
        let snapshotText = text
        let snapshotFile = fileURL
        let snapshotRoot = projectRootURL
        glyphInspectorTask = Task { @MainActor [weak self] in
            if debounceMs > 0 {
                try? await Task.sleep(nanoseconds: debounceMs * 1_000_000)
            }
            guard !Task.isCancelled else { return }
            let items = await Task.detached(priority: .utility) {
                GlyphInspectorAnalyzer.analyze(
                    text: snapshotText,
                    fileURL: snapshotFile,
                    projectRootURL: snapshotRoot
                )
            }.value
            guard !Task.isCancelled,
                  let self,
                  self.text == snapshotText,
                  self.fileURL == snapshotFile else { return }
            self.glyphInspectorItems = items
        }
    }

    func scheduleProjectDiskMetricsRefresh() {
        diskMetricsTask?.cancel()
        guard projectRootURL != nil else { return }
        let urls = projectCtexFileURLs().map(ProjectFileService.canonicalURL)
        let existingCache = diskCJKVCountCache
        let snapshotRoot = projectRootURL

        diskMetricsTask = Task { @MainActor [weak self] in
            let updatedCache = await Task.detached(priority: .utility) { () -> [URL: CachedFileCJKVCount] in
                var seen = Set<URL>()
                var result: [URL: CachedFileCJKVCount] = [:]
                for canonicalURL in urls {
                    guard !Task.isCancelled else { return result }
                    guard seen.insert(canonicalURL).inserted else { continue }
                    let values = try? canonicalURL.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
                    let fileSize = Int64(values?.fileSize ?? -1)
                    let modDate = values?.contentModificationDate
                    if let cached = existingCache[canonicalURL],
                       cached.fileSize == fileSize,
                       cached.modificationDate == modDate {
                        result[canonicalURL] = cached
                        continue
                    }
                    if let content = try? String(contentsOf: canonicalURL, encoding: .utf8) {
                        result[canonicalURL] = CachedFileCJKVCount(
                            fileSize: fileSize,
                            modificationDate: modDate,
                            count: Self.countCJKVCharacters(in: content)
                        )
                    }
                }
                return result
            }.value

            guard !Task.isCancelled, let self, self.projectRootURL == snapshotRoot else { return }
            self.diskCJKVCountCache = updatedCache
            self.recomputeMetrics(refreshDiskCache: false)
        }
    }

    func applySceneInspectorItems(_ items: [GlyphInspectorItem]) {
        glyphInspectorItems = items
    }

    func inferProjectRootIfNeeded(from fileURL: URL) {
        let parent = fileURL.deletingLastPathComponent()
        let projectJSON = parent.appendingPathComponent("project.json")
        if FileManager.default.fileExists(atPath: projectJSON.path) {
            setProjectRoot(parent)
            return
        }
        let grandParent = parent.deletingLastPathComponent()
        let parentProjectJSON = grandParent.appendingPathComponent("project.json")
        if FileManager.default.fileExists(atPath: parentProjectJSON.path) {
            setProjectRoot(grandParent)
            return
        }
        if projectRootURL == nil {
            setProjectRoot(parent)
        }
    }

    func reloadProjectFiles() {
        guard let root = projectRootURL else {
            projectFiles = []
            diskCJKVCountCache.removeAll()
            recomputeMetrics()
            return
        }
        projectFiles = Self.scanDirectory(at: root)
        recomputeMetrics(refreshDiskCache: false)
        scheduleProjectDiskMetricsRefresh()
    }

    func projectSVGFiles() -> [ProjectSVGFile] {
        guard let root = projectRootURL?.standardizedFileURL else { return [] }
        let rootPrefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        var out: [ProjectSVGFile] = []

        func collect(from nodes: [ProjectFileNode]) {
            for node in nodes {
                if node.isDirectory {
                    collect(from: node.children ?? [])
                } else if node.url.pathExtension.lowercased() == "svg" {
                    let stdPath = node.url.standardizedFileURL.path
                    let relPath = stdPath.hasPrefix(rootPrefix)
                        ? String(stdPath.dropFirst(rootPrefix.count))
                        : node.name
                    out.append(ProjectSVGFile(name: node.name, relativePath: relPath, url: node.url))
                }
            }
        }

        collect(from: projectFiles)
        return out.sorted {
            $0.relativePath.localizedStandardCompare($1.relativePath) == .orderedAscending
        }
    }

    func projectCtexFileURLs() -> [URL] {
        guard let root = projectRootURL?.standardizedFileURL else {
            if let fileURL, fileURL.pathExtension.lowercased() == "ctex" {
                return [fileURL]
            }
            return []
        }
        let rootPrefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        var entries: [(url: URL, relPath: String)] = []

        func collect(from nodes: [ProjectFileNode]) {
            for node in nodes {
                if node.isDirectory {
                    collect(from: node.children ?? [])
                } else if node.url.pathExtension.lowercased() == "ctex" {
                    let stdPath = node.url.standardizedFileURL.path
                    let relPath = stdPath.hasPrefix(rootPrefix)
                        ? String(stdPath.dropFirst(rootPrefix.count))
                        : node.name
                    entries.append((node.url, relPath))
                }
            }
        }

        collect(from: projectFiles)

        func priority(for relPath: String) -> Int {
            if relPath.hasSuffix("fonts.ctex") { return 0 }
            if relPath == "main.ctex" { return 1 }
            return 2
        }

        return entries.sorted { lhs, rhs in
            let lp = priority(for: lhs.relPath)
            let rp = priority(for: rhs.relPath)
            if lp != rp { return lp < rp }
            return lhs.relPath.localizedStandardCompare(rhs.relPath) == .orderedAscending
        }.map(\.url)
    }

    func invalidateDiskCJKVCount(for url: URL) {
        diskCJKVCountCache.removeValue(forKey: ProjectFileService.canonicalURL(url))
    }

    private var openBufferCJKVCounts: [UUID: (content: String, count: Int)] = [:]

    func recomputeMetrics(refreshDiskCache: Bool = false) {
        totalCharacterCount = text.count
        let activeCount: Int? = isActiveFileCtex ? Self.countCJKVCharacters(in: text) : nil
        currentCJKVCount = activeCount
        cjkCharacterCount = activeCount ?? 0

        if let activeID = activeBufferID, let activeCount {
            openBufferCJKVCounts[activeID] = (content: text, count: activeCount)
        }

        guard projectRootURL != nil else {
            projectCJKVCount = activeCount ?? 0
            return
        }

        var openCountsByCanonical: [URL: Int] = [:]
        let openIDs = Set(openBuffers.map(\.id))
        if openBufferCJKVCounts.count > openIDs.count {
            openBufferCJKVCounts = openBufferCJKVCounts.filter { openIDs.contains($0.key) }
        }
        for buffer in openBuffers {
            let count: Int
            if buffer.id == activeBufferID, let activeCount {
                count = activeCount
            } else if let cached = openBufferCJKVCounts[buffer.id], cached.content == buffer.content {
                count = cached.count
            } else {
                let computed = Self.countCJKVCharacters(in: buffer.content)
                openBufferCJKVCounts[buffer.id] = (content: buffer.content, count: computed)
                count = computed
            }
            openCountsByCanonical[buffer.canonicalURL] = count
        }

        let activeCanonical = fileURL.map(ProjectFileService.canonicalURL)
        var seenCanonical = Set<URL>()
        var total = 0

        for url in projectCtexFileURLs() {
            let canonical = ProjectFileService.canonicalURL(url)
            guard seenCanonical.insert(canonical).inserted else { continue }

            if canonical == activeCanonical, let activeCount {
                total += activeCount
            } else if let inMemoryCount = openCountsByCanonical[canonical] {
                total += inMemoryCount
            } else {
                total += cachedDiskCJKVCount(for: canonical, refresh: refreshDiskCache)
            }
        }

        if refreshDiskCache {
            diskCJKVCountCache = diskCJKVCountCache.filter { seenCanonical.contains($0.key) }
        }
        projectCJKVCount = total
    }

    private func cachedDiskCJKVCount(for canonicalURL: URL, refresh: Bool) -> Int {
        if !refresh, let cached = diskCJKVCountCache[canonicalURL] {
            return cached.count
        }
        let values = try? canonicalURL.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        let fileSize = Int64(values?.fileSize ?? -1)
        let modDate = values?.contentModificationDate
        if let cached = diskCJKVCountCache[canonicalURL],
           cached.fileSize == fileSize,
           cached.modificationDate == modDate {
            return cached.count
        }
        guard let content = try? String(contentsOf: canonicalURL, encoding: .utf8) else {
            diskCJKVCountCache.removeValue(forKey: canonicalURL)
            return 0
        }
        let count = Self.countCJKVCharacters(in: content)
        diskCJKVCountCache[canonicalURL] = CachedFileCJKVCount(
            fileSize: fileSize,
            modificationDate: modDate,
            count: count
        )
        return count
    }

    private func recomputeOutline() {
        var items: [OutlineItem] = []
        let lines = text.components(separatedBy: .newlines)

        for (index, rawLine) in lines.enumerated() {
            let clean = Self.stripLineComment(rawLine)
            let trimmed = clean.trimmingCharacters(in: .whitespaces)
            let lineNumber = index + 1

            if Self.matchesTitlePageBegin(trimmed) {
                items.append(OutlineItem(id: lineNumber, title: "Title Page", lineNumber: lineNumber, level: 0))
            } else if let heading = Self.parseHeadingCommand(in: trimmed) {
                items.append(OutlineItem(id: lineNumber, title: heading.title, lineNumber: lineNumber, level: heading.level))
            } else {
                let rawTrimmed = rawLine.trimmingCharacters(in: .whitespaces)
                if rawTrimmed.hasPrefix("% ---") || rawTrimmed.hasPrefix("%% ") {
                    let label = rawTrimmed.trimmingCharacters(in: CharacterSet(charactersIn: "%- "))
                    if !label.isEmpty {
                        items.append(OutlineItem(id: lineNumber, title: label, lineNumber: lineNumber, level: 2))
                    }
                }
            }
        }
        outlineItems = items
    }

    private nonisolated static func stripLineComment(_ line: String) -> String {
        var result = ""
        result.reserveCapacity(line.count)
        var escaped = false
        for ch in line {
            if escaped {
                result.append(ch)
                escaped = false
            } else if ch == "\\" {
                result.append(ch)
                escaped = true
            } else if ch == "%" {
                break
            } else {
                result.append(ch)
            }
        }
        return result
    }

    private static func matchesTitlePageBegin(_ trimmed: String) -> Bool {
        guard trimmed.hasPrefix("\\begin") else { return false }
        let rest = String(trimmed.dropFirst("\\begin".count).drop(while: { $0.isWhitespace }))
        guard rest.first == "{" else { return false }
        let inner = extractBracedContent(from: rest, startIndex: rest.startIndex)
        return inner?.trimmingCharacters(in: .whitespaces) == "titlepage"
    }

    private static func parseHeadingCommand(in trimmed: String) -> (title: String, level: Int)? {
        let commands: [(name: String, level: Int)] = [
            ("subsection", 2),
            ("section", 1),
            ("juan", 0),
            ("chapter", 0),
            ("title", 0)
        ]

        guard trimmed.first == "\\" else { return nil }
        for command in commands {
            let prefix = "\\\(command.name)"
            guard trimmed.hasPrefix(prefix) else { continue }
            let afterName = trimmed.index(trimmed.startIndex, offsetBy: prefix.count)
            // Ensure word boundary (e.g. \section must not match \sectionsetup)
            if afterName < trimmed.endIndex, trimmed[afterName].isLetter {
                continue
            }

            var cursor = afterName
            while cursor < trimmed.endIndex, trimmed[cursor].isWhitespace {
                cursor = trimmed.index(after: cursor)
            }

            // Skip optional bracketed options such as [short:{序};]
            if cursor < trimmed.endIndex, trimmed[cursor] == "[" {
                var bracketDepth = 1
                var escaped = false
                cursor = trimmed.index(after: cursor)
                while cursor < trimmed.endIndex, bracketDepth > 0 {
                    let ch = trimmed[cursor]
                    if escaped {
                        escaped = false
                    } else if ch == "\\" {
                        escaped = true
                    } else if ch == "[" {
                        bracketDepth += 1
                    } else if ch == "]" {
                        bracketDepth -= 1
                    }
                    cursor = trimmed.index(after: cursor)
                }
                while cursor < trimmed.endIndex, trimmed[cursor].isWhitespace {
                    cursor = trimmed.index(after: cursor)
                }
            }

            let extracted = extractBracedContent(from: trimmed, startIndex: cursor)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let title = extracted.isEmpty ? command.name : extracted
            return (title: title, level: command.level)
        }
        return nil
    }

    private static func extractBracedContent(from text: String, startIndex: String.Index) -> String? {
        var depth = 0
        var contentStart: String.Index?
        var escaped = false
        var cursor = startIndex

        while cursor < text.endIndex {
            let ch = text[cursor]
            if escaped {
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else if ch == "{" {
                if depth == 0 {
                    contentStart = text.index(after: cursor)
                }
                depth += 1
            } else if ch == "}" {
                depth -= 1
                if depth == 0, let start = contentStart {
                    return String(text[start..<cursor])
                }
            }
            cursor = text.index(after: cursor)
        }
        return nil
    }

    func recomputeProblems() {
        problems = CtexDiagnosticsService.quickDiagnose(
            text: text,
            fileURL: fileURL,
            projectRootURL: projectRootURL
        )
    }

    private nonisolated static let nonBodyDirectiveCommands: Set<String> = [
        "setup", "metadata", "include", "input", "banxin", "topbox", "image",
        "useprofile", "sectionsetup", "parlayout", "begin", "end"
    ]

    nonisolated static func isCJKVScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x4E00...0x9FFF,     // CJK Unified Ideographs (BMP)
             0x3400...0x4DBF,     // CJK Unified Ideographs Extension A
             0x20000...0x2A6DF,   // CJK Unified Ideographs Extension B
             0x2A700...0x2B73F,   // CJK Unified Ideographs Extension C
             0x2B740...0x2B81F,   // CJK Unified Ideographs Extension D
             0x2B820...0x2CEAF,   // CJK Unified Ideographs Extension E
             0x2CEB0...0x2EBEF,   // CJK Unified Ideographs Extension F
             0x2EBF0...0x2EE5F,   // CJK Unified Ideographs Extension I
             0x30000...0x3134F,   // CJK Unified Ideographs Extension G
             0x31350...0x323AF,   // CJK Unified Ideographs Extension H
             0x323B0...0x3347F,   // CJK Unified Ideographs Extension J
             0xF900...0xFAFF,     // CJK Compatibility Ideographs
             0x2F800...0x2FA1F,   // CJK Compatibility Ideographs Supplement
             0x3007,              // Ideographic Number Zero (〇)
             0x3040...0x309F,     // Hiragana
             0x30A0...0x30FF,     // Katakana
             0x31F0...0x31FF,     // Katakana Phonetic Extensions
             0x1B130...0x1B16F,   // Small Kana Extension
             0xAC00...0xD7AF,     // Hangul Syllables
             0x1100...0x11FF,     // Hangul Jamo
             0x3130...0x318F:     // Hangul Compatibility Jamo
            return true
        default:
            return false
        }
    }

    nonisolated static func countCJKVCharacters(in sourceText: String) -> Int {
        guard !sourceText.isEmpty else { return 0 }

        // Strip % line comments line-by-line while preserving escaped \%.
        let stripped = sourceText
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .map { stripLineComment(String($0)) }
            .joined(separator: "\n")

        let scalars = stripped.unicodeScalars
        var i = scalars.startIndex
        let end = scalars.endIndex
        var count = 0

        func skipBalancedGroup(open: Unicode.Scalar, close: Unicode.Scalar) {
            guard i < end, scalars[i] == open else { return }
            var depth = 1
            var escaped = false
            i = scalars.index(after: i)
            while i < end, depth > 0 {
                let s = scalars[i]
                if escaped {
                    escaped = false
                } else if s == "\\" {
                    escaped = true
                } else if s == open {
                    depth += 1
                } else if s == close {
                    depth -= 1
                }
                i = scalars.index(after: i)
            }
        }

        func skipHorizontalAndNewlineWhitespace() {
            while i < end, CharacterSet.whitespacesAndNewlines.contains(scalars[i]) {
                i = scalars.index(after: i)
            }
        }

        while i < end {
            let s = scalars[i]
            if s == "\\" {
                let next = scalars.index(after: i)
                guard next < end else { break }
                let first = scalars[next]
                let isCmdStart = (first >= "A" && first <= "Z")
                    || (first >= "a" && first <= "z")
                    || first == "@"
                if isCmdStart {
                    var cmdEnd = scalars.index(after: next)
                    while cmdEnd < end {
                        let c = scalars[cmdEnd]
                        let isCmdChar = (c >= "A" && c <= "Z")
                            || (c >= "a" && c <= "z")
                            || (c >= "0" && c <= "9")
                            || c == "@"
                        if !isCmdChar { break }
                        cmdEnd = scalars.index(after: cmdEnd)
                    }
                    let cmdName = String(scalars[next..<cmdEnd])
                    i = cmdEnd

                    if nonBodyDirectiveCommands.contains(cmdName) {
                        // Skip all consecutive [...] and {...} argument blocks belonging to this directive.
                        while true {
                            let saved = i
                            skipHorizontalAndNewlineWhitespace()
                            if i < end, scalars[i] == "[" {
                                skipBalancedGroup(open: "[", close: "]")
                            } else if i < end, scalars[i] == "{" {
                                skipBalancedGroup(open: "{", close: "}")
                            } else {
                                i = saved
                                break
                            }
                        }
                    } else {
                        // Skip optional [...] option block(s), leaving {...} body text to be counted.
                        while true {
                            let saved = i
                            skipHorizontalAndNewlineWhitespace()
                            if i < end, scalars[i] == "[" {
                                skipBalancedGroup(open: "[", close: "]")
                            } else {
                                i = saved
                                break
                            }
                        }
                    }
                } else {
                    // Escaped single character (e.g., \%, \{, \}, \\)
                    i = scalars.index(after: next)
                }
            } else {
                if isCJKVScalar(s) {
                    count += 1
                }
                i = scalars.index(after: i)
            }
        }

        return count
    }

    private static func scanDirectory(at url: URL) -> [ProjectFileNode] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return entries
            .sorted { lhs, rhs in
                let lhsDir = (try? lhs.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                let rhsDir = (try? rhs.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                if lhsDir != rhsDir { return lhsDir && !rhsDir }
                return lhs.lastPathComponent.localizedStandardCompare(rhs.lastPathComponent) == .orderedAscending
            }
            .compactMap { entry -> ProjectFileNode? in
                let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                if isDir {
                    let children = scanDirectory(at: entry)
                    return ProjectFileNode(id: entry, name: entry.lastPathComponent, url: entry, isDirectory: true, children: children)
                }
                let ext = entry.pathExtension.lowercased()
                let allowedExtensions: Set<String> = [
                    "ctex", "json", "md", "txt",
                    "svg", "png", "jpg", "jpeg", "webp", "gif", "tiff", "tif", "bmp", "heic",
                    "pdf", "ttf", "otf"
                ]
                guard allowedExtensions.contains(ext) else { return nil }
                return ProjectFileNode(id: entry, name: entry.lastPathComponent, url: entry, isDirectory: false, children: nil)
            }
    }

    static let defaultTemplate = """
    \\setup[geometry]{
      columns=9,
      rows=20
    }

    \\title{古典刻本範例}

    天地玄黃，宇宙洪荒。日月盈昃，辰宿列張。
    """
}

final class CtexDocument: NSDocument {
    @MainActor let state = CtexDocumentState()
    @MainActor let textStorage = NSTextStorage()
    @MainActor lazy var syntaxController = SyntaxController(textStorage: textStorage)

    override init() {
        super.init()
        MainActor.assumeIsolated {
            replaceTextStorageContent(with: state.text)
        }
    }

    @MainActor
    func replaceTextStorageContent(with content: String) {
        guard textStorage.string != content else { return }
        let fullRange = NSRange(location: 0, length: textStorage.length)
        textStorage.beginEditing()
        textStorage.replaceCharacters(in: fullRange, with: content)
        textStorage.endEditing()
    }

    override class var autosavesInPlace: Bool {
        false
    }

    override func makeWindowControllers() {
        let windowController = MainActor.assumeIsolated {
            DocumentWindowController(document: self)
        }
        addWindowController(windowController)
    }

    private nonisolated func runOnMainActor<T: Sendable>(_ work: @MainActor () -> T) -> T {
        if Thread.isMainThread {
            return MainActor.assumeIsolated(work)
        }
        return DispatchQueue.main.sync {
            MainActor.assumeIsolated(work)
        }
    }

    override func data(ofType typeName: String) throws -> Data {
        let currentText = runOnMainActor { state.text }
        guard let data = currentText.data(using: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileWriteInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to encode document as UTF-8."]
            )
        }
        return data
    }

    override func write(to url: URL, ofType typeName: String) throws {
        try super.write(to: url, ofType: typeName)
        runOnMainActor {
            let canonical = ProjectFileService.canonicalURL(url)
            if let idx = state.openBuffers.firstIndex(where: { $0.canonicalURL == canonical }) {
                state.openBuffers[idx].url = url
                state.openBuffers[idx].content = state.text
                state.openBuffers[idx].savedContent = state.text
                state.activeBufferID = state.openBuffers[idx].id
            } else {
                state.ensureOpenBuffer(url: url, content: state.text, savedContent: state.text)
            }
            state.fileURL = url
            if state.projectRootURL == nil {
                state.inferProjectRootIfNeeded(from: url)
            }
            state.reloadProjectFiles()
            syncChangeCount()
        }
    }

    override func read(from data: Data, ofType typeName: String) throws {
        guard let content = String(data: data, encoding: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileReadInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to decode document as UTF-8."]
            )
        }
        let url = self.fileURL
        runOnMainActor {
            state.fileURL = url
            if let url {
                state.inferProjectRootIfNeeded(from: url)
                let canonical = ProjectFileService.canonicalURL(url)
                if let idx = state.openBuffers.firstIndex(where: { $0.canonicalURL == canonical }) {
                    state.openBuffers[idx].url = url
                    state.openBuffers[idx].content = content
                    state.openBuffers[idx].savedContent = content
                    state.activeBufferID = state.openBuffers[idx].id
                } else {
                    state.ensureOpenBuffer(url: url, content: content, savedContent: content)
                }
            }
            state.updateText(content)
            state.scheduleProjectDiskMetricsRefresh()
            state.scheduleGlyphInspector(debounceMs: 0)
            state.scheduleDiagnostics(debounceMs: 0)
            replaceTextStorageContent(with: content)
            state.bufferReloadToken &+= 1
            syncChangeCount()
        }
    }

    override func save(_ sender: Any?) {
        MainActor.assumeIsolated {
            if let activeID = state.activeBufferID {
                do {
                    try saveBuffer(id: activeID)
                } catch {
                    NSApp.presentError(error)
                }
            } else {
                super.save(sender)
            }
        }
    }

    override func revertToSaved(_ sender: Any?) {
        MainActor.assumeIsolated {
            guard let activeID = state.activeBufferID,
                  let idx = state.openBuffers.firstIndex(where: { $0.id == activeID }) else {
                super.revertToSaved(sender)
                return
            }
            let targetURL = state.openBuffers[idx].url
            do {
                let data = try Data(contentsOf: targetURL)
                guard let content = String(data: data, encoding: .utf8) else {
                    throw NSError(
                        domain: NSCocoaErrorDomain,
                        code: NSFileReadInapplicableStringEncodingError,
                        userInfo: [NSLocalizedDescriptionKey: "Unable to decode \(targetURL.lastPathComponent) as UTF-8."]
                    )
                }
                state.openBuffers[idx].content = content
                state.openBuffers[idx].savedContent = content
                state.updateText(content)
                state.recomputeMetrics(refreshDiskCache: true)
                replaceTextStorageContent(with: content)
                syntaxController.highlightAll()
                state.bufferReloadToken &+= 1
                syncChangeCount()
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    override func canClose(
        withDelegate delegate: Any,
        shouldClose shouldCloseSelector: Selector?,
        contextInfo: UnsafeMutableRawPointer?
    ) {
        MainActor.assumeIsolated {
            // Untitled document with no file-backed tabs uses default NSDocument sheet.
            if state.openBuffers.isEmpty {
                super.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: contextInfo)
                return
            }

            let dirty = state.dirtyBuffers
            guard !dirty.isEmpty else {
                updateChangeCount(.changeCleared)
                super.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: contextInfo)
                return
            }

            let rawContext = contextInfo
            // Retain `self` strongly for the sheet's lifetime so AppKit's close/terminate callback always fires.
            UnsavedChangesPrompt.present(
                for: dirty,
                projectRoot: state.projectRootURL,
                window: windowForSheet,
                context: .closeWindow
            ) { decision in
                switch decision {
                case .cancel:
                    self.invokeShouldCloseFalse(delegate: delegate, selector: shouldCloseSelector, contextInfo: rawContext)
                case .discard:
                    self.updateChangeCount(.changeCleared)
                    super.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: rawContext)
                case .save(let ids):
                    do {
                        try self.saveBuffers(ids: ids)
                        self.updateChangeCount(.changeCleared)
                        super.canClose(withDelegate: delegate, shouldClose: shouldCloseSelector, contextInfo: rawContext)
                    } catch {
                        NSApp.presentError(error)
                        self.invokeShouldCloseFalse(delegate: delegate, selector: shouldCloseSelector, contextInfo: rawContext)
                    }
                }
            }
        }
    }

    @MainActor
    private func invokeShouldCloseFalse(
        delegate: Any,
        selector: Selector?,
        contextInfo: UnsafeMutableRawPointer?
    ) {
        guard let selector else { return }
        let target = delegate as AnyObject
        guard let cls = object_getClass(target),
              class_respondsToSelector(cls, selector),
              let imp = class_getMethodImplementation(cls, selector) else {
            return
        }
        typealias ShouldCloseFn = @convention(c) (AnyObject, Selector, NSDocument, ObjCBool, UnsafeMutableRawPointer?) -> Void
        let fn = unsafeBitCast(imp, to: ShouldCloseFn.self)
        fn(target, selector, self, ObjCBool(false), contextInfo)
    }

    @MainActor
    func syncChangeCount() {
        guard !state.openBuffers.isEmpty else { return }
        if state.hasDirtyBuffers {
            if !isDocumentEdited {
                updateChangeCount(.changeDone)
            }
        } else if isDocumentEdited {
            updateChangeCount(.changeCleared)
        }
    }

    @MainActor
    func switchToProjectFile(at url: URL) throws {
        state.previewAssetURL = nil
        let canonical = ProjectFileService.canonicalURL(url)

        if let existing = state.openBuffers.first(where: { $0.canonicalURL == canonical }) {
            activateBuffer(id: existing.id)
            return
        }

        let data = try Data(contentsOf: url)
        guard let content = String(data: data, encoding: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileReadInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to decode \(url.lastPathComponent) as UTF-8."]
            )
        }

        let buffer = EditorBuffer(url: url, content: content, savedContent: content)
        state.openBuffers.append(buffer)
        activateBuffer(id: buffer.id)
    }

    @MainActor
    func activateBuffer(id: UUID) {
        guard let buffer = state.openBuffers.first(where: { $0.id == id }) else { return }
        state.previewAssetURL = nil

        let alreadyActive = state.activeBufferID == buffer.id
            && state.fileURL.map(ProjectFileService.canonicalURL) == buffer.canonicalURL
            && textStorage.string == buffer.content
        if alreadyActive {
            return
        }

        fileURL = buffer.url
        state.activeBufferID = buffer.id
        state.fileURL = buffer.url
        state.updateText(buffer.content)
        state.recomputeMetrics()
        replaceTextStorageContent(with: buffer.content)
        syntaxController.highlightAll()
        syncChangeCount()
    }

    @MainActor
    func activatePreviousBuffer() {
        guard state.openBuffers.count > 1,
              let activeID = state.activeBufferID,
              let idx = state.openBuffers.firstIndex(where: { $0.id == activeID }) else {
            return
        }
        let prevIdx = (idx - 1 + state.openBuffers.count) % state.openBuffers.count
        activateBuffer(id: state.openBuffers[prevIdx].id)
    }

    @MainActor
    func activateNextBuffer() {
        guard state.openBuffers.count > 1,
              let activeID = state.activeBufferID,
              let idx = state.openBuffers.firstIndex(where: { $0.id == activeID }) else {
            return
        }
        let nextIdx = (idx + 1) % state.openBuffers.count
        activateBuffer(id: state.openBuffers[nextIdx].id)
    }

    @MainActor
    func activateBuffer(atOneBasedIndex index: Int) {
        guard !state.openBuffers.isEmpty, index >= 1 else { return }
        let targetIdx: Int
        if index == 9 {
            targetIdx = state.openBuffers.count - 1
        } else {
            guard index <= state.openBuffers.count else { return }
            targetIdx = index - 1
        }
        activateBuffer(id: state.openBuffers[targetIdx].id)
    }

    @MainActor
    func saveBuffer(id: UUID) throws {
        guard let idx = state.openBuffers.firstIndex(where: { $0.id == id }) else { return }
        let buffer = state.openBuffers[idx]
        guard let encoded = buffer.content.data(using: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileWriteInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to encode \(buffer.fileName) as UTF-8."]
            )
        }
        try encoded.write(to: buffer.url, options: .atomic)
        state.openBuffers[idx].savedContent = buffer.content
        state.invalidateDiskCJKVCount(for: buffer.url)
        if buffer.url.lastPathComponent == "project.json" {
            state.reloadProjectFiles()
        }
        syncChangeCount()
    }

    @MainActor
    func saveActiveBuffer() throws {
        guard let activeID = state.activeBufferID else { return }
        try saveBuffer(id: activeID)
    }

    @MainActor
    func saveBuffers(ids: Set<UUID>) throws {
        for buffer in state.openBuffers where ids.contains(buffer.id) && buffer.isDirty {
            try saveBuffer(id: buffer.id)
        }
        syncChangeCount()
    }

    @MainActor
    func saveAllDirtyBuffers() throws {
        let dirtyIDs = Set(state.dirtyBuffers.map(\.id))
        try saveBuffers(ids: dirtyIDs)
    }

    @MainActor
    func flushDirtyBuffersIfAffected(by url: URL) throws {
        let affectedIDs = Set(
            state.openBuffers
                .filter { $0.isDirty && ProjectFileService.isSameOrDescendant($0.url, of: url) }
                .map(\.id)
        )
        if !affectedIDs.isEmpty {
            try saveBuffers(ids: affectedIDs)
            return
        }
        if state.openBuffers.isEmpty,
           isDocumentEdited,
           let activeURL = fileURL,
           ProjectFileService.isSameOrDescendant(activeURL, of: url) {
            let encoded = try data(ofType: fileType ?? "com.tyuukau.ctex")
            try encoded.write(to: activeURL, options: .atomic)
            updateChangeCount(.changeCleared)
        }
    }

    @MainActor
    func closeBuffers(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        let nextID = EditorBuffer.nextActiveID(
            afterClosing: ids,
            in: state.openBuffers,
            currentActiveID: state.activeBufferID
        )
        state.openBuffers.removeAll { ids.contains($0.id) }
        for id in ids {
            state.bufferViewStates.removeValue(forKey: id)
        }

        if let nextID {
            activateBuffer(id: nextID)
            state.recomputeMetrics(refreshDiskCache: true)
        } else {
            fileURL = nil
            state.activeBufferID = nil
            state.fileURL = nil
            state.updateText("")
            state.recomputeMetrics(refreshDiskCache: true)
            replaceTextStorageContent(with: "")
            syntaxController.highlightAll()
            updateChangeCount(.changeCleared)
        }
    }

    @MainActor
    func requestCloseBuffers(
        ids: Set<UUID>,
        window: NSWindow?,
        completion: (@MainActor (Bool) -> Void)? = nil
    ) {
        let targets = state.openBuffers.filter { ids.contains($0.id) }
        guard !targets.isEmpty else {
            completion?(true)
            return
        }
        let dirtyTargets = targets.filter(\.isDirty)
        guard !dirtyTargets.isEmpty else {
            closeBuffers(ids: ids)
            completion?(true)
            return
        }

        UnsavedChangesPrompt.present(
            for: dirtyTargets,
            projectRoot: state.projectRootURL,
            window: window ?? windowForSheet,
            context: .closeTabs
        ) { [weak self] decision in
            guard let self else { return }
            switch decision {
            case .cancel:
                completion?(false)
            case .discard:
                self.closeBuffers(ids: ids)
                completion?(true)
            case .save(let saveIDs):
                do {
                    try self.saveBuffers(ids: saveIDs)
                    self.closeBuffers(ids: ids)
                    completion?(true)
                } catch {
                    NSApp.presentError(error)
                    completion?(false)
                }
            }
        }
    }

    @MainActor
    func handleMovedProjectItem(from oldURL: URL, to newURL: URL) {
        for idx in state.openBuffers.indices {
            if let rewritten = ProjectFileService.rewrittenURL(state.openBuffers[idx].url, movingFrom: oldURL, to: newURL) {
                state.openBuffers[idx].url = rewritten
            }
        }
        if let activeURL = state.fileURL ?? fileURL,
           let rewritten = ProjectFileService.rewrittenURL(activeURL, movingFrom: oldURL, to: newURL) {
            fileURL = rewritten
            state.fileURL = rewritten
        }
        if let assetURL = state.previewAssetURL,
           let rewrittenAsset = ProjectFileService.rewrittenURL(assetURL, movingFrom: oldURL, to: newURL) {
            state.previewAssetURL = rewrittenAsset
        }
        state.reloadProjectFiles()
        state.recomputeGlyphInspector()
        state.scheduleDiagnostics()
    }

    @MainActor
    func handleTrashedProjectItem(at trashedURL: URL) {
        state.reloadProjectFiles()

        if let assetURL = state.previewAssetURL,
           ProjectFileService.isSameOrDescendant(assetURL, of: trashedURL) {
            state.previewAssetURL = nil
        }

        let affectedIDs = Set(
            state.openBuffers
                .filter { ProjectFileService.isSameOrDescendant($0.url, of: trashedURL) }
                .map(\.id)
        )
        if !affectedIDs.isEmpty {
            closeBuffers(ids: affectedIDs)
            if state.openBuffers.isEmpty,
               let fallback = firstFallbackCtexURL(in: state.projectFiles) {
                try? switchToProjectFile(at: fallback)
            }
        } else if let activeURL = state.fileURL ?? fileURL,
                  ProjectFileService.isSameOrDescendant(activeURL, of: trashedURL) {
            fileURL = nil
            state.fileURL = nil
            updateChangeCount(.changeCleared)

            if let fallback = firstFallbackCtexURL(in: state.projectFiles) {
                try? switchToProjectFile(at: fallback)
            } else {
                state.updateText("")
                replaceTextStorageContent(with: "")
                syntaxController.highlightAll()
            }
        }

        state.recomputeGlyphInspector()
        state.scheduleDiagnostics()
    }

    @MainActor
    private func firstFallbackCtexURL(in nodes: [ProjectFileNode]) -> URL? {
        if let mainFile = nodes.first(where: { !$0.isDirectory && $0.name.lowercased() == "main.ctex" }) {
            return mainFile.url
        }
        for node in nodes {
            if !node.isDirectory && node.url.pathExtension.lowercased() == "ctex" {
                return node.url
            }
            if let children = node.children, let nested = firstFallbackCtexURL(in: children) {
                return nested
            }
        }
        return nil
    }
}
