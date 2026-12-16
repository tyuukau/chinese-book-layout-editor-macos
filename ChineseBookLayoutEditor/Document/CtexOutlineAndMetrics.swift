import Foundation

/// Pure `.ctex` outline extractor (titlepage, headings, and comment section markers).
enum CtexOutlineParser {
    static func extractOutline(from text: String) -> [OutlineItem] {
        var items: [OutlineItem] = []
        let lines = CtexTextUtilities.splitLines(text)

        for (index, rawLine) in lines.enumerated() {
            let clean = CtexTextUtilities.stripLineComment(rawLine)
            let trimmed = clean.trimmingCharacters(in: .whitespaces)
            let lineNumber = index + 1

            if matchesTitlePageBegin(trimmed) {
                items.append(OutlineItem(id: lineNumber, title: "Title Page", lineNumber: lineNumber, level: 0))
            } else if let heading = parseHeadingCommand(in: trimmed) {
                items.append(OutlineItem(id: lineNumber, title: heading.title, lineNumber: lineNumber, level: heading.level))
            } else {
                let rawTrimmed = rawLine.trimmingCharacters(in: .whitespaces)
                if rawTrimmed.hasPrefix("% ---") || rawTrimmed.hasPrefix("%% ") {
                    let label = rawTrimmed.trimmingCharacters(in: CharacterSet(charactersIn: "%- "))
                    if !label.isEmpty {
                        items.append(OutlineItem(id: lineNumber, title: label, lineNumber: lineNumber, level: 2))
                    }
                }
            }
        }
        return items
    }

    private static func matchesTitlePageBegin(_ trimmed: String) -> Bool {
        guard trimmed.hasPrefix("\\begin") else { return false }
        let rest = String(trimmed.dropFirst("\\begin".count).drop(while: { $0.isWhitespace }))
        guard rest.first == "{" else { return false }
        let inner = extractBracedContent(from: rest, startIndex: rest.startIndex)
        return inner?.trimmingCharacters(in: .whitespaces) == "titlepage"
    }

    private static func parseHeadingCommand(in trimmed: String) -> (title: String, level: Int)? {
        let commands: [(name: String, level: Int)] = [
            ("subsection", 2),
            ("section", 1),
            ("juan", 0),
            ("chapter", 0),
            ("title", 0)
        ]

        guard trimmed.first == "\\" else { return nil }
        for command in commands {
            let prefix = "\\\(command.name)"
            guard trimmed.hasPrefix(prefix) else { continue }
            let afterName = trimmed.index(trimmed.startIndex, offsetBy: prefix.count)
            // Ensure word boundary (e.g. \section must not match \sectionsetup)
            if afterName < trimmed.endIndex, trimmed[afterName].isLetter {
                continue
            }

            var cursor = afterName
            while cursor < trimmed.endIndex, trimmed[cursor].isWhitespace {
                cursor = trimmed.index(after: cursor)
            }

            // Skip optional bracketed options such as [short:{序};]
            if cursor < trimmed.endIndex, trimmed[cursor] == "[" {
                var bracketDepth = 1
                var escaped = false
                cursor = trimmed.index(after: cursor)
                while cursor < trimmed.endIndex, bracketDepth > 0 {
                    let ch = trimmed[cursor]
                    if escaped {
                        escaped = false
                    } else if ch == "\\" {
                        escaped = true
                    } else if ch == "[" {
                        bracketDepth += 1
                    } else if ch == "]" {
                        bracketDepth -= 1
                    }
                    cursor = trimmed.index(after: cursor)
                }
                while cursor < trimmed.endIndex, trimmed[cursor].isWhitespace {
                    cursor = trimmed.index(after: cursor)
                }
            }

            let extracted = extractBracedContent(from: trimmed, startIndex: cursor)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let title = extracted.isEmpty ? command.name : extracted
            return (title: title, level: command.level)
        }
        return nil
    }

