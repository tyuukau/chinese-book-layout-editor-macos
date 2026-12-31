import AppKit
import CoreText
import Foundation

enum GlyphInspectorFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case missing
    case substitution

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: "All"
        case .missing: "Missing"
        case .substitution: "Substituted"
        }
    }
}

enum GlyphInspectorGrouping: String, CaseIterable, Identifiable, Sendable {
    case file
    case character

    var id: String { rawValue }

    var label: String {
        switch self {
        case .file: "File"
        case .character: "Character"
        }
    }

    var symbolName: String {
        switch self {
        case .file: "doc"
        case .character: "character"
        }
    }
}

struct GlyphInspectorItem: Identifiable, Hashable, Sendable {
    enum Kind: String, Hashable, Sendable {
        case missing
        case substitution
    }

    let id: String
    let kind: Kind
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

    var effectiveDisplayLine: Int? {
        displayLine ?? line
    }

    init(
        kind: Kind,
        character: String,
        displayCharacter: String,
        codePoint: String,
        targetCodePoint: String? = nil,
        font: String,
        pageIndex: Int? = nil,
        pageLabel: String? = nil,
        file: String? = nil,
        line: Int? = nil,
        displayLine: Int? = nil,
        charIndex: Int? = nil,
        from: Int? = nil,
        to: Int? = nil
    ) {
        self.kind = kind
        self.character = character
        self.displayCharacter = displayCharacter
        self.codePoint = codePoint
        self.targetCodePoint = targetCodePoint
        self.font = font
        self.pageIndex = pageIndex
        self.pageLabel = pageLabel
        self.file = file
        self.line = line
        self.displayLine = displayLine
        self.charIndex = charIndex
        self.from = from
        self.to = to
        self.id = [
            kind.rawValue,
            file ?? "",
            String(pageIndex ?? -1),
            String(line ?? -1),
            String(displayLine ?? -1),
            String(charIndex ?? -1),
            font,
            codePoint,
            targetCodePoint ?? ""
        ].joined(separator: "|")
    }

    var message: String {
        switch kind {
        case .missing:
            return "Missing 「\(character)」 (\(codePoint))"
        case .substitution:
            let targetCP = targetCodePoint ?? ""
            return "「\(character)」 (\(codePoint)) → 「\(displayCharacter)」 (\(targetCP))"
        }
    }
}

struct GlyphInspectorGroup: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String?
    let character: String?
    let items: [GlyphInspectorItem]

    var fileName: String { title }

    init(
        id: String? = nil,
        title: String,
        subtitle: String? = nil,
        character: String? = nil,
        items: [GlyphInspectorItem]
    ) {
        self.id = id ?? title
        self.title = title
        self.subtitle = subtitle
        self.character = character
        self.items = items
    }
}

enum GlyphInspectorAnalyzer {
    struct FontDefinition: Sendable {
        let alias: String
        let installedName: String?
        let substitutions: [Unicode.Scalar: Unicode.Scalar]
    }

    struct ResolvedFont {
        let alias: String
        let ctFont: CTFont
        let substitutions: [Unicode.Scalar: Unicode.Scalar]
    }

    struct ProjectFontConfig {
        let fontsByAlias: [String: ResolvedFont]
        let defaultAlias: String
        let layoutFontAliases: [String: String]
        let titlepageFontAlias: String?
    }

    static func formatCodePoint(_ scalar: Unicode.Scalar) -> String {
        String(format: "U+%04X", scalar.value)
    }

    static func groupedAndSorted(
        _ items: [GlyphInspectorItem],
        filter: GlyphInspectorFilter,
        groupBy: GlyphInspectorGrouping = .file
    ) -> [GlyphInspectorGroup] {
        let filtered: [GlyphInspectorItem] = switch filter {
        case .all:
            items
        case .missing:
            items.filter { $0.kind == .missing }
        case .substitution:
            items.filter { $0.kind == .substitution }
        }

        switch groupBy {
        case .file:
            return groupByFile(filtered)
        case .character:
            return groupByCharacter(filtered)
        }
    }

