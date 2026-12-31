import CoreText
import CryptoKit
import Darwin
import Foundation
import os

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

struct InstalledCJKFont: Identifiable, Hashable, Sendable {
    var id: String { postscriptName }
    let postscriptName: String
    let englishName: String
    let chineseName: String
    let isUserFont: Bool
    let hasExtBPlus: Bool

    var displayTitle: String {
        let zh = chineseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let en = englishName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !zh.isEmpty && !en.isEmpty && zh != en {
            return "\(zh) (\(en))"
        }
        if !zh.isEmpty { return zh }
        if !en.isEmpty { return en }
        return postscriptName
    }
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
    private var cachedInstalledCJKFonts: [InstalledCJKFont]?

    func resolve(
        names: [String],
        definitions: [String: FontDefinitionInput]?,
        projectRoot: URL?,
        engineRoot: URL?
    ) throws -> (fonts: [String: ResolvedFontSpec], warnings: [FontCatalogWarning]) {
        let bundledPaths = Self.discoverBundledFontPaths(engineRoot: engineRoot)
        let defs = definitions ?? [:]
        var out: [String: ResolvedFontSpec] = [:]
        var warnings: [FontCatalogWarning] = []

        for name in names {
            out[name] = try resolveSingleFont(
                name: name,
                definition: defs[name],
                bundledPaths: bundledPaths,
                projectRoot: projectRoot,
                warnings: &warnings
            )
        }

        return (out, warnings)
    }

    private static func discoverBundledFontPaths(engineRoot: URL?) -> [String: URL] {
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
        return bundledPaths
    }

    private func resolveSingleFont(
        name: String,
        definition reg: FontDefinitionInput?,
        bundledPaths: [String: URL],
        projectRoot: URL?,
        warnings: inout [FontCatalogWarning]
    ) throws -> ResolvedFontSpec {
        var fontURL: URL
        var faceIndex = 0
        var opticalCorrection = false
        var validatedSubstitutions: [String: Int] = [:]

        let hasFile = (reg?.file?.isEmpty == false)
        let hasInstalled = (reg?.installed?.isEmpty == false)

        if let reg, hasFile || hasInstalled {
            guard hasFile != hasInstalled else {
                throw NativeFontCatalogError.invalidRegistration("Font \"\(name)\" requires either file or installed.")
            }

            opticalCorrection = reg.opticalCorrection ?? false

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
                validatedSubstitutions = try validateSubstitutions(
                    rules,
                    fontName: name,
                    fontURL: fontURL,
                    faceIndex: faceIndex,
                    warnings: &warnings
                )
            }
        } else if let bundled = bundledPaths[name], FileManager.default.fileExists(atPath: bundled.path) {
            fontURL = bundled
            opticalCorrection = reg?.opticalCorrection ?? false
            if let rules = reg?.substitutions, !rules.isEmpty {
                validatedSubstitutions = try validateSubstitutions(
                    rules,
                    fontName: name,
                    fontURL: fontURL,
                    faceIndex: faceIndex,
                    warnings: &warnings
                )
            }
        } else if reg != nil {
            throw NativeFontCatalogError.invalidRegistration("Font \"\(name)\" requires either file or installed.")
        } else {
            throw NativeFontCatalogError.fontNotFound("Unknown font: \(name)")
        }

