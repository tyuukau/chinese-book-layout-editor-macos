import CoreText
import CryptoKit
import Darwin
import Foundation
@preconcurrency import JavaScriptCore
import os

struct FontSetupFontInfo: Encodable, Sendable {
    let postscriptName: String
    let chineseName: String
    let englishName: String
}

struct FontSetupUpsertResult: Decodable, Equatable, Sendable {
    let nextText: String
    let alias: String
    let aliasFrom: Int
    let aliasTo: Int
    let createdBlock: Bool
}

enum WoodblockJSEngineError: LocalizedError {
    case bundleNotFound
    case contextInitializationFailed(String)
    case jsException(String)
    case invalidResult

    var errorDescription: String? {
        switch self {
        case .bundleNotFound:
            "Woodblock JS engine bundle (woodblock-engine.js) was not found."
        case .contextInitializationFailed(let detail):
            "Failed to initialize JavaScriptCore engine: \(detail)"
        case .jsException(let message):
            message
        case .invalidResult:
            "JavaScriptCore engine returned an empty or invalid response."
        }
    }
}

/// In-process JavaScriptCore runner for the bundled `woodblock-engine.js`.
/// Replaces all Node.js subprocesses for live preview, scene generation, and diagnostics.
actor WoodblockJSEngine {
    static let shared = WoodblockJSEngine()

    private var vm: JSVirtualMachine?
    private var context: JSContext?
    private var isExecuting = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var pendingGCTask: Task<Void, Never>?

    private func acquireGate() async {
        pendingGCTask?.cancel()
        pendingGCTask = nil
        if !isExecuting {
            isExecuting = true
            return
        }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    private func releaseGate() {
        if !waiters.isEmpty {
            let next = waiters.removeFirst()
            next.resume()
        } else {
            isExecuting = false
        }
    }

    /// Schedules a deferred `JSGarbageCollect` after renders pause so instant re-renders
    /// incur zero GC latency while stale AST/scene/SVG/JSON garbage is still reclaimed.
    private func scheduleDeferredGC(delayMs: UInt64 = 1500) {
        pendingGCTask?.cancel()
        pendingGCTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
            guard !Task.isCancelled, let self else { return }
            await self.collectGarbageIfIdle()
        }
    }

    private func collectGarbageIfIdle() async {
        guard !isExecuting, let ctx = context else { return }
        isExecuting = true
        defer { releaseGate() }
        autoreleasepool {
            JSGarbageCollect(ctx.jsGlobalContextRef)
        }
        // Return empty freed libmalloc pages from peak render allocations back to macOS.
        Darwin.malloc_zone_pressure_relief(nil, 0)
    }

    private func withSerializedJS<T>(_ body: (JSContext) throws -> T) async throws -> T {
        await acquireGate()
        defer { releaseGate() }
        let ctx = try ensureContext()
        var jsException: String?
        ctx.exceptionHandler = { _, exception in
            jsException = exception?.toString() ?? "Unknown JavaScript exception"
        }
        defer { ctx.exceptionHandler = nil }
        let result = try body(ctx)
        if let err = jsException {
            throw WoodblockJSEngineError.jsException(err)
        }
        return result
    }

    private static let minimalURLShim = """
    if (typeof globalThis.URL === "undefined") {
      globalThis.URL = class URL {
        constructor(input, base) {
          const s = String(input ?? "");
          if (/^[a-zA-Z][a-zA-Z0-9+.-]*:/.test(s) || !base) {
            this.href = s;
          } else {
            const b = String(base).replace(/[^/]*$/, "");
            this.href = b + s;
          }
        }
        toString() { return this.href; }
      };
    }
    """

    static func resolveBundleURL() -> URL? {
        if let bundled = Bundle.main.url(forResource: "woodblock-engine", withExtension: "js") {
            return bundled
        }
        // Fallback to source tree during unit tests
        let sourceBundle = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Preview
            .deletingLastPathComponent() // ChineseBookLayoutEditor
            .appendingPathComponent("Resources/woodblock-engine.js")
        if FileManager.default.fileExists(atPath: sourceBundle.path) {
            return sourceBundle
        }
        return nil
    }

    private func ensureContext() throws -> JSContext {
        if let existing = context {
            return existing
        }
        guard let bundleURL = Self.resolveBundleURL() else {
            throw WoodblockJSEngineError.bundleNotFound
        }
        let source = try String(contentsOf: bundleURL, encoding: .utf8)

        guard let virtualMachine = JSVirtualMachine(),
              let ctx = JSContext(virtualMachine: virtualMachine) else {
            throw WoodblockJSEngineError.contextInitializationFailed("Failed to create JavaScriptCore context.")
        }
        var initException: String?
        ctx.exceptionHandler = { _, exception in
            initException = exception?.toString() ?? "Unknown JavaScript exception"
        }
        defer { ctx.exceptionHandler = nil }

        ctx.evaluateScript(Self.minimalURLShim)
        if let err = initException {
            throw WoodblockJSEngineError.contextInitializationFailed(err)
        }

        ctx.evaluateScript(source, withSourceURL: bundleURL)
        if let err = initException {
            throw WoodblockJSEngineError.contextInitializationFailed(err)
        }

        guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
              !engineObj.isUndefined else {
            throw WoodblockJSEngineError.contextInitializationFailed("Global WoodblockEngine object was not defined.")
        }

        self.vm = virtualMachine
        self.context = ctx
        return ctx
    }

    func render(
        payloadJSON: String,
        projectRoot: URL?,
        engineRoot: URL?,
        fileOverrides: [URL: String] = [:]
    ) async throws -> Data {
        try await invoke(
            method: "render",
            payloadJSON: payloadJSON,
            projectRoot: projectRoot,
            engineRoot: engineRoot,
            fileOverrides: fileOverrides,
            streamDirectory: nil
        ).data
    }

    func renderStreamed(
        payloadJSON: String,
        projectRoot: URL?,
        engineRoot: URL?,
        fileOverrides: [URL: String] = [:],
        outputDirectory: URL
    ) async throws -> (data: Data, baseSVGsDigest: Data) {
        let result = try await invoke(
            method: "render",
            payloadJSON: payloadJSON,
            projectRoot: projectRoot,
            engineRoot: engineRoot,
            fileOverrides: fileOverrides,
            streamDirectory: outputDirectory
        )
        return (result.data, result.baseSVGsDigest ?? Data())
    }

    func diagnose(
        payloadJSON: String,
        projectRoot: URL?,
        fileOverrides: [URL: String] = [:]
    ) async throws -> Data {
        try await invoke(
            method: "diagnose",
            payloadJSON: payloadJSON,
            projectRoot: projectRoot,
            engineRoot: nil,
            fileOverrides: fileOverrides,
            streamDirectory: nil
        ).data
    }

    func findPreviewTargets(
        docText: String,
        from: Int,
        to: Int,
        activeFile: String?
    ) async throws -> [PreviewSyncTarget] {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("findPreviewTargets"),
                  !fn.isUndefined else {
                return []
            }
            let result = fn.call(withArguments: [docText, from, to, activeFile ?? ""])
            guard let json = result?.toString(),
                  let data = json.data(using: .utf8),
                  let targets = try? JSONDecoder().decode([PreviewSyncTarget].self, from: data) else {
                return []
            }
            return targets
        }
    }

    private static func nonNullString(from value: JSValue?) -> String? {
        guard let value, !value.isNull, !value.isUndefined else { return nil }
        return value.toString()
    }

    func findSourceRange(
        docText: String,
        sources: [PreviewSyncTarget]
    ) async throws -> NSRange? {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("findSourceRange"),
                  !fn.isUndefined else {
                return nil
            }
            let encoded = try JSONEncoder().encode(sources)
            let sourcesJSON = String(data: encoded, encoding: .utf8) ?? "[]"
            let result = fn.call(withArguments: [docText, sourcesJSON])
            guard let json = Self.nonNullString(from: result),
                  let data = json.data(using: .utf8) else {
                return nil
            }
            struct RawRange: Decodable {
                let from: Int
                let to: Int
            }
            guard let decoded = try? JSONDecoder().decode(RawRange.self, from: data),
                  decoded.from >= 0,
                  decoded.to >= decoded.from else {
                return nil
            }
            return NSRange(location: decoded.from, length: decoded.to - decoded.from)
        }
    }

    func formatPreviewSelection(
        entries: [PreviewSelectionEntry],
        startIndex: Int,
        startOffset: Int,
        endIndex: Int,
        endOffset: Int
    ) async throws -> String {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("formatPreviewSelection"),
                  !fn.isUndefined else {
                return ""
            }
            let encoded = try JSONEncoder().encode(entries)
            let entriesJSON = String(data: encoded, encoding: .utf8) ?? "[]"
            let result = fn.call(withArguments: [entriesJSON, startIndex, startOffset, endIndex, endOffset])
            return Self.nonNullString(from: result) ?? ""
        }
    }

    func upsertFontSetupEntry(
        sourceText: String,
        fontInfo: FontSetupFontInfo
    ) async throws -> FontSetupUpsertResult {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("upsertFontSetupEntry"),
                  !fn.isUndefined else {
                throw WoodblockJSEngineError.contextInitializationFailed("Missing WoodblockEngine.upsertFontSetupEntry")
            }
            let encoded = try JSONEncoder().encode(fontInfo)
            let fontInfoJSON = String(data: encoded, encoding: .utf8) ?? "{}"
            let result = fn.call(withArguments: [sourceText, fontInfoJSON])
            guard let json = result?.toString(),
                  let data = json.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(FontSetupUpsertResult.self, from: data) else {
                throw WoodblockJSEngineError.invalidResult
            }
            return decoded
        }
    }

    func configuredInstalledFonts(in sourceText: String) async throws -> [String: String] {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("getConfiguredInstalledFonts"),
                  !fn.isUndefined else {
                return [:]
            }
            let result = fn.call(withArguments: [sourceText])
            guard let json = result?.toString(),
                  let data = json.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([String: String].self, from: data) else {
                return [:]
            }
            return decoded
        }
    }

    func hasFontSetupBlock(in sourceText: String) async throws -> Bool {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("hasFontSetupBlock"),
                  !fn.isUndefined else {
                return false
            }
            return fn.call(withArguments: [sourceText])?.toBool() ?? false
        }
    }

    func completions(
        docText: String,
        pos: Int,
        explicit: Bool = false,
        extraSources: [String] = [],
        projectFiles: [String] = []
    ) async throws -> CtexCompletionResult? {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("getCompletions"),
                  !fn.isUndefined else {
                return nil
            }
            let extraJSON = (try? JSONEncoder().encode(extraSources)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
            let filesJSON = (try? JSONEncoder().encode(projectFiles)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
            let result = fn.call(withArguments: [docText, pos, explicit, extraJSON, filesJSON])
            guard let json = Self.nonNullString(from: result),
                  let data = json.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(CtexCompletionResult.self, from: data),
                  !decoded.items.isEmpty else {
                return nil
            }
            return decoded
        }
    }

    func hoverInfo(
        docText: String,
        pos: Int,
        extraSources: [String] = []
    ) async throws -> CtexHoverInfo? {
        try await withSerializedJS { ctx in
            guard let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                  let fn = engineObj.objectForKeyedSubscript("getHoverInfo"),
                  !fn.isUndefined else {
                return nil
            }
            let extraJSON = (try? JSONEncoder().encode(extraSources)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
            let result = fn.call(withArguments: [docText, pos, extraJSON])
            guard let json = Self.nonNullString(from: result),
                  let data = json.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(CtexHoverInfo.self, from: data) else {
                return nil
            }
            return decoded
        }
    }

    private func invoke(
        method: String,
        payloadJSON: String,
        projectRoot: URL?,
        engineRoot: URL?,
        fileOverrides: [URL: String] = [:],
        streamDirectory: URL? = nil
    ) async throws -> (data: Data, baseSVGsDigest: Data?) {
        await acquireGate()
        defer { releaseGate() }

        let ctx = try ensureContext()
        defer { ctx.exceptionHandler = nil }

        let normalizedRoot = projectRoot?.resolvingSymlinksInPath().standardizedFileURL
        let resolvedEngineRoot = engineRoot ?? CtexDiagnosticsService.resolveEngineRootURL()
        let canonicalOverrides: [URL: String] = Dictionary(
            uniqueKeysWithValues: fileOverrides.map { (ProjectFileService.canonicalURL($0.key), $0.value) }
        )

        if let streamDirectory {
            try FileManager.default.createDirectory(at: streamDirectory, withIntermediateDirectories: true)
        }
        let svgHasherBox: OSAllocatedUnfairLock<SHA256>? = streamDirectory != nil
            ? OSAllocatedUnfairLock(initialState: SHA256())
            : nil

        let resultData: Data = try await withCheckedThrowingContinuation { continuation in
            let resumed = OSAllocatedUnfairLock(initialState: false)
            let resumeOnce: @Sendable (Result<Data, Error>) -> Void = { result in
                let shouldResume = resumed.withLock { alreadyResumed -> Bool in
                    if alreadyResumed { return false }
                    alreadyResumed = true
                    return true
                }
                guard shouldResume else { return }
                continuation.resume(with: result)
            }

            ctx.exceptionHandler = { _, exception in
                let msg = exception?.toString() ?? "Unknown JavaScript exception"
                resumeOnce(.failure(WoodblockJSEngineError.jsException(msg)))
            }

            let onSuccessBlock: @convention(block) (String) -> Void = { jsonString in
                autoreleasepool {
                    if let data = jsonString.data(using: .utf8) {
                        resumeOnce(.success(data))
                    } else {
                        resumeOnce(.failure(WoodblockJSEngineError.invalidResult))
                    }
                }
            }

            let onErrorBlock: @convention(block) (String) -> Void = { errorMessage in
                resumeOnce(.failure(WoodblockJSEngineError.jsException(errorMessage)))
            }

            autoreleasepool {
                guard let host = JSValue(newObjectIn: ctx),
                      let engineObj = ctx.objectForKeyedSubscript("WoodblockEngine"),
                      let fn = engineObj.objectForKeyedSubscript(method),
                      !fn.isUndefined,
                      let onSuccessVal = JSValue(object: onSuccessBlock as Any, in: ctx),
                      let onErrorVal = JSValue(object: onErrorBlock as Any, in: ctx) else {
                    resumeOnce(.failure(WoodblockJSEngineError.contextInitializationFailed("Missing WoodblockEngine.\(method)")))
                    return
                }

                let readFileBlock = Self.makeReadFileBlock(
                    normalizedRoot: normalizedRoot,
                    canonicalOverrides: canonicalOverrides
                )
                let computeBoundsBlock = Self.makeComputeBoundsBlock(
                    normalizedRoot: normalizedRoot,
                    resolvedEngineRoot: resolvedEngineRoot
                )
                let checkMissingGlyphsBlock = Self.makeCheckMissingGlyphsBlock(
                    normalizedRoot: normalizedRoot,
                    resolvedEngineRoot: resolvedEngineRoot
                )
                host.setObject(readFileBlock as Any, forKeyedSubscript: "readFile" as NSString)
                host.setObject(computeBoundsBlock as Any, forKeyedSubscript: "computeBounds" as NSString)
                host.setObject(checkMissingGlyphsBlock as Any, forKeyedSubscript: "checkMissingGlyphs" as NSString)

                if let streamDirectory, let svgHasherBox {
                    let writeAssetBlock = Self.makeWriteAssetBlock(
                        streamDirectory: streamDirectory,
                        svgHasherBox: svgHasherBox
                    )
                    host.setObject(writeAssetBlock as Any, forKeyedSubscript: "writeRenderAsset" as NSString)
                }

                _ = fn.call(withArguments: [payloadJSON, host, onSuccessVal, onErrorVal])
            }
        }
        let digest = svgHasherBox?.withLock { Data($0.finalize()) }
        scheduleDeferredGC()
        return (resultData, digest)
    }

    private static func makeReadFileBlock(
        normalizedRoot: URL?,
        canonicalOverrides: [URL: String]
    ) -> @convention(block) (String) -> [String: Any] {
        { relPath in
            autoreleasepool {
                guard let root = normalizedRoot else {
                    return [
                        "ok": false,
                        "error": "Included file \"\(relPath)\" could not be loaded without a project folder."
                    ]
                }
                let candidate = root.appendingPathComponent(relPath).resolvingSymlinksInPath().standardizedFileURL
                let rootPrefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
                guard candidate.path.hasPrefix(rootPrefix) || candidate.path == root.path else {
                    return [
                        "ok": false,
                        "error": "Included file \"\(relPath)\" escapes the project folder."
                    ]
                }
                let canonicalCandidate = ProjectFileService.canonicalURL(candidate)
                if let overrideContent = canonicalOverrides[canonicalCandidate] {
                    return ["ok": true, "content": overrideContent]
                }
                do {
                    let content = try String(contentsOf: candidate, encoding: .utf8)
                    return ["ok": true, "content": content]
                } catch {
                    return [
                        "ok": false,
                        "error": "Included file \"\(relPath)\" was not found."
                    ]
                }
            }
        }
    }

    private static func makeComputeBoundsBlock(
        normalizedRoot: URL?,
        resolvedEngineRoot: URL?
    ) -> @convention(block) (String, String) -> String {
        { queriesJSON, fontDefsJSON in
            autoreleasepool {
                func encodeErrorJSON(_ message: String) -> String {
                    let payload: [String: Any] = [
                        "fonts": NSNull(),
                        "warnings": [],
                        "error": message
                    ]
                    if let data = try? JSONSerialization.data(withJSONObject: payload),
                       let str = String(data: data, encoding: .utf8) {
                        return str
                    }
                    return "{\"fonts\":null,\"warnings\":[]}"
                }

                guard let qData = queriesJSON.data(using: .utf8),
                      let queries = try? JSONDecoder().decode([FontBoundsQuery].self, from: qData) else {
                    return encodeErrorJSON("Invalid font bounds query payload.")
                }
                var fontDefs: [String: FontDefinitionInput]?
                if let fData = fontDefsJSON.data(using: .utf8),
                   fontDefsJSON != "null" {
                    fontDefs = try? JSONDecoder().decode([String: FontDefinitionInput].self, from: fData)
                }
                do {
                    let bounds = try NativeFontBoundsService.shared.computeBounds(
                        queries: queries,
                        fontDefinitions: fontDefs,
                        projectRoot: normalizedRoot,
                        engineRoot: resolvedEngineRoot
                    )
                    let encoded = try JSONEncoder().encode(bounds)
                    return String(data: encoded, encoding: .utf8) ?? encodeErrorJSON("Failed to encode font bounds response.")
                } catch {
                    return encodeErrorJSON(error.localizedDescription)
                }
            }
        }
    }

    private static func makeCheckMissingGlyphsBlock(
        normalizedRoot: URL?,
        resolvedEngineRoot: URL?
    ) -> @convention(block) (String, String) -> String {
        { queriesJSON, fontDefsJSON in
            autoreleasepool {
                guard let qData = queriesJSON.data(using: .utf8),
                      let queries = try? JSONDecoder().decode([String: String].self, from: qData),
                      !queries.isEmpty else {
                    return "{}"
                }
                var fontDefs: [String: FontDefinitionInput] = [:]
                if let fData = fontDefsJSON.data(using: .utf8),
                   fontDefsJSON != "null",
                   let decoded = try? JSONDecoder().decode([String: FontDefinitionInput].self, from: fData) {
                    fontDefs = decoded
                }

                var missingByFont: [String: String] = [:]
                for (name, chars) in queries {
                    guard let (ctFont, subScalars) = resolveFontForMissingGlyphCheck(
                        name: name,
                        fontDefs: fontDefs,
                        normalizedRoot: normalizedRoot,
                        resolvedEngineRoot: resolvedEngineRoot
                    ) else { continue }

                    let charSet = CTFontCopyCharacterSet(ctFont)
                    var missingChars = ""
                    for ch in chars {
                        guard let scalar = ch.unicodeScalars.first else { continue }
                        if scalar.properties.isWhitespace
                            || scalar.properties.generalCategory == .control
                            || scalar.properties.generalCategory == .format {
                            continue
                        }
                        if CFCharacterSetIsLongCharacterMember(charSet, scalar.value) {
                            continue
                        }
                        if let targetScalar = subScalars[scalar],
                           CFCharacterSetIsLongCharacterMember(charSet, targetScalar.value) {
                            continue
                        }
                        missingChars.append(ch)
                    }
                    if !missingChars.isEmpty {
                        missingByFont[name] = missingChars
                    }
                }
                guard let outData = try? JSONEncoder().encode(missingByFont),
                      let outJSON = String(data: outData, encoding: .utf8) else {
                    return "{}"
                }
                return outJSON
            }
        }
    }

    private static func resolveFontForMissingGlyphCheck(
        name: String,
        fontDefs: [String: FontDefinitionInput],
        normalizedRoot: URL?,
        resolvedEngineRoot: URL?
    ) -> (CTFont, [Unicode.Scalar: Unicode.Scalar])? {
        var subScalars: [Unicode.Scalar: Unicode.Scalar] = [:]

        if let def = fontDefs[name], let installedName = def.installed, !installedName.isEmpty {
            // Use strict matching so uninstalled fonts do not silently fall back to Helvetica.
            guard let ctFont = NativeFontCatalog.resolveInstalledCTFont(named: installedName, size: 16) else {
                return nil
            }
            if let rules = def.substitutions {
                for (src, dst) in rules {
                    if let s = src.unicodeScalars.first, let d = dst.unicodeScalars.first,
                       src.unicodeScalars.count == 1, dst.unicodeScalars.count == 1 {
                        subScalars[s] = d
                    }
                }
            }
            return (ctFont, subScalars)
        }

        if let (resolved, _) = try? NativeFontCatalog.shared.resolve(
            names: [name],
            definitions: fontDefs.isEmpty ? nil : fontDefs,
            projectRoot: normalizedRoot,
            engineRoot: resolvedEngineRoot
        ), let spec = resolved[name],
           let ctFont = NativeFontCatalog.shared.makeCTFont(
               at: URL(fileURLWithPath: spec.path),
               index: spec.index,
               size: 16
           ) {
            for (srcKey, dstVal) in spec.substitutions {
                if let srcCP = UInt32(srcKey), let s = Unicode.Scalar(srcCP),
                   let d = Unicode.Scalar(dstVal) {
                    subScalars[s] = d
                }
            }
            return (ctFont, subScalars)
        }

        return nil
    }

    private static func makeWriteAssetBlock(
        streamDirectory: URL,
        svgHasherBox: OSAllocatedUnfairLock<SHA256>
    ) -> @convention(block) (String, String) -> Bool {
        { filename, content in
            autoreleasepool {
                guard !filename.isEmpty,
                      !filename.contains("/"),
                      !filename.contains("\\"),
                      filename != ".",
                      filename != ".." else {
                    return false
                }
                let data = Data(content.utf8)
                if filename.hasPrefix("page-"), filename.hasSuffix(".svg") {
                    svgHasherBox.withLock { hasher in
                        hasher.update(data: data)
                        hasher.update(data: Data([0]))
                    }
                }
                do {
                    try data.write(to: streamDirectory.appendingPathComponent(filename), options: [])
                    return true
                } catch {
                    return false
                }
            }
        }
    }
}
