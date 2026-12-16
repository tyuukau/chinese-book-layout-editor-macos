import Foundation

/// Kind of foldable `.ctex` syntax construct.
enum FoldableRegionKind: Equatable, Hashable, Sendable {
    case environment(String)
    case heading(level: Int)
    case delimiter(Character)
}

/// A single foldable region detected in `.ctex` source text.
struct FoldableRegion: Equatable, Hashable, Sendable {
    let kind: FoldableRegionKind
    /// 1-based starting line number (where the gutter chevron is rendered).
    let startLine: Int
    /// 1-based ending line number included in the fold.
    let endLine: Int
    /// UTF-16 character range collapsed when this region is folded.
    let foldRange: NSRange

    var hiddenLineCount: Int {
        max(1, endLine - startLine)
    }
}

/// An active, collapsed fold range used by `LayoutManager` and `LineNumberView`.
struct FoldedRange: Equatable, Hashable, Sendable {
    let startLine: Int
    let endLine: Int
    /// UTF-16 character range collapsed in the layout manager.
    let range: NSRange

    var hiddenLineCount: Int {
        max(1, endLine - startLine)
    }
}

/// Pure-Swift `.ctex` fold detector matching `computeCtexFoldRange` in `web/js/editor/language.js`.
enum CtexFoldDetector {
    private struct LineInfo {
        let number: Int       // 1-based
        let from: Int         // UTF-16 start offset
        let contentEnd: Int   // UTF-16 offset before trailing newline
        let fullEnd: Int      // UTF-16 offset after trailing newline (or EOF)
        let utf16: [UInt16]
        let trimmed: String   // comment-stripped & whitespace-trimmed (computed once)
        let isBlank: Bool     // raw line has only whitespace
        let beginEnvName: String?
        let headingLevel: Int?
    }

    private static let headingLevels: [String: Int] = [
        "juan": 1,
        "section": 2,
        "subsection": 3,
    ]

    /// Computes all foldable regions in `text`, ordered by `startLine`.
    static func detectRegions(in text: String) -> [FoldableRegion] {
        let lines = buildLines(from: text)
        guard lines.count > 1 else { return [] }

        var regions: [FoldableRegion] = []
        regions.reserveCapacity(lines.count / 4)

        for idx in 0..<lines.count {
            if let region = detectRegion(startingAtIndex: idx, in: lines) {
                regions.append(region)
            }
        }
        return regions
    }

    /// Computes the foldable region starting at 1-based `lineNumber`, if any.
    static func detectRegion(atLine lineNumber: Int, in text: String) -> FoldableRegion? {
        let lines = buildLines(from: text)
        let idx = lineNumber - 1
        guard idx >= 0, idx < lines.count else { return nil }
        return detectRegion(startingAtIndex: idx, in: lines)
    }

    // MARK: - Line Splitting

    private static func buildLines(from text: String) -> [LineInfo] {
        let nsText = text as NSString
        let totalLength = nsText.length
        if totalLength == 0 {
            return [LineInfo(
                number: 1,
                from: 0,
                contentEnd: 0,
                fullEnd: 0,
                utf16: [],
                trimmed: "",
                isBlank: true,
                beginEnvName: nil,
                headingLevel: nil
            )]
        }

        var lines: [LineInfo] = []
        var cursor = 0
        var lineNumber = 1

        while cursor < totalLength {
            var lineStart = 0
            var lineEnd = 0
            var contentsEnd = 0
            nsText.getLineStart(&lineStart, end: &lineEnd, contentsEnd: &contentsEnd, for: NSRange(location: cursor, length: 0))

            let contentLen = contentsEnd - lineStart
            let contentString = nsText.substring(with: NSRange(location: lineStart, length: contentLen))
            let utf16 = Array(contentString.utf16)
            let isBlank = utf16.allSatisfy { $0 == 0x20 || $0 == 0x09 }
            let trimmed: String
            let beginEnvName: String?
            let headingLevel: Int?
            if isBlank {
                trimmed = ""
                beginEnvName = nil
                headingLevel = nil
            } else {
                let stripped = stripLineComment(contentString, utf16: utf16)
                trimmed = stripped.trimmingCharacters(in: .whitespaces)
                beginEnvName = matchBeginEnvironment(trimmed)
                headingLevel = beginEnvName == nil ? matchHeadingLevel(trimmed) : nil
            }

            lines.append(LineInfo(
                number: lineNumber,
                from: lineStart,
                contentEnd: contentsEnd,
                fullEnd: lineEnd,
                utf16: utf16,
                trimmed: trimmed,
                isBlank: isBlank,
                beginEnvName: beginEnvName,
                headingLevel: headingLevel
            ))

            cursor = lineEnd
            lineNumber += 1
        }

        // Trailing empty line after a final newline (matching CodeMirror doc.lines)
        let lastChar = nsText.character(at: totalLength - 1)
        if lastChar == 0x0A || lastChar == 0x0D {
            lines.append(LineInfo(
                number: lineNumber,
                from: totalLength,
                contentEnd: totalLength,
                fullEnd: totalLength,
                utf16: [],
                trimmed: "",
                isBlank: true,
                beginEnvName: nil,
                headingLevel: nil
            ))
        }

        return lines
    }

