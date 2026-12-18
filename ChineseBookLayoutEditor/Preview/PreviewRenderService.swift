import AppKit
import Foundation
import os
import PDFKit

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
    let text: String?
    let x: Double
    let y: Double
    let size: Double
    let scaleX: Double?
    let file: String?
    let line: Int?
    let charIndex: Int?
    let from: Int?
    let to: Int?

    init(
        pageIndex: Int,
        text: String? = nil,
        x: Double,
        y: Double,
        size: Double,
        scaleX: Double?,
        file: String?,
        line: Int?,
        charIndex: Int?,
        from: Int? = nil,
        to: Int? = nil
    ) {
        self.pageIndex = pageIndex
        self.text = text
        self.x = x
        self.y = y
        self.size = size
        self.scaleX = scaleX
        self.file = file
        self.line = line
        self.charIndex = charIndex
        self.from = from
        self.to = to
    }
}

struct PreviewSyncTarget: Codable, Hashable, Sendable {
    let file: String?
    let line: Int
    let charIndex: Int?
    let from: Int?
    let to: Int?

    init(
        file: String?,
        line: Int,
        charIndex: Int?,
        from: Int? = nil,
        to: Int? = nil
    ) {
        self.file = file
        self.line = line
        self.charIndex = charIndex
        self.from = from
        self.to = to
    }
}

struct PreviewHighlightRequest: Equatable, Sendable {
    let id = UUID()
    let targets: [PreviewSyncTarget]
    let sourceRange: NSRange?
    let activeFile: String?
    let showOverlay: Bool

    init(
        targets: [PreviewSyncTarget] = [],
        sourceRange: NSRange? = nil,
        activeFile: String?,
        showOverlay: Bool
    ) {
        self.targets = targets
        self.sourceRange = sourceRange
        self.activeFile = activeFile
        self.showOverlay = showOverlay
    }
}

struct PreviewRenderOutput: Sendable {
    let pageMetrics: [PreviewPageMetric]
    let renderDurationMs: Double
    let inspectorItems: [GlyphInspectorItem]
    let problems: [CtexProblem]
    let syncGeometryJSON: Data
    let pdfURL: URL?
    let pageKeys: [String]
    let dirtyPageIndices: [Int]
    let deltaPDFData: Data?

    static let emptyJSONArray = Data("[]".utf8)

    /// Decodes `syncGeometryJSON` on demand.
    var syncGeometry: [PreviewSyncGeometryItem] {
        (try? JSONDecoder().decode([PreviewSyncGeometryItem].self, from: syncGeometryJSON)) ?? []
    }

    init(
        pageMetrics: [PreviewPageMetric] = [],
        renderDurationMs: Double = 0,
        inspectorItems: [GlyphInspectorItem] = [],
        problems: [CtexProblem] = [],
        syncGeometryJSON: Data = PreviewRenderOutput.emptyJSONArray,
        pdfURL: URL? = nil,
        pageKeys: [String] = [],
        dirtyPageIndices: [Int] = [],
        deltaPDFData: Data? = nil
    ) {
        self.pageMetrics = pageMetrics
        self.renderDurationMs = renderDurationMs
        self.inspectorItems = inspectorItems
        self.problems = problems
        self.syncGeometryJSON = syncGeometryJSON
        self.pdfURL = pdfURL
        self.pageKeys = pageKeys
        self.dirtyPageIndices = dirtyPageIndices
        self.deltaPDFData = deltaPDFData
    }
}

/// Scans top-level JSON object keys on raw UTF-8 bytes so large payloads like
/// `scene` and `syncGeometry` can be forwarded without decoding intermediate Swift structs.
enum RawJSONExtractor {
    static func extractValue(forKey targetKey: String, in data: Data) -> Data? {
        let keyBytes = Array(targetKey.utf8)
        return data.withUnsafeBytes { rawBuffer -> Data? in
            guard let base = rawBuffer.bindMemory(to: UInt8.self).baseAddress else { return nil }
            var scanner = JSONByteScanner(base: base, count: rawBuffer.count)
            return scanner.extractValue(forKeyBytes: keyBytes)
        }
    }

