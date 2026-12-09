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

@Observable
@MainActor
final class CtexDocumentState {
    var text: String
    var fileURL: URL?
    var projectRootURL: URL?
    var projectFiles: [ProjectFileNode] = []
    var outlineItems: [OutlineItem] = []
    var problems: [CtexProblem] = []
    var glyphInspectorItems: [GlyphInspectorItem] = []

    var cursorLine: Int = 1
    var cursorColumn: Int = 1
    var totalCharacterCount: Int = 0
    var cjkCharacterCount: Int = 0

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
    private var diagnosticsTask: Task<Void, Never>?

    init(text: String = CtexDocumentState.defaultTemplate, fileURL: URL? = nil) {
        self.text = text
        self.fileURL = fileURL
        recomputeMetrics()
        recomputeOutline()
        recomputeProblems()
        recomputeGlyphInspector()
        scheduleDiagnostics()
    }

    func updateText(_ newValue: String) {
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
        diagnosticsTask = Task { @MainActor [weak self] in
            if debounceMs > 0 {
                try? await Task.sleep(nanoseconds: debounceMs * 1_000_000)
            }
            guard !Task.isCancelled, let self else { return }
            let found = await CtexDiagnosticsService.diagnose(
                text: snapshotText,
                fileURL: snapshotFile,
                projectRootURL: snapshotRoot
            )
            guard !Task.isCancelled, self.text == snapshotText, self.fileURL == snapshotFile else { return }
            self.problems = found
        }
    }

    func recomputeGlyphInspector() {
        guard isActiveFileCtex else {
            glyphInspectorItems = []
            return
        }
        glyphInspectorItems = GlyphInspectorAnalyzer.analyze(
            text: text,
            fileURL: fileURL,
            projectRootURL: projectRootURL
        )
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
            return
        }
        projectFiles = Self.scanDirectory(at: root)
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

    private func recomputeMetrics() {
        totalCharacterCount = text.count
        cjkCharacterCount = text.unicodeScalars.reduce(into: 0) { count, scalar in
            if Self.isCJKScalar(scalar) {
                count += 1
            }
        }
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

    private static func stripLineComment(_ line: String) -> String {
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

    private static func isCJKScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x4E00...0x9FFF,
             0x3400...0x4DBF,
             0x20000...0x2A6DF,
             0x2A700...0x2B73F,
             0x2B740...0x2B81F,
             0x2B820...0x2CEAF,
             0xF900...0xFAFF:
            return true
        default:
            return false
        }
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
        true
    }

    override func makeWindowControllers() {
        let windowController = MainActor.assumeIsolated {
            DocumentWindowController(document: self)
        }
        addWindowController(windowController)
    }

    override func data(ofType typeName: String) throws -> Data {
        let currentText = MainActor.assumeIsolated { state.text }
        guard let data = currentText.data(using: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileWriteInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to encode document as UTF-8."]
            )
        }
        return data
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
        MainActor.assumeIsolated {
            state.fileURL = url
            if let url {
                state.inferProjectRootIfNeeded(from: url)
            }
            state.updateText(content)
            state.recomputeGlyphInspector()
            state.scheduleDiagnostics(debounceMs: 0)
            replaceTextStorageContent(with: content)
        }
    }

    @MainActor
    func switchToProjectFile(at url: URL) throws {
        state.previewAssetURL = nil
        guard url != state.fileURL else { return }

        if isDocumentEdited, let currentURL = fileURL {
            let encoded = try data(ofType: fileType ?? "com.tyuukau.ctex")
            try encoded.write(to: currentURL, options: .atomic)
            updateChangeCount(.changeCleared)
        }

        let data = try Data(contentsOf: url)
        guard let content = String(data: data, encoding: .utf8) else {
            throw NSError(
                domain: NSCocoaErrorDomain,
                code: NSFileReadInapplicableStringEncodingError,
                userInfo: [NSLocalizedDescriptionKey: "Unable to decode \(url.lastPathComponent) as UTF-8."]
            )
        }

        fileURL = url
        state.fileURL = url
        state.updateText(content)
        replaceTextStorageContent(with: content)
        syntaxController.highlightAll()
        updateChangeCount(.changeCleared)
    }

    @MainActor
    func handleMovedProjectItem(from oldURL: URL, to newURL: URL) {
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

        if let activeURL = state.fileURL ?? fileURL,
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
