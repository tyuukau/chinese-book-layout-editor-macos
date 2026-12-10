import AppKit
import CoreText
import Foundation

struct PreviewPageSVG: Identifiable, Hashable, Sendable {
    let index: Int
    let width: Double
    let height: Double
    let svg: String
    let debugOverlaySvg: String

    var id: Int { index }

    init(index: Int, width: Double, height: Double, svg: String, debugOverlaySvg: String = "") {
        self.index = index
        self.width = width
        self.height = height
        self.svg = svg
        self.debugOverlaySvg = debugOverlaySvg
    }
}

struct PreviewDebugOptions: Codable, Equatable, Hashable, Sendable {
    var enabled: Bool = false
    var cells: Bool = true
    var grid: Bool = true
    var margins: Bool = true
    var reserved: Bool = true
    var guides: Bool = true
}

struct PreviewSyncGeometryItem: Codable, Hashable, Sendable {
    let pageIndex: Int
    let x: Double
    let y: Double
    let size: Double
    let scaleX: Double?
    let file: String?
    let line: Int?
    let charIndex: Int?
}

struct PreviewSyncTarget: Codable, Hashable, Sendable {
    let file: String?
    let line: Int
    let charIndex: Int?
}

struct PreviewSelectionEntry: Codable, Hashable, Sendable {
    struct Source: Codable, Hashable, Sendable {
        let file: String?
        let line: Int?
        let charIndex: Int?
    }

    let id: String
    let text: String
    let suffix: String
    let breakAfter: Bool
    let source: Source?
}

struct PreviewHighlightRequest: Equatable, Sendable {
    let id = UUID()
    let targets: [PreviewSyncTarget]
    let activeFile: String?
    let showOverlay: Bool
}

struct PreviewRenderOutput: Sendable {
    let pages: [PreviewPageSVG]
    let fontFaceCSS: String
    let renderDurationMs: Double
    let inspectorItems: [GlyphInspectorItem]
    let problems: [CtexProblem]
    let syncGeometry: [PreviewSyncGeometryItem]
    let selectionModel: [PreviewSelectionEntry]

    init(
        pages: [PreviewPageSVG] = [],
        fontFaceCSS: String = "",
        renderDurationMs: Double = 0,
        inspectorItems: [GlyphInspectorItem] = [],
        problems: [CtexProblem] = [],
        syncGeometry: [PreviewSyncGeometryItem] = [],
        selectionModel: [PreviewSelectionEntry] = []
    ) {
        self.pages = pages
        self.fontFaceCSS = fontFaceCSS
        self.renderDurationMs = renderDurationMs
        self.inspectorItems = inspectorItems
        self.problems = problems
        self.syncGeometry = syncGeometry
        self.selectionModel = selectionModel
    }
}

enum PreviewRenderError: LocalizedError {
    case engineNotFound
    case renderFailed(String)

    var errorDescription: String? {
        switch self {
        case .engineNotFound:
            "Could not locate the Woodblock JS engine bundle."
        case .renderFailed(let message):
            message
        }
    }
}

protocol PreviewRenderService: Sendable {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String]
    ) async throws -> PreviewRenderOutput
}

extension PreviewRenderService {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions
    ) async throws -> PreviewRenderOutput {
        try await render(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: debugOptions,
            fileOverrides: [:]
        )
    }

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?
    ) async throws -> PreviewRenderOutput {
        try await render(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: PreviewDebugOptions(),
            fileOverrides: [:]
        )
    }
}

struct StubPreviewRenderService: PreviewRenderService {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String]
    ) async throws -> PreviewRenderOutput {
        PreviewRenderOutput(pages: [], renderDurationMs: 0)
    }
}

struct NodePreviewRenderService: PreviewRenderService {
    private struct RenderInputPayload: Encodable {
        let hasProjectRoot: Bool
        let entryPath: String
        let activePath: String
        let activeText: String
        let sceneOnly: Bool
        let debugOptions: PreviewDebugOptions?
    }