    private struct JSONByteScanner {
        let base: UnsafePointer<UInt8>
        let count: Int
        var index: Int = 0

        mutating func skipWhitespace() {
            while index < count {
                switch base[index] {
                case 0x20, 0x09, 0x0A, 0x0D:
                    index += 1
                default:
                    return
                }
            }
        }

        mutating func scanString() -> (start: Int, end: Int)? {
            guard index < count, base[index] == 0x22 else { return nil } // "
            index += 1
            let contentStart = index
            while index < count {
                let b = base[index]
                if b == 0x5C { // \
                    index += 2
                    continue
                }
                if b == 0x22 { // "
                    let contentEnd = index
                    index += 1
                    return (contentStart, contentEnd)
                }
                index += 1
            }
            return nil
        }

        mutating func scanValue() -> (start: Int, end: Int)? {
            skipWhitespace()
            guard index < count else { return nil }
            let start = index
            let first = base[index]
            if first == 0x7B || first == 0x5B { // { or [
                var depth = 0
                while index < count {
                    let b = base[index]
                    if b == 0x22 {
                        guard scanString() != nil else { return nil }
                        continue
                    }
                    if b == 0x7B || b == 0x5B {
                        depth += 1
                    } else if b == 0x7D || b == 0x5D {
                        depth -= 1
                        if depth == 0 {
                            index += 1
                            return (start, index)
                        }
                    }
                    index += 1
                }
                return nil
            } else if first == 0x22 { // "
                guard scanString() != nil else { return nil }
                return (start, index)
            } else {
                while index < count {
                    let b = base[index]
                    if b == 0x2C || b == 0x7D || b == 0x5D || b == 0x20 || b == 0x09 || b == 0x0A || b == 0x0D {
                        break
                    }
                    index += 1
                }
                return index > start ? (start, index) : nil
            }
        }

        func matches(range: (start: Int, end: Int), bytes: [UInt8]) -> Bool {
            let len = range.end - range.start
            guard len == bytes.count else { return false }
            for offset in 0..<len where base[range.start + offset] != bytes[offset] {
                return false
            }
            return true
        }

        func isNullLiteral(_ range: (start: Int, end: Int)) -> Bool {
            range.end - range.start == 4
                && base[range.start] == 0x6E     // n
                && base[range.start + 1] == 0x75 // u
                && base[range.start + 2] == 0x6C // l
                && base[range.start + 3] == 0x6C // l
        }

        mutating func extractValue(forKeyBytes keyBytes: [UInt8]) -> Data? {
            skipWhitespace()
            guard index < count, base[index] == 0x7B else { return nil } // {
            index += 1

            while index < count {
                skipWhitespace()
                if index < count, base[index] == 0x7D { return nil } // }
                guard let keyRange = scanString() else { return nil }
                let isMatch = matches(range: keyRange, bytes: keyBytes)

                skipWhitespace()
                guard index < count, base[index] == 0x3A else { return nil } // :
                index += 1

                guard let valueRange = scanValue() else { return nil }
                if isMatch {
                    if isNullLiteral(valueRange) { return nil }
                    return Data(bytes: base.advanced(by: valueRange.start), count: valueRange.end - valueRange.start)
                }

                skipWhitespace()
                guard index < count, base[index] == 0x2C else { return nil } // ,
                index += 1
            }
            return nil
        }
    }
}

enum PreviewRenderError: LocalizedError {
    case engineNotFound
    case renderFailed(String)
    case engineFailed(message: String, problems: [CtexProblem])

    var errorDescription: String? {
        switch self {
        case .engineNotFound:
            "Could not locate the Woodblock JS engine bundle."
        case .renderFailed(let message), .engineFailed(let message, _):
            message
        }
    }
}

protocol PreviewRenderService: Sendable {
    func renderPDFPreview(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String],
        outputURL: URL
    ) async throws -> PreviewRenderOutput

    func renderPDFPreview(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String],
        knownPageKeys: Set<String>,
        outputURL: URL
    ) async throws -> PreviewRenderOutput
}

