import AppKit
import Foundation

struct PreviewPageSVG: Identifiable, Hashable, Sendable {
    let index: Int
    let width: Double
    let height: Double
    let svg: String

    var id: Int { index }
}

struct PreviewRenderOutput: Sendable {
    let pages: [PreviewPageSVG]
    let fontFaceCSS: String
    let renderDurationMs: Double
    let inspectorItems: [GlyphInspectorItem]
    let problems: [CtexProblem]

    init(
        pages: [PreviewPageSVG] = [],
        fontFaceCSS: String = "",
        renderDurationMs: Double = 0,
        inspectorItems: [GlyphInspectorItem] = [],
        problems: [CtexProblem] = []
    ) {
        self.pages = pages
        self.fontFaceCSS = fontFaceCSS
        self.renderDurationMs = renderDurationMs
        self.inspectorItems = inspectorItems
        self.problems = problems
    }
}

enum PreviewRenderError: LocalizedError {
    case engineNotFound
    case nodeNotFound
    case renderFailed(String)

    var errorDescription: String? {
        switch self {
        case .engineNotFound:
            "Could not locate the chinese-book-layout-editor engine."
        case .nodeNotFound:
            "Node.js executable was not found. Configure it in Settings → Engine."
        case .renderFailed(let message):
            message
        }
    }
}

protocol PreviewRenderService: Sendable {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?
    ) async throws -> PreviewRenderOutput
}

struct StubPreviewRenderService: PreviewRenderService {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?
    ) async throws -> PreviewRenderOutput {
        PreviewRenderOutput(pages: [], renderDurationMs: 0)
    }
}

struct NodePreviewRenderService: PreviewRenderService {
    private struct RenderInputPayload: Encodable {
        let engineRoot: String
        let projectRoot: String?
        let entryPath: String
        let activePath: String
        let activeText: String
    }

    private struct RenderOutputPayload: Decodable {
        struct RawPage: Decodable {
            let index: Int
            let width: Double
            let height: Double
            let svg: String
        }

        struct RawFontMapping: Decodable {
            let alias: String
            let browserFamily: String
            let installed: String?
        }

        struct RawInspectorItem: Decodable {
            let kind: String
            let character: String
            let displayCharacter: String
            let codePoint: String
            let targetCodePoint: String?
            let font: String
            let pageIndex: Int?
            let pageLabel: String?
            let file: String?
            let line: Int?
            let charIndex: Int?
        }

