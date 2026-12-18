import AppKit
import Foundation
import os

enum ProblemFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case error
    case warning

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .error: "Errors"
        case .warning: "Warnings"
        }
    }
}

struct ProblemGroup: Identifiable, Hashable, Sendable {
    let fileName: String
    let items: [CtexProblem]

    var id: String { fileName }
}

enum CtexDiagnosticsService {
    private struct EngineInputPayload: Encodable {
        let hasProjectRoot: Bool
        let entryPath: String
        let activePath: String
        let activeText: String
    }

    struct RawEngineProblem: Decodable, Sendable {
        let level: String
        let source: String?
        let file: String?
        let line: Int?
        let message: String
    }

    private struct EngineOutputPayload: Decodable {
        let problems: [RawEngineProblem]
    }

    private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "CtexDiagnostics")
    private static let inputDirectiveRegex = try? NSRegularExpression(pattern: #"\\input\s*\{([^}]+)\}"#)

    static func groupedAndSorted(
        _ problems: [CtexProblem],
        filter: ProblemFilter
    ) -> [ProblemGroup] {
        let filtered: [CtexProblem] = switch filter {
        case .all:
            problems
        case .error:
            problems.filter { $0.severity == .error }
        case .warning:
            problems.filter { $0.severity == .warning }
        }

        var order: [String] = []
        var map: [String: [CtexProblem]] = [:]
        for item in filtered {
            let key = item.file?.isEmpty == false ? item.file! : "General"
            if map[key] == nil {
                order.append(key)
            }
            map[key, default: []].append(item)
        }

        return order.map { key in
            let sorted = (map[key] ?? []).sorted { lhs, rhs in
                if lhs.severity != rhs.severity {
                    return lhs.severity == .error
                }
                let ll = lhs.lineNumber ?? Int.max
                let rl = rhs.lineNumber ?? Int.max
                if ll != rl { return ll < rl }
                return (lhs.column ?? Int.max) < (rhs.column ?? Int.max)
            }
            return ProblemGroup(fileName: key, items: sorted)
        }
    }

    /// Fast synchronous fallback check (unmatched braces + missing installed fonts)
    /// used immediately before the async Node.js engine pass finishes or when Node is unavailable.
    static func quickDiagnose(
        text: String,
        fileURL: URL?,
        projectRootURL: URL?,
        includeFontChecks: Bool = true
    ) -> [CtexProblem] {
        let relFile = relativePath(for: fileURL, root: projectRootURL)
        var results = detectUnmatchedBraces(in: text, file: relFile)
        if includeFontChecks {
            results.append(contentsOf: detectMissingInstalledFonts(
                activeText: text,
                fileURL: fileURL,
                projectRootURL: projectRootURL,
                allowDiskReads: false
            ))
        }
        return deduplicate(results)
    }

    /// Runs the full in-process JavaScriptCore parser/include/layout engine
    /// combined with setup-only missing-installed-font warnings.
    static func diagnose(
        text: String,
        fileURL: URL?,
        projectRootURL: URL?,
        fileOverrides: [URL: String] = [:]
    ) async -> [CtexProblem] {
        let relActive = relativePath(for: fileURL, root: projectRootURL) ?? "main.ctex"
        let entryPath: String = {
            if let root = projectRootURL,
               FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
                return "main.ctex"
            }
            return relActive
        }()

        let payload = EngineInputPayload(
            hasProjectRoot: projectRootURL != nil,
            entryPath: entryPath,
            activePath: relActive,
            activeText: text
        )

        let engineProblems = await runJSDiagnostics(
            payload: payload,
            projectRootURL: projectRootURL,
            fileOverrides: fileOverrides
        )
        let fontSetupWarnings = detectMissingInstalledFonts(
            activeText: text,
            fileURL: fileURL,
            projectRootURL: projectRootURL,
            fileOverrides: fileOverrides
        )
        guard let engineProblems else {
            var fallback = quickDiagnose(text: text, fileURL: fileURL, projectRootURL: projectRootURL, includeFontChecks: false)
            fallback.append(contentsOf: fontSetupWarnings)
            return deduplicate(fallback)
        }

        return deduplicate(engineProblems + fontSetupWarnings)
    }

    static func mapEngineProblems(_ rawProblems: [RawEngineProblem]) -> [CtexProblem] {
        rawProblems.enumerated().map { idx, raw in
            CtexProblem(
                id: "\(raw.level)|\(raw.source ?? "")|\(raw.file ?? "")|\(raw.line ?? 0)|\(idx)|\(raw.message)",
                severity: raw.level == "warning" ? .warning : .error,
                source: raw.source,
                file: raw.file,
                lineNumber: raw.line,
                column: nil,
                message: raw.message
            )
        }
    }

    static func mergeEngineProblems(
        _ rawProblems: [RawEngineProblem],
        activeText: String,
        fileURL: URL?,
        projectRootURL: URL?,
        fileOverrides: [URL: String] = [:]
    ) -> [CtexProblem] {
        let mapped = mapEngineProblems(rawProblems)
        let fontSetupWarnings = detectMissingInstalledFonts(
            activeText: activeText,
            fileURL: fileURL,
            projectRootURL: projectRootURL,
            fileOverrides: fileOverrides
        )
        return deduplicate(mapped + fontSetupWarnings)
    }

    // MARK: - Engine Resource & JavaScriptCore Bridge

    static func resolveEngineRootURL() -> URL? {
        var candidates: [URL] = []

        if let bundled = Bundle.main.resourceURL?.appendingPathComponent("chinese-book-layout-editor") {
            candidates.append(bundled)
        }

        let fileManager = FileManager.default
        let isDevOrTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || Bundle.main.bundlePath.contains("/DerivedData/")
        if isDevOrTest {
            // Walk up from source paths to locate the submodule or sibling repo during development/tests
            let sourceRoot = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent() // Sidebar
                .deletingLastPathComponent() // ChineseBookLayoutEditor
                .deletingLastPathComponent() // chinese-book-layout-editor-macos
            candidates.append(sourceRoot.appendingPathComponent("chinese-book-layout-editor"))
            candidates.append(sourceRoot.deletingLastPathComponent().appendingPathComponent("chinese-book-layout-editor"))
        }

        // Prefer a candidate with node_modules installed (needed by scene/build.js -> clipper-lib)
        for candidate in candidates {
            let parserPath = candidate.appendingPathComponent("engine/language/parser.js").path
            let clipperPath = candidate.appendingPathComponent("node_modules/clipper-lib").path
            if fileManager.fileExists(atPath: parserPath), fileManager.fileExists(atPath: clipperPath) {
                return candidate.standardizedFileURL
            }
        }
        for candidate in candidates {
            let parserPath = candidate.appendingPathComponent("engine/language/parser.js").path
            if fileManager.fileExists(atPath: parserPath) {
                return candidate.standardizedFileURL
            }
        }
        return nil
    }

    private static func runJSDiagnostics(
        payload: EngineInputPayload,
        projectRootURL: URL?,
        fileOverrides: [URL: String] = [:]
    ) async -> [CtexProblem]? {
        let payloadJSON: String
        do {
            let inputData = try JSONEncoder().encode(payload)
            guard let json = String(data: inputData, encoding: .utf8) else {
                logger.error("Failed to UTF-8 encode diagnostics payload.")
                return nil
            }
            payloadJSON = json
        } catch {
            logger.error("Failed to encode diagnostics payload: \(error.localizedDescription, privacy: .public)")
            return nil
        }

        let decoded: EngineOutputPayload
        do {
            let outputData = try await WoodblockJSEngine.shared.diagnose(
                payloadJSON: payloadJSON,
                projectRoot: projectRootURL,
                fileOverrides: fileOverrides
            )
            decoded = try JSONDecoder().decode(EngineOutputPayload.self, from: outputData)
        } catch is CancellationError {
            return nil
        } catch {
            logger.warning("JS diagnostics failed (falling back to quickDiagnose): \(error.localizedDescription, privacy: .public)")
            return nil
        }

        return mapEngineProblems(decoded.problems)
    }

    // MARK: - Native Setup & Fallback Checks

    static func detectMissingInstalledFonts(
        activeText: String,
        fileURL: URL?,
        projectRootURL: URL?,
        allowDiskReads: Bool = true,
        fileOverrides: [URL: String] = [:]
    ) -> [CtexProblem] {
        let activeStdURL = fileURL?.standardizedFileURL
        let canonicalOverrides: [URL: String] = Dictionary(
            uniqueKeysWithValues: fileOverrides.map { (ProjectFileService.canonicalURL($0.key), $0.value) }
        )
        let readText: (URL) -> String? = { url in
            let std = url.standardizedFileURL
            if std == activeStdURL { return activeText }
            let canonical = ProjectFileService.canonicalURL(std)
            if let overrideText = canonicalOverrides[canonical] { return overrideText }
            guard allowDiskReads else { return nil }
            return try? String(contentsOf: std, encoding: .utf8)
        }

        let filesToScan = collectInputFilesForFontCheck(
            activeText: activeText,
            activeStdURL: activeStdURL,
            projectRootURL: projectRootURL,
            readText: readText
        )
        return findMissingInstalledFontWarnings(in: filesToScan)
    }

    private static func collectInputFilesForFontCheck(
        activeText: String,
        activeStdURL: URL?,
        projectRootURL: URL?,
        readText: (URL) -> String?
    ) -> [(relPath: String?, text: String)] {
        var filesToScan: [(relPath: String?, text: String)] = []
        var visited: Set<URL> = []

        func collect(text: String, url: URL?) {
            let rel = relativePath(for: url, root: projectRootURL)
            filesToScan.append((rel, text))
            guard let baseDir = url?.deletingLastPathComponent(), let inputRegex = Self.inputDirectiveRegex else { return }
            let stripped = CtexTextUtilities.stripAllComments(from: text)
            let ns = stripped as NSString
            for match in inputRegex.matches(in: stripped, range: NSRange(location: 0, length: ns.length)) {
                guard let range = Range(match.range(at: 1), in: stripped) else { continue }
                let targetPath = stripped[range].trimmingCharacters(in: .whitespacesAndNewlines)
                let targetURL = baseDir.appendingPathComponent(targetPath).standardizedFileURL
                if let root = projectRootURL, !ProjectFileService.isInsideProject(targetURL, projectRoot: root) {
                    continue
                }
                guard !visited.contains(targetURL), let targetText = readText(targetURL) else { continue }
                visited.insert(targetURL)
                collect(text: targetText, url: targetURL)
            }
        }

        if let root = projectRootURL {
            let mainURL = root.appendingPathComponent("main.ctex").standardizedFileURL
            if let mainText = readText(mainURL) {
                visited.insert(mainURL)
                collect(text: mainText, url: mainURL)
            }
        }
        if let activeStdURL, !visited.contains(activeStdURL) {
            visited.insert(activeStdURL)
            collect(text: activeText, url: activeStdURL)
        } else if activeStdURL == nil {
            collect(text: activeText, url: nil)
        }

        return filesToScan
    }

    private static func findMissingInstalledFontWarnings(
        in filesToScan: [(relPath: String?, text: String)]
    ) -> [CtexProblem] {
        var warnings: [CtexProblem] = []
        let installedRegex = try? NSRegularExpression(pattern: #"\binstalled\s*:\s*\{([^}]+)\}"#)

        for entry in filesToScan {
            let lines = entry.text.components(separatedBy: .newlines)
            for (index, rawLine) in lines.enumerated() {
                let clean = stripLineComment(rawLine)
                guard let match = installedRegex?.firstMatch(
                    in: clean,
                    range: NSRange(location: 0, length: (clean as NSString).length)
                ),
                      let range = Range(match.range(at: 1), in: clean) else {
                    continue
                }
                let fontName = clean[range].trimmingCharacters(in: .whitespacesAndNewlines)
                guard !fontName.isEmpty, !isFontInstalled(named: fontName) else { continue }
                let lineNum = index + 1
                warnings.append(CtexProblem(
                    id: "font-missing|\(entry.relPath ?? "")|\(lineNum)|\(fontName)",
                    severity: .warning,
                    source: "font",
                    file: entry.relPath,
                    lineNumber: lineNum,
                    column: nil,
                    message: "Installed font “\(fontName)” was not found on this Mac."
                ))
            }
        }

        return warnings
    }

    static func detectUnmatchedBraces(in text: String, file: String?) -> [CtexProblem] {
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
                                id: "extra-close-\(file ?? "")-\(line)-\(column)",
                                severity: .error,
                                source: "parser",
                                file: file,
                                lineNumber: line,
                                column: column,
                                message: "Unmatched closing brace '}'"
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
                    id: "unclosed-open-\(file ?? "")-\(open.line)-\(open.column)",
                    severity: .error,
                    source: "parser",
                    file: file,
                    lineNumber: open.line,
                    column: open.column,
                    message: "Unclosed opening brace '{'"
                )
            )
        }

        return found.sorted { ($0.lineNumber ?? 0, $0.column ?? 0) < ($1.lineNumber ?? 0, $1.column ?? 0) }
    }

    private static func isFontInstalled(named name: String) -> Bool {
        NativeFontCatalog.resolveInstalledCTFont(named: name, size: 12) != nil
    }

    private static func deduplicate(_ items: [CtexProblem]) -> [CtexProblem] {
        var seen: Set<String> = []
        var result: [CtexProblem] = []
        for item in items {
            let key = "\(item.severity.rawValue)|\(item.source ?? "")|\(item.file ?? "")|\(item.lineNumber ?? 0)|\(item.message)"
            if seen.insert(key).inserted {
                result.append(item)
            }
        }
        return result
    }

    private static func relativePath(for fileURL: URL?, root: URL?) -> String? {
        ProjectFileService.displayRelativePath(of: fileURL, from: root)
    }

    private static func stripLineComment(_ line: String) -> String {
        CtexTextUtilities.stripLineComment(line)
    }
}
