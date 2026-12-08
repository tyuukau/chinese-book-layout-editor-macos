import AppKit
import Foundation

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
        let engineRoot: String
        let projectRoot: String?
        let entryPath: String
        let activePath: String
        let activeText: String
    }

    private struct EngineOutputPayload: Decodable {
        struct RawProblem: Decodable {
            let level: String
            let source: String?
            let file: String?
            let line: Int?
            let message: String
        }

        let problems: [RawProblem]
    }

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
        projectRootURL: URL?
    ) -> [CtexProblem] {
        let relFile = relativePath(for: fileURL, root: projectRootURL)
        var results = detectUnmatchedBraces(in: text, file: relFile)
        results.append(contentsOf: detectMissingInstalledFonts(
            activeText: text,
            fileURL: fileURL,
            projectRootURL: projectRootURL
        ))
        return deduplicate(results)
    }

    /// Runs the full `chinese-book-layout-editor` Node.js parser/include/layout engine
    /// combined with setup-only missing-installed-font warnings.
    static func diagnose(
        text: String,
        fileURL: URL?,
        projectRootURL: URL?,
        nodeExecutablePath: String? = nil,
        engineRootURL: URL? = nil
    ) async -> [CtexProblem] {
        let fontSetupWarnings = detectMissingInstalledFonts(
            activeText: text,
            fileURL: fileURL,
            projectRootURL: projectRootURL
        )

        let resolvedNode = nodeExecutablePath ?? resolveNodeExecutablePath()
        let resolvedEngine = engineRootURL ?? resolveEngineRootURL()

        guard let nodePath = resolvedNode,
              FileManager.default.isExecutableFile(atPath: nodePath),
              let engineRoot = resolvedEngine else {
            return quickDiagnose(text: text, fileURL: fileURL, projectRootURL: projectRootURL)
        }

        let relActive = relativePath(for: fileURL, root: projectRootURL) ?? "main.ctex"
        let entryPath: String = {
            if let root = projectRootURL,
               FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
                return "main.ctex"
            }
            return relActive
        }()

        let payload = EngineInputPayload(
            engineRoot: engineRoot.path,
            projectRoot: projectRootURL?.standardizedFileURL.path,
            entryPath: entryPath,
            activePath: relActive,
            activeText: text
        )

        let engineProblems = await runNodeDiagnostics(nodePath: nodePath, payload: payload)
        guard let engineProblems else {
            return quickDiagnose(text: text, fileURL: fileURL, projectRootURL: projectRootURL)
        }

        return deduplicate(engineProblems + fontSetupWarnings)
    }

    // MARK: - Node.js Engine Bridge

    private static func resolveNodeExecutablePath() -> String? {
        let configured = UserDefaults.standard.string(forKey: "settings.engine.nodePath")
        let candidates = [
            configured,
            "/opt/homebrew/bin/node",
            "/usr/local/bin/node",
            "/usr/bin/node"
        ].compactMap { $0 }

        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static func resolveEngineRootURL() -> URL? {
        var candidates: [URL] = []

        if let bundled = Bundle.main.resourceURL?.appendingPathComponent("chinese-book-layout-editor") {
            candidates.append(bundled)
        }

        // Walk up from bundle / source paths to locate the submodule or sibling repo during development
        let fileManager = FileManager.default
        let sourceRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Sidebar
            .deletingLastPathComponent() // ChineseBookLayoutEditor
            .deletingLastPathComponent() // chinese-book-layout-editor-macos
        candidates.append(sourceRoot.appendingPathComponent("chinese-book-layout-editor"))
        candidates.append(sourceRoot.deletingLastPathComponent().appendingPathComponent("chinese-book-layout-editor"))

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

    private static func runNodeDiagnostics(
        nodePath: String,
        payload: EngineInputPayload
    ) async -> [CtexProblem]? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                guard let inputData = try? JSONEncoder().encode(payload) else {
                    continuation.resume(returning: nil)
                    return
                }

                let process = Process()
                process.executableURL = URL(fileURLWithPath: nodePath)
                process.arguments = ["--input-type=module", "-e", nodeDiagnosticScript]

                let stdinPipe = Pipe()
                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()
                process.standardInput = stdinPipe
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe

                do {
                    try process.run()
                } catch {
                    continuation.resume(returning: nil)
                    return
                }

                stdinPipe.fileHandleForWriting.write(inputData)
                try? stdinPipe.fileHandleForWriting.close()

                let outputData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                guard process.terminationStatus == 0,
                      let decoded = try? JSONDecoder().decode(EngineOutputPayload.self, from: outputData) else {
                    continuation.resume(returning: nil)
                    return
                }

                let mapped = decoded.problems.enumerated().map { idx, raw in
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
                continuation.resume(returning: mapped)
            }
        }
    }

    private static let nodeDiagnosticScript = #"""
    import fs from "node:fs/promises";
    import path from "node:path";
    import { pathToFileURL } from "node:url";

    let rawInput = "";
    for await (const chunk of process.stdin) {
      rawInput += chunk;
    }
    const input = JSON.parse(rawInput);
    const engineRoot = input.engineRoot;
    const projectRoot = input.projectRoot;
    const entryPath = input.entryPath || "main.ctex";
    const activePath = input.activePath || entryPath;
    const activeText = input.activeText ?? "";

    const loadModule = (rel) => import(pathToFileURL(path.join(engineRoot, rel)).href);

    const { resolveProjectIncludes } = await loadModule("web/js/project/includes.js");
    const { resolveDocumentImages } = await loadModule("web/js/project/images.js");
    const { parseTextCommandDocument } = await loadModule("engine/language/parser.js");
    const { createLayoutContext, setFrameMetrics } = await loadModule("engine/layout/context.js");
    const { layoutDocument } = await loadModule("engine/layout/layout.js");

    function parseSvgImageAsset(svgText) {
      const svgMatch = String(svgText).match(/<svg\b([^>]*)>/iu);
      if (!svgMatch) throw new Error("Not a valid SVG file.");
      const attrs = svgMatch[1];
      const vbMatch = attrs.match(/\bviewBox\s*=\s*["']([^"']+)["']/iu);
      if (vbMatch) {
        const nums = vbMatch[1].trim().split(/[\s,]+/u).map(Number);
        if (nums.length === 4 && nums.every(Number.isFinite) && nums[2] > 0 && nums[3] > 0) {
          return { viewBox: nums, markup: svgText };
        }
      }
      const wMatch = attrs.match(/\bwidth\s*=\s*["']\s*([0-9.]+)/iu);
      const hMatch = attrs.match(/\bheight\s*=\s*["']\s*([0-9.]+)/iu);
      if (wMatch && hMatch) {
        const w = Number(wMatch[1]);
        const h = Number(hMatch[1]);
        if (Number.isFinite(w) && Number.isFinite(h) && w > 0 && h > 0) {
          return { viewBox: [0, 0, w, h], markup: svgText };
        }
      }
      throw new Error("SVG is missing a valid viewBox or width/height.");
    }

    function inferErrorSource(error) {
      if (error?.name === "IncludeResolutionError") return "include";
      if (error?.name === "SyntaxError") return "parser";
      if (error?.name === "LayoutError") return "layout";
      return "render";
    }

    function resolveLocation(origin, lineNumber, sourceMap, fallbackFile) {
      if (origin?.file && Number.isInteger(origin.line) && origin.line > 0) {
        return { file: origin.file, line: origin.line };
      }
      if (Number.isInteger(lineNumber) && lineNumber > 0) {
        const mapped = sourceMap?.[lineNumber - 1];
        if (mapped?.file && Number.isInteger(mapped.line) && mapped.line > 0) {
          return { file: mapped.file, line: mapped.line };
        }
        return { file: fallbackFile, line: lineNumber };
      }
      return { file: fallbackFile, line: null };
    }

    function parseIncludeLocation(message, fallbackFile) {
      const m = String(message).match(/^([^:\n]+\.ctex):(\d+):\s*(.*)$/u);
      if (m) {
        return { file: m[1], line: Number.parseInt(m[2], 10), message: m[3] };
      }
      return { file: fallbackFile, line: null, message: String(message) };
    }

    const problems = [];
    let sourceMap = null;

    try {
      const loadFile = async (relPath) => {
        const normalized = String(relPath).replaceAll("\\", "/");
        if (normalized === activePath) {
          return activeText;
        }
        if (!projectRoot) {
          throw new Error(`Included file "${normalized}" could not be loaded without a project folder.`);
        }
        const fullPath = path.join(projectRoot, normalized);
        try {
          return await fs.readFile(fullPath, "utf8");
        } catch {
          throw new Error(`Included file "${normalized}" was not found.`);
        }
      };

      const entrySource = entryPath === activePath ? activeText : await loadFile(entryPath);
      const expanded = await resolveProjectIncludes({
        entryPath,
        sourceText: entrySource,
        loadFile,
      });
      sourceMap = expanded.sourceMap ?? null;

      const context = createLayoutContext();
      const documentModel = parseTextCommandDocument(expanded.sourceText ?? entrySource, null, {
        sourceMap,
        reserveRows: context.grid.reserveRows,
      });

      await resolveDocumentImages(documentModel, {
        sourcePath: entryPath,
        loadImage: async (relPath) => {
          const svgText = await loadFile(relPath);
          return parseSvgImageAsset(svgText);
        },
      });

      setFrameMetrics(context, documentModel.geometry?.frame ?? {});
      const pageMode = documentModel.banxinSetup ? "folio" : (documentModel.layoutSetup?.format ?? "page");
      const layoutModel = layoutDocument(documentModel, pageMode, { context });

      for (const w of layoutModel?.warnings ?? []) {
        const loc = resolveLocation(w?.origin ?? null, w?.lineNumber ?? w?.line ?? null, sourceMap, entryPath);
        problems.push({
          level: w?.level === "error" ? "error" : "warning",
          source: w?.source ?? "layout",
          file: loc.file,
          line: loc.line,
          message: String(w?.message ?? w),
        });
      }
    } catch (error) {
      const source = inferErrorSource(error);
      const rawMessage = error instanceof Error ? error.message : String(error);
      const parsedPrefix = parseIncludeLocation(rawMessage, entryPath);
      if (parsedPrefix.line !== null) {
        problems.push({
          level: "error",
          source: source === "render" && rawMessage.includes("Image ") ? "image" : source,
          file: parsedPrefix.file,
          line: parsedPrefix.line,
          message: parsedPrefix.message,
        });
      } else {
        const loc = resolveLocation(error?.origin ?? null, error?.lineNumber ?? null, sourceMap, entryPath);
        problems.push({
          level: "error",
          source,
          file: loc.file,
          line: loc.line,
          message: rawMessage,
        });
      }
    }

    process.stdout.write(JSON.stringify({ problems }));
    """#

    // MARK: - Native Setup & Fallback Checks

    static func detectMissingInstalledFonts(
        activeText: String,
        fileURL: URL?,
        projectRootURL: URL?
    ) -> [CtexProblem] {
        let activeStdURL = fileURL?.standardizedFileURL
        var filesToScan: [(relPath: String?, text: String)] = []
        var visited: Set<URL> = []

        let readText: (URL) -> String? = { url in
            let std = url.standardizedFileURL
            if std == activeStdURL { return activeText }
            return try? String(contentsOf: std, encoding: .utf8)
        }

        func collect(text: String, url: URL?) {
            let rel = relativePath(for: url, root: projectRootURL)
            filesToScan.append((rel, text))
            guard let baseDir = url?.deletingLastPathComponent() else { return }
            let pattern = #"\\input\s*\{([^}]+)\}"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            let ns = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                guard let range = Range(match.range(at: 1), in: text) else { continue }
                let targetPath = text[range].trimmingCharacters(in: .whitespacesAndNewlines)
                let targetURL = baseDir.appendingPathComponent(targetPath).standardizedFileURL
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
                guard !fontName.isEmpty else { continue }
                if !isFontInstalled(named: fontName) {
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
        if NSFont(name: name, size: 12) != nil {
            return true
        }
        return NSFontManager.shared.font(withFamily: name, traits: [], weight: 5, size: 12) != nil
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
        guard let fileURL else { return nil }
        if let root {
            let rootPath = root.standardizedFileURL.path
            let filePath = fileURL.standardizedFileURL.path
            if filePath.hasPrefix(rootPath + "/") {
                return String(filePath.dropFirst(rootPath.count + 1))
            }
        }
        return fileURL.lastPathComponent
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
}