    private static func extractBracedContent(from text: String, startIndex: String.Index) -> String? {
        var depth = 0
        var contentStart: String.Index?
        var escaped = false
        var cursor = startIndex

        while cursor < text.endIndex {
            let ch = text[cursor]
            if escaped {
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else if ch == "{" {
                if depth == 0 {
                    contentStart = text.index(after: cursor)
                }
                depth += 1
            } else if ch == "}" {
                guard depth > 0 else { return nil }
                depth -= 1
                if depth == 0, let start = contentStart {
                    return String(text[start..<cursor])
                }
            }
            cursor = text.index(after: cursor)
        }
        return nil
    }
}

/// Pure CJKV body-character counter ignoring `.ctex` comments and non-body directives.
enum CtexCJKVMetrics {
    private static let nonBodyDirectiveCommands: Set<String> = [
        "setup", "metadata", "include", "input", "banxin", "topbox", "image",
        "useprofile", "sectionsetup", "parlayout", "begin", "end"
    ]

    static func isCJKVScalar(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x4E00...0x9FFF,     // CJK Unified Ideographs (BMP)
             0x3400...0x4DBF,     // CJK Unified Ideographs Extension A
             0x20000...0x2A6DF,   // CJK Unified Ideographs Extension B
             0x2A700...0x2B73F,   // CJK Unified Ideographs Extension C
             0x2B740...0x2B81F,   // CJK Unified Ideographs Extension D
             0x2B820...0x2CEAF,   // CJK Unified Ideographs Extension E
             0x2CEB0...0x2EBEF,   // CJK Unified Ideographs Extension F
             0x2EBF0...0x2EE5F,   // CJK Unified Ideographs Extension I
             0x30000...0x3134F,   // CJK Unified Ideographs Extension G
             0x31350...0x323AF,   // CJK Unified Ideographs Extension H
             0x323B0...0x3347F,   // CJK Unified Ideographs Extension J
             0xF900...0xFAFF,     // CJK Compatibility Ideographs
             0x2F800...0x2FA1F,   // CJK Compatibility Ideographs Supplement
             0x3007,              // Ideographic Number Zero (〇)
             0x3040...0x309F,     // Hiragana
             0x30A0...0x30FF,     // Katakana
             0x31F0...0x31FF,     // Katakana Phonetic Extensions
             0x1B130...0x1B16F,   // Small Kana Extension
             0xAC00...0xD7AF,     // Hangul Syllables
             0x1100...0x11FF,     // Hangul Jamo
             0x3130...0x318F:     // Hangul Compatibility Jamo
            return true
        default:
            return false
        }
    }

    static func countCJKVCharacters(in sourceText: String) -> Int {
        guard !sourceText.isEmpty else { return 0 }

        // Strip % line comments line-by-line while preserving escaped \%.
        let stripped = sourceText
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .map { CtexTextUtilities.stripLineComment(String($0)) }
            .joined(separator: "\n")

        let scalars = stripped.unicodeScalars
        var cursor = scalars.startIndex
        let end = scalars.endIndex
        var count = 0

        while cursor < end {
            let scalar = scalars[cursor]
            if scalar == "\\" {
                skipCommandAndArguments(in: scalars, cursor: &cursor)
            } else {
                if isCJKVScalar(scalar) {
                    count += 1
                }
                cursor = scalars.index(after: cursor)
            }
        }

        return count
    }

