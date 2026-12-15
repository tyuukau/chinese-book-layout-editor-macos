import AppKit
import CoreText
import Foundation

struct PreviewPageMetric: Identifiable, Hashable, Sendable {
    let index: Int
    let width: Double
    let height: Double
    let hasDebugOverlay: Bool

    var id: Int { index }

    init(index: Int, width: Double, height: Double, hasDebugOverlay: Bool = false) {
        self.index = index
        self.width = width
        self.height = height
        self.hasDebugOverlay = hasDebugOverlay
    }
}

struct PreviewPageSVG: Identifiable, Hashable, Sendable {
    let index: Int
    let width: Double
    let height: Double
    let svg: String
    let debugOverlaySvg: String

    var id: Int { index }

    var metric: PreviewPageMetric {
        PreviewPageMetric(
            index: index,
            width: width,
            height: height,
            hasDebugOverlay: !debugOverlaySvg.isEmpty
        )
    }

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
    let pageMetrics: [PreviewPageMetric]
    let fontFaceCSS: String
    let renderDurationMs: Double
    let inspectorItems: [GlyphInspectorItem]
    let problems: [CtexProblem]
    let syncGeometryJSON: Data
    let selectionModelJSON: Data
    let streamedDirectory: URL?
    let baseSVGsDigest: Data?

    static let emptyJSONArray = Data("[]".utf8)

    /// Decodes `syncGeometryJSON` (or streamed `sync.json`) on demand (used by tests; production serves raw JSON to `WKWebView`).
    var syncGeometry: [PreviewSyncGeometryItem] {
        let data: Data
        if let dir = streamedDirectory,
           let fileData = try? Data(contentsOf: dir.appendingPathComponent("sync.json")) {
            data = fileData
        } else {
            data = syncGeometryJSON
        }
        return (try? JSONDecoder().decode([PreviewSyncGeometryItem].self, from: data)) ?? []
    }

    /// Decodes `selectionModelJSON` (or streamed `selection.json`) on demand (used by tests; production serves raw JSON to `WKWebView`).
    var selectionModel: [PreviewSelectionEntry] {
        let data: Data
        if let dir = streamedDirectory,
           let fileData = try? Data(contentsOf: dir.appendingPathComponent("selection.json")) {
            data = fileData
        } else {
            data = selectionModelJSON
        }
        return (try? JSONDecoder().decode([PreviewSelectionEntry].self, from: data)) ?? []
    }

    init(
        pages: [PreviewPageSVG] = [],
        pageMetrics: [PreviewPageMetric]? = nil,
        fontFaceCSS: String = "",
        renderDurationMs: Double = 0,
        inspectorItems: [GlyphInspectorItem] = [],
        problems: [CtexProblem] = [],
        syncGeometryJSON: Data = PreviewRenderOutput.emptyJSONArray,
        selectionModelJSON: Data = PreviewRenderOutput.emptyJSONArray,
        streamedDirectory: URL? = nil,
        baseSVGsDigest: Data? = nil
    ) {
        self.pages = pages
        self.pageMetrics = pageMetrics ?? pages.map(\.metric)
        self.fontFaceCSS = fontFaceCSS
        self.renderDurationMs = renderDurationMs
        self.inspectorItems = inspectorItems
        self.problems = problems
        self.syncGeometryJSON = syncGeometryJSON
        self.selectionModelJSON = selectionModelJSON
        self.streamedDirectory = streamedDirectory
        self.baseSVGsDigest = baseSVGsDigest
    }
}

