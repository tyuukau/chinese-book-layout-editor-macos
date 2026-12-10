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

    /// Strips unescaped `% ...` line comments from every line in `text`.
    static func stripAllComments(from text: String) -> String {
        text.components(separatedBy: .newlines)
            .map(stripLineComment)
            .joined(separator: "\n")
    }
}
