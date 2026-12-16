import Foundation

/// Shared lightweight `.ctex` comment-stripping utilities used across outline extraction,
/// glyph inspection, and diagnostics.
enum CtexTextUtilities {
    /// Strips an unescaped `% ...` line comment from a single line, preserving `\%` and other escapes.
    static func stripLineComment(_ line: String) -> String {
        var result = ""
        result.reserveCapacity(line.count)
        var escaped = false
        for ch in line {
            if escaped {
                result.append(ch)
                escaped = false
            } else if ch == "\\" {
                result.append(ch)
                escaped = true
            } else if ch == "%" {
                break
            } else {
                result.append(ch)
            }
        }
        return result
    }

    /// Splits `text` into lines normalizing `\r\n` and `\r` to `\n` so CRLF files never double-count lines.
    static func splitLines(_ text: String) -> [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .components(separatedBy: "\n")
    }

    /// Strips unescaped `% ...` line comments from every line in `text`.
    static func stripAllComments(from text: String) -> String {
        splitLines(text)
            .map(stripLineComment)
            .joined(separator: "\n")
    }

    /// Computes 1-based line number and 1-based Character column at a UTF-16 offset,
    /// handling `\n`, `\r\n`, and `\r` consistently via `NSString.lineRange(for:)`.
    static func lineAndColumn(in text: String, atUTF16Offset offset: Int) -> (line: Int, column: Int) {
        let nsText = text as NSString
        let clamped = max(0, min(offset, nsText.length))
        var line = 1
        var lineStart = 0
        while lineStart < clamped {
            let lineRange = nsText.lineRange(for: NSRange(location: lineStart, length: 0))
            if NSMaxRange(lineRange) <= clamped {
                line += 1
                lineStart = NSMaxRange(lineRange)
            } else {
                break
            }
        }
        let utf16 = text.utf16
        let startIdx = utf16.index(utf16.startIndex, offsetBy: lineStart)
        let caretIdx = utf16.index(utf16.startIndex, offsetBy: clamped)
        let colCount = text[startIdx..<caretIdx].count
        return (line, colCount + 1)
    }
}