    // MARK: - Detection Rules

    private static func detectRegion(startingAtIndex startIdx: Int, in lines: [LineInfo]) -> FoldableRegion? {
        let startLine = lines[startIdx]

        // 1. \begin{env} ... \end{env}
        if let envName = startLine.beginEnvName {
            return detectEnvironmentRegion(envName: envName, startingAtIndex: startIdx, in: lines)
        }

        // 2. \juan / \section / \subsection
        if let level = startLine.headingLevel {
            return detectHeadingRegion(level: level, startingAtIndex: startIdx, in: lines)
        }

        // 3. Multi-line unclosed `[` or `{` delimiter
        if let opener = findUnclosedDelimiter(in: startLine.utf16) {
            return detectDelimiterRegion(opener: opener, startingAtIndex: startIdx, in: lines)
        }

        return nil
    }

    private static func detectEnvironmentRegion(
        envName: String,
        startingAtIndex startIdx: Int,
        in lines: [LineInfo]
    ) -> FoldableRegion? {
        let startLine = lines[startIdx]
        let beginPrefix = "\\begin{\(envName)}"
        let endPrefix = "\\end{\(envName)}"
        var depth = 1
        guard startIdx + 1 < lines.count else { return nil }

        for nextIdx in (startIdx + 1)..<lines.count {
            let nextTrimmed = lines[nextIdx].trimmed
            if nextTrimmed.hasPrefix(beginPrefix) {
                depth += 1
            } else if nextTrimmed.hasPrefix(endPrefix) {
                depth -= 1
                if depth == 0 {
                    let endIdx = nextIdx > startIdx + 1 ? nextIdx - 1 : nextIdx
                    let to = lines[endIdx].contentEnd
                    guard to > startLine.contentEnd else { return nil }
                    return FoldableRegion(
                        kind: .environment(envName),
                        startLine: startLine.number,
                        endLine: lines[endIdx].number,
                        foldRange: NSRange(location: startLine.contentEnd, length: to - startLine.contentEnd)
                    )
                }
            }
        }
        return nil
    }

    private static func detectHeadingRegion(
        level: Int,
        startingAtIndex startIdx: Int,
        in lines: [LineInfo]
    ) -> FoldableRegion? {
        let startLine = lines[startIdx]
        var endIdx = lines.count - 1
        if startIdx + 1 < lines.count {
            for nextIdx in (startIdx + 1)..<lines.count {
                if let nextLevel = lines[nextIdx].headingLevel, nextLevel <= level {
                    endIdx = nextIdx - 1
                    break
                }
            }
        }
        while endIdx > startIdx && lines[endIdx].isBlank {
            endIdx -= 1
        }
        guard endIdx > startIdx else { return nil }
        let to = lines[endIdx].contentEnd
        guard to > startLine.contentEnd else { return nil }
        return FoldableRegion(
            kind: .heading(level: level),
            startLine: startLine.number,
            endLine: lines[endIdx].number,
            foldRange: NSRange(location: startLine.contentEnd, length: to - startLine.contentEnd)
        )
    }

