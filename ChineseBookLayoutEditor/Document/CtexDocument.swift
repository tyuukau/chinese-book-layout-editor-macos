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

struct CtexProblem: Identifiable, Hashable {
    enum Severity: String, Hashable {
        case error
        case warning
    }

    let id: String
    let severity: Severity
    let message: String
    let lineNumber: Int
    let column: Int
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

    var cursorLine: Int = 1
    var cursorColumn: Int = 1
    var selectedCharacterText: String = ""
    var totalCharacterCount: Int = 0
    var cjkCharacterCount: Int = 0

    var previewZoom: Double = AppSettings.shared.defaultPreviewZoom
    var currentPage: Int = 1
    var totalPages: Int = 1
    var isAutoPreviewEnabled: Bool = AppSettings.shared.autoRenderPreview
    var lastRenderTimestamp: Date?

    var editorFontSize: Double = AppSettings.shared.editorFontSize
    var isLineWrapEnabled: Bool = AppSettings.shared.editorLineWrap

    init(text: String = CtexDocumentState.defaultTemplate, fileURL: URL? = nil) {
        self.text = text
        self.fileURL = fileURL
        recomputeMetrics()
        recomputeOutline()
        recomputeProblems()
    }

    func updateText(_ newValue: String) {
        guard text != newValue else { return }
        text = newValue
        recomputeMetrics()
        recomputeOutline()
        recomputeProblems()
    }

    func setProjectRoot(_ url: URL) {
        projectRootURL = url
        reloadProjectFiles()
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
        for (index, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("\\title{") || trimmed.hasPrefix("\\juan{") || trimmed.hasPrefix("\\chapter{") {
                items.append(OutlineItem(id: index + 1, title: trimmed, lineNumber: index + 1, level: 1))
            } else if trimmed.hasPrefix("\\section{") || trimmed.hasPrefix("\\subsection{") {
                items.append(OutlineItem(id: index + 1, title: trimmed, lineNumber: index + 1, level: 2))
            } else if trimmed.hasPrefix("% ---") || trimmed.hasPrefix("%% ") {
                let label = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "%- "))
                if !label.isEmpty {
                    items.append(OutlineItem(id: index + 1, title: label, lineNumber: index + 1, level: 2))
                }
            }
        }
        outlineItems = items
    }

    func recomputeProblems() {
        var found: [CtexProblem] = []
        var braceStack: [(line: Int, column: Int)] = []

        var line = 1
        var column = 1
        var inComment = false
        var escaped = false

        for scalar in text.unicodeScalars {
            if scalar == "\n" {
                line += 1
                column = 1
                inComment = false
                escaped = false
                continue
            }

            if !inComment {
                if escaped {
                    escaped = false
                } else if scalar == "\\" {
                    escaped = true
                } else if scalar == "%" {
                    inComment = true
                } else if scalar == "{" {
                    braceStack.append((line, column))
                } else if scalar == "}" {
                    if braceStack.isEmpty {
                        found.append(
                            CtexProblem(
                                id: "extra-close-\(line)-\(column)",
                                severity: .error,
                                message: "Unmatched closing brace '}'",
                                lineNumber: line,
                                column: column
                            )
                        )
                    } else {
                        braceStack.removeLast()
                    }
                }
            }

            column += 1
        }

        for open in braceStack {
            found.append(
                CtexProblem(
                    id: "unclosed-open-\(open.line)-\(open.column)",
                    severity: .error,
                    message: "Unclosed opening brace '{'",
                    lineNumber: open.line,
                    column: open.column
                )
            )
        }

        problems = found.sorted { ($0.lineNumber, $0.column) < ($1.lineNumber, $1.column) }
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
                guard ext == "ctex" || ext == "json" || ext == "md" else { return nil }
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
            state.updateText(content)
            replaceTextStorageContent(with: content)
            state.fileURL = url
            if let url {
                state.inferProjectRootIfNeeded(from: url)
            }
        }
    }

    @MainActor
    func switchToProjectFile(at url: URL) throws {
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
}