extension PreviewRenderService {
    func renderPDFPreview(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions,
        fileOverrides: [URL: String],
        knownPageKeys: Set<String>,
        outputURL: URL
    ) async throws -> PreviewRenderOutput {
        try await renderPDFPreview(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: debugOptions,
            fileOverrides: fileOverrides,
            outputURL: outputURL
        )
    }
}

struct NodePreviewRenderService: PreviewRenderService {
    private struct RenderInputPayload: Encodable {
        let hasProjectRoot: Bool
        let entryPath: String
        let activePath: String
        let activeText: String
        let sceneOnly: Bool
        let pdfPreview: Bool?
        let debugOptions: PreviewDebugOptions?
        let knownPageKeys: [String]?

        init(
            hasProjectRoot: Bool,
            entryPath: String,
            activePath: String,
            activeText: String,
            sceneOnly: Bool,
            pdfPreview: Bool? = nil,
            debugOptions: PreviewDebugOptions?,
            knownPageKeys: [String]? = nil
        ) {
            self.hasProjectRoot = hasProjectRoot
            self.entryPath = entryPath
            self.activePath = activePath
            self.activeText = activeText
            self.sceneOnly = sceneOnly
            self.pdfPreview = pdfPreview
            self.debugOptions = debugOptions
            self.knownPageKeys = knownPageKeys
        }
    }

    private struct RenderOutputPayload: Decodable {
        struct RawPageMetric: Decodable {
            let index: Int
            let width: Double
            let height: Double
            let hasDebugOverlay: Bool?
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
            let from: Int?
            let to: Int?
        }

        let pageMetrics: [RawPageMetric]?
        let pageKeys: [String]?
        let dirtyPageIndices: [Int]?
        let inspectorItems: [RawInspectorItem]?
        let problems: [CtexDiagnosticsService.RawEngineProblem]?
        let error: String?
    }

    func renderPDFPreview(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions = PreviewDebugOptions(),
        fileOverrides: [URL: String] = [:],
        outputURL: URL
    ) async throws -> PreviewRenderOutput {
        try await renderPDFPreview(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            projectRoot: projectRoot,
            debugOptions: debugOptions,
            fileOverrides: fileOverrides,
            knownPageKeys: [],
            outputURL: outputURL
        )
    }