    private static func detectDelimiterRegion(
        opener: (ch: UInt16, index: Int),
        startingAtIndex startIdx: Int,
        in lines: [LineInfo]
    ) -> FoldableRegion? {
        let startLine = lines[startIdx]
        let openCh = opener.ch
        let closeCh: UInt16 = (openCh == 0x5B) ? 0x5D : 0x7D // ] or }
        let from = startLine.from + opener.index + 1
        var depth = 0

        for idx in startIdx..<lines.count {
            let line = lines[idx]
            let units = line.utf16
            var col = (idx == startIdx) ? opener.index : 0
            while col < units.count {
                let ch = units[col]
                if ch == 0x5C { // \
                    col = nextUTF16IndexAfterEscape(in: units, from: col)
                    continue
                }
                if ch == 0x25 { // %
                    break
                }
                if ch == openCh {
                    depth += 1
                } else if ch == closeCh {
                    depth -= 1
                    if depth == 0 {
                        guard idx != startIdx else { return nil }
                        let to = line.from + col
                        guard to > from else { return nil }
                        return FoldableRegion(
                            kind: .delimiter(openCh == 0x5B ? "[" : "{"),
                            startLine: startLine.number,
                            endLine: line.number,
                            foldRange: NSRange(location: from, length: to - from)
                        )
                    }
                }
                col += 1
            }
        }
        return nil
    }

    // MARK: - Helpers

    private static func nextUTF16IndexAfterEscape(in units: [UInt16], from backslashIndex: Int) -> Int {
        let next = backslashIndex + 1
        guard next < units.count else { return units.count }
        let unit = units[next]
        if (0xD800...0xDBFF).contains(unit),
           next + 1 < units.count,
           (0xDC00...0xDFFF).contains(units[next + 1]) {
            return next + 2
        }
        return next + 1
    }

    static func stripLineComment(_ text: String) -> String {
        stripLineComment(text, utf16: Array(text.utf16))
    }

    private static func stripLineComment(_ text: String, utf16 units: [UInt16]) -> String {
        var i = 0
        while i < units.count {
            let ch = units[i]
            if ch == 0x5C { // \
                i = nextUTF16IndexAfterEscape(in: units, from: i)
                continue
            }
            if ch == 0x25 { // %
                return (text as NSString).substring(to: i)
            }
            i += 1
        }
        return text
    }

    private static func matchBeginEnvironment(_ trimmed: String) -> String? {
        guard trimmed.hasPrefix("\\begin{") else { return nil }
        let afterOpen = trimmed.index(trimmed.startIndex, offsetBy: 7)
        guard let closeIdx = trimmed[afterOpen...].firstIndex(of: "}") else { return nil }
        let envName = String(trimmed[afterOpen..<closeIdx])
        return envName.isEmpty ? nil : envName
    }

    private static func matchHeadingLevel(_ trimmed: String) -> Int? {
        guard trimmed.hasPrefix("\\") else { return nil }
        let afterSlash = trimmed.index(after: trimmed.startIndex)
        var end = afterSlash
        while end < trimmed.endIndex, trimmed[end].isASCII, trimmed[end].isLetter {
            end = trimmed.index(after: end)
        }
        guard end > afterSlash else { return nil }
        let command = String(trimmed[afterSlash..<end])
        return headingLevels[command]
    }

    private static func findUnclosedDelimiter(in units: [UInt16]) -> (ch: UInt16, index: Int)? {
        var stack: [(ch: UInt16, index: Int)] = []
        var i = 0
        while i < units.count {
            let ch = units[i]
            if ch == 0x5C { // \
                i = nextUTF16IndexAfterEscape(in: units, from: i)
                continue
            }
            if ch == 0x25 { // %
                break
            }
            if ch == 0x5B || ch == 0x7B { // [ or {
                stack.append((ch, i))
            } else if ch == 0x5D || ch == 0x7D { // ] or }
                let expected: UInt16 = (ch == 0x5D) ? 0x5B : 0x7B
                if let last = stack.last, last.ch == expected {
                    stack.removeLast()
                }
            }
            i += 1
        }
        return stack.first
    }
}