    private struct RenderOutputPayload: Decodable {
        struct RawPage: Decodable {
            let index: Int
            let width: Double
            let height: Double
            let svg: String
            let debugOverlaySvg: String?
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
        let syncGeometry: [PreviewSyncGeometryItem]?
        let selectionModel: [PreviewSelectionEntry]?
        let error: String?
    }

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions = PreviewDebugOptions(),
        fileOverrides: [URL: String] = [:]
    ) async throws -> PreviewRenderOutput {
        let startTime = CFAbsoluteTimeGetCurrent()

        if let fileURL = activeFileURL {
            let ext = fileURL.pathExtension.lowercased()
            if ext == "svg" {
                let page = try Self.renderSVGAsset(svgText: ctexSource)
                let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                return PreviewRenderOutput(pages: [page], renderDurationMs: durationMs)
            }
            if CtexDocumentState.rasterImageExtensions.contains(ext) {
                let page = try Self.renderRasterImageAsset(at: fileURL, fileExtension: ext)
                let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                return PreviewRenderOutput(pages: [page], renderDurationMs: durationMs)
            }
            if ext != "ctex" {
                let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                return PreviewRenderOutput(pages: [], renderDurationMs: durationMs)
            }
        }

        let engineRoot = CtexDiagnosticsService.resolveEngineRootURL()

        let relActive = relativePath(for: activeFileURL, root: projectRoot) ?? "main.ctex"
        let entryPath: String = {
            if let root = projectRoot,
               FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
                return "main.ctex"
            }
            return relActive
        }()

        let payload = RenderInputPayload(
            hasProjectRoot: projectRoot != nil,
            entryPath: entryPath,
            activePath: relActive,
            activeText: ctexSource,
            sceneOnly: false,
            debugOptions: debugOptions.enabled ? debugOptions : nil
        )

        let (decoded, _) = try await runJSRender(
            projectRoot: projectRoot,
            engineRoot: engineRoot,
            payload: payload,
            fileOverrides: fileOverrides
        )

        if let errorMessage = decoded.error, !errorMessage.isEmpty {
            throw PreviewRenderError.renderFailed(errorMessage)
        }

        let pages = (decoded.pages ?? []).map { raw in
            PreviewPageSVG(
                index: raw.index,
                width: raw.width,
                height: raw.height,
                svg: raw.svg,
                debugOverlaySvg: raw.debugOverlaySvg ?? ""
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
            inspectorItems: inspectorItems,
            syncGeometry: decoded.syncGeometry ?? [],
            selectionModel: decoded.selectionModel ?? []
        )
    }

    private static func renderSVGAsset(svgText: String) throws -> PreviewPageSVG {
        let nsText = svgText as NSString
        guard let svgTagRegex = try? NSRegularExpression(pattern: "<svg\\b([^>]*)>", options: [.caseInsensitive, .dotMatchesLineSeparators]),
              let match = svgTagRegex.firstMatch(in: svgText, range: NSRange(location: 0, length: nsText.length)) else {
            throw PreviewRenderError.renderFailed("Invalid SVG file: missing <svg> root element.")
        }

        let attrs = nsText.substring(with: match.range(at: 1))
        var width: Double = 600
        var height: Double = 600
        var viewBoxString: String?

        if let vbRegex = try? NSRegularExpression(pattern: "\\bviewBox\\s*=\\s*[\"']([^\"']+)[\"']", options: [.caseInsensitive]),
           let vbMatch = vbRegex.firstMatch(in: attrs, range: NSRange(location: 0, length: (attrs as NSString).length)) {
            let rawVB = (attrs as NSString).substring(with: vbMatch.range(at: 1))
            let parts = rawVB
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .components(separatedBy: CharacterSet(charactersIn: " ,\t\r\n"))
                .filter { !$0.isEmpty }
                .compactMap(Double.init)
            if parts.count == 4, parts[2] > 0, parts[3] > 0 {
                width = parts[2]
                height = parts[3]
                viewBoxString = "\(parts[0]) \(parts[1]) \(parts[2]) \(parts[3])"
            }
        }

        if viewBoxString == nil {
            let attrNS = attrs as NSString
            let wRegex = try? NSRegularExpression(pattern: "\\bwidth\\s*=\\s*[\"']\\s*([0-9.]+)", options: [.caseInsensitive])
            let hRegex = try? NSRegularExpression(pattern: "\\bheight\\s*=\\s*[\"']\\s*([0-9.]+)", options: [.caseInsensitive])
            if let wm = wRegex?.firstMatch(in: attrs, range: NSRange(location: 0, length: attrNS.length)),
               let hm = hRegex?.firstMatch(in: attrs, range: NSRange(location: 0, length: attrNS.length)),
               let w = Double(attrNS.substring(with: wm.range(at: 1))),
               let h = Double(attrNS.substring(with: hm.range(at: 1))),
               w > 0, h > 0 {
                width = w
                height = h
            }
            viewBoxString = "0 0 \(width) \(height)"
        }

        let start = match.range.location + match.range.length
        let endRange = nsText.range(of: "</svg>", options: [.backwards, .caseInsensitive])
        let innerMarkup: String
        if endRange.location != NSNotFound && endRange.location >= start {
            innerMarkup = nsText.substring(with: NSRange(location: start, length: endRange.location - start))
        } else {
            innerMarkup = nsText.substring(from: start)
        }

        let normalizedSVG = """
        <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="\(viewBoxString ?? "0 0 \(width) \(height)")" width="\(width)" height="\(height)">\(innerMarkup)</svg>
        """
        return PreviewPageSVG(index: 0, width: width, height: height, svg: normalizedSVG)
    }

