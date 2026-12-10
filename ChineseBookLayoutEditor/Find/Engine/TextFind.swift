//
//  TextFind.swift
//  Adapted from CotEditor (Apache License 2.0, © 2015-2026 1024jp)
//

import Foundation

struct TextFind: Equatable, Sendable {
    typealias ReplacementItem = ValueRange<String>

    enum Action: Sendable {
        case find
        case replace
    }

    enum Mode: Equatable, Sendable {
        case textual(options: String.CompareOptions, fullWord: Bool)
        case regularExpression(options: NSRegularExpression.Options, unescapesReplacement: Bool)
    }

    enum Error: Swift.Error, LocalizedError, Equatable, Sendable {
        case regularExpression(reason: String)
        case emptyFindString
        case emptyInSelectionSearch

        var errorDescription: String? {
            switch self {
            case .regularExpression:
                "Invalid regular expression"
            case .emptyFindString:
                "The search text is empty."
            case .emptyInSelectionSearch:
                "The “In Selection” option is on, but nothing is selected."
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .regularExpression(let reason):
                reason
            case .emptyFindString:
                "Enter text to find."
            case .emptyInSelectionSearch:
                "Select the text to search in the document, or turn off the “In Selection” option."
            }
        }
    }

    struct Pattern: Equatable, Sendable {
        let findString: String
        let mode: TextFind.Mode

        fileprivate let regex: NSRegularExpression?
        fileprivate let fullWordChecker: NSRegularExpression?

        init(findString: String, mode: TextFind.Mode) throws(TextFind.Error) {
            guard !findString.isEmpty else {
                throw .emptyFindString
            }

            switch mode {
            case .textual(let options, let isFullWord):
                assert(!options.contains(.backwards))
                self.regex = nil
                self.fullWordChecker = isFullWord
                    ? try! NSRegularExpression(pattern: #"^(?:\W|\b)(?>[\s\S]*)(?:\b|(?<=\W))$"#)
                    : nil

            case .regularExpression(let options, _):
                do {
                    self.regex = try NSRegularExpression(pattern: findString, options: options)
                } catch {
                    throw .regularExpression(reason: error.localizedDescription)
                }
                self.fullWordChecker = nil
            }

            self.findString = findString
            self.mode = mode
        }

        static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.findString.compare(rhs.findString, options: .literal) == .orderedSame
                && lhs.mode == rhs.mode
        }
    }

    // MARK: Properties

    var findString: String { pattern.findString }
    var mode: TextFind.Mode { pattern.mode }
    let inSelection: Bool

    let string: String
    let lineEnding: FindLineEnding?
    let selectedRanges: [NSRange]

    private let pattern: Pattern
    private let scopeRanges: [NSRange]

    // MARK: Lifecycle

    init(for string: String, pattern: Pattern, lineEnding: FindLineEnding? = nil) {
        self.pattern = pattern
        self.inSelection = false
        self.string = string
        self.lineEnding = lineEnding
        self.selectedRanges = [NSRange(location: 0, length: 0)]
        self.scopeRanges = [string.utf16Range]
    }

    init(
        for string: String,
        pattern: Pattern,
        lineEnding: FindLineEnding? = nil,
        inSelection: Bool = false,
        selectedRanges: [NSRange]
    ) throws(TextFind.Error) {
        let effectiveSelected = selectedRanges.isEmpty ? [NSRange(location: 0, length: 0)] : selectedRanges

        guard !inSelection || !effectiveSelected.allSatisfy(\.isEmpty) else {
            throw .emptyInSelectionSearch
        }

        self.pattern = pattern
        self.inSelection = inSelection
        self.string = string
        self.lineEnding = lineEnding
        self.selectedRanges = effectiveSelected
        self.scopeRanges = inSelection ? effectiveSelected : [string.utf16Range]
    }

    // MARK: Public API

    var numberOfCaptureGroups: Int {
        pattern.regex?.numberOfCaptureGroups ?? 0
    }

    var scopeRange: Range<Int> {
        let low = scopeRanges.map(\.lowerBound).min() ?? 0
        let high = scopeRanges.map(\.upperBound).max() ?? 0
        return low..<high
    }

    var matches: [NSRange] {
        get throws(CancellationError) {
            var ranges: [NSRange] = []
            for range in scopeRanges {
                enumerateMatches(in: range) { matchedRange, _, _ in
                    ranges.append(matchedRange)
                }
                guard !Task.isCancelled else { throw CancellationError() }
            }
            return ranges
        }
    }

