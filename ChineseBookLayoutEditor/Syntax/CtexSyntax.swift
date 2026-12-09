import Foundation

enum CtexSyntax {
    static let rules: [SyntaxHighlightRule] = [
        // Unescaped % starts a line comment (respecting \%, \\%, etc.)
        SyntaxHighlightRule(
            type: .comments,
            pattern: #"(?<!\\)(?:\\\\)*(%.*$)"#
        ),

        // Escaped literal delimiters in CTEX: \%, \{, \}, \[, \], \;, \:, \\
        SyntaxHighlightRule(
            type: .characters,
            pattern: #"\\[%{}\[\];:\\]"#
        ),

        // File paths & string-valued metadata/font blocks
        SyntaxHighlightRule(
            type: .strings,
            pattern: #"(?:\\(?:include|input)\s*|(?:installed|file|work-title|author|edition)\s*:\s*)(\{[^}]*\})"#
        ),

        // Structural, preamble & environment commands
        SyntaxHighlightRule(
            type: .keywords,
            pattern: #"\\(?:begin|end|setup|include|input|juan|section|subsection|titlepage|topbox|col|useprofile|parlayout)\b"#
        ),

        // Inline, layout & flow commands
        SyntaxHighlightRule(
            type: .commands,
            pattern: #"\\[A-Za-z][A-Za-z0-9-]*"#
        ),

        // Dotted enum values and dotted property references
        SyntaxHighlightRule(
            type: .types,
            pattern: #"(?<![A-Za-z0-9_])(\.[A-Za-z][A-Za-z0-9-]*(?:\.[A-Za-z][A-Za-z0-9-]*)*)"#
        ),

        // Setup/option keys before ':' or '['
        SyntaxHighlightRule(
            type: .attributes,
            pattern: #"(?<![\\.\w-])([A-Za-z][A-Za-z0-9-]*)(?=\s*(?::|\[))"#
        ),

        // Booleans and physical length units
        SyntaxHighlightRule(
            type: .values,
            pattern: #"\b(?:true|false)\b|(?<=\d)(?:pt|mm|cm|px)\b"#
        ),

        // Numeric literals (including values immediately followed by length units like 3.5pt)
        SyntaxHighlightRule(
            type: .numbers,
            pattern: #"\b\d+(?:\.\d+)?(?=(?:pt|mm|cm|px)\b|\b)"#
        ),
    ]

    static let parser = RegexHighlightParser(rules: rules)
}
