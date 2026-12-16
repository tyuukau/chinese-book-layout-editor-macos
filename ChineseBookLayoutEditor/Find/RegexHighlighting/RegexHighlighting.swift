//
//  RegexHighlighting.swift
//  Adapted from CotEditor's RegexHighlighting package (Apache License 2.0, © 2018-2026 1024jp)
//

import AppKit
import Foundation

enum RegexParseMode: Hashable, Sendable {
    case search
    case replacement(unescapes: Bool)

    func validate(pattern: String) -> Bool {
        switch self {
        case .search:
            (try? NSRegularExpression(pattern: pattern)) != nil
        case .replacement:
            true
        }
    }
}

enum RegexSyntaxType: CaseIterable, Sendable {
    case character
    case backReference
    case symbol
    case quantifier
    case anchor

    private static let compiledRegexes: [RegexSyntaxType: [RegexParseMode: [NSRegularExpression]]] = {
        var table: [RegexSyntaxType: [RegexParseMode: [NSRegularExpression]]] = [:]
        let modes: [RegexParseMode] = [.search, .replacement(unescapes: false), .replacement(unescapes: true)]
        for syntaxType in RegexSyntaxType.allCases {
            var byMode: [RegexParseMode: [NSRegularExpression]] = [:]
            for mode in modes {
                byMode[mode] = syntaxType.patterns(for: mode)
                    .map { #"(?<!\\)(?:\\\\)*("# + $0 + ")" }
                    .compactMap { try? NSRegularExpression(pattern: $0) }
            }
            table[syntaxType] = byMode
        }
        return table
    }()

    func ranges(in string: String, mode: RegexParseMode = .search) -> [NSRange] {
        let regexes = Self.compiledRegexes[self]?[mode] ?? []
        var ranges = regexes
            .flatMap { $0.matches(in: string, range: NSRange(location: 0, length: string.utf16.count)) }
            .map { (self == .character) ? $0.range : $0.range(at: 1) }

        if case .search = mode {
            let (quotedRanges, quoteEndRanges) = string.rangesForRegularExpressionQuotes()
            let scan = string.rangesForRegularExpressionBrackets(excluding: quotedRanges)

            let literalRanges = quotedRanges + quoteEndRanges + scan.comments + scan.commentEnds
            if !literalRanges.isEmpty {
                ranges.removeAll { range in
                    literalRanges.contains { literalRange in
                        literalRange.lowerBound < range.upperBound && range.lowerBound < literalRange.upperBound
                    }
                }
            }

            switch self {
            case .character:
                ranges += scan.bracketContents
            case .symbol:
                ranges += quoteEndRanges.filter { range in !scan.comments.contains { $0.contains(range.location) } }
                ranges += scan.commentEnds
                ranges += scan.brackets
            default:
                break
            }
        }

        return ranges
    }

    private func patterns(for mode: RegexParseMode) -> [String] {
        switch mode {
        case .search:
            switch self {
            case .character:
                [
                    #"\."#,
                    #"\\[^ABbGkZzQE1-9]"#,
                    #"\\[sdDefnrsStwWX]"#,
                    #"\\v"#,
                    #"\\\\"#,
                    #"\\c(?s:.)"#,
                    #"\\N\{[a-zA-Z0-9 -]+\}"#,
                    #"\\[pP]\{[^}]+\}"#,
                    #"\\u[0-9a-fA-F]{4}"#,
                    #"\\U[0-9a-fA-F]{8}"#,
                    #"\\x\{[0-9a-fA-F]{1,7}\}"#,
                    #"\\x[0-9a-fA-F]{1,2}"#,
                    #"\\0(?:[0-3][0-7]{0,2}|[4-7][0-7]?)"#,
                ]
            case .backReference:
                [
                    #"\\[1-9]+"#,
                    #"\\k<[a-zA-Z][a-zA-Z0-9]*>"#,
                ]
            case .symbol:
                [
                    #"\(\?(:|>|#|=|!|<=|<!|[-dimsuwx]+:?|<[a-zA-Z][a-zA-Z0-9]*>)"#,
                    #"[()|]"#,
                    #"\\[QE]"#,
                ]
            case .quantifier:
                [
                    #"[*+?]"#,
                    #"\{[0-9]+(,[0-9]*)?\}"#,
                ]
            case .anchor:
                [
                    #"[$^]"#,
                    #"\\[ABbGZz]"#,
                ]
            }

        case .replacement(let unescapes):
            switch self {
            case .character where unescapes:
                [#"\\[$0tnr"'\\]"#]
            case .backReference:
                [#"\$[0-9]+"#]
            default:
                []
            }
        }
    }
}

struct RegexTheme {
    var character: NSColor
    var backReference: NSColor
    var symbol: NSColor
    var quantifier: NSColor
    var anchor: NSColor

    static let `default` = RegexTheme(
        character: .systemGreen,
        backReference: .systemPurple,
        symbol: .systemBlue,
        quantifier: .systemOrange,
        anchor: .systemTeal
    )

    func color(for type: RegexSyntaxType) -> NSColor {
        switch type {
        case .character: character
        case .backReference: backReference
        case .symbol: symbol
        case .quantifier: quantifier
        case .anchor: anchor
        }
    }
}

extension NSTextView {
    @MainActor
    func highlightAsRegularExpressionPattern(
        mode: RegexParseMode,
        theme: RegexTheme = .default,
        enabled: Bool = true
    ) {
        guard let layoutManager else { return }

        let fullRange = NSRange(location: 0, length: string.utf16.count)
        if fullRange.length > 0 {
            layoutManager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: fullRange)
        }

        guard enabled, fullRange.length > 0, mode.validate(pattern: string) else { return }

        for type in RegexSyntaxType.allCases.reversed() {
            let color = theme.color(for: type)
            for range in type.ranges(in: string, mode: mode) where range.upperBound <= fullRange.length {
                layoutManager.addTemporaryAttribute(.foregroundColor, value: color, forCharacterRange: range)
            }
        }
    }
}

// MARK: - Private Scanning Helpers

private struct RegexBracketRanges {
    var brackets: [NSRange] = []
    var bracketContents: [NSRange] = []
    var comments: [NSRange] = []
    var commentEnds: [NSRange] = []
}

private extension StringProtocol {
    func rangesForRegularExpressionQuotes() -> (quoted: [NSRange], ends: [NSRange]) {
        let scalars = unicodeScalars
        var quoteStartIndex: Index?
        var quoteRanges: [Range<Index>] = []
        var endRanges: [Range<Index>] = []
        var lastIndex: Index?
        var lastScalar: Unicode.Scalar?
        var backslashCount = 0
        var isControlCharacter = false

        for (index, scalar) in zip(scalars.indices, scalars) {
            if isControlCharacter {
                isControlCharacter = false
                backslashCount = 0
                lastScalar = nil
                continue
            }

            if lastScalar == "\\", let lastIndex {
                switch (scalar, quoteStartIndex) {
                case ("Q", .none) where !backslashCount.isMultiple(of: 2):
                    quoteStartIndex = scalars.index(after: index)
                case ("E", .some(let startIndex)):
                    quoteRanges.append(startIndex..<lastIndex)
                    endRanges.append(lastIndex..<scalars.index(after: index))
                    quoteStartIndex = nil
                case ("c", .none) where !backslashCount.isMultiple(of: 2):
                    isControlCharacter = true
                default:
                    break
                }
            }

            backslashCount = (scalar == "\\") ? (backslashCount + 1) : 0
            lastIndex = index
            lastScalar = scalar
        }

        if let quoteStartIndex {
            quoteRanges.append(quoteStartIndex..<endIndex)
        }

        return (quoteRanges.map { NSRange($0, in: self) }, endRanges.map { NSRange($0, in: self) })
    }

    func rangesForRegularExpressionBrackets(excluding excludedRanges: [NSRange] = []) -> RegexBracketRanges {
        let scalars = unicodeScalars
        var excludedSlice = excludedRanges[...]
        var ranges = RegexBracketRanges()

        var openBracket: (index: Index, contentIndex: Index)?
        var commentStartIndex: Index?
        var depth = 0
        var isFirst = false
        var isNegatable = false
        var isEscaped = false
        var isControlCharacter = false

        for index in scalars.indices {
            if !excludedSlice.isEmpty {
                let location = index.utf16Offset(in: self)
                excludedSlice = excludedSlice.drop { $0.upperBound <= location }
                if excludedSlice.first?.contains(location) == true { continue }
            }

            if let commentStart = commentStartIndex {
                if scalars[index] == ")" {
                    ranges.comments.append(NSRange(commentStart..<index, in: self))
                    ranges.commentEnds.append(NSRange(index..<scalars.index(after: index), in: self))
                    commentStartIndex = nil
                }
                continue
            }

            if isControlCharacter {
                isControlCharacter = false
                isFirst = false
                isNegatable = false
                continue
            }

            switch (scalars[index], openBracket) {
            case ("\\", _):
                isFirst = false
                isNegatable = false
                isEscaped.toggle()

            case ("c", _) where isEscaped:
                isControlCharacter = true
                isFirst = false
                isNegatable = false
                isEscaped = false

            case ("(", .none) where !isEscaped && scalars[scalars.index(after: index)...].starts(with: "?#".unicodeScalars):
                commentStartIndex = scalars.index(index, offsetBy: 3)

            case ("[", .none) where !isEscaped:
                openBracket = (index, scalars.index(after: index))
                isFirst = true
                isNegatable = true

            case ("[", .some) where !isEscaped:
                depth += 1
                isFirst = true
                isNegatable = true

            case ("]", .some(let bracket)) where !isEscaped && !isFirst:
                if depth == 0 {
                    ranges.brackets.append(NSRange(bracket.index..<scalars.index(after: index), in: self))
                    ranges.bracketContents.append(NSRange(bracket.contentIndex..<index, in: self))
                    openBracket = nil
                } else {
                    depth -= 1
                }

            case ("^", _) where isNegatable:
                if depth == 0 {
                    openBracket?.contentIndex = scalars.index(after: index)
                }
                isNegatable = false

            default:
                isFirst = false
                isNegatable = false
                isEscaped = false
            }
        }

        return ranges
    }
}