    func find(
        in matches: [NSRange],
        forward: Bool,
        includingSelection: Bool = false,
        wraps: Bool
    ) -> (range: NSRange, wrapped: Bool)? {
        assert(forward || !includingSelection)

        guard !matches.isEmpty else { return nil }

        if inSelection {
            guard let foundRange = forward ? matches.first : matches.last else { return nil }
            return (range: foundRange, wrapped: false)
        }

        let selectedRange = selectedRanges.first ?? NSRange(location: 0, length: 0)
        let startLocation = forward
            ? (includingSelection ? selectedRange.lowerBound : selectedRange.upperBound)
            : (includingSelection ? selectedRange.upperBound : selectedRange.lowerBound)

        if forward {
            var index = matches.partitioningIndex { $0.lowerBound >= startLocation }
            if !includingSelection, index < matches.endIndex, matches[index] == selectedRange {
                matches.formIndex(after: &index)
            }
            if index < matches.endIndex {
                return (range: matches[index], wrapped: false)
            }
        } else {
            let index = matches.partitioningIndex { $0.upperBound > startLocation }
            if index > matches.startIndex {
                var foundIndex = matches.index(before: index)
                if matches[foundIndex] == selectedRange {
                    if foundIndex > matches.startIndex {
                        matches.formIndex(before: &foundIndex)
                    } else {
                        foundIndex = matches.endIndex
                    }
                }
                if foundIndex < matches.endIndex {
                    return (range: matches[foundIndex], wrapped: false)
                }
            }
        }

        guard wraps,
              let foundRange = forward ? matches.first : matches.last
        else { return nil }

        return (range: foundRange, wrapped: true)
    }

    func replace(with replacementString: String) -> ReplacementItem? {
        let selectedRange = selectedRanges.first ?? NSRange(location: 0, length: 0)

        switch mode {
        case .textual(let options, _):
            var firstRange: NSRange?
            enumerateTextualMatches(in: selectedRange, options: options) { range, _, stop in
                firstRange = range
                stop = true
            }
            guard let matchedRange = firstRange else { return nil }
            return ReplacementItem(value: normalizeLineEndings(in: replacementString), range: matchedRange)

        case .regularExpression:
            guard let regex = pattern.regex,
                  let match = regex.firstMatch(
                      in: string,
                      options: [.withTransparentBounds, .withoutAnchoringBounds],
                      range: selectedRange
                  ),
                  match.range.upperBound <= selectedRange.upperBound
            else { return nil }

            let template = self.replacementString(from: replacementString)
            let replacedString = regex.replacementString(for: match, in: string, offset: 0, template: template)
            return ReplacementItem(value: normalizeLineEndings(in: replacedString), range: match.range)
        }
    }

    func findAll(using block: (_ matches: [NSRange], _ stop: inout Bool) -> Void) throws(CancellationError) {
        for range in scopeRanges {
            var ioStop = false
            enumerateMatches(in: range) { matchedRange, match, stop in
                let matches: [NSRange] = if let match {
                    (0..<match.numberOfRanges).map(match.range(at:))
                } else {
                    [matchedRange]
                }
                block(matches, &ioStop)
                stop = ioStop
            }
            guard !Task.isCancelled else { throw CancellationError() }
            guard !ioStop else { break }
        }
    }