/// Manages foldable regions and active folded ranges for a single editor view.
final class CodeFoldingState {
    private(set) var foldableRegionsByLine: [Int: FoldableRegion] = [:]
    private(set) var foldedStartLines: Set<Int> = []
    /// All active folds (including nested), kept shifted across edits until recomputed.
    private var activeFolds: [FoldedRange] = []
    private var hasPendingEditAdjustment = false
    /// Sorted, non-overlapping folded ranges currently active in layout.
    private(set) var effectiveFoldedRanges: [FoldedRange] = []

    var hasFoldableRegions: Bool { !foldableRegionsByLine.isEmpty }
    var hasFoldedRegions: Bool { !effectiveFoldedRanges.isEmpty }

    /// Recomputes all foldable regions from `text` and refreshes `effectiveFoldedRanges`.
    func updateFoldableRegions(for text: String, enabled: Bool = true) {
        if !enabled {
            reset()
            return
        }

        let regions = CtexFoldDetector.detectRegions(in: text)
        var byLine: [Int: FoldableRegion] = [:]
        byLine.reserveCapacity(regions.count)
        for region in regions {
            byLine[region.startLine] = region
        }
        foldableRegionsByLine = byLine

        if hasPendingEditAdjustment {
            hasPendingEditAdjustment = false
            let shiftedAnchors = Set(activeFolds.map(\.range.location))
            foldedStartLines = Set(
                regions
                    .filter { shiftedAnchors.contains($0.foldRange.location) }
                    .map(\.startLine)
            )
        } else {
            foldedStartLines = foldedStartLines.filter { byLine[$0] != nil }
        }
        rebuildEffectiveRanges()
    }

    /// Restores a previously saved set of folded start lines for the current document.
    func restoreFoldedStartLines(_ lines: Set<Int>, for text: String, enabled: Bool = true) {
        hasPendingEditAdjustment = false
        foldedStartLines = enabled ? lines : []
        updateFoldableRegions(for: text, enabled: enabled)
    }

    func reset() {
        foldableRegionsByLine = [:]
        foldedStartLines = []
        activeFolds = []
        hasPendingEditAdjustment = false
        effectiveFoldedRanges = []
    }

    // MARK: - Queries

    func foldableRegion(atLine line: Int) -> FoldableRegion? {
        foldableRegionsByLine[line]
    }

    func isFolded(atLine line: Int) -> Bool {
        foldedStartLines.contains(line)
    }

    /// Returns `true` if `lineNumber` is hidden inside an active fold (i.e., after `startLine` and up to `endLine`).
    func isLineHidden(_ lineNumber: Int) -> Bool {
        for fold in effectiveFoldedRanges {
            if lineNumber > fold.startLine && lineNumber <= fold.endLine {
                return true
            }
            if fold.startLine >= lineNumber {
                break
            }
        }
        return false
    }