        let pages: [RawPage]?
        let fonts: [RawFontMapping]?
        let inspectorItems: [RawInspectorItem]?
        let error: String?
    }

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?
    ) async throws -> PreviewRenderOutput {
        let startTime = CFAbsoluteTimeGetCurrent()

        guard let engineRoot = CtexDiagnosticsService.resolveEngineRootURL() else {
            throw PreviewRenderError.engineNotFound
        }
        guard let nodePath = resolveNodePath() else {
            throw PreviewRenderError.nodeNotFound
        }

        let relActive = relativePath(for: activeFileURL, root: projectRoot) ?? "main.ctex"
        let entryPath: String = {
            if let root = projectRoot,
               FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
                return "main.ctex"
            }
            return relActive
        }()

        let payload = RenderInputPayload(
            engineRoot: engineRoot.path,
            projectRoot: projectRoot?.standardizedFileURL.path,
            entryPath: entryPath,
            activePath: relActive,
            activeText: ctexSource
        )

        let decoded = try await runNodeRender(
            nodePath: nodePath,
            engineRoot: engineRoot,
            payload: payload
        )

        if let errorMessage = decoded.error, !errorMessage.isEmpty {
            throw PreviewRenderError.renderFailed(errorMessage)
        }

        let pages = (decoded.pages ?? []).map { raw in
            PreviewPageSVG(
                index: raw.index,
                width: raw.width,
                height: raw.height,
                svg: raw.svg
            )
        }

        let fontFaceCSS = buildFontFaceCSS(from: decoded.fonts ?? [])
        let inspectorItems = (decoded.inspectorItems ?? []).map { raw in
            GlyphInspectorItem(
                kind: raw.kind == "substitution" ? .substitution : .missing,
                character: raw.character,
                displayCharacter: raw.displayCharacter,
                codePoint: raw.codePoint,
                targetCodePoint: raw.targetCodePoint,
                font: raw.font,
                pageIndex: raw.pageIndex,
                pageLabel: raw.pageLabel,
                file: raw.file,
                line: raw.line,
                charIndex: raw.charIndex
            )
        }

        let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        return PreviewRenderOutput(
            pages: pages,
            fontFaceCSS: fontFaceCSS,
            renderDurationMs: durationMs,
            inspectorItems: inspectorItems
        )
    }

    private func resolveNodePath() -> String? {
        let configured = UserDefaults.standard.string(forKey: "settings.engine.nodePath")
        let candidates = [
            configured,
            "/opt/homebrew/bin/node",
            "/usr/local/bin/node",
            "/usr/bin/node"
        ].compactMap { $0 }
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private func relativePath(for fileURL: URL?, root: URL?) -> String? {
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

    private func buildFontFaceCSS(from mappings: [RenderOutputPayload.RawFontMapping]) -> String {
        var rules: [String] = []
        for mapping in mappings {
            guard let installed = mapping.installed, !installed.isEmpty else { continue }
            var localNames: [String] = [installed]
            if let nsFont = NSFont(name: installed, size: 16) {
                if let displayName = nsFont.displayName, !localNames.contains(displayName) {
                    localNames.append(displayName)
                }
                if let familyName = nsFont.familyName, !localNames.contains(familyName) {
                    localNames.append(familyName)
                }
            } else if let famFont = NSFontManager.shared.font(withFamily: installed, traits: [], weight: 5, size: 16) {
                if !localNames.contains(famFont.fontName) {
                    localNames.append(famFont.fontName)
                }
            }
            let srcList = localNames
                .map { "local(\"\($0.replacingOccurrences(of: "\"", with: "\\\""))\")" }
                .joined(separator: ", ")
            rules.append("""
            @font-face {
              font-family: "\(mapping.browserFamily)";
              src: \(srcList);
              font-weight: 400;
              font-style: normal;
            }
            """)
        }
        return rules.joined(separator: "\n")
    }

    private func runNodeRender(
        nodePath: String,
        engineRoot: URL,
        payload: RenderInputPayload
    ) async throws -> RenderOutputPayload {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let inputData: Data
                do {
                    inputData = try JSONEncoder().encode(payload)
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                let svgLoaderPath = engineRoot.appendingPathComponent("scripts/register-svg-loader.js").path
                let process = Process()
                process.executableURL = URL(fileURLWithPath: nodePath)
                if FileManager.default.fileExists(atPath: svgLoaderPath) {
                    process.arguments = ["--import", svgLoaderPath, "--input-type=module", "-e", Self.nodeRenderScript]
                } else {
                    process.arguments = ["--input-type=module", "-e", Self.nodeRenderScript]
                }

                let stdinPipe = Pipe()
                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()
                process.standardInput = stdinPipe
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe

                do {
                    try process.run()
                } catch {
                    continuation.resume(throwing: error)
                    return
                }

                stdinPipe.fileHandleForWriting.write(inputData)
                try? stdinPipe.fileHandleForWriting.close()

                let outputData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let errorData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()

                guard process.terminationStatus == 0 else {
                    let stderrText = String(data: errorData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? "Preview render process failed."
                    continuation.resume(throwing: PreviewRenderError.renderFailed(stderrText))
                    return
                }

                do {
                    let decoded = try JSONDecoder().decode(RenderOutputPayload.self, from: outputData)
                    continuation.resume(returning: decoded)
                } catch {
                    let raw = String(data: outputData, encoding: .utf8)?.prefix(300) ?? ""
                    continuation.resume(throwing: PreviewRenderError.renderFailed("Invalid preview output: \(raw)"))
                }
            }
        }
    }

    private static let nodeRenderScript = #"""
    import { execFileSync } from "node:child_process";
    import fs from "node:fs";
    import fsp from "node:fs/promises";
    import os from "node:os";
    import path from "node:path";
    import { pathToFileURL } from "node:url";

    // Route engine console logs to stderr so stdout stays pure JSON
    console.log = (...args) => console.error(...args);
    console.time = () => {};
    console.timeEnd = () => {};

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

    function parseSvgImageAsset(svgText) {
      const svgMatch = String(svgText).match(/<svg\b([^>]*)>/iu);
      if (!svgMatch) throw new Error("Not a valid SVG file.");
      const attrs = svgMatch[1];
      let viewBox = null;
      const vbMatch = attrs.match(/\bviewBox\s*=\s*["']([^"']+)["']/iu);
      if (vbMatch) {
        const nums = vbMatch[1].trim().split(/[\s,]+/u).map(Number);
        if (nums.length === 4 && nums.every(Number.isFinite) && nums[2] > 0 && nums[3] > 0) {
          viewBox = nums;
        }
      }
      if (!viewBox) {
        const w = Number(attrs.match(/\bwidth\s*=\s*["']\s*([0-9.]+)/iu)?.[1] ?? 0);
        const h = Number(attrs.match(/\bheight\s*=\s*["']\s*([0-9.]+)/iu)?.[1] ?? 0);
        if (Number.isFinite(w) && Number.isFinite(h) && w > 0 && h > 0) {
          viewBox = [0, 0, w, h];
        }
      }
      if (!viewBox) throw new Error("SVG is missing a valid viewBox or width/height.");
      const start = svgMatch.index + svgMatch[0].length;
      const end = svgText.lastIndexOf("</svg>");
      const markup = end > start ? svgText.slice(start, end) : svgText;
      return { viewBox, markup };
    }

    try {
      const { prepareProjectPreview } = await loadModule("web/js/project/preview.js");
      const { resolveDocumentImages } = await loadModule("web/js/project/images.js");
      const { parseTextCommandDocument } = await loadModule("engine/language/parser.js");
      const { createLayoutContext } = await loadModule("engine/layout/context.js");
      const { resolveLayoutContext } = await loadModule("engine/layout/runtime.js");
      const { layoutDocument } = await loadModule("engine/layout/layout.js");
      const { buildScene } = await loadModule("engine/scene/build.js");
      const { scenePageSvg } = await loadModule("engine/scene/svg.js");
      const { collectSceneInspectorItems } = await loadModule("engine/scene/inspector.js");

      const loadFile = async (relPath) => {
        const normalized = String(relPath).replaceAll("\\", "/");
        if (normalized === activePath) return activeText;
        if (!projectRoot) throw new Error(`Included file "${normalized}" could not be loaded without a project folder.`);
        return await fsp.readFile(path.join(projectRoot, normalized), "utf8");
      };

      const prepared = await prepareProjectPreview({
        entryPath: projectRoot ? entryPath : null,
        sourcePath: activePath,
        sourceText: activeText,
        loadFile,
      });

      const documentModel = parseTextCommandDocument(
        prepared.sourceText ?? activeText,
        prepared.inheritedSetup ?? null,
        {
          sourceMap: prepared.sourceMap,
        }
      );

      await resolveDocumentImages(documentModel, {
        sourcePath: prepared.previewPath ?? activePath,
        loadImage: async (relPath) => {
          const svgText = await loadFile(relPath);
          return { path: relPath, ...parseSvgImageAsset(svgText) };
        },
      });

      const { context, mode, borderFromReserveRows } = resolveLayoutContext(
        documentModel,
        null,
        "folio",
        createLayoutContext()
      );

      const layoutModel = layoutDocument(documentModel, mode, {
        context,
        previewFile: prepared.previewFile ?? null,
        borderFromReserveRows,
      });

      const scene = buildScene(layoutModel, {
        plainText: true,
        borderMode: true,
        debug: false,
        borderFromReserveRows,
        displayOptions: {},
        geometry: documentModel.geometry ?? null,
      });

      // Check if native render-worker + Python helper are available for vector outline SVG export
      const workerBin = path.join(engineRoot, "server/native/build/render-worker");
      const helperPy = path.join(engineRoot, ".venv/bin/python");
      const helperScript = path.join(engineRoot, "scripts/cli_export_helper.py");
      const canUseNative = fs.existsSync(workerBin) && fs.existsSync(helperScript);

      if (canUseNative) {
        const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "ctex-preview-"));
        try {
          const pagesSpec = scene.pages.map((_, idx) => ({
            pageIndex: idx,
            output: path.join(tmpDir, `page-${idx}.svg`),
          }));
          const pythonBin = fs.existsSync(helperPy) ? helperPy : "python3";
          execFileSync(pythonBin, [helperScript], {
            cwd: engineRoot,
            input: JSON.stringify({
              op: "export_svg",
              scene,
              projectRoot,
              pages: pagesSpec,
              background: "#ffffff",
            }),
            encoding: "utf8",
            maxBuffer: 128 * 1024 * 1024,
          });
          const pages = scene.pages.map((p, idx) => ({
            index: idx,
            width: p.width,
            height: p.height,
            svg: fs.readFileSync(pagesSpec[idx].output, "utf8"),
          }));
          process.stdout.write(JSON.stringify({ pages, fonts: [], inspectorItems: [] }));
          process.exit(0);
        } finally {
          fs.rmSync(tmpDir, { recursive: true, force: true });
        }
      }

      // Fast pure-Node browserText SVG mode (uses native macOS fonts in WKWebView)
      const fontDefs = scene.fontDefinitions ?? {};
      const fonts = [];
      for (const [alias, def] of Object.entries(fontDefs)) {
        if (def?.installed) {
          fonts.push({
            alias,
            browserFamily: `ctex-font-${alias}`,
            installed: def.installed,
          });
        }
      }
      const utf8Encoder = new TextEncoder();
      const resolveTextNode = (n) => {
        if (fontDefs[n.font]?.installed) {
          n.browserFamily = `ctex-font-${n.font}`;
        }
        if (n.scaleX == null) n.scaleX = 1;
        if (n.correction == null) n.correction = 0;
        const subMap = fontDefs[n.font]?.substitutions;
        if (subMap && !n.substitutions?.length && typeof n.text === "string") {
          const subs = [];
          let byteOffset = 0;
          for (const ch of n.text) {
            const target = Object.hasOwn(subMap, ch) ? subMap[ch] : null;
            if (target) {
              const fromCp = ch.codePointAt(0);
              const toCp = target.codePointAt(0);
              if (fromCp != null && toCp != null && fromCp !== toCp) {
                subs.push({ cluster: byteOffset, from: fromCp, to: toCp });
              }
            }
            byteOffset += utf8Encoder.encode(ch).length;
          }
          if (subs.length) n.substitutions = subs;
        }
        if (!Array.isArray(n.baseline)) {
          const size = Number.isFinite(n.size) ? n.size : 16;
          const sx = Number.isFinite(n.scaleX) ? n.scaleX : 1;
          const nx = Number.isFinite(n.x) ? n.x : 0;
          const ny = Number.isFinite(n.y) ? n.y : 0;
          if (n.placement === "baseline" || n.direction === "ttb") {
            n.baseline = [nx, ny];
          } else if (n.placement === "trailing") {
            n.baseline = [nx - size * sx, ny];
          } else {
            const chars = Array.from(String(n.text ?? "")).length || 1;
            const midRatio = n.baselineMode === "bounds-center" ? (n.boundsMidRatio ?? 0.35) : 0.35;
            n.baseline = [nx - (chars * size * sx) / 2 + n.correction, ny + midRatio * size];
          }
        }
      };

      const assignFamilies = (nodes) => {
        for (const n of nodes ?? []) {
          if (n.markAnchor && Array.isArray(n.children)) {
            const anchor = n.markAnchor;
            const bottom = Number(anchor.bottom) || 0;
            const hasCenter = anchor.centerX != null;
            let right = hasCenter ? Number(anchor.centerX) : Number(anchor.right ?? 0);
            const gap = Number(anchor.gap ?? 0);
            for (let i = 0; i < n.children.length; i++) {
              const child = n.children[i];
              if (child.type === "svg") {
                const w = Number(child.width) || 0;
                const h = Number(child.height) || 0;
                child.x = (hasCenter && i === 0) ? (right - w * 0.5) : (right - w);
                child.y = bottom - h;
                right = child.x;
              } else if (child.type === "text") {
                const size = Number.isFinite(child.size) ? child.size : 16;
                const sx = Number.isFinite(child.scaleX) ? child.scaleX : 1;
                const w = size * sx;
                const left = (hasCenter && i === 0) ? (right - w * 0.5) : (right - w);
                child.x = left;
                child.y = bottom;
                child.baseline = [left, bottom];
                resolveTextNode(child);
                right = left;
              }
              right -= gap;
            }
          } else if (n.children?.length) {
            assignFamilies(n.children);
          }
          if (n.type === "text") {
            resolveTextNode(n);
          }
        }
      };
      for (const p of scene.pages) {
        assignFamilies(p.children);
      }

      const pages = scene.pages.map((page, idx) => ({
        index: idx,
        width: page.width,
        height: page.height,
        svg: scenePageSvg(page, new Map(), `page-${idx}`, null, { browserText: true }),
      }));
      const inspectorItems = collectSceneInspectorItems(scene);

      process.stdout.write(JSON.stringify({ pages, fonts, inspectorItems }));
    } catch (error) {
      const msg = error instanceof Error ? error.message : String(error);
      process.stdout.write(JSON.stringify({ pages: [], fonts: [], inspectorItems: [], error: msg }));
    }
    """#
}