    func replaceAll(
        with replacementString: String,
        using block: (_ range: NSRange, _ stop: inout Bool) -> Void = { _, _ in }
    ) throws(CancellationError) -> (replacementItems: [ReplacementItem], selectedRanges: [NSRange]?) {
        let nsString = string as NSString
        let template = self.replacementString(from: replacementString)
        let normalizedReplacementString = normalizeLineEndings(in: template)
        var replacementItems: [ReplacementItem] = []
        var newSelectedRanges: [NSRange] = []
        var locationOffset = 0

        for scopeRange in scopeRanges {
            let scopeString = NSMutableString()
            var location = scopeRange.lowerBound
            var ioStop = false

            enumerateMatches(in: scopeRange) { matchedRange, match, stop in
                let replacedString: String = if let match, let regex = match.regularExpression {
                    normalizeLineEndings(
                        in: regex.replacementString(for: match, in: string, offset: 0, template: template)
                    )
                } else {
                    normalizedReplacementString
                }

                scopeString.append(nsString.substring(with: NSRange(location: location, length: matchedRange.lowerBound - location)))
                scopeString.append(replacedString)
                location = matchedRange.upperBound

                block(matchedRange, &ioStop)
                stop = ioStop
            }

            guard !Task.isCancelled else { throw CancellationError() }
            guard !ioStop else { break }

            scopeString.append(nsString.substring(with: NSRange(location: location, length: scopeRange.upperBound - location)))

            let originalString = nsString.substring(with: scopeRange)
            if scopeString.compare(originalString, options: .literal) != .orderedSame {
                replacementItems.append(ReplacementItem(value: scopeString.copy() as! String, range: scopeRange))
            }

            if inSelection {
                newSelectedRanges.append(NSRange(location: scopeRange.location + locationOffset, length: scopeString.length))
                locationOffset += scopeString.length - scopeRange.length
            }
        }

        newSelectedRanges.removeDuplicatesPreservingOrder()
        return (replacementItems, inSelection ? newSelectedRanges : nil)
    }

    // MARK: Private Helpers

    private func normalizeLineEndings(in text: String) -> String {
        guard let lineEnding, text.contains(where: \.isNewline) else { return text }
        return text.replacingLineEndings(with: lineEnding)
    }

    private func replacementString(from text: String) -> String {
        switch mode {
        case .regularExpression(_, let unescapes) where unescapes:
            text.unescapedTemplate
        case .regularExpression, .textual:
            text
        }
    }

    private func checkFullWord(in range: NSRange) -> Bool {
        guard let fullWordChecker = pattern.fullWordChecker else { return true }
        return fullWordChecker.firstMatch(in: string, options: .withTransparentBounds, range: range) != nil
    }

    private func enumerateMatches(
        in range: NSRange,
        using block: (_ matchedRange: NSRange, _ match: NSTextCheckingResult?, _ stop: inout Bool) -> Void
    ) {
        switch mode {
        case .textual(let options, _):
            enumerateTextualMatches(in: range, options: options, using: block)
        case .regularExpression:
            enumerateRegularExpressionMatches(in: range, using: block)
        }
    }

    private func enumerateTextualMatches(
        in range: NSRange,
        options: String.CompareOptions,
        using block: (_ matchedRange: NSRange, _ match: NSTextCheckingResult?, _ stop: inout Bool) -> Void
    ) {
        guard !string.isEmpty else { return }

        let nsString = string as NSString
        var searchRange = range

        while searchRange.location < range.upperBound {
            guard !Task.isCancelled else { return }

            searchRange.length = range.upperBound - searchRange.location
            let foundRange = nsString.range(of: findString, options: options, range: searchRange)

            guard !foundRange.isEmpty, foundRange.upperBound <= range.upperBound else { break }

            guard checkFullWord(in: foundRange) else {
                searchRange.location = foundRange.location + 1
                continue
            }

            searchRange.location = foundRange.upperBound

            var stop = false
            block(foundRange, nil, &stop)
            guard !stop else { return }
        }
    }

    private func enumerateRegularExpressionMatches(
        in range: NSRange,
        using block: (_ matchedRange: NSRange, _ match: NSTextCheckingResult?, _ stop: inout Bool) -> Void
    ) {
        guard let regex = pattern.regex else { return }
        let options: NSRegularExpression.MatchingOptions = [.withTransparentBounds, .withoutAnchoringBounds, .reportProgress]
        var progressCount = 0

        regex.enumerateMatches(in: string, options: options, range: range) { result, _, stop in
            if result == nil {
                progressCount &+= 1
                guard progressCount.isMultiple(of: 256) else { return }
            }

            guard !Task.isCancelled else {
                stop.pointee = true
                return
            }

            guard let result else { return }
            guard result.range.upperBound <= range.upperBound else { return }

            var ioStop = false
            block(result.range, result, &ioStop)
            if ioStop {
                stop.pointee = true
            }
        }
    }
}

private extension String {
    var unescapedTemplate: String {
        self.replacing(/\\([0tnr"'\\])/.matchingSemantics(.unicodeScalar)) { match in
            switch match.1 {
            case "0": "\0"
            case "t": "\t"
            case "n": "\n"
            case "r": "\r"
            case "\"": "\""
            case "'": "'"
            case "\\": #"\\"#
            default: String(match.0)
            }
        }
    }
}