/// Scans top-level JSON object keys on raw UTF-8 bytes so large arrays like
/// `syncGeometry` and `selectionModel` can pass straight to `WKWebView`
/// without decoding tens of thousands of temporary Swift structs.
enum RawJSONExtractor {
    static func extractValue(forKey targetKey: String, in data: Data) -> Data? {
        let keyBytes = Array(targetKey.utf8)
        return data.withUnsafeBytes { rawBuffer -> Data? in
            guard let base = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return nil }
            let count = rawBuffer.count
            var i = 0

            func skipWhitespace() {
                while i < count {
                    switch base[i] {
                    case 0x20, 0x09, 0x0A, 0x0D:
                        i += 1
                    default:
                        return
                    }
                }
            }

            func scanString() -> (start: Int, end: Int)? {
                guard i < count, base[i] == 0x22 else { return nil } // "
                i += 1
                let contentStart = i
                while i < count {
                    let b = base[i]
                    if b == 0x5C { // \
                        i += 2
                        continue
                    }
                    if b == 0x22 { // "
                        let contentEnd = i
                        i += 1
                        return (contentStart, contentEnd)
                    }
                    i += 1
                }
                return nil
            }

            func scanValue() -> (start: Int, end: Int)? {
                skipWhitespace()
                guard i < count else { return nil }
                let start = i
                let first = base[i]
                if first == 0x7B || first == 0x5B { // { or [
                    var depth = 0
                    while i < count {
                        let b = base[i]
                        if b == 0x22 { // "
                            guard scanString() != nil else { return nil }
                            continue
                        }
                        if b == 0x7B || b == 0x5B {
                            depth += 1
                        } else if b == 0x7D || b == 0x5D {
                            depth -= 1
                            if depth == 0 {
                                i += 1
                                return (start, i)
                            }
                        }
                        i += 1
                    }
                    return nil
                } else if first == 0x22 { // "
                    guard scanString() != nil else { return nil }
                    return (start, i)
                } else {
                    while i < count {
                        let b = base[i]
                        if b == 0x2C || b == 0x7D || b == 0x5D || b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D {
                            break
                        }
                        i += 1
                    }
                    return i > start ? (start, i) : nil
                }
            }

            skipWhitespace()
            guard i < count, base[i] == 0x7B else { return nil } // {
            i += 1

            while i < count {
                skipWhitespace()
                if i < count, base[i] == 0x7D { // }
                    return nil
                }
                guard let keyRange = scanString() else { return nil }
                let keyLen = keyRange.end - keyRange.start
                var isMatch = (keyLen == keyBytes.count)
                if isMatch {
                    for offset in 0..<keyLen where base[keyRange.start + offset] != keyBytes[offset] {
                        isMatch = false
                        break
                    }
                }

                skipWhitespace()
                guard i < count, base[i] == 0x3A else { return nil } // :
                i += 1

                guard let valueRange = scanValue() else { return nil }
                if isMatch {
                    let len = valueRange.end - valueRange.start
                    // Treat JSON `null` as absent
                    if len == 4,
                       base[valueRange.start] == 0x6E,     // n
                       base[valueRange.start + 1] == 0x75, // u
                       base[valueRange.start + 2] == 0x6C, // l
                       base[valueRange.start + 3] == 0x6C  // l
                    {
                        return nil
                    }
                    return Data(bytes: base.advanced(by: valueRange.start), count: len)
                }

                skipWhitespace()
                guard i < count else { return nil }
                if base[i] == 0x2C { // ,
                    i += 1
                } else if base[i] == 0x7D { // }
                    return nil
                } else {
                    return nil
                }
            }
            return nil
        }
    }

    /// Escapes `</` as `<\/` so embedded JSON cannot prematurely close a `<script>` tag.
    /// Zero-copy fast path when no `</` sequence is present.
    static func escapeForInlineScript(_ jsonData: Data) -> Data {
        let needsEscape = jsonData.withUnsafeBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return false }
            let count = rawBuffer.count
            guard count >= 2 else { return false }
            for idx in 0..<(count - 1) where base[idx] == 0x3C && base[idx + 1] == 0x2F {
                return true
            }
            return false
        }
        guard needsEscape else { return jsonData }

        var out = Data()
        out.reserveCapacity(jsonData.count + 16)
        jsonData.withUnsafeBytes { rawBuffer in
            guard let base = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return }
            let count = rawBuffer.count
            var idx = 0
            while idx < count {
                if idx + 1 < count, base[idx] == 0x3C, base[idx + 1] == 0x2F {
                    out.append(0x3C) // <
                    out.append(0x5C) // \
                    out.append(0x2F) // /
                    idx += 2
                } else {
                    out.append(base[idx])
                    idx += 1
                }
            }
        }
        return out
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

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String],
        streamDirectory: URL?
    ) async throws -> PreviewRenderOutput
}