    private static func skipCommandAndArguments(
        in scalars: String.UnicodeScalarView,
        cursor: inout String.UnicodeScalarView.Index
    ) {
        let end = scalars.endIndex
        let next = scalars.index(after: cursor)
        guard next < end else {
            cursor = end
            return
        }

        let first = scalars[next]
        let isCmdStart = (first >= "A" && first <= "Z")
            || (first >= "a" && first <= "z")
            || first == "@"
        guard isCmdStart else {
            cursor = scalars.index(after: next)
            return
        }

        var cmdEnd = scalars.index(after: next)
        while cmdEnd < end {
            let c = scalars[cmdEnd]
            let isCmdChar = (c >= "A" && c <= "Z")
                || (c >= "a" && c <= "z")
                || (c >= "0" && c <= "9")
                || c == "@"
            if !isCmdChar { break }
            cmdEnd = scalars.index(after: cmdEnd)
        }

        let cmdName = String(scalars[next..<cmdEnd])
        cursor = cmdEnd
        let skipBraceGroups = nonBodyDirectiveCommands.contains(cmdName)

        while true {
            let saved = cursor
            skipWhitespace(in: scalars, cursor: &cursor)
            if cursor < end, scalars[cursor] == "[" {
                skipBalancedGroup(in: scalars, cursor: &cursor, open: "[", close: "]")
            } else if skipBraceGroups, cursor < end, scalars[cursor] == "{" {
                skipBalancedGroup(in: scalars, cursor: &cursor, open: "{", close: "}")
            } else {
                cursor = saved
                break
            }
        }
    }

    private static func skipBalancedGroup(
        in scalars: String.UnicodeScalarView,
        cursor: inout String.UnicodeScalarView.Index,
        open: Unicode.Scalar,
        close: Unicode.Scalar
    ) {
        let end = scalars.endIndex
        guard cursor < end, scalars[cursor] == open else { return }
        var depth = 1
        var escaped = false
        cursor = scalars.index(after: cursor)
        while cursor < end, depth > 0 {
            let s = scalars[cursor]
            if escaped {
                escaped = false
            } else if s == "\\" {
                escaped = true
            } else if s == open {
                depth += 1
            } else if s == close {
                depth -= 1
            }
            cursor = scalars.index(after: cursor)
        }
    }

    private static func skipWhitespace(
        in scalars: String.UnicodeScalarView,
        cursor: inout String.UnicodeScalarView.Index
    ) {
        let end = scalars.endIndex
        while cursor < end, CharacterSet.whitespacesAndNewlines.contains(scalars[cursor]) {
            cursor = scalars.index(after: cursor)
        }
    }
}

/// Recursive project directory scanner for sidebar file trees.
enum CtexProjectScanner {
    private static let allowedExtensions: Set<String> = [
        "ctex", "json", "md", "txt",
        "svg", "png", "jpg", "jpeg", "webp", "gif", "tiff", "tif", "bmp", "heic",
        "pdf", "ttf", "otf"
    ]

    static func scanDirectory(at url: URL) -> [ProjectFileNode] {
        var visited = Set<URL>()
        return scanDirectory(at: url, visitedCanonicalDirs: &visited)
    }

    private static func scanDirectory(at url: URL, visitedCanonicalDirs: inout Set<URL>) -> [ProjectFileNode] {
        let canonical = ProjectFileService.canonicalURL(url)
        guard visitedCanonicalDirs.insert(canonical).inserted else {
            return []
        }

        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let annotated: [(url: URL, isDirectory: Bool)] = entries.map { entry in
            let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            return (entry, isDir)
        }

        return annotated
            .sorted { lhs, rhs in
                if lhs.isDirectory != rhs.isDirectory { return lhs.isDirectory && !rhs.isDirectory }
                return lhs.url.lastPathComponent.localizedStandardCompare(rhs.url.lastPathComponent) == .orderedAscending
            }
            .compactMap { item -> ProjectFileNode? in
                if item.isDirectory {
                    let children = scanDirectory(at: item.url, visitedCanonicalDirs: &visitedCanonicalDirs)
                    return ProjectFileNode(id: item.url, name: item.url.lastPathComponent, url: item.url, isDirectory: true, children: children)
                }
                let ext = item.url.pathExtension.lowercased()
                guard allowedExtensions.contains(ext) else { return nil }
                return ProjectFileNode(id: item.url, name: item.url.lastPathComponent, url: item.url, isDirectory: false, children: nil)
            }
    }
}