    func renderPDFPreview(
        ctexSource: String,
        activeFileURL: URL?,
        projectRoot: URL?,
        debugOptions: PreviewDebugOptions = PreviewDebugOptions(),
        fileOverrides: [URL: String] = [:],
        knownPageKeys: Set<String>,
        outputURL: URL
    ) async throws -> PreviewRenderOutput {
        let startTime = CFAbsoluteTimeGetCurrent()

        if let directPDF = try renderDirectAssetPDFIfApplicable(
            ctexSource: ctexSource,
            activeFileURL: activeFileURL,
            outputURL: outputURL,
            startTime: startTime
        ) {
            return directPDF
        }

        let engineRoot = CtexDiagnosticsService.resolveEngineRootURL()
        guard NativeRenderWorkerClient.isAvailable(engineRoot: engineRoot) else {
            throw NativeRenderWorkerError.workerBinaryNotFound(engineRoot?.path ?? "Woodblock.app/Contents/Helpers")
        }

        let (relActive, entryPath) = resolveEntryPath(activeFileURL: activeFileURL, projectRoot: projectRoot)
        let payload = RenderInputPayload(
            hasProjectRoot: projectRoot != nil,
            entryPath: entryPath,
            activePath: relActive,
            activeText: ctexSource,
            sceneOnly: false,
            pdfPreview: true,
            debugOptions: debugOptions.enabled ? debugOptions : nil,
            knownPageKeys: knownPageKeys.isEmpty ? nil : Array(knownPageKeys)
        )

        let (decoded, rawSceneData, syncGeometryJSON) = try await runJSRender(
            projectRoot: projectRoot,
            engineRoot: engineRoot,
            payload: payload,
            fileOverrides: fileOverrides
        )

        let mergedProblems = CtexDiagnosticsService.mergeEngineProblems(
            decoded.problems ?? [],
            activeText: ctexSource,
            fileURL: activeFileURL,
            projectRootURL: projectRoot,
            fileOverrides: fileOverrides
        )

        if let errorMessage = decoded.error, !errorMessage.isEmpty {
            throw PreviewRenderError.engineFailed(message: errorMessage, problems: mergedProblems)
        }
        guard let sceneData = rawSceneData else {
            throw PreviewRenderError.renderFailed("Scene payload missing for PDF preview.")
        }

        let pageKeys = decoded.pageKeys ?? []
        let dirtyIndices = decoded.dirtyPageIndices ?? Array(0..<pageKeys.count)
        let deltaPDFData: Data?
        let returnedPDFURL: URL?

        if dirtyIndices.isEmpty && !pageKeys.isEmpty {
            deltaPDFData = nil
            returnedPDFURL = nil
        } else {
            let resolvedFonts = try resolveFontsForScene(
                sceneData: sceneData,
                projectRoot: projectRoot,
                engineRoot: engineRoot
            )
            try await NativeRenderWorkerClient.shared.exportPDF(
                sceneData: sceneData,
                fonts: resolvedFonts,
                outputURL: outputURL,
                preview: true,
                engineRoot: engineRoot
            )
            deltaPDFData = try Data(contentsOf: outputURL)
            if knownPageKeys.isEmpty {
                returnedPDFURL = outputURL
            } else {
                try? FileManager.default.removeItem(at: outputURL)
                returnedPDFURL = nil
            }
        }

        let metrics = (decoded.pageMetrics ?? []).map {
            PreviewPageMetric(
                index: $0.index,
                width: $0.width,
                height: $0.height,
                hasDebugOverlay: $0.hasDebugOverlay ?? false
            )
        }
        return PreviewRenderOutput(
            pageMetrics: metrics,
            renderDurationMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0,
            inspectorItems: Self.mapInspectorItems(decoded.inspectorItems),
            problems: mergedProblems,
            syncGeometryJSON: syncGeometryJSON,
            pdfURL: returnedPDFURL,
            pageKeys: pageKeys,
            dirtyPageIndices: dirtyIndices,
            deltaPDFData: deltaPDFData
        )
    }

    private func renderDirectAssetPDFIfApplicable(
        ctexSource: String,
        activeFileURL: URL?,
        outputURL: URL,
        startTime: CFAbsoluteTime
    ) throws -> PreviewRenderOutput? {
        guard let fileURL = activeFileURL else { return nil }
        let ext = fileURL.pathExtension.lowercased()
        if CtexDocumentState.rasterImageExtensions.contains(ext) {
            guard let image = NSImage(contentsOf: fileURL), let page = PDFPage(image: image) else {
                throw PreviewRenderError.renderFailed("Could not open image \(fileURL.lastPathComponent) for PDF preview.")
            }
            let pdf = PDFDocument()
            pdf.insert(page, at: 0)
            guard pdf.write(to: outputURL) else {
                throw PreviewRenderError.renderFailed("Could not write temporary PDF for \(fileURL.lastPathComponent).")
            }
            let bounds = page.bounds(for: .mediaBox)
            let metric = PreviewPageMetric(index: 0, width: Double(bounds.width), height: Double(bounds.height))
            return PreviewRenderOutput(
                pageMetrics: [metric],
                renderDurationMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0,
                pdfURL: outputURL
            )
        }
        if ext == "svg" {
            guard let data = ctexSource.data(using: .utf8),
                  let image = NSImage(data: data),
                  let page = PDFPage(image: image) else {
                return PreviewRenderOutput(renderDurationMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0)
            }
            let pdf = PDFDocument()
            pdf.insert(page, at: 0)
            guard pdf.write(to: outputURL) else {
                throw PreviewRenderError.renderFailed("Could not write temporary PDF for \(fileURL.lastPathComponent).")
            }
            let bounds = page.bounds(for: .mediaBox)
            let metric = PreviewPageMetric(index: 0, width: Double(bounds.width), height: Double(bounds.height))
            return PreviewRenderOutput(
                pageMetrics: [metric],
                renderDurationMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0,
                pdfURL: outputURL
            )
        }
        if ext != "ctex" {
            return PreviewRenderOutput(renderDurationMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0)
        }
        return nil
    }