    private static func renderRasterImageAsset(at url: URL, fileExtension ext: String) throws -> PreviewPageSVG {
        let rawData: Data
        do {
            rawData = try Data(contentsOf: url)
        } catch {
            throw PreviewRenderError.renderFailed("Could not read image \(url.lastPathComponent): \(error.localizedDescription)")
        }

        guard let image = NSImage(data: rawData) else {
            throw PreviewRenderError.renderFailed("Unsupported or corrupted image: \(url.lastPathComponent)")
        }

        let bitmapRep = NSBitmapImageRep(data: rawData)
        let pixelWidth: Double
        let pixelHeight: Double
        if let rep = bitmapRep, rep.pixelsWide > 0, rep.pixelsHigh > 0 {
            pixelWidth = Double(rep.pixelsWide)
            pixelHeight = Double(rep.pixelsHigh)
        } else if image.size.width > 0, image.size.height > 0 {
            pixelWidth = Double(image.size.width)
            pixelHeight = Double(image.size.height)
        } else {
            pixelWidth = 600
            pixelHeight = 600
        }

        let mimeType: String
        let encodedData: Data
        switch ext {
        case "png":
            mimeType = "image/png"
            encodedData = rawData
        case "jpg", "jpeg":
            mimeType = "image/jpeg"
            encodedData = rawData
        case "webp":
            mimeType = "image/webp"
            encodedData = rawData
        case "gif":
            mimeType = "image/gif"
            encodedData = rawData
        default:
            if let png = bitmapRep?.representation(using: .png, properties: [:]) {
                mimeType = "image/png"
                encodedData = png
            } else if let tiff = image.tiffRepresentation,
                      let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) {
                mimeType = "image/png"
                encodedData = png
            } else {
                throw PreviewRenderError.renderFailed("Could not convert image \(url.lastPathComponent) for preview.")
            }
        }