extension PreviewRenderService {
    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String],
        streamDirectory: URL?
    ) async throws -> PreviewRenderOutput {
        try await render(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: debugOptions,
            fileOverrides: fileOverrides
        )
    }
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

        struct RawPageMetric: Decodable {
            let index: Int
            let width: Double
            let height: Double
            let hasDebugOverlay: Bool?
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
            let displayLine: Int?
            let charIndex: Int?
        }

        let streamed: Bool?
        let pages: [RawPage]?
        let pageMetrics: [RawPageMetric]?
        let fonts: [RawFontMapping]?
        let inspectorItems: [RawInspectorItem]?
        let error: String?
    }

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions = PreviewDebugOptions(),
        fileOverrides: [URL: String] = [:]
    ) async throws -> PreviewRenderOutput {
        try await render(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: debugOptions,
            fileOverrides: fileOverrides,
            streamDirectory: nil
        )
    }

    func render(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions = PreviewDebugOptions(),
        fileOverrides: [URL: String] = [:],
        streamDirectory: URL?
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

        if let streamDirectory {
            let (decoded, baseSVGsDigest) = try await runJSRenderStreamed(
                projectRoot: projectRoot,
                engineRoot: engineRoot,
                payload: payload,
                fileOverrides: fileOverrides,
                outputDirectory: streamDirectory
            )
            if let errorMessage = decoded.error, !errorMessage.isEmpty {
                throw PreviewRenderError.renderFailed(errorMessage)
            }
            let metrics = (decoded.pageMetrics ?? []).map { raw in
                PreviewPageMetric(
                    index: raw.index,
                    width: raw.width,
                    height: raw.height,
                    hasDebugOverlay: raw.hasDebugOverlay ?? false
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
                    displayLine: raw.displayLine,
                    charIndex: raw.charIndex
                )
            }
            let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
            return PreviewRenderOutput(
                pages: [],
                pageMetrics: metrics,
                fontFaceCSS: fontFaceCSS,
                renderDurationMs: durationMs,
                inspectorItems: inspectorItems,
                streamedDirectory: streamDirectory,
                baseSVGsDigest: baseSVGsDigest
            )
        }

        let (decoded, _, syncGeometryJSON, selectionModelJSON) = try await runJSRender(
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
                displayLine: raw.displayLine,
                charIndex: raw.charIndex
            )
        }

        let durationMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        return PreviewRenderOutput(
            pages: pages,
            fontFaceCSS: fontFaceCSS,
            renderDurationMs: durationMs,
            inspectorItems: inspectorItems,
            syncGeometryJSON: syncGeometryJSON,
            selectionModelJSON: selectionModelJSON
        )
    }

    static func renderSVGAsset(svgText: String) throws -> PreviewPageSVG {
        let doc: XMLDocument
        do {
            doc = try XMLDocument(xmlString: svgText, options: [])
        } catch {
            throw PreviewRenderError.renderFailed("Invalid SVG file: \(error.localizedDescription)")
        }

        guard let root = doc.rootElement(),
              root.localName?.lowercased() == "svg" || root.name?.lowercased() == "svg" else {
            throw PreviewRenderError.renderFailed("Invalid SVG file: missing <svg> root element.")
        }

        var width: Double = 600
        var height: Double = 600

        if let rawVB = root.attribute(forName: "viewBox")?.stringValue {
            let parts = rawVB
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .components(separatedBy: CharacterSet(charactersIn: " ,\t\r\n"))
                .filter { !$0.isEmpty }
                .compactMap(Double.init)
            if parts.count == 4, parts[2] > 0, parts[3] > 0 {
                width = parts[2]
                height = parts[3]
            }
        } else if let rawW = root.attribute(forName: "width")?.stringValue,
                  let rawH = root.attribute(forName: "height")?.stringValue,
                  let w = parseNumericSVGDimension(rawW),
                  let h = parseNumericSVGDimension(rawH),
                  w > 0, h > 0 {
            width = w
            height = h
        }

        // Embed the original SVG via base64 data URI inside <image> so all root attributes are
        // preserved while WebKit's SVG-as-image sandbox blocks any embedded <script> execution.
        let base64 = Data(svgText.utf8).base64EncodedString()
        let normalizedSVG = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \(width) \(height)" width="\(width)" height="\(height)"><image href="data:image/svg+xml;base64,\(base64)" width="\(width)" height="\(height)" preserveAspectRatio="xMidYMid meet"/></svg>
        """
        return PreviewPageSVG(index: 0, width: width, height: height, svg: normalizedSVG)
    }

    private static func parseNumericSVGDimension(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.hasSuffix("%") else { return nil }
        let numericPrefix = trimmed.prefix { $0.isNumber || $0 == "." }
        return Double(numericPrefix)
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
        ProjectFileService.displayRelativePath(of: fileURL, from: root)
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

        let (decoded, rawSceneData, _, _) = try await runJSRender(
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

    private func runJSRenderStreamed(
        projectRoot: URL?,
        engineRoot: URL?,
        payload: RenderInputPayload,
        fileOverrides: [URL: String] = [:],
        outputDirectory: URL
    ) async throws -> (RenderOutputPayload, Data) {
        let inputData = try JSONEncoder().encode(payload)
        guard let payloadJSON = String(data: inputData, encoding: .utf8) else {
            throw PreviewRenderError.renderFailed("Failed to encode render payload.")
        }

        let (outputData, baseSVGsDigest): (Data, Data)
        do {
            (outputData, baseSVGsDigest) = try await WoodblockJSEngine.shared.renderStreamed(
                payloadJSON: payloadJSON,
                projectRoot: projectRoot,
                engineRoot: engineRoot,
                fileOverrides: fileOverrides,
                outputDirectory: outputDirectory
            )
        } catch {
            throw PreviewRenderError.renderFailed(error.localizedDescription)
        }

        do {
            let decoded = try JSONDecoder().decode(RenderOutputPayload.self, from: outputData)
            return (decoded, baseSVGsDigest)
        } catch {
            let raw = String(data: outputData, encoding: .utf8)?.prefix(300) ?? ""
            throw PreviewRenderError.renderFailed("Invalid preview output: \(raw)")
        }
    }

    private func runJSRender(
        projectRoot: URL?,
        engineRoot: URL?,
        payload: RenderInputPayload,
        fileOverrides: [URL: String] = [:]
    ) async throws -> (RenderOutputPayload, Data?, Data, Data) {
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
            var syncGeometryJSON = PreviewRenderOutput.emptyJSONArray
            var selectionModelJSON = PreviewRenderOutput.emptyJSONArray
            if payload.sceneOnly == true {
                if let rawObj = try? JSONSerialization.jsonObject(with: outputData) as? [String: Any],
                   let sceneObj = rawObj["scene"],
                   JSONSerialization.isValidJSONObject(sceneObj) {
                    sceneData = try? JSONSerialization.data(withJSONObject: sceneObj)
                }
            } else {
                syncGeometryJSON = RawJSONExtractor.extractValue(forKey: "syncGeometry", in: outputData)
                    ?? PreviewRenderOutput.emptyJSONArray
                selectionModelJSON = RawJSONExtractor.extractValue(forKey: "selectionModel", in: outputData)
                    ?? PreviewRenderOutput.emptyJSONArray
            }
            return (decoded, sceneData, syncGeometryJSON, selectionModelJSON)
        } catch {
            let raw = String(data: outputData, encoding: .utf8)?.prefix(300) ?? ""
            throw PreviewRenderError.renderFailed("Invalid preview output: \(raw)")
        }
    }
}