    private static func groupByFile(_ items: [GlyphInspectorItem]) -> [GlyphInspectorGroup] {
        var order: [String] = []
        var map: [String: [GlyphInspectorItem]] = [:]
        for item in items {
            let key = item.file?.isEmpty == false ? item.file! : "Other"
            if map[key] == nil {
                order.append(key)
            }
            map[key, default: []].append(item)
        }

        return order.map { key in
            let sorted = (map[key] ?? []).sorted(by: compareItemPositions)
            return GlyphInspectorGroup(id: "file:\(key)", title: key, items: sorted)
        }
    }

    private static func groupByCharacter(_ items: [GlyphInspectorItem]) -> [GlyphInspectorGroup] {
        var order: [String] = []
        var map: [String: [GlyphInspectorItem]] = [:]
        var meta: [String: (character: String, codePoint: String)] = [:]
        for item in items {
            let key = "\(item.codePoint)|\(item.character)"
            if map[key] == nil {
                order.append(key)
                meta[key] = (item.character, item.codePoint)
            }
            map[key, default: []].append(item)
        }

        let indexByKey = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($0.element, $0.offset) })
        let sortedKeys = order.sorted { lhs, rhs in
            let lc = map[lhs]?.count ?? 0
            let rc = map[rhs]?.count ?? 0
            if lc != rc { return lc > rc }
            return (indexByKey[lhs] ?? 0) < (indexByKey[rhs] ?? 0)
        }

        return sortedKeys.map { key in
            let info = meta[key]!
            let sorted = (map[key] ?? []).sorted { lhs, rhs in
                let lf = lhs.file ?? ""
                let rf = rhs.file ?? ""
                if lf != rf { return lf.localizedStandardCompare(rf) == .orderedAscending }
                return compareItemPositions(lhs, rhs)
            }
            return GlyphInspectorGroup(
                id: "char:\(key)",
                title: "「\(info.character)」",
                subtitle: info.codePoint,
                character: info.character,
                items: sorted
            )
        }
    }

    private static func compareItemPositions(_ lhs: GlyphInspectorItem, _ rhs: GlyphInspectorItem) -> Bool {
        let lp = lhs.pageIndex ?? Int.max
        let rp = rhs.pageIndex ?? Int.max
        if lp != rp { return lp < rp }
        let ll = lhs.effectiveDisplayLine ?? Int.max
        let rl = rhs.effectiveDisplayLine ?? Int.max
        if ll != rl { return ll < rl }
        return (lhs.charIndex ?? Int.max) < (rhs.charIndex ?? Int.max)
    }

    /// Analyzes the active `.ctex` file (and its project `\input` / `\include` files when
    /// `projectRootURL` contains `main.ctex`) using CoreText glyph coverage and `substitutions[...]`.
    static func analyze(
        text: String,
        fileURL: URL?,
        projectRootURL: URL?,
        fileOverrides: [URL: String] = [:]
    ) -> [GlyphInspectorItem] {
        let activeStdURL = fileURL?.standardizedFileURL
        let entryURL = resolveEntryURL(projectRootURL: projectRootURL, activeStdURL: activeStdURL)
        let readText = makeFileReader(
            activeText: text,
            activeStdURL: activeStdURL,
            fileOverrides: fileOverrides
        )

        let preambleSources = gatherPreambleSources(
            entryURL: entryURL,
            activeStdURL: activeStdURL,
            activeText: text,
            readText: readText
        )
        guard let config = buildFontConfig(from: preambleSources) else { return [] }

        var allItems: [GlyphInspectorItem] = []
        var scannedActiveFile = false

        if let entryURL, let entryText = readText(entryURL) {
            var visitedIncludes: Set<URL> = []
            scanFileRecursively(
                text: entryText,
                fileURL: entryURL,
                projectRootURL: projectRootURL,
                config: config,
                readText: readText,
                visitedIncludes: &visitedIncludes,
                activeStdURL: activeStdURL,
                scannedActiveFile: &scannedActiveFile,
                output: &allItems
            )
        }

        // If the active file wasn't reached via main.ctex includes (e.g. standalone or unincluded draft), scan it too.
        if !scannedActiveFile {
            let rel = relativePath(for: fileURL, root: projectRootURL)
            allItems.append(contentsOf: scanBodyGlyphs(in: text, file: rel, config: config))
        }

        return allItems
    }

    private static func resolveEntryURL(projectRootURL: URL?, activeStdURL: URL?) -> URL? {
        if let root = projectRootURL {
            let mainURL = root.appendingPathComponent("main.ctex").standardizedFileURL
            if FileManager.default.fileExists(atPath: mainURL.path) {
                return mainURL
            }
        }
        return activeStdURL
    }

    private static func makeFileReader(
        activeText: String,
        activeStdURL: URL?,
        fileOverrides: [URL: String]
    ) -> (URL) -> String? {
        let canonicalOverrides: [URL: String] = Dictionary(
            uniqueKeysWithValues: fileOverrides.map { (ProjectFileService.canonicalURL($0.key), $0.value) }
        )
        return { url in
            let std = url.standardizedFileURL
            if std == activeStdURL {
                return activeText
            }
            if let overrideText = canonicalOverrides[ProjectFileService.canonicalURL(std)] {
                return overrideText
            }
            return try? String(contentsOf: std, encoding: .utf8)
        }
    }

    private static func gatherPreambleSources(
        entryURL: URL?,
        activeStdURL: URL?,
        activeText: String,
        readText: (URL) -> String?
    ) -> [String] {
        var preambleSources: [String] = []
        var visitedInputs: Set<URL> = []
        if let entryURL, let entryText = readText(entryURL) {
            collectPreambleSources(
                from: entryText,
                baseURL: entryURL.deletingLastPathComponent(),
                readText: readText,
                visited: &visitedInputs,
                output: &preambleSources
            )
            if entryURL != activeStdURL {
                preambleSources.append(activeText)
            }
        } else {
            preambleSources.append(activeText)
        }
        return preambleSources
    }

    private static func collectPreambleSources(
        from source: String,
        baseURL: URL,
        readText: (URL) -> String?,
        visited: inout Set<URL>,
        output: inout [String]
    ) {
        output.append(source)
        for path in extractCommandTargets(command: "input", in: source) {
            let targetURL = baseURL.appendingPathComponent(path).standardizedFileURL
            guard !visited.contains(targetURL), let targetText = readText(targetURL) else { continue }
            visited.insert(targetURL)
            collectPreambleSources(
                from: targetText,
                baseURL: targetURL.deletingLastPathComponent(),
                readText: readText,
                visited: &visited,
                output: &output
            )
        }
    }

    private static func scanFileRecursively(
        text: String,
        fileURL: URL,
        projectRootURL: URL?,
        config: ProjectFontConfig,
        readText: (URL) -> String?,
        visitedIncludes: inout Set<URL>,
        activeStdURL: URL?,
        scannedActiveFile: inout Bool,
        output: inout [GlyphInspectorItem]
    ) {
        let std = fileURL.standardizedFileURL
        guard !visitedIncludes.contains(std) else { return }
        visitedIncludes.insert(std)
        if std == activeStdURL {
            scannedActiveFile = true
        }

        let rel = relativePath(for: std, root: projectRootURL)
        output.append(contentsOf: scanBodyGlyphs(in: text, file: rel, config: config))

        let baseDir = std.deletingLastPathComponent()
        for includePath in extractCommandTargets(command: "include", in: text) {
            let childURL = baseDir.appendingPathComponent(includePath).standardizedFileURL
            guard let childText = readText(childURL) else { continue }
            scanFileRecursively(
                text: childText,
                fileURL: childURL,
                projectRootURL: projectRootURL,
                config: config,
                readText: readText,
                visitedIncludes: &visitedIncludes,
                activeStdURL: activeStdURL,
                scannedActiveFile: &scannedActiveFile,
                output: &output
            )
        }
    }

    private static func extractCommandTargets(command: String, in text: String) -> [String] {
        let stripped = stripAllComments(from: text)
        let pattern = #"\\"# + NSRegularExpression.escapedPattern(for: command) + #"\s*\{([^}]+)\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = stripped as NSString
        return regex.matches(in: stripped, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            guard let range = Range(match.range(at: 1), in: stripped) else { return nil }
            let val = stripped[range].trimmingCharacters(in: .whitespacesAndNewlines)
            return val.isEmpty ? nil : val
        }
    }

    private static func relativePath(for fileURL: URL?, root: URL?) -> String? {
        ProjectFileService.displayRelativePath(of: fileURL, from: root)
    }

    // MARK: - Font & Layout Setup Parsing

    private static func buildFontConfig(from sources: [String]) -> ProjectFontConfig? {
        var defs: [FontDefinition] = []
        var seenAliases: Set<String> = []
        var sharedSubstitutions: [Unicode.Scalar: Unicode.Scalar] = [:]
        var defaultLayoutFont: String?
        var layoutFonts: [String: String] = [:]
        var titlepageFont: String?

        for src in sources {
            for (srcScalar, dstScalar) in parseSharedFontSubstitutions(from: src) where sharedSubstitutions[srcScalar] == nil {
                sharedSubstitutions[srcScalar] = dstScalar
            }
            for def in parseFontDefinitions(from: src) where !seenAliases.contains(def.alias) {
                seenAliases.insert(def.alias)
                defs.append(def)
            }
            let layouts = parseLayoutFonts(from: src)
            if defaultLayoutFont == nil, let defFont = layouts.defaultFont {
                defaultLayoutFont = defFont
            }
            for (name, alias) in layouts.namedFonts where layoutFonts[name] == nil {
                layoutFonts[name] = alias
            }
            if titlepageFont == nil {
                titlepageFont = parseTitlepageFont(from: src)
            }
        }

        var resolvedMap: [String: ResolvedFont] = [:]
        var orderedAliases: [String] = []
        for def in defs {
            if let ctFont = resolveCTFont(for: def) {
                let mergedSubs = sharedSubstitutions.merging(def.substitutions) { _, local in local }
                resolvedMap[def.alias] = ResolvedFont(
                    alias: def.alias,
                    ctFont: ctFont,
                    substitutions: mergedSubs
                )
                orderedAliases.append(def.alias)
            }
        }

        guard let firstAlias = orderedAliases.first else { return nil }
        let defaultAlias = (defaultLayoutFont.flatMap { resolvedMap[$0] != nil ? $0 : nil }) ?? firstAlias

        return ProjectFontConfig(
            fontsByAlias: resolvedMap,
            defaultAlias: defaultAlias,
            layoutFontAliases: layoutFonts,
            titlepageFontAlias: titlepageFont
        )
    }

    static func parseFontDefinitions(from text: String) -> [FontDefinition] {
        let stripped = stripAllComments(from: text)
        var results: [FontDefinition] = []
        let setupRegex = try? NSRegularExpression(pattern: #"\\setup\s*\[\s*font\s*\]\s*\["#)
        let nsText = stripped as NSString
        let matches = setupRegex?.matches(in: stripped, range: NSRange(location: 0, length: nsText.length)) ?? []

        for match in matches {
            guard let matchRange = Range(match.range, in: stripped) else { continue }
            let openIndex = stripped.index(before: matchRange.upperBound)
            guard let first = readBalancedBracket(in: stripped, openIndex: openIndex) else { continue }

            var probe = first.afterClose
            while probe < stripped.endIndex && stripped[probe].isWhitespace {
                probe = stripped.index(after: probe)
            }
            if probe < stripped.endIndex && stripped[probe] == "[",
               let second = readBalancedBracket(in: stripped, openIndex: probe) {
                let alias = first.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !alias.isEmpty {
                    let installedName = parseBracedProperty(named: "installed", in: second.content)
                    results.append(FontDefinition(alias: alias, installedName: installedName, substitutions: [:]))
                }
            }
        }
        return results
    }

    private static func parseSharedFontSubstitutions(from text: String) -> [Unicode.Scalar: Unicode.Scalar] {
        let stripped = stripAllComments(from: text)
        var merged: [Unicode.Scalar: Unicode.Scalar] = [:]
        let setupRegex = try? NSRegularExpression(pattern: #"\\setup\s*\[\s*font\s*\]\s*\["#)
        let nsText = stripped as NSString
        let matches = setupRegex?.matches(in: stripped, range: NSRange(location: 0, length: nsText.length)) ?? []

        for match in matches {
            guard let matchRange = Range(match.range, in: stripped) else { continue }
            let openIndex = stripped.index(before: matchRange.upperBound)
            guard let first = readBalancedBracket(in: stripped, openIndex: openIndex) else { continue }

            var probe = first.afterClose
            while probe < stripped.endIndex && stripped[probe].isWhitespace {
                probe = stripped.index(after: probe)
            }
            // Only unnamed `\setup[font][...]` holds shared `substitutions[...]`
            if probe < stripped.endIndex && stripped[probe] == "[" { continue }

            for (src, dst) in parseSubstitutions(in: first.content) where merged[src] == nil {
                merged[src] = dst
            }
        }
        return merged
    }

    private static func parseLayoutFonts(from text: String) -> (defaultFont: String?, namedFonts: [String: String]) {
        let stripped = stripAllComments(from: text)
        var defaultFont: String?
        var namedFonts: [String: String] = [:]

        // Single pass matching both default `\setup[layout][...]` and named `\setup[layout][name][...]`.
        guard let regex = try? NSRegularExpression(pattern: #"\\setup\s*\[\s*layout\s*\]\s*\["#) else {
            return (nil, [:])
        }
        let ns = stripped as NSString
        for match in regex.matches(in: stripped, range: NSRange(location: 0, length: ns.length)) {
            guard let matchRange = Range(match.range, in: stripped) else { continue }
            let openIndex = stripped.index(before: matchRange.upperBound)
            guard let first = readBalancedBracket(in: stripped, openIndex: openIndex) else { continue }

            var probe = first.afterClose
            while probe < stripped.endIndex && stripped[probe].isWhitespace {
                probe = stripped.index(after: probe)
            }
            if probe < stripped.endIndex && stripped[probe] == "[",
               let second = readBalancedBracket(in: stripped, openIndex: probe) {
                let layoutName = first.content.trimmingCharacters(in: .whitespacesAndNewlines)
                if !layoutName.isEmpty, let fontAlias = parseFontAlias(in: second.content) {
                    namedFonts[layoutName] = fontAlias
                }
            } else if defaultFont == nil, let fontAlias = parseFontAlias(in: first.content) {
                defaultFont = fontAlias
            }
        }

        return (defaultFont, namedFonts)
    }

    private static func parseTitlepageFont(from text: String) -> String? {
        let stripped = stripAllComments(from: text)
        guard let regex = try? NSRegularExpression(pattern: #"\\setup\s*\[\s*titlepage\s*\]\s*\["#),
              let match = regex.firstMatch(in: stripped, range: NSRange(location: 0, length: (stripped as NSString).length)) else {
            return nil
        }
        guard let matchRange = Range(match.range, in: stripped) else { return nil }
        let openIndex = stripped.index(before: matchRange.upperBound)
        guard let parsed = readBalancedBracket(in: stripped, openIndex: openIndex) else { return nil }
        return parseFontAlias(in: parsed.content)
    }

    private static func parseDotOption(key: String, in text: String) -> String? {
        let pattern = #"\b"# + NSRegularExpression.escapedPattern(for: key) + #"\s*:\s*\.([A-Za-z0-9_-]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)),
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }

    private static func parseFontAlias(in body: String) -> String? {
        parseDotOption(key: "font", in: body)
    }

    private static func parseLayoutOption(in bracketContent: String) -> String? {
        parseDotOption(key: "layout", in: bracketContent)
    }

    private static func parseBracedProperty(named key: String, in body: String) -> String? {
        let pattern = #"\b"# + NSRegularExpression.escapedPattern(for: key) + #"\s*:\s*\{([^}]*)\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: body, range: NSRange(location: 0, length: (body as NSString).length)),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: body) else {
            return nil
        }
        let value = body[range].trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private static func parseSubstitutions(in body: String) -> [Unicode.Scalar: Unicode.Scalar] {
        guard let regex = try? NSRegularExpression(pattern: #"\bsubstitutions\s*\["#),
              let match = regex.firstMatch(in: body, range: NSRange(location: 0, length: (body as NSString).length)) else {
            return [:]
        }
        guard let matchRange = Range(match.range, in: body) else { return [:] }
        let openIndex = body.index(before: matchRange.upperBound)
        guard let parsed = readBalancedBracket(in: body, openIndex: openIndex) else { return [:] }
        let block = parsed.content

        var map: [Unicode.Scalar: Unicode.Scalar] = [:]
        guard let pairRegex = try? NSRegularExpression(pattern: #"\{([^}]+)\}\s*:\s*\{([^}]+)\}"#) else {
            return [:]
        }
        let nsBlock = block as NSString
        for m in pairRegex.matches(in: block, range: NSRange(location: 0, length: nsBlock.length)) {
            guard let srcRange = Range(m.range(at: 1), in: block),
                  let dstRange = Range(m.range(at: 2), in: block) else { continue }
            let srcScalars = Array(block[srcRange].unicodeScalars)
            let dstScalars = Array(block[dstRange].unicodeScalars)
            if srcScalars.count == 1, dstScalars.count == 1, srcScalars[0] != dstScalars[0] {
                map[srcScalars[0]] = dstScalars[0]
            }
        }
        return map
    }

    private static func resolveCTFont(for def: FontDefinition) -> CTFont? {
        guard let name = def.installedName, !name.isEmpty else { return nil }
        return NativeFontCatalog.resolveInstalledCTFont(named: name, size: 16)
    }

    // MARK: - Body Scanning & CoreText Glyph Check

    static var nonTextCommands: Set<String> {
        CtexLanguageMetadata.nonTextCommands
    }

    private static func scanBodyGlyphs(
        in text: String,
        file: String?,
        config: ProjectFontConfig
    ) -> [GlyphInspectorItem] {
        guard let defaultFont = config.fontsByAlias[config.defaultAlias] else { return [] }

        var items: [GlyphInspectorItem] = []
        let hasDocumentEnv = stripAllComments(from: text).contains("\\begin{document}")
        var inDocument = !hasDocumentEnv
        var inTitlepage = false
        var currentFont = defaultFont
        var charSetCache: [ObjectIdentifier: CFCharacterSet] = [:]

        func cachedCharSet(for font: ResolvedFont) -> CFCharacterSet {
            let key = ObjectIdentifier(font.ctFont)
            if let existing = charSetCache[key] { return existing }
            let set = CTFontCopyCharacterSet(font.ctFont)
            charSetCache[key] = set
            return set
        }

        let normalizedText = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalizedText.components(separatedBy: "\n")
        var skipSetupBracketDepth = 0

        for (lineIdx, rawLine) in lines.enumerated() {
            let lineNumber = lineIdx + 1
            let clean = stripLineComment(rawLine)

            if hasDocumentEnv {
                if clean.contains("\\begin{document}") { inDocument = true; continue }
                if clean.contains("\\end{document}") { inDocument = false; continue }
                if !inDocument { continue }
            }
            if clean.contains("\\begin{titlepage}") { inTitlepage = true; continue }
            if clean.contains("\\end{titlepage}") { inTitlepage = false; continue }

            let activeFont: ResolvedFont = {
                if inTitlepage,
                   let tpAlias = config.titlepageFontAlias,
                   let tpFont = config.fontsByAlias[tpAlias] {
                    return tpFont
                }
                return currentFont
            }()

            var cursor = clean.startIndex
            var charIndexInLine = 0

            while cursor < clean.endIndex {
                let ch = clean[cursor]

                if skipSetupBracketDepth > 0 {
                    if ch == "[" { skipSetupBracketDepth += 1 }
                    else if ch == "]" { skipSetupBracketDepth -= 1 }
                    cursor = clean.index(after: cursor)
                    charIndexInLine += 1
                    continue
                }

                if ch == "\\" {
                    let shouldBreak = consumeCommand(
                        in: clean,
                        cursor: &cursor,
                        charIndexInLine: &charIndexInLine,
                        skipSetupBracketDepth: &skipSetupBracketDepth,
                        currentFont: &currentFont,
                        defaultFont: defaultFont,
                        config: config
                    )
                    if shouldBreak { break }
                    continue
                }

                if ch == "{" || ch == "}" || ch.isWhitespace {
                    cursor = clean.index(after: cursor)
                    charIndexInLine += 1
                    continue
                }

                let checkFont = inTitlepage ? activeFont : currentFont
                inspectCharacter(
                    ch,
                    using: checkFont,
                    charSet: cachedCharSet(for: checkFont),
                    file: file,
                    line: lineNumber,
                    charIndex: charIndexInLine,
                    into: &items
                )
                cursor = clean.index(after: cursor)
                charIndexInLine += 1
            }
        }

        return items
    }

    /// Consumes a `\command` token plus optional `[...]` options and non-text `{...}` argument.
    /// Returns `true` if the line ended immediately after `\`.
    private static func consumeCommand(
        in clean: String,
        cursor: inout String.Index,
        charIndexInLine: inout Int,
        skipSetupBracketDepth: inout Int,
        currentFont: inout ResolvedFont,
        defaultFont: ResolvedFont,
        config: ProjectFontConfig
    ) -> Bool {
        let next = clean.index(after: cursor)
        guard next < clean.endIndex else { return true }

        if !clean[next].isLetter {
            cursor = clean.index(after: next)
            charIndexInLine += 2
            return false
        }

        var cmdEnd = next
        while cmdEnd < clean.endIndex && clean[cmdEnd].isLetter {
            cmdEnd = clean.index(after: cmdEnd)
        }
        let cmdName = String(clean[next..<cmdEnd])
        charIndexInLine += clean.distance(from: cursor, to: cmdEnd)
        cursor = cmdEnd

        let bracketBlocks = consumeBracketBlocks(
            in: clean,
            cursor: &cursor,
            charIndexInLine: &charIndexInLine,
            skipSetupBracketDepth: &skipSetupBracketDepth
        )

        if cmdName == "juan" {
            if let opts = bracketBlocks.first,
               let layoutName = parseLayoutOption(in: opts),
               let alias = config.layoutFontAliases[layoutName],
               let resolved = config.fontsByAlias[alias] {
                currentFont = resolved
            } else {
                currentFont = defaultFont
            }
        }

        if nonTextCommands.contains(cmdName) {
            skipBalancedBraces(in: clean, cursor: &cursor, charIndexInLine: &charIndexInLine)
        }
        return false
    }

    private static func consumeBracketBlocks(
        in clean: String,
        cursor: inout String.Index,
        charIndexInLine: inout Int,
        skipSetupBracketDepth: inout Int
    ) -> [String] {
        var bracketBlocks: [String] = []
        while cursor < clean.endIndex {
            var probe = cursor
            while probe < clean.endIndex && clean[probe].isWhitespace {
                probe = clean.index(after: probe)
            }
            guard probe < clean.endIndex, clean[probe] == "[" else { break }
            charIndexInLine += clean.distance(from: cursor, to: probe)
            let contentStart = clean.index(after: probe)
            cursor = contentStart
            charIndexInLine += 1
            var depth = 1
            while cursor < clean.endIndex && depth > 0 {
                if clean[cursor] == "[" { depth += 1 }
                else if clean[cursor] == "]" { depth -= 1 }
                if depth > 0 {
                    cursor = clean.index(after: cursor)
                    charIndexInLine += 1
                }
            }
            if depth == 0 {
                bracketBlocks.append(String(clean[contentStart..<cursor]))
                cursor = clean.index(after: cursor)
                charIndexInLine += 1
            } else {
                skipSetupBracketDepth = depth
                break
            }
        }
        return bracketBlocks
    }

    private static func skipBalancedBraces(
        in clean: String,
        cursor: inout String.Index,
        charIndexInLine: inout Int
    ) {
        var probe = cursor
        while probe < clean.endIndex && clean[probe].isWhitespace {
            probe = clean.index(after: probe)
        }
        guard probe < clean.endIndex, clean[probe] == "{" else { return }
        charIndexInLine += clean.distance(from: cursor, to: probe)
        cursor = clean.index(after: probe)
        charIndexInLine += 1
        var depth = 1
        while cursor < clean.endIndex && depth > 0 {
            if clean[cursor] == "{" { depth += 1 }
            else if clean[cursor] == "}" { depth -= 1 }
            cursor = clean.index(after: cursor)
            charIndexInLine += 1
        }
    }

    private static func inspectCharacter(
        _ ch: Character,
        using font: ResolvedFont,
        charSet: CFCharacterSet,
        file: String?,
        line: Int,
        charIndex: Int,
        into items: inout [GlyphInspectorItem]
    ) {
        for scalar in ch.unicodeScalars {
            if scalar.properties.generalCategory == .control
                || scalar.properties.generalCategory == .format {
                continue
            }
            if CFCharacterSetIsLongCharacterMember(charSet, scalar.value) {
                continue
            }
            if let target = font.substitutions[scalar],
               CFCharacterSetIsLongCharacterMember(charSet, target.value) {
                items.append(GlyphInspectorItem(
                    kind: .substitution,
                    character: String(scalar),
                    displayCharacter: String(target),
                    codePoint: formatCodePoint(scalar),
                    targetCodePoint: formatCodePoint(target),
                    font: font.alias,
                    pageIndex: nil,
                    pageLabel: nil,
                    file: file,
                    line: line,
                    charIndex: charIndex
                ))
            } else {
                items.append(GlyphInspectorItem(
                    kind: .missing,
                    character: String(scalar),
                    displayCharacter: "〇",
                    codePoint: formatCodePoint(scalar),
                    targetCodePoint: nil,
                    font: font.alias,
                    pageIndex: nil,
                    pageLabel: nil,
                    file: file,
                    line: line,
                    charIndex: charIndex
                ))
            }
        }
    }

    // MARK: - String Helpers

    private static func stripLineComment(_ line: String) -> String {
        CtexTextUtilities.stripLineComment(line)
    }

    private static func stripAllComments(from text: String) -> String {
        CtexTextUtilities.stripAllComments(from: text)
    }

    private static func readBalancedBracket(
        in text: String,
        openIndex: String.Index
    ) -> (content: String, afterClose: String.Index)? {
        guard openIndex < text.endIndex, text[openIndex] == "[" else { return nil }
        var depth = 0
        var escaped = false
        var cursor = openIndex
        while cursor < text.endIndex {
            let ch = text[cursor]
            if escaped {
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else if ch == "[" {
                depth += 1
            } else if ch == "]" {
                depth -= 1
                if depth == 0 {
                    let contentStart = text.index(after: openIndex)
                    let afterClose = text.index(after: cursor)
                    return (String(text[contentStart..<cursor]), afterClose)
                }
            }
            cursor = text.index(after: cursor)
        }
        return nil
    }
}
