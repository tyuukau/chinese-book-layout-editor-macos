import CoreText
import CryptoKit
import Foundation

struct FontDefinitionInput: Decodable, Sendable {
    let file: String?
    let installed: String?
    let face: Int?
    let opticalCorrection: Bool?
    let substitutions: [String: String]?
}

struct ResolvedFontSpec: Encodable, Sendable {
    let path: String
    let index: Int
    let identity: String
    let opticalCorrection: Bool
    let substitutions: [String: Int]
}

struct FontCatalogWarning: Encodable, Sendable {
    let level: String
    let source: String
    let font: String
    let srcChar: String
    let targetChar: String
    let message: String
}

enum NativeFontCatalogError: LocalizedError {
    case invalidRegistration(String)
    case fontNotFound(String)
    case pathOutsideProject(String)
    case invalidFaceIndex(String, Int)
    case invalidSubstitution(String)

    var errorDescription: String? {
        switch self {
        case .invalidRegistration(let msg): msg
        case .fontNotFound(let msg): msg
        case .pathOutsideProject(let msg): msg
        case .invalidFaceIndex(let name, let index): "Font \"\(name)\": Font face index \(index) does not exist."
        case .invalidSubstitution(let msg): msg
        }
    }
}

/// Pure-Swift replacement for `server/font_catalog.py` & `server/font_sources.py`.
/// Resolves bundled, project-relative, and macOS installed fonts via CoreText + CryptoKit.
final class NativeFontCatalog: @unchecked Sendable {
    static let shared = NativeFontCatalog()

    private struct FileStamp: Equatable {
        let size: UInt64
        let modifiedTime: TimeInterval
    }

    private let lock = NSLock()
    private var digestCache: [String: (stamp: FileStamp, digest: String)] = [:]

    func resolve(
        names: [String],
        definitions: [String: FontDefinitionInput]?,
        projectRoot: URL?,
        engineRoot: URL?
    ) throws -> (fonts: [String: ResolvedFontSpec], warnings: [FontCatalogWarning]) {
        func bundledFontURL(_ fileName: String) -> URL? {
            if let bundled = Bundle.main.resourceURL?.appendingPathComponent("fonts/\(fileName)"),
               FileManager.default.fileExists(atPath: bundled.path) {
                return bundled
            }
            if let repoFont = engineRoot?.appendingPathComponent("assets/fonts/\(fileName)"),
               FileManager.default.fileExists(atPath: repoFont.path) {
                return repoFont
            }
            return nil
        }

        var bundledPaths: [String: URL] = [:]
        if let ouyang = bundledFontURL("ouyang.ttf") { bundledPaths["ouyang"] = ouyang }
        if let fangsong = bundledFontURL("fangsong.ttf") { bundledPaths["fangsong"] = fangsong }

        let defs = definitions ?? [:]
        var out: [String: ResolvedFontSpec] = [:]
        var warnings: [FontCatalogWarning] = []

        for name in names {
            var fontURL: URL
            var faceIndex = 0
            var opticalCorrection = true
            var validatedSubstitutions: [String: Int] = [:]

            if let reg = defs[name] {
                let hasFile = (reg.file?.isEmpty == false)
                let hasInstalled = (reg.installed?.isEmpty == false)
                guard hasFile != hasInstalled else {
                    throw NativeFontCatalogError.invalidRegistration("Font \"\(name)\" requires either file or installed.")
                }

                opticalCorrection = reg.opticalCorrection ?? true

                if let relFile = reg.file, !relFile.isEmpty {
                    let resolved = try resolveProjectFont(relPath: relFile, face: reg.face ?? 0, projectRoot: projectRoot, alias: name)
                    fontURL = resolved.url
                    faceIndex = resolved.index
                } else if let postScriptName = reg.installed, !postScriptName.isEmpty {
                    if reg.face != nil {
                        throw NativeFontCatalogError.invalidRegistration("Font \"\(name)\": Installed font selects its face by PostScript name.")
                    }
                    let resolved = try resolveInstalledFont(postScriptName: postScriptName, alias: name)
                    fontURL = resolved.url
                    faceIndex = resolved.index
                } else {
                    throw NativeFontCatalogError.invalidRegistration("Font \"\(name)\" requires either file or installed.")
                }

                let descriptors = fontDescriptors(at: fontURL)
                if !descriptors.isEmpty && (faceIndex < 0 || faceIndex >= descriptors.count) {
                    throw NativeFontCatalogError.invalidFaceIndex(name, faceIndex)
                }

                if let rules = reg.substitutions, !rules.isEmpty {
                    let ctFont = makeCTFont(at: fontURL, index: faceIndex, size: 16)
                    for (source, target) in rules {
                        guard source.unicodeScalars.count == 1,
                              target.unicodeScalars.count == 1,
                              let srcScalar = source.unicodeScalars.first,
                              let tgtScalar = target.unicodeScalars.first,
                              srcScalar != tgtScalar else {
                            throw NativeFontCatalogError.invalidSubstitution("Font \"\(name)\": Substitutions require distinct single Unicode characters.")
                        }
                        if let ctFont, !fontContainsScalar(ctFont, scalar: tgtScalar) {
                            warnings.append(FontCatalogWarning(
                                level: "warning",
                                source: "font",
                                font: name,
                                srcChar: source,
                                targetChar: target,
                                message: "Font \"\(name)\": Substitution \(source) → \(target): replacement missing from font"
                            ))
                            continue
                        }
                        validatedSubstitutions[String(srcScalar.value)] = Int(tgtScalar.value)
                    }
                }
            } else if let bundled = bundledPaths[name], FileManager.default.fileExists(atPath: bundled.path) {
                fontURL = bundled
            } else {
                throw NativeFontCatalogError.fontNotFound("Unknown font: \(name)")
            }

            let identity = try fontIdentity(for: fontURL, index: faceIndex)
            out[name] = ResolvedFontSpec(
                path: fontURL.standardizedFileURL.path,
                index: faceIndex,
                identity: identity,
                opticalCorrection: opticalCorrection,
                substitutions: validatedSubstitutions
            )
        }

        return (out, warnings)
    }