    private static func mapInspectorItems(_ rawItems: [RenderOutputPayload.RawInspectorItem]?) -> [GlyphInspectorItem] {
        (rawItems ?? []).map { raw in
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
                charIndex: raw.charIndex,
                from: raw.from,
                to: raw.to
            )
        }
    }

    private func relativePath(for fileURL: URL?, root: URL?) -> String? {
        ProjectFileService.displayRelativePath(of: fileURL, from: root)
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

        let (relActive, entryPath) = resolveEntryPath(activeFileURL: activeFileURL, projectRoot: projectRoot)

        let entryText: String
        if entryPath == relActive {
            entryText = ctexSource
        } else if let projectRoot {
            let entryURL = projectRoot.appendingPathComponent(entryPath)
            let entryOverride = fileOverrides[ProjectFileService.canonicalURL(entryURL)]
            entryText = entryOverride ?? (try? String(contentsOf: entryURL, encoding: .utf8)) ?? ctexSource
        } else {
            entryText = ctexSource
        }

        // PDF export always renders the project entry (main.ctex when present)
        let payload = RenderInputPayload(
            hasProjectRoot: projectRoot != nil,
            entryPath: entryPath,
            activePath: entryPath,
            activeText: entryText,
            sceneOnly: true,
            debugOptions: nil
        )

        let (decoded, rawSceneData, _) = try await runJSRender(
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
            preview: false,
            engineRoot: engineRoot
        )
    }

    private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "PreviewRenderService")

    private struct SceneFontHeader: Decodable {
        let fonts: [String]?
        let fontDefinitions: [String: FontDefinitionInput]?
    }

    private func resolveFontsForScene(
        sceneData: Data,
        projectRoot: URL?,
        engineRoot: URL?
    ) throws -> [String: ResolvedFontSpec] {
        let header: SceneFontHeader
        do {
            header = try JSONDecoder().decode(SceneFontHeader.self, from: sceneData)
        } catch {
            throw PreviewRenderError.renderFailed("Invalid scene object: \(error.localizedDescription)")
        }
        let (resolved, warnings) = try NativeFontCatalog.shared.resolve(
            names: header.fonts ?? [],
            definitions: header.fontDefinitions,
            projectRoot: projectRoot,
            engineRoot: engineRoot
        )
        for warning in warnings {
            Self.logger.warning("Font catalog warning: \(String(describing: warning), privacy: .public)")
        }
        return resolved
    }

    private func resolveEntryPath(activeFileURL: URL?, projectRoot: URL?) -> (relActive: String, entryPath: String) {
        let relActive = relativePath(for: activeFileURL, root: projectRoot) ?? "main.ctex"
        if let root = projectRoot,
           FileManager.default.fileExists(atPath: root.appendingPathComponent("main.ctex").path) {
            return (relActive, "main.ctex")
        }
        return (relActive, relActive)
    }

    private func encodeRenderPayload(_ payload: RenderInputPayload) throws -> String {
        let inputData = try JSONEncoder().encode(payload)
        guard let payloadJSON = String(data: inputData, encoding: .utf8) else {
            throw PreviewRenderError.renderFailed("Failed to encode render payload.")
        }
        return payloadJSON
    }

    private func decodeRenderOutput(_ outputData: Data) throws -> RenderOutputPayload {
        do {
            return try JSONDecoder().decode(RenderOutputPayload.self, from: outputData)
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
    ) async throws -> (RenderOutputPayload, Data?, Data) {
        let payloadJSON = try encodeRenderPayload(payload)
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

        let decoded = try decodeRenderOutput(outputData)
        let sceneData = RawJSONExtractor.extractValue(forKey: "scene", in: outputData)
        let syncGeometryJSON: Data
        if payload.pdfPreview == true {
            syncGeometryJSON = RawJSONExtractor.extractValue(forKey: "syncGeometry", in: outputData)
                ?? PreviewRenderOutput.emptyJSONArray
        } else {
            syncGeometryJSON = PreviewRenderOutput.emptyJSONArray
        }
        return (decoded, sceneData, syncGeometryJSON)
    }
}
