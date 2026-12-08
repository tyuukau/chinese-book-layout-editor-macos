import Foundation

struct Highlight: Equatable, Sendable {
    let type: SyntaxType
    let range: NSRange
}

struct SyntaxHighlightRule: Sendable, Equatable {
    let type: SyntaxType
    let pattern: String
    let isMultiline: Bool
    let ignoresCase: Bool

    init(
        type: SyntaxType,
        pattern: String,
        isMultiline: Bool = false,
        ignoresCase: Bool = false
    ) {
        self.type = type
        self.pattern = pattern
        self.isMultiline = isMultiline
        self.ignoresCase = ignoresCase
    }
}

struct RegexHighlightParser: Sendable {
    private struct CompiledRule: Sendable {
        let type: SyntaxType
        let regex: NSRegularExpression
    }

    private let compiledRules: [CompiledRule]

    init(rules: [SyntaxHighlightRule]) {
        self.compiledRules = rules.compactMap { rule in
            var options: NSRegularExpression.Options = [.anchorsMatchLines]
            if rule.isMultiline {
                options.insert(.dotMatchesLineSeparators)
            }
            if rule.ignoresCase {
                options.insert(.caseInsensitive)
            }
            guard let regex = try? NSRegularExpression(pattern: rule.pattern, options: options) else {
                return nil
            }
            return CompiledRule(type: rule.type, regex: regex)
        }
    }

    func parseHighlights(in string: String, range: NSRange? = nil) -> [Highlight] {
        let nsString = string as NSString
        let targetRange = range ?? NSRange(location: 0, length: nsString.length)
        guard targetRange.length > 0, NSMaxRange(targetRange) <= nsString.length else {
            return []
        }

        let priorityOrder: [SyntaxType] = [
            .comments,
            .characters,
            .strings,
            .keywords,
            .commands,
            .types,
            .attributes,
            .values,
            .numbers,
            .variables
        ]

        var buckets: [SyntaxType: [NSRange]] = [:]
        for compiled in compiledRules {
            if Task.isCancelled { return [] }
            let matches = compiled.regex.matches(in: string, range: targetRange)
            for match in matches {
                let matchRange = match.numberOfRanges > 1 && match.range(at: 1).location != NSNotFound
                    ? match.range(at: 1)
                    : match.range
                if matchRange.length > 0 {
                    buckets[compiled.type, default: []].append(matchRange)
                }
            }
        }

        return Self.resolveOverlaps(buckets: buckets, priorityOrder: priorityOrder)
    }

    private static func resolveOverlaps(
        buckets: [SyntaxType: [NSRange]],
        priorityOrder: [SyntaxType]
    ) -> [Highlight] {
        var accepted: [Highlight] = []
        var occupiedRanges: [NSRange] = []

        for type in priorityOrder {
            guard let ranges = buckets[type], !ranges.isEmpty else { continue }
            let sorted = ranges.sorted {
                if $0.location != $1.location { return $0.location < $1.location }
                return $0.length > $1.length
            }

            for candidate in sorted {
                if !overlaps(candidate, with: occupiedRanges) {
                    accepted.append(Highlight(type: type, range: candidate))
                    occupiedRanges.append(candidate)
                }
            }
        }

        return accepted.sorted { $0.range.location < $1.range.location }
    }

    private static func overlaps(_ candidate: NSRange, with occupied: [NSRange]) -> Bool {
        let candidateEnd = NSMaxRange(candidate)
        for existing in occupied {
            if candidate.location < NSMaxRange(existing) && candidateEnd > existing.location {
                return true
            }
        }
        return false
    }
}