    func makeCTFont(at url: URL, index: Int, size: CGFloat) -> CTFont? {
        let descriptors = fontDescriptors(at: url)
        if descriptors.indices.contains(index) {
            return CTFontCreateWithFontDescriptor(descriptors[index], size, nil)
        }
        if let first = descriptors.first {
            return CTFontCreateWithFontDescriptor(first, size, nil)
        }
        return nil
    }

    func fontDescriptors(at url: URL) -> [CTFontDescriptor] {
        guard let cfArray = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) else {
            return []
        }
        return (cfArray as NSArray).compactMap { $0 as! CTFontDescriptor? }
    }

    func fontContainsScalar(_ font: CTFont, scalar: UnicodeScalar) -> Bool {
        var utf16 = Array(String(scalar).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        let mapped = CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count)
        return mapped && glyphs.first != 0
    }

    // MARK: - Private Resolution

    private func resolveProjectFont(
        relPath: String,
        face: Int,
        projectRoot: URL?,
        alias: String
    ) throws -> (url: URL, index: Int) {
        guard let projectRoot else {
            throw NativeFontCatalogError.fontNotFound("Font \"\(alias)\": Project folder is required to load \"\(relPath)\".")
        }
        let rootStd = projectRoot.standardizedFileURL
        let candidate = rootStd.appendingPathComponent(relPath).standardizedFileURL
        guard candidate.path == rootStd.path || candidate.path.hasPrefix(rootStd.path + "/") else {
            throw NativeFontCatalogError.pathOutsideProject("Font \"\(alias)\": Font path \"\(relPath)\" escapes project folder.")
        }
        guard FileManager.default.fileExists(atPath: candidate.path) else {
            throw NativeFontCatalogError.fontNotFound("Font \"\(alias)\": File \"\(relPath)\" does not exist.")
        }
        return (candidate, max(0, face))
    }

    private func resolveInstalledFont(postScriptName: String, alias: String) throws -> (url: URL, index: Int) {
        let descriptor = CTFontDescriptorCreateWithNameAndSize(postScriptName as CFString, 0)
        var resolvedURL = CTFontDescriptorCopyAttribute(descriptor, kCTFontURLAttribute) as? URL

        if resolvedURL == nil {
            let familyAttrs: [CFString: Any] = [kCTFontFamilyNameAttribute: postScriptName]
            let familyDesc = CTFontDescriptorCreateWithAttributes(familyAttrs as CFDictionary)
            if let matched = CTFontDescriptorCreateMatchingFontDescriptor(familyDesc, nil) {
                resolvedURL = CTFontDescriptorCopyAttribute(matched, kCTFontURLAttribute) as? URL
            }
        }

        guard let url = resolvedURL else {
            throw NativeFontCatalogError.fontNotFound("Font \"\(alias)\": Installed font \"\(postScriptName)\" was not found.")
        }

        // For .ttc / .otc collections, locate the exact face index matching the PostScript name.
        let descriptors = fontDescriptors(at: url)
        var matchedIndex = 0
        for (idx, desc) in descriptors.enumerated() {
            if let psName = CTFontDescriptorCopyAttribute(desc, kCTFontNameAttribute) as? String,
               psName == postScriptName {
                matchedIndex = idx
                break
            }
            if let displayName = CTFontDescriptorCopyAttribute(desc, kCTFontDisplayNameAttribute) as? String,
               displayName == postScriptName {
                matchedIndex = idx
                break
            }
        }
        return (url, matchedIndex)
    }

    private func fontIdentity(for url: URL, index: Int) throws -> String {
        let path = url.standardizedFileURL.path
        let attrs = try FileManager.default.attributesOfItem(atPath: path)
        let size = (attrs[.size] as? NSNumber)?.uint64Value ?? 0
        let modified = (attrs[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
        let stamp = FileStamp(size: size, modifiedTime: modified)

        lock.lock()
        if let cached = digestCache[path], cached.stamp == stamp {
            lock.unlock()
            return "\(cached.digest):\(index)"
        }
        lock.unlock()

        let data = try Data(contentsOf: url)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()

        lock.lock()
        if digestCache.count > 128 {
            digestCache.removeAll()
        }
        digestCache[path] = (stamp, digest)
        lock.unlock()

        return "\(digest):\(index)"
    }
}