        let identity = try fontIdentity(for: fontURL, index: faceIndex)
        return ResolvedFontSpec(
            path: fontURL.standardizedFileURL.path,
            index: faceIndex,
            identity: identity,
            opticalCorrection: opticalCorrection,
            substitutions: validatedSubstitutions
        )
    }

    private func validateSubstitutions(
        _ rules: [String: String],
        fontName: String,
        fontURL: URL,
        faceIndex: Int,
        warnings: inout [FontCatalogWarning]
    ) throws -> [String: Int] {
        var validated: [String: Int] = [:]
        let ctFont = makeCTFont(at: fontURL, index: faceIndex, size: 16)
        for (source, target) in rules {
            guard source.unicodeScalars.count == 1,
                  target.unicodeScalars.count == 1,
                  let srcScalar = source.unicodeScalars.first,
                  let tgtScalar = target.unicodeScalars.first,
                  srcScalar != tgtScalar else {
                throw NativeFontCatalogError.invalidSubstitution("Font \"\(fontName)\": Substitutions require distinct single Unicode characters.")
            }
            if let ctFont, !fontContainsScalar(ctFont, scalar: tgtScalar) {
                if !fontContainsScalar(ctFont, scalar: srcScalar) {
                    warnings.append(FontCatalogWarning(
                        level: "warning",
                        source: "font",
                        font: fontName,
                        srcChar: source,
                        targetChar: target,
                        message: "Font \"\(fontName)\": Substitution \(source) → \(target): replacement missing from font"
                    ))
                }
                continue
            }
            validated[String(srcScalar.value)] = Int(tgtScalar.value)
        }
        return validated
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

    /// Thread-safe CoreText font resolution by PostScript name, display name, or family name.
    /// Returns `nil` when no matching installed font exists (does not silently fall back to Helvetica).
    static func resolveInstalledCTFont(named name: String, size: CGFloat = 16) -> CTFont? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if let matched = Self.matchInstalledFontDescriptor(named: trimmed) {
            return CTFontCreateWithFontDescriptor(matched, size, nil)
        }
        return nil
    }

    private static func matchInstalledFontDescriptor(named name: String) -> CTFontDescriptor? {
        let nameAttrs: [CFString: Any] = [kCTFontNameAttribute: name]
        let nameDesc = CTFontDescriptorCreateWithAttributes(nameAttrs as CFDictionary)
        if let matched = CTFontDescriptorCreateMatchingFontDescriptor(nameDesc, nil) {
            return matched
        }
        let familyAttrs: [CFString: Any] = [kCTFontFamilyNameAttribute: name]
        let familyDesc = CTFontDescriptorCreateWithAttributes(familyAttrs as CFDictionary)
        return CTFontDescriptorCreateMatchingFontDescriptor(familyDesc, nil)
    }

    func fontDescriptors(at url: URL) -> [CTFontDescriptor] {
        guard let cfArray = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) else {
            return []
        }
        return (cfArray as? [CTFontDescriptor]) ?? []
    }

    func fontContainsScalar(_ font: CTFont, scalar: UnicodeScalar) -> Bool {
        var utf16 = Array(String(scalar).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        let mapped = CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count)
        return mapped && glyphs.first != 0
    }

    // MARK: - Installed CJK Font Enumeration

    private static let bmpCJKProbeScalars: [UTF32Char] = [
        0x5929, // 天
        0x5730, // 地
        0x4EBA, // 人
        0x4E2D, // 中
        0x6587, // 文
        0x4E00, // 一
        0x65E5, // 日
        0x6708, // 月
        0x66F8, // 書
        0x5B78  // 學
    ]

    /// Enumerates installed macOS font faces with CJK coverage (BMP or Ext-B+),
    /// extracting localized Chinese/English display names and exact PostScript names.
    func installedCJKFonts(forceRefresh: Bool = false) -> [InstalledCJKFont] {
        lock.lock()
        if !forceRefresh, let cached = cachedInstalledCJKFonts {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let collection = CTFontCollectionCreateFromAvailableFonts(nil)
        let descriptors = (CTFontCollectionCreateMatchingFontDescriptors(collection) as? [CTFontDescriptor]) ?? []

        var seenPostScript = Set<String>()
        var results: [InstalledCJKFont] = []
        results.reserveCapacity(256)

        for descriptor in descriptors {
            if let entry = inspectInstalledCJKFont(descriptor: descriptor, seenPostScript: &seenPostScript) {
                results.append(entry)
            }
        }

        results.sort { lhs, rhs in
            if lhs.isUserFont != rhs.isUserFont {
                return lhs.isUserFont && !rhs.isUserFont
            }
            return lhs.displayTitle.localizedStandardCompare(rhs.displayTitle) == .orderedAscending
        }

        lock.lock()
        cachedInstalledCJKFonts = results
        lock.unlock()
        return results
    }

    private func inspectInstalledCJKFont(
        descriptor: CTFontDescriptor,
        seenPostScript: inout Set<String>
    ) -> InstalledCJKFont? {
        guard let postscriptName = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String,
              !postscriptName.isEmpty,
              !postscriptName.hasPrefix("."),
              postscriptName != "LastResort",
              seenPostScript.insert(postscriptName).inserted else {
            return nil
        }

        let ctFont = CTFontCreateWithFontDescriptor(descriptor, 16, nil)
        let charSet = CTFontCopyCharacterSet(ctFont)

        var bmpHits = 0
        for cp in Self.bmpCJKProbeScalars where CFCharacterSetIsLongCharacterMember(charSet, cp) {
            bmpHits += 1
        }
        let hasExtBPlus = CFCharacterSetHasMemberInPlane(charSet, 2) || CFCharacterSetHasMemberInPlane(charSet, 3)

        // Require either solid BMP CJK coverage or Supplementary Ideographic Plane (Ext-B+) coverage.
        guard bmpHits >= 5 || hasExtBPlus else { return nil }

        let parsedNames = extractOpenTypeLocalizedNames(from: ctFont)
        let fallbackDisplay = (CTFontDescriptorCopyAttribute(descriptor, kCTFontDisplayNameAttribute) as? String)
            ?? (CTFontCopyFullName(ctFont) as String)
        let englishName = parsedNames.english.isEmpty ? fallbackDisplay : parsedNames.english
        let chineseName = parsedNames.chinese

        let fontURL = CTFontDescriptorCopyAttribute(descriptor, kCTFontURLAttribute) as? URL
        let isUserFont = !(fontURL?.path.hasPrefix("/System/Library/Fonts/") ?? false)

        return InstalledCJKFont(
            postscriptName: postscriptName,
            englishName: englishName,
            chineseName: chineseName,
            isUserFont: isUserFont,
            hasExtBPlus: hasExtBPlus
        )
    }

    private static let logger = Logger(subsystem: "com.tyuukau.ChineseBookLayoutEditor", category: "NativeFontCatalog")

    /// Returns the set of characters from `sampleText` that lack a glyph in the given installed PostScript font.
    func missingCharacters(in sampleText: String, postscriptName: String) -> Set<Character> {
        guard !sampleText.isEmpty, !postscriptName.isEmpty else { return [] }
        let descriptor = CTFontDescriptorCreateWithNameAndSize(postscriptName as CFString, 16)
        let ctFont = CTFontCreateWithFontDescriptor(descriptor, 16, nil)
        let actualPS = CTFontCopyPostScriptName(ctFont) as String
        // Guard against CoreText silently substituting the system fallback font when PS name is unknown.
        if actualPS != postscriptName {
            do {
                let resolved = try resolveInstalledFont(postScriptName: postscriptName, alias: postscriptName)
                guard let exactFont = makeCTFont(at: resolved.url, index: resolved.index, size: 16) else {
                    Self.logger.warning("Failed to create CTFont for '\(postscriptName, privacy: .public)' at \(resolved.url.lastPathComponent, privacy: .public)")
                    return []
                }
                return findMissingCharacters(in: sampleText, font: exactFont)
            } catch {
                Self.logger.warning("Installed font '\(postscriptName, privacy: .public)' could not be resolved for glyph check: \(error.localizedDescription, privacy: .public)")
                return []
            }
        }
        return findMissingCharacters(in: sampleText, font: ctFont)
    }

    private func findMissingCharacters(in sampleText: String, font: CTFont) -> Set<Character> {
        var missing = Set<Character>()
        for ch in sampleText {
            if ch.unicodeScalars.allSatisfy({ CharacterSet.whitespacesAndNewlines.contains($0) }) {
                continue
            }
            for scalar in ch.unicodeScalars {
                if !fontContainsScalar(font, scalar: scalar) {
                    missing.insert(ch)
                    break
                }
            }
        }
        return missing
    }

    /// Reads English and Chinese full/family names from the OpenType `name` table,
    /// mirroring `server/font_sources.py` so Chinese names show even on English macOS locales.
    private func extractOpenTypeLocalizedNames(from font: CTFont) -> (english: String, chinese: String) {
        guard let cfData = CTFontCopyTable(font, CTFontTableTag(kCTFontTableName), []) else {
            return ("", "")
        }
        let data = cfData as Data
        guard data.count >= 6 else { return ("", "") }

        func readUInt16(_ offset: Int) -> UInt16 {
            (UInt16(data[offset]) << 8) | UInt16(data[offset + 1])
        }

        let count = Int(readUInt16(2))
        let stringOffset = Int(readUInt16(4))
        guard stringOffset <= data.count else { return ("", "") }

        var en = ""
        var zhTC = ""
        var zhSC = ""
        var zhAny = ""

        let tcLangIDs: Set<UInt16> = [0x0404, 0x0C04, 0x1404]
        let scLangIDs: Set<UInt16> = [0x0804, 0x1004]
        let otherZhLangIDs: Set<UInt16> = [0x0013, 0x0021]

        for i in 0..<count {
            let recOffset = 6 + i * 12
            guard recOffset + 12 <= data.count else { break }

            let platformID = readUInt16(recOffset)
            let encodingID = readUInt16(recOffset + 2)
            let languageID = readUInt16(recOffset + 4)
            let nameID = readUInt16(recOffset + 6)
            let length = Int(readUInt16(recOffset + 8))
            let offset = Int(readUInt16(recOffset + 10))

            guard nameID == 1 || nameID == 4 else { continue }
            let start = stringOffset + offset
            let end = start + length
            guard start >= 0, end <= data.count, length > 0 else { continue }

            let slice = data[start..<end]
            let decoded: String?
            if platformID == 3 || platformID == 0 {
                decoded = String(data: slice, encoding: .utf16BigEndian)
            } else if platformID == 1 && encodingID == 0 {
                decoded = String(data: slice, encoding: .macOSRoman)
            } else {
                decoded = nil
            }
            guard let text = decoded?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else {
                continue
            }

            if languageID == 0x0409 || (platformID == 1 && languageID == 0) {
                if nameID == 4 || en.isEmpty { en = text }
            } else if tcLangIDs.contains(languageID) {
                if nameID == 4 || zhTC.isEmpty { zhTC = text }
            } else if scLangIDs.contains(languageID) {
                if nameID == 4 || zhSC.isEmpty { zhSC = text }
            } else if otherZhLangIDs.contains(languageID) {
                if nameID == 4 || zhAny.isEmpty { zhAny = text }
            }
        }

        let chinese = !zhTC.isEmpty ? zhTC : (!zhSC.isEmpty ? zhSC : zhAny)
        return (en, chinese)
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
        let rootStd = projectRoot.resolvingSymlinksInPath().standardizedFileURL
        let candidate = rootStd.appendingPathComponent(relPath).resolvingSymlinksInPath().standardizedFileURL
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

        if resolvedURL == nil,
           let matched = Self.matchInstalledFontDescriptor(named: postScriptName) {
            resolvedURL = CTFontDescriptorCopyAttribute(matched, kCTFontURLAttribute) as? URL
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

        let fd = Darwin.open(path, O_RDONLY)
        guard fd >= 0 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
        defer { Darwin.close(fd) }

        var hasher = SHA256()
        let chunkSize = 64 * 1024
        var buffer = [UInt8](repeating: 0, count: chunkSize)
        while true {
            let bytesRead = buffer.withUnsafeMutableBytes { rawBuf in
                Darwin.read(fd, rawBuf.baseAddress, chunkSize)
            }
            if bytesRead < 0 {
                if errno == EINTR { continue }
                throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
            }
            if bytesRead == 0 {
                break
            }
            buffer.withUnsafeBytes { rawBuf in
                hasher.update(bufferPointer: UnsafeRawBufferPointer(start: rawBuf.baseAddress, count: bytesRead))
            }
        }
        let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()

        lock.lock()
        if digestCache.count > 128 {
            digestCache.removeAll()
        }
        digestCache[path] = (stamp, digest)
        lock.unlock()

        return "\(digest):\(index)"
    }
}