    /// Binary search for an effective folded range whose anchor (first char) is `charIndex`.
    func foldedRange(atAnchor charIndex: Int) -> FoldedRange? {
        var low = 0
        var high = effectiveFoldedRanges.count - 1
        while low <= high {
            let mid = (low + high) >> 1
            let loc = effectiveFoldedRanges[mid].range.location
            if loc == charIndex {
                return effectiveFoldedRanges[mid]
            } else if loc < charIndex {
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return nil
    }

    /// Binary search for an effective folded range containing `charIndex` (`location <= charIndex < NSMaxRange`).
    func foldedRange(containing charIndex: Int) -> FoldedRange? {
        var low = 0
        var high = effectiveFoldedRanges.count - 1
        while low <= high {
            let mid = (low + high) >> 1
            let r = effectiveFoldedRanges[mid].range
            if charIndex < r.location {
                high = mid - 1
            } else if charIndex >= NSMaxRange(r) {
                low = mid + 1
            } else {
                return effectiveFoldedRanges[mid]
            }
        }
        return nil
    }

    /// Returns the innermost foldable region starting at or enclosing `line`.
    func innermostFoldableRegion(atLine line: Int) -> FoldableRegion? {
        if let direct = foldableRegionsByLine[line] {
            return direct
        }
        var best: FoldableRegion?
        for region in foldableRegionsByLine.values {
            if region.startLine <= line && line <= region.endLine {
                if let currentBest = best {
                    if region.foldRange.length < currentBest.foldRange.length {
                        best = region
                    }
                } else {
                    best = region
                }
            }
        }
        return best
    }

    /// Returns an active fold starting at or enclosing `line`.
    func activeFold(atOrContainingLine line: Int) -> FoldedRange? {
        for fold in effectiveFoldedRanges {
            if line >= fold.startLine && line <= fold.endLine {
                return fold
            }
        }
        return nil
    }

    // MARK: - Mutations (returning character range to invalidate)

    @discardableResult
    func toggleFold(atLine line: Int) -> NSRange? {
        if foldedStartLines.contains(line) {
            return unfold(atLine: line)
        } else {
            return fold(atLine: line)
        }
    }

    @discardableResult
    func fold(atLine line: Int) -> NSRange? {
        guard let region = foldableRegionsByLine[line], !foldedStartLines.contains(line) else {
            return nil
        }
        foldedStartLines.insert(line)
        rebuildEffectiveRanges()
        return region.foldRange
    }

    @discardableResult
    func unfold(atLine line: Int) -> NSRange? {
        guard foldedStartLines.remove(line) != nil else { return nil }
        let range = foldableRegionsByLine[line]?.foldRange
        rebuildEffectiveRanges()
        return range
    }

    @discardableResult
    func foldAll() -> NSRange? {
        let sortedRegions = foldableRegionsByLine.values.sorted { lhs, rhs in
            if lhs.foldRange.location != rhs.foldRange.location {
                return lhs.foldRange.location < rhs.foldRange.location
            }
            return lhs.foldRange.length > rhs.foldRange.length
        }
        guard !sortedRegions.isEmpty else { return nil }

        // Fold all top-level non-overlapping foldable regions so unfolding one reveals its children.
        var maxEnd = -1
        var topLevelLines: Set<Int> = []
        for region in sortedRegions {
            if region.foldRange.location >= maxEnd {
                topLevelLines.insert(region.startLine)
                maxEnd = NSMaxRange(region.foldRange)
            }
        }

        let previous = foldedStartLines
        foldedStartLines.formUnion(topLevelLines)
        guard foldedStartLines != previous else { return nil }
        rebuildEffectiveRanges()
        return unionOfAllEffectiveOrDetectedRanges()
    }

    @discardableResult
    func unfoldAll() -> NSRange? {
        guard !foldedStartLines.isEmpty || !activeFolds.isEmpty else { return nil }
        let invalidated = unionOfRanges(effectiveFoldedRanges.map(\.range))
        foldedStartLines.removeAll()
        activeFolds.removeAll()
        effectiveFoldedRanges.removeAll()
        hasPendingEditAdjustment = false
        return invalidated
    }

    /// Unfolds any active folds that contain `location` (used for Go to Source / Jump to Line / Find).
    @discardableResult
    func unfoldRanges(containing location: Int) -> NSRange? {
        var removedRanges: [NSRange] = []
        for (line, region) in foldableRegionsByLine where foldedStartLines.contains(line) {
            let r = region.foldRange
            if location >= r.location && location <= NSMaxRange(r) {
                foldedStartLines.remove(line)
                removedRanges.append(r)
            }
        }
        guard !removedRanges.isEmpty else { return nil }
        rebuildEffectiveRanges()
        return unionOfRanges(removedRanges)
    }

    /// Unfolds any active folds that intersect `editRange` before a text mutation.
    @discardableResult
    func unfoldRanges(intersecting editRange: NSRange) -> NSRange? {
        var removedRanges: [NSRange] = []
        let editEnd = NSMaxRange(editRange)
        for (line, region) in foldableRegionsByLine where foldedStartLines.contains(line) {
            let r = region.foldRange
            let foldStart = r.location
            let foldEnd = NSMaxRange(r)
            let intersects: Bool
            if editRange.length == 0 {
                intersects = editRange.location > foldStart && editRange.location < foldEnd
            } else {
                intersects = editRange.location < foldEnd && editEnd > foldStart
            }
            if intersects {
                foldedStartLines.remove(line)
                removedRanges.append(r)
            }
        }
        guard !removedRanges.isEmpty else { return nil }
        rebuildEffectiveRanges()
        return unionOfRanges(removedRanges)
    }

    /// Shifts active folds after an edit before recomputing regions, or drops intersecting ones.
    func adjustForEdit(range editRange: NSRange, changeInLength delta: Int) {
        guard !activeFolds.isEmpty else { return }
        hasPendingEditAdjustment = true
        let (shiftedActive, removedFromActive) = Self.shiftFolds(
            activeFolds,
            editRange: editRange,
            delta: delta
        )
        let (shiftedEffective, removedFromEffective) = Self.shiftFolds(
            effectiveFoldedRanges,
            editRange: editRange,
            delta: delta
        )
        activeFolds = shiftedActive
        effectiveFoldedRanges = shiftedEffective
        foldedStartLines.subtract(removedFromActive.union(removedFromEffective))
    }

    private static func shiftFolds(
        _ folds: [FoldedRange],
        editRange: NSRange,
        delta: Int
    ) -> (adjusted: [FoldedRange], removedStartLines: Set<Int>) {
        let editEnd = NSMaxRange(editRange)
        var adjusted: [FoldedRange] = []
        adjusted.reserveCapacity(folds.count)
        var removedStartLines: Set<Int> = []
        for fold in folds {
            let foldStart = fold.range.location
            let foldEnd = NSMaxRange(fold.range)
            if editEnd <= foldStart {
                let shiftedLoc = max(0, foldStart + delta)
                adjusted.append(FoldedRange(
                    startLine: fold.startLine,
                    endLine: fold.endLine,
                    range: NSRange(location: shiftedLoc, length: fold.range.length)
                ))
            } else if editRange.location >= foldEnd {
                adjusted.append(fold)
            } else {
                removedStartLines.insert(fold.startLine)
            }
        }
        return (adjusted, removedStartLines)
    }

    /// Adjusts a zero-length caret selection so arrow-key navigation skips cleanly over folded ranges.
    func adjustedSelection(from oldRange: NSRange, to newRange: NSRange) -> NSRange {
        guard newRange.length == 0, !effectiveFoldedRanges.isEmpty else { return newRange }
        let loc = newRange.location
        guard let fold = foldedRange(containing: loc) else { return newRange }
        // Allow landing right at `fold.range.location` (end of the header line / before the badge).
        guard loc > fold.range.location && loc < NSMaxRange(fold.range) else { return newRange }

        if loc >= oldRange.location {
            return NSRange(location: NSMaxRange(fold.range), length: 0)
        } else {
            return NSRange(location: fold.range.location, length: 0)
        }
    }

    // MARK: - Private

    private func rebuildEffectiveRanges() {
        let activeRegions = foldedStartLines
            .compactMap { foldableRegionsByLine[$0] }
            .sorted { lhs, rhs in
                if lhs.foldRange.location != rhs.foldRange.location {
                    return lhs.foldRange.location < rhs.foldRange.location
                }
                return lhs.foldRange.length > rhs.foldRange.length
            }

        activeFolds = activeRegions.map {
            FoldedRange(startLine: $0.startLine, endLine: $0.endLine, range: $0.foldRange)
        }

        var result: [FoldedRange] = []
        result.reserveCapacity(activeRegions.count)
        var coveredEnd = -1

        for region in activeRegions {
            let start = region.foldRange.location
            let end = NSMaxRange(region.foldRange)
            guard start >= coveredEnd, region.foldRange.length > 0 else { continue }
            result.append(FoldedRange(
                startLine: region.startLine,
                endLine: region.endLine,
                range: region.foldRange
            ))
            coveredEnd = end
        }

        effectiveFoldedRanges = result
    }

    private func unionOfAllEffectiveOrDetectedRanges() -> NSRange? {
        unionOfRanges(effectiveFoldedRanges.map(\.range))
    }

    private func unionOfRanges(_ ranges: [NSRange]) -> NSRange? {
        guard let first = ranges.first else { return nil }
        return ranges.dropFirst().reduce(first) { NSUnionRange($0, $1) }
    }
}