        let base64 = encodedData.base64EncodedString()
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \(pixelWidth) \(pixelHeight)" width="\(pixelWidth)" height="\(pixelHeight)"><image href="data:\(mimeType);base64,\(base64)" x="0" y="0" width="\(pixelWidth)" height="\(pixelHeight)" preserveAspectRatio="xMidYMid meet"/></svg>
        """
        return PreviewPageSVG(index: 0, width: pixelWidth, height: pixelHeight, svg: svg)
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
            if let ctFont = NativeFontCatalog.resolveInstalledCTFont(named: installed, size: 16) {
                let psName = CTFontCopyPostScriptName(ctFont) as String
                if !psName.isEmpty, !localNames.contains(psName) {
                    localNames.append(psName)
                }
                let displayName = CTFontCopyDisplayName(ctFont) as String
                if !displayName.isEmpty, !localNames.contains(displayName) {
                    localNames.append(displayName)
                }
                let familyName = CTFontCopyFamilyName(ctFont) as String
                if !familyName.isEmpty, !localNames.contains(familyName) {
                    localNames.append(familyName)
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

    func exportPDF(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        outputURL: URL,
        fileOverrides: [URL: String] = [:]
    ) async throws {
        let engineRoot = CtexDiagnosticsService.resolveEngineRootURL()
        guard NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot) else {
            throw NativeRenderWorkerError.workerBinaryNotFound(engineRoot?.path ?? "Woodblock.app/Contents/Helpers")
        }

        let relActive = relativePath(for: activeFileURL, root: projectRoot) ?? "main.ctex"
        let entryPath: String = {
            if let root = projectRoot,
               FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
                return "main.ctex"
            }
            return relActive
        }()

        let entryURL = (projectRoot ?? URL(fileURLWithPath: "/")).appendingPathComponent(entryPath)
        let entryOverride = fileOverrides[ProjectFileService.canonicalURL(entryURL)]
        let entryText = entryPath == relActive
            ? ctexSource
            : (entryOverride ?? (try? String(contentsOf: entryURL, encoding: .utf8)) ?? ctexSource)

        // PDF export always renders the project entry (main.ctex when present)
        let payload = RenderInputPayload(
            hasProjectRoot: projectRoot != nil,
            entryPath: entryPath,
            activePath: entryPath,
            activeText: entryText,
            sceneOnly: true,
            debugOptions: nil
        )

        let (decoded, rawSceneData) = try await runJSRender(
            projectRoot: projectRoot,
            engineRoot: engineRoot,
            payload: payload,
            fileOverrides: fileOverrides
        )

        if let errorMessage = decoded.error, !errorMessage.isEmpty {
            throw PreviewRenderError.renderFailed(errorMessage)
        }
        guard let sceneData = rawSceneData else {
            throw PreviewRenderError.renderFailed("Scene payload missing for PDF export.")
        }

        let resolvedFonts = try resolveFontsForScene(sceneData: sceneData, projectRoot: projectRoot, engineRoot: engineRoot)
        try await NativeRenderWorkerClient.shared.exportPDF(
            sceneData: sceneData,
            fonts: resolvedFonts,
            outputURL: outputURL,
            engineRoot: engineRoot
        )
    }

    private func resolveFontsForScene(
        sceneData: Data,
        projectRoot: URL?,
        engineRoot: URL?
    ) throws -> [String: ResolvedFontSpec] {
        guard let sceneDict = try JSONSerialization.jsonObject(with: sceneData) as? [String: Any] else {
            throw PreviewRenderError.renderFailed("Invalid scene object.")
        }
        let fontNames = (sceneDict["fonts"] as? [String]) ?? []
        var fontDefinitions: [String: FontDefinitionInput]?
        if let rawDefs = sceneDict["fontDefinitions"],
           JSONSerialization.isValidJSONObject(rawDefs) {
            let data = try JSONSerialization.data(withJSONObject: rawDefs)
            fontDefinitions = try JSONDecoder().decode([String: FontDefinitionInput].self, from: data)
        }
        let (resolved, _) = try NativeFontCatalog.shared.resolve(
            names: fontNames,
            definitions: fontDefinitions,
            projectRoot: projectRoot,
            engineRoot: engineRoot
        )
        return resolved
    }

    private func renderPagesWithNativeWorker(
        sceneData: Data,
        projectRoot: URL?,
        engineRoot: URL
    ) async throws -> [PreviewPageSVG] {
        let resolvedFonts = try resolveFontsForScene(sceneData: sceneData, projectRoot: projectRoot, engineRoot: engineRoot)
        let sceneDict = (try? JSONSerialization.jsonObject(with: sceneData) as? [String: Any]) ?? [:]
        let rawPages = (sceneDict["pages"] as? [[String: Any]]) ?? []
        let tmpDir = FileManager.default.temporaryDirectory.appendingPathComponent("ctex-svg-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let pageSpecs: [(pageIndex: Int, outputURL: URL)] = rawPages.enumerated().map { idx, _ in
            (pageIndex: idx, outputURL: tmpDir.appendingPathComponent("page-\(idx).svg"))
        }
        try await NativeRenderWorkerClient.shared.exportSVG(
            sceneData: sceneData,
            fonts: resolvedFonts,
            pages: pageSpecs,
            background: "#ffffff",
            engineRoot: engineRoot
        )

        return try rawPages.enumerated().map { idx, pageDict in
            let w = (pageDict["width"] as? NSNumber)?.doubleValue ?? 646
            let h = (pageDict["height"] as? NSNumber)?.doubleValue ?? 460
            let svg = try String(contentsOf: pageSpecs[idx].outputURL, encoding: .utf8)
            return PreviewPageSVG(index: idx, width: w, height: h, svg: svg)
        }
    }

    private func runJSRender(
        projectRoot: URL?,
        engineRoot: URL?,
        payload: RenderInputPayload,
        fileOverrides: [URL: String] = [:]
    ) async throws -> (RenderOutputPayload, Data?) {
        let inputData = try JSONEncoder().encode(payload)
        guard let payloadJSON = String(data: inputData, encoding: .utf8) else {
            throw PreviewRenderError.renderFailed("Failed to encode render payload.")
        }

        let outputData: Data
        do {
            outputData = try await WoodblockJSEngine.shared.render(
                payloadJSON: payloadJSON,
                projectRoot: projectRoot,
                engineRoot: engineRoot,
                fileOverrides: fileOverrides
            )
        } catch {
            throw PreviewRenderError.renderFailed(error.localizedDescription)
        }

        do {
            let decoded = try JSONDecoder().decode(RenderOutputPayload.self, from: outputData)
            var sceneData: Data?
            if payload.sceneOnly == true,
               let rawObj = try? JSONSerialization.jsonObject(with: outputData) as? [String: Any],
               let sceneObj = rawObj["scene"],
               JSONSerialization.isValidJSONObject(sceneObj) {
                sceneData = try? JSONSerialization.data(withJSONObject: sceneObj)
            }
            return (decoded, sceneData)
        } catch {
            let raw = String(data: outputData, encoding: .utf8)?.prefix(300) ?? ""
            throw PreviewRenderError.renderFailed("Invalid preview output: \(raw)")
        }
    }
}
