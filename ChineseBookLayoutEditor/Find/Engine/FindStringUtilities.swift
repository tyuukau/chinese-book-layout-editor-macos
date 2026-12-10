import AppKit
import Foundation

// MARK: - ValueRange

struct ValueRange<Value>: Equatable where Value: Equatable {
    var value: Value
    var range: NSRange
}

extension ValueRange: Sendable where Value: Sendable {}

// MARK: - LineEnding

enum FindLineEnding: String, Equatable, Sendable {
    case lf = "\n"
    case crlf = "\r\n"
    case cr = "\r"

    static func detect(in string: String) -> FindLineEnding {
        if string.contains("\r\n") { return .crlf }
        if string.contains("\r") { return .cr }
        return .lf
    }
}

extension String {
    var utf16Range: NSRange {
        NSRange(location: 0, length: utf16.count)
    }

    var utf16Length: Int {
        utf16.count
    }

    func replacingLineEndings(with lineEnding: FindLineEnding) -> String {
        guard contains(where: { $0 == "\r" || $0 == "\n" || $0 == "\r\n" }) else { return self }
        let normalized = replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        if lineEnding == .lf {
            return normalized
        }
        return normalized.replacingOccurrences(of: "\n", with: lineEnding.rawValue)
    }
}

// MARK: - NSRange Helpers

extension NSRange {
    var isEmpty: Bool {
        length == 0
    }

    var isNotFound: Bool {
        location == NSNotFound
    }

    func shifted(by delta: Int) -> NSRange {
        NSRange(location: location + delta, length: length)
    }

    func clamped(around target: NSRange, maxLength: Int) -> NSRange {
        guard length > maxLength else { return self }
        let half = maxLength / 2
        let center = target.location + target.length / 2
        let minStart = location
        let maxStart = max(minStart, NSMaxRange(self) - maxLength)
        let start = max(minStart, min(center - half, maxStart))
        let end = min(NSMaxRange(self), start + maxLength)
        return NSRange(location: start, length: max(0, end - start))
    }
}

// MARK: - Collection Binary Search

extension RandomAccessCollection {
    /// Returns the index of the first element satisfying `predicate` in a partitioned collection.
    func partitioningIndex(where predicate: (Element) throws -> Bool) rethrows -> Index {
        var low = startIndex
        var high = endIndex
        while low < high {
            let mid = index(low, offsetBy: distance(from: low, to: high) / 2)
            if try predicate(self[mid]) {
                high = mid
            } else {
                low = index(after: mid)
            }
        }
        return low
    }
}

extension Array where Element: Equatable {
    mutating func removeDuplicatesPreservingOrder() {
        var result: [Element] = []
        result.reserveCapacity(count)
        for item in self where !result.contains(item) {
            result.append(item)
        }
        self = result
    }

    mutating func appendUnique(_ value: Element, maximum: Int) {
        removeAll { $0 == value }
        insert(value, at: 0)
        if count > maximum {
            removeLast(count - maximum)
        }
    }
}

// MARK: - LineCounter

/// Fast UTF-16 line-number and line-range lookup table (adapted from CotEditor).
struct LineCounter: Sendable {
    private let lineStarts: [Int]
    private let utf16Length: Int
    private let string: String

    init(string: String) {
        self.string = string
        let ns = string as NSString
        self.utf16Length = ns.length
        var starts: [Int] = [0]
        var index = 0
        while index < ns.length {
            let lineRange = ns.lineRange(for: NSRange(location: index, length: 0))
            let next = NSMaxRange(lineRange)
            if next <= index { break }
            if next < ns.length {
                starts.append(next)
            }
            index = next
        }
        self.lineStarts = starts
    }

    /// 1-based line number containing UTF-16 offset `location`.
    func lineNumber(at location: Int) -> Int {
        let clamped = max(0, min(location, utf16Length))
        let idx = lineStarts.partitioningIndex { $0 > clamped }
        return max(1, idx)
    }

    /// UTF-16 range of the line contents (excluding trailing newline characters) containing `range`.
    func lineContentsRange(for range: NSRange) -> NSRange {
        let clampedLoc = max(0, min(range.location, utf16Length))
        var start = 0
        var end = 0
        var contentsEnd = 0
        (string as NSString).getLineStart(&start, end: &end, contentsEnd: &contentsEnd, for: NSRange(location: clampedLoc, length: 0))
        return NSRange(location: start, length: max(0, contentsEnd - start))
    }
}

// MARK: - AttributedString Head Truncation

extension AttributedString {
    /// Truncates characters from the start so at most `offset` characters remain before `index`.
    mutating func truncateHead(until index: AttributedString.Index, offset: Int) {
        let prefixCount = characters.distance(from: startIndex, to: index)
        guard prefixCount > offset else { return }
        let cutIndex = characters.index(index, offsetBy: -offset)
        let prefix = AttributedString("…")
        replaceSubrange(startIndex..<cutIndex, with: prefix)
    }
}

// MARK: - Capture Group Highlight Colors

extension NSColor {
    /// Default highlighter tint used for Find All / Highlight All.
    static var findHighlighterColor: NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark
                ? NSColor.systemYellow.withAlphaComponent(0.32)
                : NSColor.systemYellow.withAlphaComponent(0.45)
        }
    }

    /// Decomposes a base highlight color into `count` distinct translucent tints (index 0 = full match, 1... = capture groups).
    func decompose(into count: Int) -> [NSColor] {
        guard count > 1 else { return [self] }
        let palette: [NSColor] = [
            self,
            NSColor.systemBlue.withAlphaComponent(0.28),
            NSColor.systemGreen.withAlphaComponent(0.28),
            NSColor.systemPink.withAlphaComponent(0.28),
            NSColor.systemOrange.withAlphaComponent(0.28),
            NSColor.systemPurple.withAlphaComponent(0.28),
            NSColor.systemTeal.withAlphaComponent(0.28),
        ]
        return (0..<count).map { palette[$0 % palette.count] }
    }
}
